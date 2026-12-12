//
//  QRShare.swift
//  ClipKeyboard
//
//  아이폰 단축어를 QR 코드로 보여 준다. 담는 규칙은 맥과 같이 쓰는 `QRPayload` 에 있다.
//  2026-12 사용자 요청: "가지고 있는 URL · 연락처를 QR 로 보내고 싶다"
//

import UIKit

enum QRShare {

    // MARK: - Public Methods

    /// 이 단축어를 QR 로 보여 줄 수 있는가.
    /// 보안 단축어(값이 암호문) · 템플릿(빈칸이 남음) · 이미지는 담지 않는다.
    /// 스택은 연락처(이름 · 전화번호)일 때만, 연락처 카드로 담는다.
    static func canShare(_ memo: Memo) -> Bool {
        guard memo.contentType == .text, !memo.isSecure, !memo.isTemplate else { return false }
        if memo.isStack { return QRPayload.contactCard(steps: memo.stackValues) != nil }
        return QRPayload.canEncode(memo.value)
    }

    /// QR 에 담을 글. 분류가 저장돼 있지 않으면 지금 분류한다.
    static func payload(for memo: Memo) -> String {
        if memo.isStack, let card = QRPayload.contactCard(steps: memo.stackValues) { return card }
        let type = memo.autoDetectedType
            ?? ClipboardClassificationService.shared.classify(content: memo.value).type
        return QRPayload.text(for: memo.value, type: type)
    }

    static func image(for payload: String) -> UIImage? {
        QRPayload.cgImage(for: payload).map { UIImage(cgImage: $0) }
    }
}
