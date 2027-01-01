//
//  PhotoReader.swift
//  ClipKeyboardShareExtension
//
//  공유받은 사진에서 글자와 바코드를 한 번에 읽는다. 읽기는 기기 안에서 끝난다(Vision).
//  무엇이 카드인지는 `CardPhotoParser`, 그 밖의 값은 `PhotoValueFinder` 가 정한다.
//

#if canImport(UIKit)
import UIKit
#endif
import Vision
import os

private let readLog = Logger(subsystem: "com.Ysoup.TokenMemo.share", category: "photo")

/// 사진에서 읽은 것. 카드면 `card`, 아니면 `findings`.
struct PhotoReading {
    var card: CardPhotoScan?
    var findings = PhotoFindings()
}

enum PhotoReader {

    /// 읽는 크기(긴 변). 같은 사진도 크기에 따라 카드번호 한 줄을 통째로 놓친다(2026-12 실측).
    /// 큰 것부터 읽는다. 카드인데 유효기간이나 CVC 가 비었으면 크기를 바꿔 더 읽어 합친다.
    static let readSizes: [CGFloat] = [2048, 1024, 1536, 1280]

    /// 읽지 못하면 빈 결과다. 그때는 화면이 못 읽었다고 말하고 그림 단축어로 담는다.
    #if canImport(UIKit)
    static func read(_ image: UIImage) async -> PhotoReading {
        guard let cgImage = image.cgImage else { return PhotoReading() }
        let orientation = cgOrientation(image.imageOrientation)
        return await Task.detached(priority: .userInitiated) {
            read(cgImage, orientation: orientation)
        }.value
    }
    #endif

    /// 크기를 바꿔 가며 읽는다. 카드의 칸이 다 차거나 쿠폰을 찾으면 멈춘다.
    /// 카드 기미가 없는 사진은 두 번에서 그친다. 풍경 사진을 붙들고 있지 않는다.
    static func read(_ image: CGImage, orientation: CGImagePropertyOrientation) -> PhotoReading {
        var passes: [[CardPhotoLine]] = []
        var best = PhotoFindings()
        var mostSeen = -1
        for (index, size) in readSizes.enumerated() {
            guard let sized = scaled(image, longSide: size) else { continue }
            let seen = recognize(sized, orientation: orientation)
            passes.append(seen.lines)
            let card = CardPhotoParser.parse(passes: passes)
            let findings = PhotoValueFinder.find(lines: seen.lines, codes: seen.codes)
            // 값은 적지 않는다. 몇 줄 읽었는지만.
            readLog.info("📷 [PhotoReader] \(Int(size))px 줄 \(seen.lines.count) 바코드 \(seen.codes.count) 카드 \(card != nil) 다 참 \(card?.isComplete == true)")
            if findings.coupon != nil || findings.ticket?.isComplete == true, card == nil { return PhotoReading(card: nil, findings: findings) }
            // 티켓으로 알아본 번을 못 알아본 번이 덮지 않는다.
            if (findings.ticket != nil && best.ticket == nil)
                || (seen.lines.count + seen.codes.count > mostSeen && (findings.ticket != nil || best.ticket == nil)) {
                mostSeen = seen.lines.count + seen.codes.count
                best = findings
            }
            if card?.isComplete == true { break }
            if card == nil, index >= 1, !passes.contains(where: CardPhotoParser.looksLikeCard) { break }
        }
        return PhotoReading(card: CardPhotoParser.parse(passes: passes), findings: best)
    }

    /// 긴 변을 `longSide` 로 줄인다. 이미 작으면 그대로.
    private static func scaled(_ image: CGImage, longSide: CGFloat) -> CGImage? {
        let ratio = longSide / CGFloat(max(image.width, image.height))
        guard ratio < 1 else { return image }
        let width = Int(CGFloat(image.width) * ratio), height = Int(CGFloat(image.height) * ratio)
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return image }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()
    }

    private static func recognize(_ image: CGImage, orientation: CGImagePropertyOrientation)
        -> (lines: [CardPhotoLine], codes: [PhotoCode]) {
        let text = VNRecognizeTextRequest()
        text.recognitionLanguages = ["ko-KR", "en-US"]
        text.recognitionLevel = .accurate
        text.usesLanguageCorrection = true
        let barcodes = VNDetectBarcodesRequest()
        let handler = VNImageRequestHandler(cgImage: image, orientation: orientation)
        // 따로 부른다. 하나가 실패해도 다른 하나는 남는다.
        do { try handler.perform([text]) } catch { readLog.error("📷 [PhotoReader] 글자 읽기 실패: \(error)") }
        do { try handler.perform([barcodes]) } catch { readLog.error("📷 [PhotoReader] 바코드 읽기 실패: \(error)") }
        let observations = text.results ?? []
        let direction = readingDirection(observations, width: Double(image.width), height: Double(image.height))
        let lines = observations.compactMap { observation -> CardPhotoLine? in
            let read = observation.topCandidates(3).map(\.string)
            guard let best = read.first else { return nil }
            return line(PhotoValueFinder.restoringDroppedLetter(best, others: Array(read.dropFirst())), box: observation.boundingBox, direction: direction)
        }
        let codes = (barcodes.results ?? []).compactMap { observation in
            observation.payloadStringValue.map { PhotoCode(payload: $0, isQR: observation.symbology == .qr) }
        }
        return (lines, codes)
    }

    /// 글이 읽히는 방향. 카드를 옆으로 놓고 찍은 사진은 글자는 읽히지만 줄의 자리가 옆으로 눕는다.
    private enum Direction { case right, up, left, down }

    private static func readingDirection(_ observations: [VNRecognizedTextObservation], width: Double, height: Double) -> Direction {
        // 세로 카드의 가장자리 글처럼 혼자 누운 줄이 있어서, 글자 수만큼 무게를 두고 다수를 따른다.
        var x = 0.0, y = 0.0
        for observation in observations {
            let dx = (observation.topRight.x - observation.topLeft.x) * width
            let dy = (observation.topRight.y - observation.topLeft.y) * height
            let length = max((dx * dx + dy * dy).squareRoot(), 1)
            let weight = Double(observation.topCandidates(1).first?.string.count ?? 0)
            x += dx / length * weight
            y += dy / length * weight
        }
        if abs(x) >= abs(y) { return x >= 0 ? .right : .left }
        return y > 0 ? .up : .down
    }

    /// 읽히는 방향을 바로 세운 자리로 바꾼다. Vision 은 왼쪽 아래가 원점이라 위에서 아래로 세려고 뒤집는다.
    private static func line(_ text: String, box: CGRect, direction: Direction) -> CardPhotoLine {
        switch direction {
        case .right: return CardPhotoLine(text: text, x: box.minX, y: 1 - box.midY, height: box.height)
        case .left: return CardPhotoLine(text: text, x: 1 - box.maxX, y: box.midY, height: box.height)
        case .up: return CardPhotoLine(text: text, x: box.minY, y: box.midX, height: box.width)
        case .down: return CardPhotoLine(text: text, x: 1 - box.maxY, y: 1 - box.midX, height: box.width)
        }
    }

    #if canImport(UIKit)
    private static func cgOrientation(_ orientation: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch orientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
    #endif
}
