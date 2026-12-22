//
//  ClipKeyboardSpec.swift
//  ClipKeyboard
//
//  LeeoKit 계약(LeeoAppSpec) 준수 - 이 앱의 공통 기능 설정값 단일 소스.
//  피드백 시스템 구현은 전부 LeeoKit에 있고, 앱은 이 설정만 제공한다.
//
//  ⚠️ recordType/구독 ID는 CloudKit Dashboard·기존 사용자 기기와의 계약이다 - 변경 금지.
//  컨테이너는 공용 피드백 허브(FeedbackHub)로 전환됨 - appIdentifier로 앱을 구분한다.
//  (전환 전 자기 컨테이너 iCloud.com.Ysoup.TokenMemo에 쌓인 기존 피드백은 허브 인박스에 나타나지 않는다.)
//

import Foundation
import LeeoKit

enum ClipKeyboardSpec: LeeoAppSpec {
    static let appName = "ClipKeyboard"
    static let developerEmail = Constants.developerEmail

    /// ClipKeyboard.entitlements에 iCloud.com.Ysoup.FeedbackHub 컨테이너가 있어야 한다.
    /// 공용 피드백 허브(FeedbackHub)로 수집 - appIdentifier로 앱을 구분한다.
    /// (백업은 CloudKitBackupService가 iCloud.com.Ysoup.TokenMemo에서 계속 담당한다.)
    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.Ysoup.TokenMemo",
        // 버그와 제안에 화면을 붙여 받는다. 사진 필드(screenshot1~3)가 허브 Production 에
        // 없으면 LeeoKit 이 사진만 빼고 다시 보내므로 글은 늘 간다.
        acceptsScreenshots: true
    )

    /// App Store 숫자 ID - "리뷰 남기기" 딥링크와 앱 소개(LeeoFamilyCatalog)의 자기 식별에 쓴다.
    /// 이 값이 없으면 소개 화면이 자기 자신을 걸러내지 못한다.
    static let appStoreID: String? = Constants.appStoreID

    /// 법적·지원 링크 - LeeoKit 3.0 계약 필수 항목.
    /// ⚠️ 개인정보 처리방침 주소는 **App Store Connect 에 등록한 것과 같아야 한다**
    ///    (`Constants` 가 단일 출처이므로 여기서 다시 적지 않고 그 값을 쓴다).
    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: Constants.privacyPolicyURL)!,
        supportURL: URL(string: Constants.supportURL)!,
        termsURL: URL(string: Constants.termsOfUseURL)!,
        // 계정을 만들지 않는다 - 데이터는 사용자의 iCloud/기기에만 있다.
        createsAccounts: false,
        marketingURL: URL(string: Constants.supportURL)!
    )

    /// 베타 테스터 모집 - LeeoKit 3.74 의 "베타 테스터 되기" 줄과 한 번뿐인 제안 창이 이 링크를 연다.
    /// 의견을 보냈거나 10번 넘게 연 App Store 사용자에게만 보이고, TestFlight 빌드에서는 배지로 바뀐다.
    /// 링크는 App Store Connect > TestFlight > 외부 그룹 "테스터" 의 공개 링크(최대 20명)다.
    /// LeeoKit 3.84: 테스터 화면이 "이번 업데이트에서 특히" 와 "늘 써 보면 좋은 것" 을 보인다.
    /// focus 는 적은 버전의 빌드에서만 보인다 - 다음 빌드를 낼 때 version 과 items 를 고친다.
    static let beta: LeeoBetaConfig? = LeeoBetaConfig(
        testFlightURL: URL(string: "https://testflight.apple.com/join/KdG9u2g7")!,
        everyday: [
            String(localized: "다른 앱에서 키보드를 바꿔 단축어를 눌러 바로 넣어 보기", comment: "Beta tester checklist: core flow, insert a snippet from the keyboard"),
            String(localized: "다른 앱에서 복사한 글이 임시함에 들어오는지 보기", comment: "Beta tester checklist: core flow, copied text lands in the temporary box"),
            String(localized: "새 단축어를 만들고, 고치고, 지워 보기 (카드 묶음, 연락처 같은 모양도)", comment: "Beta tester checklist: core flow, create/edit/delete snippets incl. shapes"),
            String(localized: "아이폰과 맥에서 단축어가 똑같이 보이는지 보기", comment: "Beta tester checklist: core flow, iCloud sync between iPhone and Mac"),
        ],
        focus: LeeoBetaFocus(version: "2026.51.2", items: [
            String(localized: "설정의 선물하기에서 Plus와 Pro 월 · 연 구독 선물 화면 보기 (값, 할인 표시, 자동 갱신 안내가 맞는지)", comment: "Beta tester checklist for this update: subscription gift screens"),
            String(localized: "설정의 '새 버전이 나왔어요' 줄과 '좋아진 점' 화면 보기", comment: "Beta tester checklist for this update: new-version row and what's new screen in Settings"),
        ])
    )

    /// 백업 금고가 함께 떠 두는 공유 저장소. 단축어 · 클립보드 기록 · 키보드 설정이 여기 있다.
    static let appGroups = [AppGroup.identifier]

    /// 수익모델 - 무료로 쓰다가 **Plus · Pro 를 연 구독이나 평생으로** 산다(2026-10 요금제 개편).
    ///
    /// 이 한 줄에서 페이월 필요 여부 · 복원 의무 · 약관 고지 · 게이트 정책이 따라 나온다.
    /// `paywall` 을 따로 선언하지 않는 이유가 그것이다(선언하면 이 값과 어긋날 수 있고,
    /// 어긋나면 LeeoKit 프리플라이트가 `paywall.contradiction` 으로 잡는다).
    ///
    /// ⚠️ productID 는 App Store Connect · 기존 사용자 영수증과의 계약이다. 변경 금지.
    /// ⚠️ `productIDs` 는 **지금 파는 것**만이다. 판매를 멈춘 반값 Pro · 체험용 마스터는 여기 없지만
    ///    `entitlementIDs` 에는 남는다. 산 사람의 권한은 판매 목록이 아니라 권한 목록이 지킨다.
    /// ⚠️ **Pro 로 인정할 상품을 손으로 못박는다**(`AccessTier.proOrHigherProductIDs`). 기본값이
    ///    "파는 상품 전체" 라, 그대로 두면 Plus · 칸 팩 · 두 대째 결제가 평생 Pro 를 열어 버린다.
    ///    그 사고는 되돌릴 수도 없다(이미 권한을 받은 사람에게서 도로 뺏을 방법이 없다).
    ///    **플러스는 Pro 가 아니다.** 플러스가 들어가면 백업 · 잠금 · 동기화가 열린다.
    /// ⚠️ 언제나 평생 패스 상품(`<번들>.forever` …)은 여기 넣지 않는다. `LeeoForeverPass` 가 따로 판정한다.
    /// ⚠️ cacheSuiteName 을 앱 그룹으로 둬야 권한 캐시(leeo.paywall.owned/grandfathered)가
    ///    공유 그룹에 저장된다. (키보드 익스텐션이 읽는 트림 · Pro 키는 StoreManager 가 따로 새긴다.)
    /// 구독 요금제 선물(LeeoKit 3.79) - 월 · 연 구독마다 같은 값의 소모성 선물 상품을 판다.
    /// 받는 사람은 그 구독의 무료 기간 오퍼 코드(1개월 · 1년)를 받고, 기간이 끝나면 구독이 자동 갱신된다(화면이 알린다).
    /// 묶음 열쇠는 "<번들>#<구독 상품 ID>" - 1개월은 채택 보상 묶음과 같고, 1년은 허브의 "LeeoKit Gift 1Y" 묶음.
    /// ⚠️ 선물 상품은 productIDs · entitlementIDs 에 넣지 않는다.
    static let subscriptionGifts: [LeeoGiftConfig] = [
        (AccessTier.plusMonthlyProductID, PaywallPlan.plus.name, LeeoGiftTerm.month),
        (AccessTier.plusYearlyProductID, PaywallPlan.plus.name, .year),
        (AccessTier.proMonthlyProductID, "Pro", .month),
        (AccessTier.proYearlyProductID, "Pro", .year),
    ].map { grants, tier, term in
        LeeoGiftConfig(
            productID: grants.replacingOccurrences(of: "com.Ysoup.TokenMemo.", with: "com.Ysoup.TokenMemo.gift."),
            grantsProductID: grants,
            containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
            sellsGifts: true,
            tierName: tier,
            term: term
        )
    }

    /// 회원 카드 · 감사가 읽는 등급(Plus 실버 · Pro). **판정에는 쓰지 않는다** - `features` 가 비어 있어서
    /// 무엇을 열고 막는지는 `AccessTier` 그대로다. 이 앱은 LeeoKit 페이월을 쓰지 않으니 화면도 그대로다.
    /// ⚠️ Pro 칸에는 `entitlementIDs`(`proOrHigherProductIDs`)를 **모두** 적는다 - 빠진 Pro 상품이 있으면
    ///    그 사람을 아래 칸으로 읽는다.
    static let memberTiers: [LeeoTier] = [
        LeeoTier(id: "plus", name: PaywallPlan.plus.name,
                 productIDs: AccessTier.productIDs(opening: .plus).sorted(), features: []),
        LeeoTier(id: "pro", name: PaywallPlan.pro.name,
                 productIDs: AccessTier.proOrHigherProductIDs.sorted(), features: []),
    ]

    static let monetization = LeeoMonetization.freemiumSubscription(
        LeeoSubscriptionConfig(
            productIDs: [AccessTier.plusProductID,
                         AccessTier.plusMonthlyProductID,
                         AccessTier.plusYearlyProductID,
                         AccessTier.proProductID,
                         AccessTier.proMonthlyProductID,
                         AccessTier.proYearlyProductID,
                         ProUpgrade.productID,
                         AccessTier.proGraduateProductID,
                         TwoDevicePack.productID],
            termsURL: URL(string: Constants.termsOfUseURL)!,
            entitlementIDs: AccessTier.proOrHigherProductIDs,
            gate: LeeoGatePolicy(
                freeLimits: ["shortcut": ProFeatureManager.freeMemoLimit],
                warnWhenRemaining: 3,
                tiers: memberTiers
            ),
            cacheSuiteName: AppGroup.identifier,
            // Pro 선물하기 - App Store 오퍼 코드 링크로(LeeoKit `LeeoOfferCodePool`).
            // 보내는 사람이 소모성 선물 상품을 사면, 허브 컨테이너 공개 DB 의 오퍼 코드 묶음에서 한 장을 가져와
            // App Store 사용 링크로 공유한다. 받는 사람은 링크를 누르고 "사용" 한 번 - Pro 를 여는 것은 App Store 다.
            // ⚠️ 예전처럼 LeeoKit 코드로 Pro 를 열지 않는다(5.1.16 이 3.1.1 로 거절됐다).
            // ⚠️ 선물 상품은 productIDs · entitlementIDs 에 넣지 않는다. 넣으면 선물을 산 사람이 Pro 가 된다.
            // ⚠️ 묶음은 FeedbackHub > 인앱 구입 > 선물 코드 묶음에서 채운다. 비어 있으면 산 사람이 "준비 중" 에서 기다린다.
            gift: LeeoGiftConfig(
                productID: StoreManager.giftProductID,
                grantsProductID: StoreManager.proProductID,
                containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
                sellsGifts: true
            ),
            // Plus 도 선물한다. 받는 사람에게 Plus 평생(`slots5`)이 열린다. 오퍼 코드 묶음은 Pro 와 따로다(`poolKey`).
            moreGifts: [LeeoGiftConfig(
                productID: StoreManager.plusGiftProductID,
                grantsProductID: AccessTier.plusProductID,
                containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
                sellsGifts: true,
                tierName: PaywallPlan.plus.name,
                poolKey: StoreManager.plusGiftPoolKey
            )] + subscriptionGifts,
            // 팁(응원). 이미 다 가진 사람이 더 내고 싶을 때. 아무것도 열지 않는 소모성 상품이다.
            // ⚠️ 이것도 productIDs · entitlementIDs 에 넣지 않는다(사전 점검 `tip.sellsPro`).
            tipJar: LeeoTipJarConfig(productIDs: StoreManager.tipProductIDs,
                                     thanksPage: URL(string: "https://m1zz.github.io/ClipKeyboard/#leeo-thanks"))
        )
    )
}
