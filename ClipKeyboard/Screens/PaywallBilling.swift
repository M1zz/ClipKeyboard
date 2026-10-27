//
//  PaywallBilling.swift
//  ClipKeyboard
//
//  페이월의 **값 내는 방식**: 연 구독 · 평생 (5.1.15).
//
//    연 구독   싼 입구. Plus · Pro 를 1년씩. 첫 해는 App Store 첫 구독 할인(있으면)
//    평생     오래 쓸 사람의 값. 연 구독 3년치 이상으로 둔다
//
//  왜 둘 다 두나: 구독만 있으면 구독에 묶였다고 느끼는 사람이 떠나고, 평생만 있으면 첫 결제가 무겁다.
//  칸마다 둘을 나란히 두고, 구독하던 사람에게는 평생으로 옮길 길(`SubscriptionGraduation`)을 늘 열어 둔다.
//
//  ⚠️ 연 구독 상품(`plus.yearly` · `pro.yearly`)이 App Store Connect 에 둘 다 있어야 고르는 줄이 선다.
//     하나라도 없으면 평생만 판다(예전 화면과 같다).
//  ⚠️ 업그레이드 값(`pro.upgrade`)은 **평생끼리**만이다. 연 구독을 고르면 Pro 연 구독을 그대로 판다.
//  ⚠️ 구독을 팔 때는 갱신 조건과 약관 · 개인정보 링크를 결제 버튼 가까이 둔다(심사 기준 3.1.2).
//

import SwiftUI
import StoreKit

// MARK: - 값 내는 방식

enum PaywallBilling: String, CaseIterable, Identifiable {
    case yearly
    case lifetime

    var id: String { rawValue }

    var title: String {
        switch self {
        case .yearly:   return NSLocalizedString("연 구독", comment: "Plan: yearly")
        case .lifetime: return NSLocalizedString("평생", comment: "Paywall billing option: lifetime (one-time purchase)")
        }
    }
}

// MARK: - 칸 + 방식 → 상품

/// 카드 하나가 **무엇을 파는지**. 순수 값이라 시험으로 고정한다(`PaywallBillingTests`).
enum PaywallCatalog {

    /// 이 칸을 이 방식으로 고르면 결제할 상품. 살 수 없는 칸이면 nil.
    static func productID(plan: PaywallPlan, state: PaywallPlanState, billing: PaywallBilling) -> String? {
        let state = self.state(state, billing: billing)
        guard state.isPurchasable else { return nil }
        switch (plan, billing) {
        case (.plus, .yearly):   return AccessTier.plusYearlyProductID
        case (.pro, .yearly):    return StoreManager.yearlyProductID
        case (.plus, .lifetime): return AccessTier.plusProductID
        case (.pro, .lifetime):  return state == .upgrade ? AccessTier.plusToProProductID : StoreManager.proProductID
        }
    }

    /// 방식에 따라 보이는 칸 상태. 업그레이드 값은 평생끼리만이라, 연 구독에서는 그냥 산다.
    static func state(_ state: PaywallPlanState, billing: PaywallBilling) -> PaywallPlanState {
        billing == .yearly && state == .upgrade ? .buy : state
    }

    /// 연 구독을 고르게 할 것인가. 두 칸의 구독 상품이 **다** 와 있어야 한다.
    /// 하나만 있으면 칸마다 고를 수 있는 것이 달라져 표가 거짓말을 한다.
    static func offersYearly(loadedIDs: Set<String>) -> Bool {
        loadedIDs.contains(AccessTier.plusYearlyProductID) && loadedIDs.contains(StoreManager.yearlyProductID)
    }

    /// 처음 골라 둘 방식. 구독이 있으면 싼 입구(연 구독)부터 보인다.
    static func initialBilling(offersYearly: Bool) -> PaywallBilling {
        offersYearly ? .yearly : .lifetime
    }

    /// 평생 값이 연 구독 몇 해치인가. 2해치가 안 되면 말하지 않는다(자랑할 것이 아니다).
    static func yearsOfSubscription(lifetime: Decimal, yearly: Decimal) -> Int? {
        guard yearly > 0 else { return nil }
        let years = NSDecimalNumber(decimal: lifetime / yearly).doubleValue
        guard years >= 2 else { return nil }
        return Int(years.rounded(.down))
    }
}

