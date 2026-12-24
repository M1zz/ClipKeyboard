//
//  PhotoReader.swift
//  ClipKeyboardShareExtension
//
//  공유받은 사진에서 글자와 바코드를 한 번에 읽는다. 읽기는 기기 안에서 끝난다(Vision).
//  무엇이 카드인지는 `CardPhotoParser`, 그 밖의 값은 `PhotoValueFinder` 가 정한다.
//

import UIKit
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
    /// 큰 것으로 읽어 카드도 쿠폰도 아니면 작은 것으로 한 번 더 읽는다.
    static let readSizes: [CGFloat] = [2048, 1024]

    /// 읽지 못하면 빈 결과다. 그때는 화면이 못 읽었다고 말하고 그림 단축어로 담는다.
    static func read(_ image: UIImage) async -> PhotoReading {
        guard let cgImage = image.cgImage else { return PhotoReading() }
        let orientation = cgOrientation(image.imageOrientation)
        return await Task.detached(priority: .userInitiated) {
            var best = PhotoReading()
            var mostLines = -1
            for size in readSizes {
                guard let sized = scaled(cgImage, longSide: size) else { continue }
                let seen = recognize(sized, orientation: orientation)
                let reading = PhotoReading(card: CardPhotoParser.parse(seen.lines),
                                           findings: PhotoValueFinder.find(lines: seen.lines, codes: seen.codes))
                // 값은 적지 않는다. 몇 줄 읽었는지만.
                readLog.info("📷 [PhotoReader] \(Int(size))px 줄 \(seen.lines.count) 바코드 \(seen.codes.count) 카드 \(reading.card != nil)")
                if reading.card != nil || reading.findings.coupon != nil { return reading }
                if seen.lines.count + seen.codes.count > mostLines {
                    mostLines = seen.lines.count + seen.codes.count
                    best = reading
                }
            }
            return best
        }.value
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
        let lines = (text.results ?? []).compactMap { observation -> CardPhotoLine? in
            guard let string = observation.topCandidates(1).first?.string else { return nil }
            // Vision 은 왼쪽 아래가 원점이다. 위에서 아래로 세려고 뒤집는다.
            let box = observation.boundingBox
            return CardPhotoLine(text: string, x: box.minX, y: 1 - box.midY, height: box.height)
        }
        let codes = (barcodes.results ?? []).compactMap { observation in
            observation.payloadStringValue.map { PhotoCode(payload: $0, isQR: observation.symbology == .qr) }
        }
        return (lines, codes)
    }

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
}
