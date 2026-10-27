//
//  PaywallPlanPicker.swift
//  ClipKeyboard
//
//  **고르고 사는 곳** - 결제 방식 줄 · Plus · Pro 카드 · 결제 버튼 · 구독 조건 (5.1.15).
//
//  일반 페이월(`PaywallView`)과 100번째 사용 페이월(`FreeUsePaywallView`)이 같이 쓴다.
//  예전에는 100번째 사용 페이월이 평생 Pro · 연 구독 두 칸만 따로 팔았다. 가장 많이 보는 화면에
//  Plus 가 없어서, 한도만 풀고 싶은 사람은 ₩17,000 을 내거나 닫는 수밖에 없었다.
//
//  ⚠️ 카드에 적은 상품과 결제하는 상품은 반드시 같다(`PaywallCatalog.productID` 하나로 정한다).
//

import SwiftUI
import StoreKit
import LeeoKit

struct PaywallPlanPicker: View {
    let access: PaywallAccess
    /// 분석용 진입점(어떤 한도 · 화면이 열었나).
    let source: String?
    /// 결제가 끝나면 산 칸을 알린다.
    let onPurchased: (PaywallPlan) -> Void

    @ObservedObject private var store = StoreManager.shared
    @Environment(\.appTheme) private var theme

    @State private var billing: PaywallBilling = .lifetime
    @State private var didPickBilling = false
    @State private var selectedPlan: PaywallPlan?
    /// 첫 해 할인 값. 같은 구독 그룹이라 두 칸이 같은 자격을 쓴다.
    @State private var introPrices: [PaywallPlan: String] = [:]
    @State private var isPurchasing = false

    private var offersYearly: Bool {
        PaywallCatalog.offersYearly(loadedIDs: Set(store.products.map(\.id)))
    }

    var body: some View {
        VStack(spacing: 12) {
            if offersYearly {
                // 사람이 고른 것만 "골랐다" 로 친다. 상품이 늦게 와 방식을 맞출 때 덮어쓰지 않으려고.
                PaywallBillingPicker(billing: Binding(get: { billing },
                                                      set: { billing = $0; didPickBilling = true }))
            }
            // Pro 를 위에 둔다(위 칸이 기준이고, Plus 는 그보다 가벼운 길이다).
            ForEach(PaywallPlan.allCases.reversed()) { plan in
                let state = PaywallCatalog.state(access[plan], billing: billing)
                PaywallPlanCard(plan: plan,
                                state: state,
                                price: product(for: plan)?.displayPrice,
                                caption: caption(for: plan, state),
                                isSelected: selectedPlan == plan,
                                isRecommended: plan == .pro,
                                onSelect: {
                                    HapticManager.shared.light()
                                    selectedPlan = plan
                                })
            }
            buyButton
            if billing == .yearly, let plan = selectedPlan, let product = product(for: plan) {
                PaywallSubscriptionTerms(product: product, introPrice: introPrices[plan])
            }
        }
        .onAppear {
            if selectedPlan == nil { selectedPlan = access.initialSelection }
            syncBilling()
        }
        .onChange(of: store.products.count) { _, _ in syncBilling() }
        .task(id: store.products.count) { await loadIntroPrices() }
    }

    // MARK: - 상품

    private func product(for plan: PaywallPlan) -> Product? {
        guard offersYearly || billing == .lifetime,
              let id = PaywallCatalog.productID(plan: plan, state: access[plan], billing: billing) else { return nil }
        return store.product(id: id)
    }

    /// 상품이 늦게 오면 방식도 그때 맞춘다. 사람이 이미 고른 뒤에는 건드리지 않는다.
    private func syncBilling() {
        if !offersYearly { billing = .lifetime; return }
        guard !didPickBilling else { return }
        billing = PaywallCatalog.initialBilling(offersYearly: true)
    }

    private func loadIntroPrices() async {
        var prices: [PaywallPlan: String] = [:]
        for plan in PaywallPlan.allCases {
            let id = PaywallCatalog.productID(plan: plan, state: .buy, billing: .yearly)
            if let id, let price = await PaywallIntroOffer.price(for: store.product(id: id)) {
                prices[plan] = price
            }
        }
        introPrices = prices
    }

    private func caption(for plan: PaywallPlan, _ state: PaywallPlanState) -> String {
        var years: Int?
        if billing == .lifetime,
           let lifetime = product(for: plan),
           let yearlyID = PaywallCatalog.productID(plan: plan, state: .buy, billing: .yearly),
           let yearly = store.product(id: yearlyID) {
            years = PaywallCatalog.yearsOfSubscription(lifetime: lifetime.price, yearly: yearly.price)
        }
        return PaywallPriceCaption.text(state: state, billing: billing,
                                        introPrice: introPrices[plan], yearsOfSubscription: years)
    }

    // MARK: - 결제

    @ViewBuilder
    private var buyButton: some View {
        if let plan = selectedPlan {
            let state = PaywallCatalog.state(access[plan], billing: billing)
            if state.isPurchasable {
                let product = product(for: plan)
                let title = buyTitle(plan, state, price: product?.displayPrice)
                Button {
                    Task { await buy(plan, productID: product?.id) }
                } label: {
                    Group {
                        if isPurchasing || store.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text(title).fontWeight(.bold)
                        }
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(minHeight: 54)
                    .frame(maxWidth: .infinity)
                    .background(.orange.gradient, in: RoundedRectangle(cornerRadius: theme.radiusMd))
                }
                .buttonStyle(.squish)
                // 상품을 못 읽었으면 누를 수 없다. 누른 뒤에 "상품 없음" 을 듣는 것보다 낫다.
                .disabled(isPurchasing || store.isLoading || product == nil)
                .accessibilityLabel(isPurchasing || store.isLoading
                    ? NSLocalizedString("처리 중", comment: "Purchase loading state")
                    : title)
            }
        }
    }

    private func buyTitle(_ plan: PaywallPlan, _ state: PaywallPlanState, price: String?) -> String {
        switch (billing, state, price) {
        case (_, .upgrade, let price?):
            return String(format: NSLocalizedString("%@ 로 Pro 로 올리기", comment: "Paywall CTA: upgrade Plus to Pro, %@ is price"), price)
        case (_, .upgrade, nil):
            return NSLocalizedString("Pro 로 올리기", comment: "Paywall CTA: upgrade to Pro without price")
        case (.yearly, _, _):
            return String(format: NSLocalizedString("%@ 연 구독 시작하기", comment: "Paywall CTA: start yearly subscription, %@ is plan name"), plan.name)
        case (.lifetime, _, let price?):
            return String(format: NSLocalizedString("%1$@ 시작하기 · %2$@", comment: "Paywall CTA: start plan, %1$@ plan name, %2$@ price"), plan.name, price)
        case (.lifetime, _, nil):
            return String(format: NSLocalizedString("%@ 시작하기", comment: "Paywall CTA: start plan without price"), plan.name)
        }
    }

    private func buy(_ plan: PaywallPlan, productID: String?) async {
        guard let productID else { return }
        AnalyticsService.logPaywallCtaTapped(triggeredBy: source ?? "plan_\(plan.rawValue)_\(billing.rawValue)", isTrial: false)
        isPurchasing = true
        defer { isPurchasing = false }
        // ⚠️ 카드에 적은 상품만 결제한다. 업그레이드 칸에서 정가가 빠져나가면 사고다.
        guard await store.purchase(productID: productID, triggeredBy: source) else { return }
        onPurchased(plan)
    }
}
