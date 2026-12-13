//
//  QASupport.swift
//  ClipKeyboardUITests
//
//  QA 시험이 함께 쓰는 것: 언어를 고정해 켜기, 화면 계층 · 스크린샷 남기기.
//  기록은 /tmp/ckqa 에 쓴다(시뮬레이터에서는 맥의 파일을 그대로 본다).
//

import XCTest

enum QALocale {
    case ko, en, ar

    var arguments: [String] {
        switch self {
        case .ko: return ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        case .en: return ["-AppleLanguages", "(en-US)", "-AppleLocale", "en_US"]
        case .ar: return ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"]
        }
    }

    var code: String {
        switch self {
        case .ko: return "ko"
        case .en: return "en-US"
        case .ar: return "ar"
        }
    }
}

enum QA {
    static let outDir = "/tmp/ckqa"

    /// 첫 실행 안내를 건너뛴 "쓰던 사람" 상태. 기존 UI 시험(`ClipKeyboardUITests.launchApp`)과 같은 인자.
    static let returningUser: [String] = [
        "-startedFresh.v444", "NO", "-firstShortcut.done.v1", "YES",
        "-tutorialChaptersDone.v1", "YES", "-keyboardStageOffered.v1", "YES",
        "-didYouKnow.optOut.v1", "YES", "-ghostSuggestionsOff_v1", "YES",
        "-defaultSamplesInserted_v1", "YES", "-demoSampleOfferResolved_v1", "YES",
        "-blankStart.v1", "NO", "-blankStart.finished.v1", "YES",
    ]

    static let paid = ["-clipkeyboard_is_pro", "YES"]

    static func makeApp(_ locale: QALocale, paid: Bool = true, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += locale.arguments + returningUser + (paid ? Self.paid : []) + extra
        return app
    }

    /// 실행 1초 뒤 뜰 수 있는 새 소식 안내를 닫는다.
    static func dismissLaunchPrompt(_ app: XCUIApplication, _ locale: QALocale) {
        let labels = ["나중에", "Later", "Not Now", "لاحقًا", "ليس الآن"]
        for label in labels {
            let b = app.buttons[label].firstMatch
            if b.waitForExistence(timeout: label == labels.first ? 3 : 0.3), b.isHittable { b.tap(); return }
        }
    }

    /// 화면 계층과 스크린샷을 /tmp/ckqa 에 남기고, 시험 결과에도 붙인다.
    static func dump(_ app: XCUIApplication, _ name: String, in test: XCTestCase) {
        try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
        try? app.debugDescription.write(toFile: "\(outDir)/\(name).txt", atomically: true, encoding: .utf8)
        let shot = app.screenshot()
        try? shot.pngRepresentation.write(to: URL(fileURLWithPath: "\(outDir)/\(name).png"))
        let a = XCTAttachment(screenshot: shot)
        a.name = name
        a.lifetime = .keepAlways
        test.add(a)
    }

    /// 다른 앱에서 붙여넣기를 허용할지 묻는 시스템 창이 뜨면 허용한다.
    static func allowPaste() {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for l in ["붙여넣기 허용", "Allow Paste", "السماح باللصق"] {
            let b = sb.buttons[l].firstMatch
            if b.waitForExistence(timeout: 1.5) { b.tap(); return }
        }
    }

    /// 실행마다 다른 꼬리표. 시뮬레이터에 지난 실행의 데이터가 남아 있어도 이번 것을 찾는다.
    static func tag() -> String { String(Int(Date().timeIntervalSince1970 * 10) % 1_000_000) }

    /// 보일 때까지 아래로 내려 본다.
    @discardableResult
    static func scrollTo(_ element: XCUIElement, in app: XCUIApplication, tries: Int = 8) -> Bool {
        if element.waitForExistence(timeout: 3) && element.isHittable { return true }
        for _ in 0..<tries {
            app.swipeUp()
            if element.waitForExistence(timeout: 1.5) && element.isHittable { return true }
        }
        return element.exists
    }
}
