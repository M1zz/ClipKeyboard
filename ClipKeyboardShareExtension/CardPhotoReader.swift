//
//  CardPhotoReader.swift
//  ClipKeyboardShareExtension
//
//  공유받은 사진에서 글자를 읽어 카드인지 본다. 읽기는 기기 안에서 끝난다(Vision).
//  무엇이 카드인지는 `CardPhotoParser` 가 정한다.
//

import UIKit
import Vision

enum CardPhotoReader {

    /// 카드가 아니거나 읽지 못하면 nil. 오류도 nil 이다: 그때는 평소대로 그림 단축어로 담으면 된다.
    static func read(_ image: UIImage) async -> CardPhotoScan? {
        guard let cgImage = image.cgImage else { return nil }
        let orientation = cgOrientation(image.imageOrientation)
        return await Task.detached(priority: .userInitiated) {
            CardPhotoParser.parse(lines(in: cgImage, orientation: orientation))
        }.value
    }

    private static func lines(in image: CGImage, orientation: CGImagePropertyOrientation) -> [CardPhotoLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLanguages = ["ko-KR", "en-US"]
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        try? VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            // Vision 은 왼쪽 아래가 원점이다. 위에서 아래로 세려고 뒤집는다.
            return CardPhotoLine(text: text, x: observation.boundingBox.minX, y: 1 - observation.boundingBox.midY)
        }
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
