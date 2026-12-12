//
//  MacQRCodeView.swift
//  ClipKeyboard.tap
//
//  단축어 하나를 큰 QR 코드로 띄운다. 맥 화면의 링크 · 연락처를 휴대폰 카메라로 옮겨 가거나,
//  그림으로 보낸다. 무엇을 담는지는 아이폰과 같이 쓰는 `QRPayload` 가 정한다.
//  2026-12 사용자 요청: "가지고 있는 URL · 연락처를 QR 로 보내고 싶다"
//

import AppKit
import SwiftUI

enum MacQRCode {

    // MARK: - Public Methods

    /// 이 단축어를 QR 로 띄울 수 있는가. 보안 · 템플릿 · 이미지는 담지 않는다.
    /// 스택은 연락처(이름 · 전화번호)일 때만, 연락처 카드로 담는다.
    static func canShow(_ memo: Memo) -> Bool {
        guard memo.contentType != .image, memo.imageFileName == nil, memo.imageFileNames.isEmpty,
              !memo.isSecure, !memo.isTemplate else { return false }
        if memo.isStack { return QRPayload.contactCard(steps: memo.stackValues) != nil }
        return QRPayload.canEncode(memo.value)
    }

    /// QR 에 담을 글. 아이폰 `QRShare.payload` 와 같은 규칙이다.
    static func text(for memo: Memo) -> String {
        if memo.isStack, let card = QRPayload.contactCard(steps: memo.stackValues) { return card }
        return QRPayload.text(for: memo.value, type: memo.autoDetectedType)
    }

    /// 우클릭 메뉴에서 부른다. 새 기능이라 Pro(요금제 규칙), 아니면 요금제를 연다.
    @MainActor
    static func show(_ memo: Memo) {
        guard MacPlan.shared.require(.qrCode, .qrCode) else { return }
        WindowManager.shared.openQRCodeWindow(memo)
    }
}

struct MacQRCodeView: View {
    let memo: Memo

    var body: some View {
        let text = MacQRCode.text(for: memo)
        let image = QRPayload.cgImage(for: text)
            .map { Image(nsImage: NSImage(cgImage: $0, size: NSSize(width: $0.width, height: $0.height))) }
        VStack(spacing: MacSpacing.lg) {
            Text(memo.title)
                .font(.title3.weight(.semibold))
                .lineLimit(2)
                .multilineTextAlignment(.center)

            if let image {
                // QR 은 흰 바탕 · 검은 점이어야 카메라가 읽는다. 어두운 모드에서도 그대로 둔다.
                image
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .padding(16)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: MacRadius.md, style: .continuous))
                    .frame(maxWidth: 300)
                    .accessibilityLabel(NSLocalizedString("QR 코드", comment: "Accessibility: QR code image"))
            }

            Text(NSLocalizedString("상대 휴대폰 카메라로 찍으면 바로 열려요.", comment: "QR sheet hint: scan with the other phone's camera"))
                .font(MacFont.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if let image {
                ShareLink(item: image, preview: SharePreview(memo.title, image: image)) {
                    Label(NSLocalizedString("QR 그림 보내기", comment: "Button: share the QR code image"),
                          systemImage: "square.and.arrow.up")
                }
            }
        }
        .padding(MacSpacing.xl)
        .frame(minWidth: 360)
    }
}
