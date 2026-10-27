//
//  SubscriptionGraduation.swift
//  ClipKeyboard
//
//  **구독 졸업** - 연 구독을 쓰던 사람이 평생 Pro 로 옮기는 길 (5.1.15).
//
//  왜 필요한가: 평생 값을 연 구독 3년치 이상으로 올렸다. 구독은 싼 입구지만, 구독에 묶였다고
//  느끼는 사람은 갱신 날 떠난다. 이미 구독료를 낸 사람에게는 평생을 깎은 값(`pro.graduate`)으로
//  옮길 길을 늘 열어 둔다. 설정에는 항상 있고, 저절로 권하는 것은 두 번뿐이다.
//
//   · 구독 6개월째에 한 번
//   · 해마다 갱신 7일 전에 한 번
//
//  ⚠️ App Store 는 구독을 대신 해지해 주지 않는다. 졸업 평생을 사면 구독 관리 화면을 열어 끄도록 돕고,
//     남은 기간은 그대로 쓴다고 말한다(`GraduateOfferView`).
//  ⚠️ 졸업 상품이 App Store Connect 에 없으면 아무 데도 뜨지 않는다. 없는 할인을 말하지 않는다.
//  ⚠️ 판정은 실행 때 고르는 창(`ClipKeyboardApp.runLaunchPrompt`)이 동기로 묻는다. 그래서 StoreKit 의
//     구독 기록을 권한이 바뀔 때마다 읽어 **요약본**으로 남겨 두고(`refreshSnapshot`), 판정은 그것을 본다.
//

import Foundation
import StoreKit

enum SubscriptionGraduation {

    // MARK: - 값

    /// 지금 쓰는 연 구독 하나.
    struct Subscription: Codable, Equatable {
        let productID: String
        /// 처음 구독한 날(갱신해도 바뀌지 않는다).
        let startedAt: Date
        /// 다음 갱신(또는 끝나는) 날.
        let renewsAt: Date?
    }

    /// 저절로 권하는 때.
    enum Occasion: String, Equatable {
        case sixMonths
        case beforeRenewal
    }

    static let sixMonths: TimeInterval = 182 * 86_400
    static let renewalWindow: TimeInterval = 7 * 86_400

    // MARK: - 판정 (순수 함수)

    /// 지금 권할 때인가. 평생 Pro 를 이미 가졌거나 구독이 없으면 nil.
    static func dueOccasion(now: Date = Date(),
                            subscription: Subscription?,
                            hasLifetimePro: Bool,
                            shown: Set<String>) -> Occasion? {
        guard let subscription, !hasLifetimePro else { return nil }
        if let renewsAt = subscription.renewsAt,
           renewsAt > now,
           renewsAt.timeIntervalSince(now) <= renewalWindow,
           !shown.contains(shownKey(.beforeRenewal, renewsAt: renewsAt)) {
            return .beforeRenewal
        }
        if now.timeIntervalSince(subscription.startedAt) >= sixMonths,
           !shown.contains(shownKey(.sixMonths, renewsAt: nil)) {
            return .sixMonths
        }
        return nil
    }

    /// 본 것으로 적는 열쇠. 갱신 전 제안은 해마다 새로 온다(갱신 날짜를 붙인다).
    static func shownKey(_ occasion: Occasion, renewsAt: Date?) -> String {
        switch occasion {
        case .sixMonths:
            return occasion.rawValue
        case .beforeRenewal:
            let day = Int((renewsAt ?? .distantPast).timeIntervalSince1970 / 86_400)
            return "\(occasion.rawValue).\(day)"
        }
    }

    /// 평생 Pro 를 여는 상품(연 구독은 빼고).
    static var lifetimeProProductIDs: Set<String> {
        AccessTier.proOrHigherProductIDs.subtracting(AccessTier.yearlyProductIDs)
    }

    // MARK: - 기기의 상태

    private static var defaults: UserDefaults { .standard }

    /// 마지막으로 읽어 둔 구독. 구독이 없으면 nil.
    static var snapshot: Subscription? {
        guard let data = defaults.data(forKey: DefaultsKey.graduationSnapshot) else { return nil }
        return try? JSONDecoder().decode(Subscription.self, from: data)
    }

    static var shown: Set<String> {
        Set(defaults.stringArray(forKey: DefaultsKey.graduationShown) ?? [])
    }

    static func markShown(_ occasion: Occasion, renewsAt: Date?) {
        var keys = shown
        keys.insert(shownKey(occasion, renewsAt: renewsAt))
        defaults.set(Array(keys).sorted(), forKey: DefaultsKey.graduationShown)
    }

    /// 지금 구독 중이고 평생은 없는가. 설정의 "평생으로 바꾸기" 줄이 이것을 본다.
    @MainActor
    static var canGraduate: Bool {
        snapshot != nil && !hasLifetimePro
    }

    @MainActor
    static var hasLifetimePro: Bool {
        !StoreManager.shared.purchasedProductIDs.isDisjoint(with: lifetimeProProductIDs)
            || ProFeatureManager.isGrandfathered
    }

    /// 요약본으로 본 판정. 실행 때 고르는 창이 묻는다(상품 로드 없이).
    @MainActor
    static func dueOccasionFromSnapshot(now: Date = Date()) -> Occasion? {
        dueOccasion(now: now, subscription: snapshot, hasLifetimePro: hasLifetimePro, shown: shown)
    }

    /// StoreKit 의 지금 권한에서 연 구독을 찾아 요약본을 새로 쓴다. 권한이 바뀔 때마다 부른다.
    static func refreshSnapshot() async {
        var found: Subscription?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  AccessTier.yearlyProductIDs.contains(transaction.productID),
                  transaction.revocationDate == nil else { continue }
            found = Subscription(productID: transaction.productID,
                                 startedAt: transaction.originalPurchaseDate,
                                 renewsAt: transaction.expirationDate)
            break
        }
        if let found, let data = try? JSONEncoder().encode(found) {
            defaults.set(data, forKey: DefaultsKey.graduationSnapshot)
        } else {
            defaults.removeObject(forKey: DefaultsKey.graduationSnapshot)
        }
    }
}
