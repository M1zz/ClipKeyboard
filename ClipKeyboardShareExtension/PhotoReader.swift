//
//  PhotoReader.swift
//  ClipKeyboardShareExtension
//
//  공유받은 사진에서 글자와 바코드를 한 번에 읽는다. 읽기는 기기 안에서 끝난다(Vision).
//  무엇이 카드인지는 `CardPhotoParser`, 그 밖의 값은 `PhotoValueFinder` 가 정한다.
//

import UIKit
import Vision

/// 사진에서 읽은 것. 카드면 `card`, 아니면 `findings`.
struct PhotoReading {
    var card: CardPhotoScan?
    var findings = PhotoFindings()
}

enum PhotoReader {

    /// 읽지 못하면 빈 결과다. 그때는 평소대로 그림 단축어로 담으면 된다.
    static func read(_ image: UIImage) async -> PhotoReading {
        guard let cgImage = image.cgImage else { return PhotoReading() }
        let orientation = cgOrientation(image.imageOrientation)
        return await Task.detached(priority: .userInitiated) {
            let seen = recognize(cgImage, orientation: orientation)
            return PhotoReading(card: CardPhotoParser.parse(seen.lines),
                                findings: PhotoValueFinder.find(lines: seen.lines, codes: seen.codes))
        }.value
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
        try? handler.perform([text])
        try? handler.perform([barcodes])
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
