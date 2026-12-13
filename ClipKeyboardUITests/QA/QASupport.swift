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
        note(name + "-tree", app.debugDescription, in: test)
    }

    /// 글 기록을 시험 결과에 붙인다. 실기기에서는 맥의 /tmp 에 못 쓰므로 결과 묶음(xcresult)에서 꺼낸다.
    static func note(_ name: String, _ text: String, in test: XCTestCase) {
        try? text.write(toFile: "\(outDir)/\(name).txt", atomically: true, encoding: .utf8)
        let a = XCTAttachment(string: text)
        a.name = name
        a.lifetime = .keepAlways
        test.add(a)
    }

    /// 시스템이 띄운 허용 창(붙여넣기 등)이 있으면 마지막 단추(허용)를 누른다.
    @discardableResult
    static func allowSystemAlert(timeout: TimeInterval = 1.0) -> Bool {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = sb.alerts.firstMatch
        guard alert.waitForExistence(timeout: timeout) else { return false }
        let buttons = alert.buttons
        guard buttons.count > 0 else { return false }
        buttons.element(boundBy: buttons.count - 1).tap()
        return true
    }

    private final class Box: @unchecked Sendable { var value: String? }

    /// 클립보드를 읽는다. 실기기에서는 읽을 때 허용 창이 떠서 읽기가 멈추므로, 다른 줄기에서 읽고 여기서 허용을 누른다.
    static func readPasteboard() -> String? {
        let box = Box()
        let done = DispatchSemaphore(value: 0)
        DispatchQueue.global().async { box.value = UIPasteboard.general.string; done.signal() }
        for _ in 0..<8 {
            if done.wait(timeout: .now() + 1.0) == .success { return box.value }
            allowSystemAlert(timeout: 0.5)
        }
        return box.value
    }

    /// 다른 앱에서 붙여넣기를 허용할지 묻는 시스템 창이 뜨면 허용한다.
    static func allowPaste() {
        allowSystemAlert(timeout: 1.5)
    }

    /// 설정 탭. 탭이 둘일 때는 톱니 식별자가 붙고, 임시함이 생겨 셋이 되면 식별자가 빠질 때가 있어 마지막 탭으로 찾는다.
    static func settingsTab(_ app: XCUIApplication) -> XCUIElement {
        let gear = app.tabBars.buttons["gearshape"].firstMatch
        if gear.waitForExistence(timeout: 8) { return gear }
        for l in ["설정", "Settings", "الإعدادات"] {
            let b = app.tabBars.buttons[l].firstMatch
            if b.exists { return b }
        }
        return gear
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