// MARK: - 고르는 줄

/// "연 구독 | 평생". 연 구독을 팔 수 있을 때만 선다.
struct PaywallBillingPicker: View {
    @Binding var billing: PaywallBilling

    var body: some View {
        Picker(NSLocalizedString("결제 방식", comment: "Paywall billing picker label (yearly or lifetime)"),
               selection: $billing) {
            ForEach(PaywallBilling.allCases) { option in
                Text(option.title).tag(option)
            }
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
    }
}

// MARK: - 카드 아래 한 줄

/// 카드의 값 아래에 적는 말. 방식 · 업그레이드 · 첫 해 할인에 따라 다르다.
enum PaywallPriceCaption {
    static func text(state: PaywallPlanState,
                     billing: PaywallBilling,
                     introPrice: String?,
                     yearsOfSubscription: Int?) -> String {
        switch (billing, state) {
        case (.yearly, _):
            if let introPrice {
                return String(format: NSLocalizedString("첫 해 %@ · 그 뒤 1년마다 갱신 · 언제든 해지", comment: "Paywall price caption: yearly with first-year intro price, %@ is the intro price"), introPrice)
            }
            return NSLocalizedString("매년 갱신, 언제든 해지", comment: "Plan: yearly caption")
        case (.lifetime, .upgrade):
            return NSLocalizedString("Plus 에서 Pro 로 오르는 값 · 한 번 결제", comment: "Paywall price caption: upgrade from Plus")
        case (.lifetime, _):
            if let years = yearsOfSubscription {
                return String(format: NSLocalizedString("한 번 결제하면 끝 · 연 구독 %d년치", comment: "Paywall price caption: lifetime, %d is how many years of the yearly plan it equals"), years)
            }
            return NSLocalizedString("한 번 결제 · 평생 사용", comment: "Paywall price caption: one-time")
        }
    }
}

// MARK: - 구독 조건 · 약관

/// 구독을 고른 동안 결제 버튼 아래에 둔다. 무엇을 · 얼마에 · 언제 갱신되고 · 어떻게 끊는지.
struct PaywallSubscriptionTerms: View {
    let product: Product
    let introPrice: String?

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(termsText)
                .font(.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 20) {
                link(NSLocalizedString("이용약관", comment: "Terms of use link"), Constants.termsOfUseURL)
                link(NSLocalizedString("개인정보 처리방침", comment: "Privacy policy link"), Constants.privacyPolicyURL)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var termsText: String {
        if let introPrice {
            return String(format: NSLocalizedString("첫 해는 %1$@, 그 뒤 1년마다 %2$@씩 자동으로 갱신돼요. 갱신 24시간 전까지 설정 > Apple 계정 > 구독에서 해지할 수 있어요.", comment: "Yearly subscription terms with first-year intro price, %1$@ intro price, %2$@ regular price"), introPrice, product.displayPrice)
        }
        return String(format: NSLocalizedString("1년마다 %@씩 자동으로 갱신돼요. 갱신 24시간 전까지 설정 > Apple 계정 > 구독에서 해지할 수 있어요.", comment: "Yearly subscription terms"), product.displayPrice)
    }

    private func link(_ title: String, _ address: String) -> some View {
        Button {
            if let url = URL(string: address) { openURL(url) }
        } label: {
            Text(title).font(.body).foregroundStyle(.secondary).underline()
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 첫 해 할인

/// 이 구독에 첫 해 할인이 있고 이 사람이 받을 수 있으면 그 값. 없으면 nil.
///
/// ⚠️ 할인은 App Store Connect 의 첫 구독 할인(introductory offer)으로만 건다. 앱이 값을 깎지 않는다.
///    받을 수 있는지는 Apple 이 정한다(같은 구독 그룹에서 처음인 사람).
enum PaywallIntroOffer {
    static func price(for product: Product?) async -> String? {
        guard let product, let subscription = product.subscription,
              let offer = subscription.introductoryOffer,
              await subscription.isEligibleForIntroOffer else { return nil }
        return offer.displayPrice
    }
}
