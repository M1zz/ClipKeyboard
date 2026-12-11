//
//  QRShare.swift
//  ClipKeyboard
//
//  단축어를 QR 코드로 보여 준다. 앞사람이 카메라로 찍으면 바로 열리게(링크는 열리고,
//  전화번호는 전화 걸기, 이메일은 메일 쓰기) 값을 그 모양으로 담는다.
//  2026-12 사용자 요청: "가지고 있는 URL · 연락처를 QR 로 보내고 싶다"
//

import UIKit
import CoreImage.CIFilterBuiltins

enum QRShare {

    // MARK: - Public Methods

    /// 이 단축어를 QR 로 보여 줄 수 있는가.
    /// 보안 단축어(값이 암호문) · 템플릿(빈칸이 남음) · 스택 · 이미지는 담지 않는다.
    static func canShare(_ memo: Memo) -> Bool {
        guard memo.contentType == .text, !memo.isSecure, !memo.isTemplate, !memo.isStack else { return false }
        let value = memo.value.trimmingCharacters(in: .whitespacesAndNewlines)
        return !value.isEmpty && value.utf8.count <= maxBytes
    }

    /// QR 에 담을 글. 카메라가 알아보는 모양으로 바꾼다.
    static func payload(for memo: Memo) -> String {
        let value = memo.value.trimmingCharacters(in: .whitespacesAndNewlines)
        let type = memo.autoDetectedType ?? ClipboardClassificationService.shared.classify(content: value).type
        switch type {
        case .phone:
            let dialable = value.filter { $0.isNumber || $0 == "+" }
            return dialable.isEmpty ? value : "tel:\(dialable)"
        case .email:
            return value.lowercased().hasPrefix("mailto:") ? value : "mailto:\(value)"
        default:
            return value
        }
    }

    /// 선명한 QR 그림. 점 하나를 `scale` 픽셀로 키운다(흐리게 늘리지 않는다).
    static func image(for payload: String, scale: CGFloat = 12) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payload.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale)),
              let cgImage = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    // MARK: - Private Helpers

    /// 이보다 길면 점이 너무 촘촘해 휴대폰 카메라가 잘 못 읽는다.
    static let maxBytes = 1_200
}
