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

    /// 수익모델 - 무료로 쓰다가 **한 번 사면 평생**(구독 아님).
    ///
    /// 이 한 줄에서 페이월 필요 여부·복원 의무·게이트 정책이 따라 나온다.
    /// `paywall` 을 따로 선언하지 않는 이유가 그것이다(선언하면 이 값과 어긋날 수 있고,
    /// 어긋나면 LeeoKit 프리플라이트가 `paywall.contradiction` 으로 잡는다).
    ///
    /// ⚠️ productID 는 App Store Connect·기존 사용자 영수증과의 계약이다 - 변경 금지.
    /// ⚠️ 반값 상품(`discountedProProductID`)도 **같이** 싣는다. 파는 물건은 둘이지만
    ///    주는 권한은 하나라, 어느 쪽을 샀든 Pro 로 인정돼야 한다(entitlementIDs 기본값이
    ///    productIDs 전체라 따로 적지 않아도 둘 다 권한으로 잡힌다).
    ///    반값 상품이 App Store Connect 에 아직 없으면 그 ID만 로드되지 않고 정가 상품은 그대로 뜬다.
    /// ⚠️ **업그레이드 상품(`ProUpgrade`)도 Pro 다.** 정가·반값과 같은 권한을 주는 세 번째 물건이라
    ///    `entitlementIDs` 에 반드시 들어간다. 빠지면 돈을 받고 아무것도 안 열어 주는 상품이 된다.
    /// ⚠️ 거꾸로 **칸 추가 둘과 두 대째는 절대 넣지 않는다.** 칸 추가는 개수만, 두 대째는
    ///    동기화만 연다(`SlotPack` · `TwoDevicePack`). 여기 한 줄 잘못 들어가면 작은 결제가
    ///    평생 Pro 를 열어 버리고, 한 번 준 권한은 도로 뺏을 방법이 없다.
    /// ⚠️ cacheSuiteName 을 앱 그룹으로 둬야 권한 캐시(leeo.paywall.owned/grandfathered)가
    ///    공유 그룹에 저장된다. (키보드 익스텐션이 읽는 Pro 키 `clipkeyboard_is_pro` 는
    ///    이와 별개로 StoreManager 가 store.hasPro 를 계속 미러링한다.)
    static let monetization = LeeoMonetization.freemium(
        LeeoPurchaseConfig(
            productIDs: [StoreManager.proProductID,
                         StoreManager.yearlyProductID,
                         // 5.1.15: 플러스 연 구독 · 구독 졸업(`AccessTier`). App Store Connect 에 없으면 그 상품만 안 뜬다.
                         AccessTier.plusYearlyProductID,
                         AccessTier.proGraduateProductID,
                         DiscountOfferManager.discountedProProductID,
                         ProUpgrade.productID,
                         SlotPack.productID,
                         SlotPack.consumableProductID,
                         TwoDevicePack.productID,
                         // 마스터(`AccessTier`). 플러스 · 플러스→프로는 위의 `slots5` · `pro.upgrade` 다.
                         // App Store Connect 에 아직 없으면 그 상품만 안 뜬다.
                         AccessTier.masterProductID,
                         AccessTier.proToMasterProductID],
            // ⚠️ **Pro 로 인정할 상품을 손으로 못박는다.** 기본값이 "파는 상품 전체"라,
            //    나중에 칸 추가 상품(`SlotPack.productID`)을 productIDs 에 한 줄 넣는 순간
            //    $3 결제가 평생 Pro 를 열어 버린다. 그 사고는 되돌릴 수도 없다
            //    (이미 권한을 받은 사람에게서 도로 뺏을 방법이 없다).
            //    연 구독도 Pro 다. 구독이 끝나면 StoreKit 의 권한 목록에서 빠져 저절로 닫힌다.
            //    **플러스는 Pro 가 아니다.** 프로 이상 트림을 여는 상품만 여기 선다(`AccessTier`).
            //    플러스가 들어가면 플러스를 산 사람에게 백업 · 잠금 · 동기화가 열린다.
            entitlementIDs: AccessTier.proOrHigherProductIDs,
            gate: LeeoGatePolicy(
                freeLimits: ["shortcut": ProFeatureManager.freeMemoLimit],
                warnWhenRemaining: 3
            ),
            cacheSuiteName: AppGroup.identifier,
            // Pro 선물하기. 보내는 사람은 소모성 선물 상품을 사고, 받는 사람은 정가 Pro 를 산 것과 같아진다
            // (`AccessTier` 가 `com.Ysoup.TokenMemo.pro` 를 보고 프로 트림을 연다).
            // 선물 기록은 피드백과 같은 허브 컨테이너의 공개 DB 에 둔다. entitlements 에 이미 있다.
            // ⚠️ 선물 상품은 productIDs · entitlementIDs 에 넣지 않는다. 넣으면 선물을 산 사람이 Pro 가 된다.
            gift: LeeoGiftConfig(
                productID: StoreManager.giftProductID,
                grantsProductID: StoreManager.proProductID,
                containerIdentifier: "iCloud.com.Ysoup.FeedbackHub"
            ),
            // 팁(응원). 이미 다 가진 사람이 더 내고 싶을 때. 아무것도 열지 않는 소모성 상품이다.
            // ⚠️ 이것도 productIDs · entitlementIDs 에 넣지 않는다(사전 점검 `tip.sellsPro`).
            tipJar: LeeoTipJarConfig(productIDs: StoreManager.tipProductIDs)
        )
    )
}
