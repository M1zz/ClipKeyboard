//
//  GraduateOfferView.swift
//  ClipKeyboard
//
//  구독 졸업 화면 - 연 구독 대신 평생 Pro 를 졸업 값에 산다 (5.1.15, `SubscriptionGraduation`).
//
//  실행 때 저절로 뜨는 시트(6개월째 · 갱신 7일 전)와 설정의 "평생으로 바꾸기" 줄이 같이 쓴다.
//  사고 나면 구독을 끄는 곳까지 데려다준다. App Store 는 구독을 대신 끄지 않는다.
//

import SwiftUI
import StoreKit

struct GraduateOfferView: View {
    /// 설정에서 화면으로 넘어와 열렸는가. 그러면 제 NavigationStack · 닫기 단추를 두지 않는다.
    var embedded = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @ObservedObject private var store = StoreManager.shared

    @State private var subscription = SubscriptionGraduation.snapshot
    @State private var isPurchasing = false
    @State private var graduated = false
    @State private var manageError = false

    var body: some View {
        if embedded {
            content
        } else {
            NavigationStack {
                content
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            GlassCircleButton(AppSymbol.xmark, role: .secondary,
                                              label: NSLocalizedString("닫기", comment: "Close / dismiss")) {
                                dismiss()
                            }
                        }
                        .sharedBackgroundVisibility(.hidden)
                    }
            }
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if graduated { doneSection } else { offerSection }
            }
            .padding(20)
        }
        .background(theme.surface.ignoresSafeArea())
        .task {
            if store.graduateProduct == nil { await store.loadProducts() }
            await SubscriptionGraduation.refreshSnapshot()
            subscription = SubscriptionGraduation.snapshot
        }
    }

    // MARK: - 제안

    @ViewBuilder
    private var offerSection: some View {
        Text(NSLocalizedString("구독을 졸업하고 평생으로", comment: "Subscription graduation: title"))
            .font(.title.weight(.bold))
            .foregroundColor(theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)

        Text(introText)
            .font(.body)
            .foregroundColor(theme.textMuted)
            .fixedSize(horizontal: false, vertical: true)

        priceCard

        Button {
            Task { await graduate() }
        } label: {
            ZStack {
                if isPurchasing {
                    ProgressView().tint(theme.accentFg)
                } else {
                    Text(buyTitle).font(.headline)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(theme.accent)
            .foregroundColor(theme.accentFg)
            .clipShape(RoundedRectangle(cornerRadius: theme.radiusMd, style: .continuous))
        }
        .buttonStyle(.squish)
        .disabled(isPurchasing || store.graduateProduct == nil)

        Text(NSLocalizedString("평생 Pro 를 사도 지금 구독은 저절로 꺼지지 않아요. 산 뒤에 구독을 끄는 곳으로 바로 안내해 드려요. 남은 구독 기간은 그대로 써요.", comment: "Subscription graduation: App Store does not cancel the subscription automatically"))
            .font(.body)
            .foregroundColor(theme.textMuted)
            .fixedSize(horizontal: false, vertical: true)

        if let error = store.errorMessage {
            Text(error).font(.body).foregroundColor(.red)
        }
    }

    private var introText: String {
        if let subscription {
            let months = max(1, Int(Date().timeIntervalSince(subscription.startedAt) / (30 * 86_400)))
            return String(format: NSLocalizedString("연 구독을 %d개월째 쓰고 계세요. 이제 매년 내는 대신 한 번만 내고 Pro 를 평생 쓰세요.", comment: "Subscription graduation: intro, %d is months subscribed"), months)
        }
        return NSLocalizedString("매년 내는 대신 한 번만 내고 Pro 를 평생 쓰세요.", comment: "Subscription graduation: intro without months")
    }

    private var priceCard: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(NSLocalizedString("평생 Pro · 졸업 값", comment: "Subscription graduation: price row title"))
                    .font(.headline)
                    .foregroundColor(theme.text)
                if let regular = store.proProduct?.displayPrice {
                    Text(String(format: NSLocalizedString("평생 Pro 정가 %@", comment: "Subscription graduation: regular lifetime price, %@ is price"), regular))
                        .font(.body)
                        .foregroundColor(theme.textMuted)
                        .strikethrough()
                }
            }
            Spacer(minLength: 12)
            if let price = store.graduateProduct?.displayPrice {
                Text(price).font(.title2.weight(.bold)).foregroundColor(theme.text)
            } else {
                ProgressView()
            }
        }
        .padding(16)
        .background(theme.accentSoft)
        .clipShape(RoundedRectangle(cornerRadius: theme.radiusLg, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var buyTitle: String {
        if let price = store.graduateProduct?.displayPrice {
            return String(format: NSLocalizedString("평생 Pro 로 바꾸기 · %@", comment: "Subscription graduation: buy button, %@ is price"), price)
        }
        return NSLocalizedString("평생 Pro 로 바꾸기", comment: "Subscription graduation: buy button without price")
    }

    private func graduate() async {
        isPurchasing = true
        defer { isPurchasing = false }
        guard await store.purchase(productID: AccessTier.proGraduateProductID, triggeredBy: "subscription_graduation") else { return }
        graduated = true
        #if os(iOS)
        UIAccessibility.post(notification: .announcement,
                             argument: NSLocalizedString("평생 Pro 가 열렸어요", comment: "Subscription graduation: done title"))
        #endif
    }

    // MARK: - 산 뒤

    @ViewBuilder
    private var doneSection: some View {
        Label(NSLocalizedString("평생 Pro 가 열렸어요", comment: "Subscription graduation: done title"),
              systemImage: AppSymbol.checkmarkSealFill)
            .font(.title2.weight(.bold))
            .foregroundStyle(.green)

        Text(NSLocalizedString("이제 연 구독을 끄면 돼요. 끄지 않으면 다음 갱신 날에 또 결제돼요. 남은 기간은 그대로 쓸 수 있어요.", comment: "Subscription graduation: done, turn off the subscription"))
            .font(.body)
            .foregroundColor(theme.text)
            .fixedSize(horizontal: false, vertical: true)

        Button {
            Task { await openManageSubscriptions() }
        } label: {
            Text(NSLocalizedString("구독 끄러 가기", comment: "Subscription graduation: open subscription management"))
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(theme.accent)
                .foregroundColor(theme.accentFg)
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusMd, style: .continuous))
        }
        .buttonStyle(.squish)

        if manageError {
            Text(NSLocalizedString("설정 > Apple 계정 > 구독에서 끌 수 있어요.", comment: "Subscription graduation: fallback where to cancel"))
                .font(.body)
                .foregroundColor(theme.textMuted)
        }
    }

    @MainActor
    private func openManageSubscriptions() async {
        #if os(iOS)
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene else {
            manageError = true
            return
        }
        do {
            try await AppStore.showManageSubscriptions(in: scene)
        } catch {
            manageError = true
        }
        #endif
    }
}
