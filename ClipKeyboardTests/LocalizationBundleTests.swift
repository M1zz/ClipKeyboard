//
//  LocalizationBundleTests.swift
//  ClipKeyboardTests
//
//  기기 언어가 지역 변형(영국 영어 등)이어도 앱 글자가 한국어 원문으로 새지 않는지 못박는다.
//
//  어떻게 생긴 문제인가: 단축어 문구 카탈로그(AppShortcuts.xcstrings)에 켜지 않은 en-GB 가
//  몇 줄 끼어 앱에 `en-GB.lproj` 가 생겼다. 그 폴더엔 Localizable 이 없었는데 iOS 는 폴더가
//  있다는 것만 보고 골랐고, 영국 영어 기기의 앱 화면이 전부 한국어(키 원문)로 나왔다.
//  자세한 것은 docs/postmortem/LANGUAGE_EMPTY_LPROJ_2026_12.md.
//
//  이 시험은 **빌드된 앱**을 본다. 카탈로그 말고 다른 곳(패키지 · Info.plist 문구 · Xcode 가
//  더한 지역)에서 빈 폴더가 생겨도 여기서 걸린다.
//

import Foundation
import Testing
@testable import ClipKeyboard

@Suite("기기 언어가 무엇이든 앱 글자는 한국어 원문으로 새지 않는다")
struct LocalizationBundleTests {

    /// 앱과 그 안의 확장들. 키보드 · 공유 · 동작 · 위젯이 모두 같은 함정에 빠질 수 있다.
    private static var bundles: [Bundle] {
        let plugIns = (try? FileManager.default.contentsOfDirectory(
            at: Bundle.main.builtInPlugInsURL ?? Bundle.main.bundleURL.appendingPathComponent("PlugIns"),
            includingPropertiesForKeys: nil)) ?? []
        return [Bundle.main] + plugIns.filter { $0.pathExtension == "appex" }.compactMap(Bundle.init(url:))
    }

    @Test("앱과 확장의 모든 언어 폴더에 글자 표가 있다")
    func everyLprojHasText() {
        for bundle in Self.bundles {
            for localization in bundle.localizations where localization != "Base" {
                #expect(AppLanguage.hasText(localization, in: bundle),
                        "\(bundle.bundleURL.lastPathComponent) 의 \(localization).lproj 에 Localizable 이 없다. 그 언어 기기는 한국어를 본다")
            }
        }
    }

    /// 지역이 붙은 기기 언어들. 앱이 따로 갖고 있지 않은 지역이면 언어만 같은 폴더로 가야 한다.
    @Test("지역 변형 기기 언어에서도 앱 글자가 그 언어로 나온다",
          arguments: ["en-GB", "en-AU", "en-IN", "en-CA", "es-MX", "pt-PT", "fr-CA", "zh-HK", "de-CH"])
    func regionalVariantsResolveToText(preference: String) {
        let picked = Bundle.preferredLocalizations(from: Bundle.main.localizations, forPreferences: [preference]).first
        let used = AppLanguage.textLocalizationFallback(preferences: [preference]) ?? picked
        #expect(used.map { AppLanguage.hasText($0) } == true, "\(preference) 기기가 \(picked ?? "-") 를 골랐는데 글자가 없다")
    }

    /// 기기 언어가 앱에 없는 언어(힌디어 등)면 개발 언어(영어)로 나와야 한다. 한국어가 아니라.
    @Test("앱에 없는 언어의 기기는 영어를 본다")
    func unsupportedLanguageFallsBackToEnglish() throws {
        let picked = try #require(Bundle.preferredLocalizations(from: Bundle.main.localizations, forPreferences: ["hi-IN"]).first)
        let used = AppLanguage.textLocalizationFallback(preferences: ["hi-IN"]) ?? picked
        #expect(used == "en")
    }

    /// 안전망 자체: 빈 폴더를 고르게 되면 글자가 든 다음 폴더로 넘어간다.
    @Test("빈 언어 폴더를 고르면 글자가 든 폴더로 넘어간다")
    func fallbackSkipsEmptyLproj() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("EmptyLproj-\(UUID().uuidString).bundle")
        defer { try? FileManager.default.removeItem(at: root) }
        let fm = FileManager.default
        try fm.createDirectory(at: root.appendingPathComponent("en.lproj"), withIntermediateDirectories: true)
        try fm.createDirectory(at: root.appendingPathComponent("en-GB.lproj"), withIntermediateDirectories: true)
        try fm.createDirectory(at: root.appendingPathComponent("ko.lproj"), withIntermediateDirectories: true)
        try "\"설정\" = \"Settings\";".write(to: root.appendingPathComponent("en.lproj/Localizable.strings"), atomically: true, encoding: .utf8)
        try "\"설정\" = \"설정\";".write(to: root.appendingPathComponent("ko.lproj/Localizable.strings"), atomically: true, encoding: .utf8)
        try "\"x\" = \"y\";".write(to: root.appendingPathComponent("en-GB.lproj/AppShortcuts.strings"), atomically: true, encoding: .utf8)
        let bundle = try #require(Bundle(url: root))

        #expect(AppLanguage.textLocalizationFallback(bundle: bundle, preferences: ["en-GB"]) == "en")
        // 멀쩡한 폴더를 고른 기기는 건드리지 않는다.
        #expect(AppLanguage.textLocalizationFallback(bundle: bundle, preferences: ["en-US"]) == nil)
        #expect(AppLanguage.textLocalizationFallback(bundle: bundle, preferences: ["ko-KR"]) == nil)
    }
}
