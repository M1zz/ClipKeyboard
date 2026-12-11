//
//  QRCodeSheet.swift
//  ClipKeyboard
//
//  단축어 하나를 큰 QR 코드로 보여 준다. 앞사람이 카메라로 찍거나, 그림으로 보낸다.
//  무엇을 담는지는 `QRShare` 가 정한다.
//

import SwiftUI

struct QRCodeSheet: View {
    let memo: Memo

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme

    private var payload: String { QRShare.payload(for: memo) }

    var body: some View {
        let image = QRShare.image(for: payload).map { Image(uiImage: $0) }
        VStack(spacing: 20) {
            HStack {
                Spacer()
                GlassCircleButton(AppSymbol.xmark, role: .secondary,
                                  label: NSLocalizedString("닫기", comment: "Close")) { dismiss() }
            }

            Text(memo.title)
                .font(.title3.weight(.semibold))
                .foregroundColor(theme.text)
                .lineLimit(2)
                .multilineTextAlignment(.center)

            if let image {
                // QR 은 흰 바탕 · 검은 점이어야 카메라가 읽는다. 어두운 테마에서도 그대로 둔다.
                image
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .padding(16)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: theme.radiusLg, style: .continuous))
                    .frame(maxWidth: 300)
                    .accessibilityLabel(NSLocalizedString("QR 코드", comment: "Accessibility: QR code image"))
            }

            Text(NSLocalizedString("상대 휴대폰 카메라로 찍으면 바로 열려요.", comment: "QR sheet hint: scan with the other phone's camera"))
                .font(.footnote)
                .foregroundColor(theme.textMuted)
                .multilineTextAlignment(.center)

            if let image {
                ShareLink(item: image, preview: SharePreview(memo.title, image: image)) {
                    Label(NSLocalizedString("QR 그림 보내기", comment: "Button: share the QR code image"),
                          systemImage: AppSymbol.squareAndArrowUp)
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .background(theme.bg)
        .presentationDetents([.large])
    }
}
