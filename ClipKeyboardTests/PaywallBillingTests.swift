//
//  PaywallBillingTests.swift
//  ClipKeyboardTests
//
//  연 구독 · 평생(`PaywallCatalog`)과 구독 졸업(`SubscriptionGraduation`)이 무엇을 파는지 고정한다(5.1.15).
//
//  왜 필요한가: 카드에 적은 값과 결제하는 상품이 어긋나면 사고다. 그리고 Plus 연 구독만 하는 사람에게
//  평생 업그레이드 값이 보이면 정가보다 싼 뒷문이 된다.
//

import Foundation
import Testing
@testable import ClipKeyboard

@Suite("연 구독 · 평생")
struct PaywallBillingTests {

    @Test("평생은 정가 · 업그레이드, 연 구독은 칸마다 구독 상품을 판다")
    func productForEachCard() {
        #expect(PaywallCatalog.productID(plan: .plus, state: .buy, billing: .lifetime) == AccessTier.plusProductID)
        #expect(PaywallCatalog.productID(plan: .pro, state: .buy, billing: .lifetime) == StoreManager.proProductID)
        #expect(PaywallCatalog.productID(plan: .pro, state: .upgrade, billing: .lifetime) == AccessTier.plusToProProductID)
        #expect(PaywallCatalog.productID(plan: .plus, state: .buy, billing: .yearly) == AccessTier.plusYearlyProductID)
        #expect(PaywallCatalog.productID(plan: .pro, state: .buy, billing: .yearly) == StoreManager.yearlyProductID)
    }

    @Test("업그레이드 값은 평생끼리만이다. 연 구독을 고르면 Pro 연 구독을 그대로 판다")
    func upgradeOnlyForLifetime() {
        #expect(PaywallCatalog.state(.upgrade, billing: .yearly) == .buy)
        #expect(PaywallCatalog.productID(plan: .pro, state: .upgrade, billing: .yearly) == StoreManager.yearlyProductID)
    }

    @Test("가진 칸은 어느 방식이든 팔지 않는다")
    func ownedSellsNothing() {
        for billing in PaywallBilling.allCases {
            #expect(PaywallCatalog.productID(plan: .plus, state: .owned, billing: billing) == nil)
            #expect(PaywallCatalog.productID(plan: .plus, state: .included, billing: billing) == nil)
        }
    }

    @Test("연 구독 상품이 둘 다 와야 고르는 줄이 서고, 그때는 연 구독부터 보인다")
    func yearlyNeedsBothProducts() {
        #expect(!PaywallCatalog.offersYearly(loadedIDs: [StoreManager.yearlyProductID]))
        #expect(!PaywallCatalog.offersYearly(loadedIDs: [AccessTier.plusYearlyProductID]))
        #expect(PaywallCatalog.offersYearly(loadedIDs: [AccessTier.plusYearlyProductID, StoreManager.yearlyProductID]))
        #expect(PaywallCatalog.initialBilling(offersYearly: true) == .yearly)
        #expect(PaywallCatalog.initialBilling(offersYearly: false) == .lifetime)
    }

    @Test("평생이 연 구독 몇 해치인지는 2해치 이상일 때만 말한다")
    func yearsOfSubscription() {
        #expect(PaywallCatalog.yearsOfSubscription(lifetime: 39_000, yearly: 13_000) == 3)
        #expect(PaywallCatalog.yearsOfSubscription(lifetime: 20_000, yearly: 6_600) == 3)
        #expect(PaywallCatalog.yearsOfSubscription(lifetime: 17_000, yearly: 13_000) == nil)
        #expect(PaywallCatalog.yearsOfSubscription(lifetime: 1, yearly: 0) == nil)
    }

    @Test("Plus 연 구독만 하는 사람에게 Pro 는 업그레이드 값이 아니라 정가다")
    func plusSubscriberHasNoUpgradeBackdoor() {
        let access = PaywallAccess(purchased: .plus, hasPermanentPro: false, upgradeEligible: false)
        #expect(access[.plus] == .owned)
        #expect(access[.pro] == .buy)
    }

