//
//  AppLanguage.swift
//  ClipKeyboard
//
//  앱 언어를 시스템과 **따로** 고를 수 있게 한다.
//
//  왜 필요한가: 한국에서 아이폰을 쓰는 중국어 사용자, 미국에서 쓰는 한국어 사용자처럼
//  기기 언어와 읽고 싶은 언어가 다른 사람이 있다. iOS 설정 > 앱 > 언어로도 되지만
//  앱을 나갔다 와야 하고, 그 자리가 있다는 걸 아는 사람이 드물다.
//
//  어떻게 도는가: 고른 언어의 `.lproj` 번들을 `Bundle.main` 앞에 세운다(아래 `LocalizedBundle`).
//  `NSLocalizedString` 은 결국 `Bundle.localizedString(forKey:value:table:)` 를 부르므로,
//  그 한 곳만 가로채면 앱 전체 문자열이 즉시 바뀐다. 다시 켜지 않아도 된다.
//
//  ⚠️ 키보드 익스텐션은 **다른 프로세스**다. 그래서 고른 값은 App Group 에 적고,
//     익스텐션도 뜰 때 `applyStored()` 를 부른다. 표준 UserDefaults 에 적으면
//     키보드는 그 값을 영영 못 본다.
//

import Foundation
import ObjectiveC

// MARK: - 고를 수 있는 언어

enum AppLanguage: String, CaseIterable, Identifiable {
    /// 기기 설정을 따른다(기본값). 고른 적이 없으면 언제나 이것이다.
    case system
    // 아래는 생성 구간이다. `python3 scripts/i18n.py wire` 가 i18n/config.json 을 보고 다시 쓴다.
    // 손으로 고치지 말 것. 언어를 켜고 끄는 곳은 config.json 의 enabled 다.
    // i18n:cases:begin
    case ko = "ko"
    case en = "en"
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case ru = "ru"
    case ja = "ja"
    case es = "es"
    case ptBR = "pt-BR"
    case de = "de"
    case fr = "fr"
    case it = "it"
    case id = "id"
    case tr = "tr"
    case vi = "vi"
    case th = "th"
    case pl = "pl"
    case nl = "nl"
    case sv = "sv"
    case da = "da"
    case nb = "nb"
    case fi = "fi"
    case cs = "cs"
    case el = "el"
    case ar = "ar"
    // i18n:cases:end

    var id: String { rawValue }

    /// 번들에서 찾을 `.lproj` 이름. 시스템을 따를 때는 없다.
    var bundleCode: String? { self == .system ? nil : rawValue }

    /// 목록에 적을 이름은 **그 언어로** 적는다. 영어만 읽는 사람에게 "한국어"를
    /// "Korean"으로 보여주면 정작 그 언어를 찾는 사람이 못 알아본다.
    var displayName: String {
        if self == .system {
            return NSLocalizedString("기기 설정 따르기", comment: "Language option: follow system setting")
        }
        return Self.nativeNames[rawValue] ?? rawValue
    }

    // i18n:names:begin
    private static let nativeNames: [String: String] = [
        "ko": "한국어",
        "en": "English",
        "zh-Hans": "简体中文",
        "zh-Hant": "繁體中文",
        "ru": "Русский",
        "ja": "日本語",
        "es": "Español",
        "pt-BR": "Português (Brasil)",
        "de": "Deutsch",
        "fr": "Français",
        "it": "Italiano",
        "id": "Bahasa Indonesia",
        "tr": "Türkçe",
        "vi": "Tiếng Việt",
        "th": "ไทย",
        "pl": "Polski",
        "nl": "Nederlands",
        "sv": "Svenska",
        "da": "Dansk",
        "nb": "Norsk bokmål",
        "fi": "Suomi",
        "cs": "Čeština",
        "el": "Ελληνικά",
        "ar": "العربية",
    ]
    // i18n:names:end

    /// 지금 이 빌드에 실제로 들어 있는 언어만 보여준다.
    /// 번역이 아직 안 붙은 언어를 목록에 세워두면 골랐을 때 아무것도 안 바뀐다.
    static var available: [AppLanguage] {
        let inBundle = Set(Bundle.main.localizations)
        let languages = allCases.filter { $0 != .system && inBundle.contains($0.rawValue) }
            .sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
        // 글자 순서로 세운다. 만든 사람의 언어가 맨 앞에 서지 않게.
        return [.system] + languages
    }

