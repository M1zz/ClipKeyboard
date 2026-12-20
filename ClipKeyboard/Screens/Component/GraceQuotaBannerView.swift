//
//  GraceQuotaBannerView.swift
//  ClipKeyboard
//
//  v4.0에서 무료 한도가 줄어든 기존 유저에게 1회 노출되는 안내 배너.
//

import SwiftUI

struct GraceQuotaBannerView: View {
    let onDismiss: () -> Void
    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: AppSymbol.checkmarkShieldFill)
                    .foregroundColor(.accentColor)
                    .font(.system(.body))

                VStack(alignment: .leading, spacing: 4) {
                    Text(NSLocalizedString(
                        "Your existing items are safe",
                        comment: "v4 grace banner title"
                    ))
                    .font(.body)
                    .fontWeight(.semibold)

                    Text(NSLocalizedString(
                        "Free plan is now 5 items. Everything you've saved stays: just no new adds until you upgrade or delete.",
                        comment: "v4 grace banner description"
                    ))
                    .font(.body)
                    .foregroundColor(theme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Button {
                    onDismiss()
                } label: {
                    Image(systemName: AppSymbol.xmark)
                        .font(.body.weight(.semibold))
                        .foregroundColor(theme.textMuted)
                        .padding(6)
                        .background(theme.surfaceAlt)
                        .clipShape(Circle())
                        .padding(8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.squish)
                .padding(-8) // 누르는 자리만 44 로 넓히고 줄 높이는 그대로 둔다
                .accessibilityLabel(Text(NSLocalizedString("Dismiss", comment: "Dismiss banner")))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBlue).opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: theme.radiusMd)
                .stroke(Color.accentColor.opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(theme.radiusMd)
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }
}