    @Test("새 연 구독은 Plus 를, 졸업 상품은 Pro 를 연다")
    func newProductsOpenTiers() {
        #expect(AccessTier.purchased(from: [AccessTier.plusYearlyProductID]) == .plus)
        #expect(AccessTier.purchased(from: [AccessTier.proGraduateProductID]) == .pro)
        #expect(!AccessTier.proOrHigherProductIDs.contains(AccessTier.plusYearlyProductID))
        #expect(StoreManager.grantsPro([AccessTier.proGraduateProductID]))
        #expect(!StoreManager.grantsPro([AccessTier.plusYearlyProductID]))
    }
}

@Suite("구독 졸업")
struct SubscriptionGraduationTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 86_400

    private func sub(startedDaysAgo: Double, renewsInDays: Double?) -> SubscriptionGraduation.Subscription {
        SubscriptionGraduation.Subscription(
            productID: StoreManager.yearlyProductID,
            startedAt: now.addingTimeInterval(-startedDaysAgo * day),
            renewsAt: renewsInDays.map { now.addingTimeInterval($0 * day) })
    }

    @Test("구독이 없거나 평생 Pro 가 있으면 권하지 않는다")
    func nothingWithoutSubscription() {
        #expect(SubscriptionGraduation.dueOccasion(now: now, subscription: nil, hasLifetimePro: false, shown: []) == nil)
        #expect(SubscriptionGraduation.dueOccasion(now: now, subscription: sub(startedDaysAgo: 300, renewsInDays: 3),
                                                   hasLifetimePro: true, shown: []) == nil)
    }

    @Test("6개월째에 한 번")
    func sixMonthsOnce() {
        let s = sub(startedDaysAgo: 190, renewsInDays: 175)
        #expect(SubscriptionGraduation.dueOccasion(now: now, subscription: s, hasLifetimePro: false, shown: []) == .sixMonths)
        let shown: Set = [SubscriptionGraduation.shownKey(.sixMonths, renewsAt: nil)]
        #expect(SubscriptionGraduation.dueOccasion(now: now, subscription: s, hasLifetimePro: false, shown: shown) == nil)
        #expect(SubscriptionGraduation.dueOccasion(now: now, subscription: sub(startedDaysAgo: 30, renewsInDays: 335),
                                                   hasLifetimePro: false, shown: []) == nil)
    }

    @Test("갱신 7일 전에는 해마다 한 번")
    func beforeRenewalEachYear() {
        let s = sub(startedDaysAgo: 360, renewsInDays: 5)
        #expect(SubscriptionGraduation.dueOccasion(now: now, subscription: s, hasLifetimePro: false,
                                                   shown: [SubscriptionGraduation.shownKey(.sixMonths, renewsAt: nil)]) == .beforeRenewal)
        let shown: Set = [SubscriptionGraduation.shownKey(.sixMonths, renewsAt: nil),
                          SubscriptionGraduation.shownKey(.beforeRenewal, renewsAt: s.renewsAt)]
        #expect(SubscriptionGraduation.dueOccasion(now: now, subscription: s, hasLifetimePro: false, shown: shown) == nil)
        // 다음 해 갱신은 새 열쇠라 다시 온다.
        let nextYear = SubscriptionGraduation.shownKey(.beforeRenewal, renewsAt: s.renewsAt!.addingTimeInterval(365 * day))
        #expect(!shown.contains(nextYear))
    }

    @Test("평생 Pro 를 여는 상품에 연 구독은 들지 않는다")
    func lifetimeExcludesYearly() {
        #expect(SubscriptionGraduation.lifetimeProProductIDs.isDisjoint(with: AccessTier.yearlyProductIDs))
        #expect(SubscriptionGraduation.lifetimeProProductIDs.contains(AccessTier.proGraduateProductID))
        #expect(SubscriptionGraduation.lifetimeProProductIDs.contains(StoreManager.proProductID))
    }
}