    // MARK: - 저장과 적용

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: AppGroup.identifier)
    }

    /// 지금 고른 언어. 고른 적이 없거나 값이 이상하면 `.system`.
    static var current: AppLanguage {
        guard let raw = defaults?.string(forKey: DefaultsKey.appLanguage),
              let language = AppLanguage(rawValue: raw) else { return .system }
        return language
    }

    /// 언어를 고른다. 저장하고, 지금 화면에 곧바로 반영하고, 바뀌었다고 알린다.
    static func select(_ language: AppLanguage) {
        if language == .system {
            defaults?.removeObject(forKey: DefaultsKey.appLanguage)
        } else {
            defaults?.set(language.rawValue, forKey: DefaultsKey.appLanguage)
        }
        apply(language)
        // 이 파일은 관문(ClipKeyboard/App/AppNotification.swift)이 없는 작은 타겟들
        // (공유·액션 익스텐션·위젯)도 함께 쓴다. 그래서 여기서만 손으로 메인을 본다.
        // 규칙은 같다 - 배경에서 쏘면 `onReceive` 가 배경에서 돈다.
        if Thread.isMainThread {
            // notify-ok: 관문이 없는 타겟과 공유하는 파일. 위 주석 참고
            NotificationCenter.default.post(name: .appLanguageChanged, object: nil)
        } else {
            DispatchQueue.main.async {
                // notify-ok: 관문이 없는 타겟과 공유하는 파일. 위 주석 참고
                NotificationCenter.default.post(name: .appLanguageChanged, object: nil)
            }
        }
    }

    /// 저장된 선택을 번들에 얹는다. 앱과 키보드 익스텐션 모두 뜰 때 한 번 부른다.
    static func applyStored() {
        apply(current)
    }

    /// SwiftUI 의 `.environment(\.locale)` 에 넣을 값. 날짜·숫자 서식이 글과 어긋나지 않게 한다.
    static var locale: Locale {
        guard let code = current.bundleCode else { return .current }
        return Locale(identifier: code)
    }

    /// 예시·샘플·안내 사례처럼 **언어별로 따로 쓴 내용**을 고를 때 보는 언어 코드("ko", "zh", "ru" ...).
    ///
    /// ⚠️ `Locale.current` 를 보면 안 된다. 앱 안에서 언어를 고르면 바뀌는 것은 번들뿐이고
    ///    `Locale.current` 는 기기 언어 그대로다. 한국어 기기에서 러시아어를 고른 사람에게
    ///    글자는 러시아어인데 예시만 한국어로 나왔다. 글자와 같은 곳을 봐야 한다.
    static var contentLanguageCode: String {
        if let code = current.bundleCode,
           let language = Locale(identifier: code).language.languageCode?.identifier {
            return language
        }
        // 기기 설정을 따를 때도 **글자를 고른 곳(번들)** 을 본다. `Locale.current` 는 기기
        // 언어라, 앱이 지원하지 않는 언어(아랍어 등)면 글자는 개발 언어(영어)로 나오는데
        // 예시만 엉뚱한 언어 갈래를 탔다. 번들이 고른 언어가 곧 글자의 언어다.
        if let resolved = Bundle.main.preferredLocalizations.first,
           let language = Locale(identifier: resolved).language.languageCode?.identifier {
            return language
        }
        return "en"
    }

    // MARK: - 기기 설정을 따를 때의 안전망

    /// 기기 설정을 따를 때 **글자를 실제로 읽을 수 있는** 언어 폴더 이름.
    ///
    /// iOS 는 폴더가 있기만 하면 그 폴더를 고른다. 그 안에 앱 글자(Localizable)가 없어도.
    /// 2026-12 에 단축어 문구 카탈로그에 en-GB 가 몇 줄 끼어 `en-GB.lproj` 가 생겼고,
    /// 영국 영어 기기는 그 빈 폴더를 골라 키(한국어 원문)를 그대로 보았다.
    /// 그래서 iOS 가 고른 순서대로 보되, 글자가 든 첫 폴더를 쓴다. 하나도 없으면 개발 언어(영어).
    ///
    /// - Returns: 앱이 원래 고르는 폴더가 멀쩡하면 nil(손대지 않는다). 빈 폴더를 골랐을 때만 대신 쓸 이름.
    ///   자세한 것은 `docs/postmortem/LANGUAGE_EMPTY_LPROJ_2026_12.md`.
    static func textLocalizationFallback(bundle: Bundle = .main,
                                         preferences: [String] = Locale.preferredLanguages) -> String? {
        let picks = Bundle.preferredLocalizations(from: bundle.localizations, forPreferences: preferences)
        guard let first = picks.first, !hasText(first, in: bundle) else { return nil }
        let fallback = picks.dropFirst().first { hasText($0, in: bundle) }
            ?? bundle.developmentLocalization
        return fallback == first ? nil : fallback
    }

    /// 그 언어 폴더에 앱 글자 표(Localizable)가 있는가.
    static func hasText(_ localization: String, in bundle: Bundle = .main) -> Bool {
        bundle.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: localization) != nil
            || bundle.path(forResource: "Localizable", ofType: "stringsdict", inDirectory: nil, forLocalization: localization) != nil
    }

    private static func lprojBundle(_ name: String) -> Bundle? {
        Bundle.main.path(forResource: name, ofType: "lproj").flatMap(Bundle.init(path:))
    }

    private static func apply(_ language: AppLanguage) {
        LocalizedBundle.install()
        guard language != .system else {
            // 평소에는 nil(iOS 가 고른 대로). 빈 폴더를 골랐을 때만 글자가 든 폴더를 앞에 세운다.
            LocalizedBundle.override = textLocalizationFallback().flatMap { name in
                print("⚠️ [AppLanguage.apply] 기기 언어 폴더에 앱 글자가 없음, '\(name)' 로 대신 읽는다")
                return lprojBundle(name)
            }
            return
        }
        LocalizedBundle.override = language.bundleCode.flatMap { code in
            // "zh-Hans" 처럼 지역이 붙은 이름이 그대로 폴더명이 되는 경우가 대부분이지만,
            // 빌드에 따라 "zh-Hans-CN" 으로 떨어지기도 한다. 앞에서부터 맞는 것을 쓴다.
            let candidates = [code] + Bundle.main.localizations.filter { $0.hasPrefix(code) }
            for name in candidates {
                if let path = Bundle.main.path(forResource: name, ofType: "lproj"),
                   let bundle = Bundle(path: path) {
                    return bundle
                }
            }
            print("⚠️ [AppLanguage.apply] '\(code)' 번들을 못 찾음, 기기 설정을 따른다")
            return nil
        }
    }
}

