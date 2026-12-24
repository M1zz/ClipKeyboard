//
//  QRPayload.swift
//  ClipKeyboard
//
//  QR 에 무엇을 담고 어떻게 그리는지. 아이폰과 맥이 같이 쓴다(`Mac/Shared/` 링크).
//  앞사람이 카메라로 찍으면 바로 열리게 값을 그 모양으로 담는다: 링크는 그대로,
//  전화번호는 걸기(tel:), 이메일은 메일 쓰기(mailto:).
//  ⚠️ UIKit · AppKit 을 들이지 않는다. 두 플랫폼이 같이 빌드한다.
//

import CoreImage.CIFilterBuiltins
import Foundation

nonisolated enum QRPayload {

    // MARK: - Public Methods

    /// 이보다 길면 점이 너무 촘촘해 휴대폰 카메라가 잘 못 읽는다.
    static let maxBytes = 1_200

    /// 담을 만한 값인가(비어 있지 않고 너무 길지 않다).
    static func canEncode(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.utf8.count <= maxBytes
    }

    /// QR 에 담을 글.
    static func text(for value: String, type: ClipboardItemType?) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        switch type {
        case .phone:
            let dialable = trimmed.filter { $0.isNumber || $0 == "+" }
            return dialable.isEmpty ? trimmed : "tel:\(dialable)"
        case .email:
            return trimmed.lowercased().hasPrefix("mailto:") ? trimmed : "mailto:\(trimmed)"
        default:
            return trimmed
        }
    }

    /// 연락처 스택([이름, 전화번호, 이메일?])이면 연락처 카드(vCard). 찍으면 '연락처에 추가' 가 뜬다.
    /// 연락처 모양이 아니면 nil (다른 스택은 QR 로 담지 않는다).
    static func contactCard(steps: [String]) -> String? {
        let parts = steps.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard (2...3).contains(parts.count) else { return nil }
        let name = parts[0], phone = parts[1]
        let digits = phone.filter(\.isNumber)
        guard !name.isEmpty, !name.contains(where: \.isNumber),
              (9...15).contains(digits.count),
              phone.allSatisfy({ $0.isNumber || "+-() .".contains($0) }) else { return nil }
        let mail = parts.count == 3 ? parts[2] : nil
        if let mail, !mail.contains("@") { return nil }
        // vCard 에서 뜻이 있는 글자는 앞에 \ 를 붙인다.
        let escapedName = name.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: ",", with: "\\,").replacingOccurrences(of: ";", with: "\\;")
        var lines = ["BEGIN:VCARD", "VERSION:3.0", "FN:\(escapedName)", "TEL:\(phone)"]
        if let mail { lines.append("EMAIL:\(mail)") }
        lines.append("END:VCARD")
        return lines.joined(separator: "\n")
    }

    /// 선명한 QR 그림. 점 하나를 `scale` 픽셀로 키운다(흐리게 늘리지 않는다).
    static func cgImage(for text: String, scale: CGFloat = 12) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale)) else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }
}