// MARK: - Bundle.main 가로채기

/// `Bundle.main` 의 클래스를 이걸로 바꿔 끼워, 문자열을 고른 언어의 번들에서 먼저 찾게 한다.
///
/// ⚠️ `object_setClass` 는 딱 한 번만 한다. 여러 번 갈아 끼우면 원래 클래스로 되돌릴 수 없다.
private final class LocalizedBundle: Bundle, @unchecked Sendable {
    private static var installed = false

    /// 지금 앞에 세운 번들. nil 이면 원래대로 기기 설정을 따른다.
    ///
    /// 바뀌면 캐시를 비운다. 언어를 바꾼 순간 화면의 모든 글자가 새 언어로 나와야 한다.
    static var override: Bundle? {
        didSet { clearCache() }
    }

    // MARK: - 조회 캐시

    /// 왜 캐시하나: `NSLocalizedString` 은 결국 여기로 모인다. 이 저장소에는 호출부가
    /// 2,200곳 넘게 있고, 그중 상당수가 SwiftUI `body` 안에 있어 **뷰가 갱신될 때마다
    /// 다시 조회된다.** 특히 `.alert` `.sheet` 의 제목 문자열은 그 알럿이 화면에
    /// 떠 있지 않아도 뷰 사슬을 한 번 훑을 때마다 평가된다.
    ///
    /// 측정(Instruments, iPhone15,3 / iOS 26.5.2 / Release):
    /// 첫 프레임을 그리는 296 ms 짜리 메인 스레드 구간에서 이 함수가 **48 ms** 를 썼다.
    /// 한 번이 느린 게 아니라 수천 번 불린 결과다.
    /// (WWDC23 "Analyze hangs with Instruments" 의 "too long or too often?" 에서 후자)
    ///
    /// ⚠️ 값을 굳히지 않고 **조회만** 캐시한다. `static let` 로 문자열을 박아 두면
    ///    런타임 언어 전환(이 파일의 존재 이유)이 깨진다.
    private struct CacheKey: Hashable {
        let key: String
        let value: String?
        let table: String?
    }

    private static let cacheLock = NSLock()
    private static var cache: [CacheKey: String] = [:]

    static func clearCache() {
        cacheLock.lock()
        cache.removeAll(keepingCapacity: true)
        cacheLock.unlock()
    }

    static func install() {
        guard !installed else { return }
        object_setClass(Bundle.main, LocalizedBundle.self)
        // LeeoKit 화면의 글자는 자기 번들에서 온다. 여기도 끼우지 않으면 한국어 기기에서
        // 앱을 영어로 바꿔도 피드백·로드맵 같은 화면만 한국어로 남는다.
        if let url = Bundle.main.url(forResource: "LeeoKit_LeeoKit", withExtension: "bundle"),
           let kit = Bundle(url: url) {
            object_setClass(kit, PackageLocalizedBundle.self)
        }
        installed = true
    }

    override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        let cacheKey = CacheKey(key: key, value: value, table: tableName)

        Self.cacheLock.lock()
        let hit = Self.cache[cacheKey]
        Self.cacheLock.unlock()
        if let hit { return hit }

        let resolved: String
        if let bundle = Self.override {
            resolved = bundle.localizedString(forKey: key, value: value, table: tableName)
        } else {
            resolved = super.localizedString(forKey: key, value: value, table: tableName)
        }

        Self.cacheLock.lock()
        Self.cache[cacheKey] = resolved
        Self.cacheLock.unlock()
        return resolved
    }
}

/// 패키지 번들용. 고른 언어의 폴더를 **자기 안에서** 찾는다(앱의 폴더에는 패키지 글자가 없다).
private final class PackageLocalizedBundle: Bundle, @unchecked Sendable {
    override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        if let code = AppLanguage.current.bundleCode,
           let path = path(forResource: code, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle.localizedString(forKey: key, value: value, table: tableName)
        }
        return super.localizedString(forKey: key, value: value, table: tableName)
    }
}

extension Notification.Name {
    /// 앱 언어가 바뀌었다. 화면은 이걸 받아 통째로 다시 그린다.
    static let appLanguageChanged = Notification.Name("appLanguageChanged")
}
