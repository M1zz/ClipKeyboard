//
//  QALocaleTests.swift
//  ClipKeyboardUITests
//
//  언어마다 앱을 그 언어로 켜서 주요 화면을 돌며, 그 언어가 아닌 글 · 키 이름이 그대로 보이는 것을 잡는다.
//  문구로 찾지 않는다: 탭은 아이콘 식별자, 머리 단추는 자리로 찾는다.
//  화면마다 스크린샷을 /tmp/ckqa/locale-<언어>-<화면>.png 로 남긴다(잘림 · 겹침은 사람이 그림으로 본다).
//

import XCTest

final class QALocaleTests: XCTestCase {

    override func setUpWithError() throws { continueAfterFailure = true }

    func testKorean() throws { try walk(.ko) }
    func testEnglish() throws { try walk(.en) }
    func testArabic() throws { try walk(.ar) }

    // MARK: - 화면 돌기

    private func walk(_ locale: QALocale) throws {
        // 임시함 탭은 복사한 것이 있어야 선다. 바깥에서 복사한 글을 하나 두고 켠다.
        _ = QA.copyInAnotherApp("qa.locale@example.com")
        let app = QA.makeApp(locale, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch()
        QA.allowSystemAlert(timeout: 3)
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30), "\(locale.code) 에서 앱이 뜨지 않았다")
        QA.dismissLaunchPrompt(app, locale)
        sleep(2)
        var hits: [String] = []
        func look(_ screen: String) {
            XCTAssertEqual(app.state, .runningForeground, "\(locale.code) \(screen) 에서 앱이 죽었다")
            QA.dump(app, "locale-\(locale.code)-\(screen)", in: self)
            hits += QALocaleCheck.problems(in: app, locale: locale).map { "[\(screen)] \($0)" }
        }
        look("home")

        // 머리의 + 단추: 키보드 단추(식별자 keyboard) 오른쪽에 있는 단추
        let kb = app.buttons["keyboard"].firstMatch
        if kb.waitForExistence(timeout: 5) {
            let add = app.buttons.allElementsBoundByIndex.first {
                abs($0.frame.midY - kb.frame.midY) < 10 && $0.frame.width > 30 && $0.identifier != "keyboard"
                    && abs($0.frame.midX - kb.frame.midX) > 20 && abs($0.frame.midX - kb.frame.midX) < 90
            }
            if let add {
                add.tap(); sleep(1)
                look("addmenu")
                // 메뉴의 첫 항목이 '새 단축어 만들기'
                let items = app.collectionViews.buttons.allElementsBoundByIndex.filter { $0.isHittable }
                if let first = items.first {
                    first.tap(); sleep(2)
                    look("editor")
                    // 닫기: 왼쪽 위 첫 단추
                    let close = app.navigationBars.buttons.firstMatch
                    if close.exists { close.tap() } else { app.swipeDown() }
                    sleep(1)
                    // 버리겠냐고 물으면 파괴적 단추를 고른다
                    if app.sheets.buttons.count > 0 { app.sheets.buttons.element(boundBy: 0).tap() }
                    if app.alerts.buttons.count > 0 { app.alerts.buttons.element(boundBy: 0).tap() }
                } else {
                    app.tap()
                }
            } else {
                hits.append("[home] + 단추를 자리로 찾지 못했다")
            }
            sleep(1)
            if kb.exists && kb.isHittable {
                kb.tap(); sleep(2)
                look("keyboard")
                kb.tap(); sleep(1)
            }
        }

        let tabs = app.tabBars.buttons
        if tabs.count >= 3 {
            tabs.element(boundBy: 1).tap(); sleep(2)
            look("inbox")
        }
        let settings = QA.settingsTab(app)
        XCTAssertTrue(settings.waitForExistence(timeout: 5), "\(locale.code) 설정 탭이 없다")
        settings.tap(); sleep(2)
        look("settings")
        app.swipeUp(); sleep(1)
        look("settings2")
        app.swipeDown(); app.swipeDown(); sleep(1)

        // 설정 첫 단계의 갈래(요약 줄이 붙은 넓은 줄)마다 들어가 본다. 결제 · 바깥 링크로 보이는 줄은 건너뛴다.
        var visited = Set<String>()
        for round in 0..<2 {
            let rows = app.buttons.allElementsBoundByIndex.filter {
                $0.isHittable && $0.frame.width > 350 && $0.frame.height > 60 && $0.frame.minY > 150
            }
            for (i, row) in rows.enumerated() where !visited.contains(row.label) {
                visited.insert(row.label)
                row.tap(); sleep(2)
                look("settings-r\(round)-\(i)")
                let back = app.navigationBars.buttons.firstMatch
                if back.exists && back.isHittable { back.tap() } else { app.swipeRight() }
                sleep(1)
            }
            app.swipeUp(); sleep(1)
        }

        // 키보드 미리보기 판: 판을 실행 인자로 정해 다시 켠다(머리 단추는 인자로 못박은 판을 바꾸지 못한다).
        app.terminate()
        let stage = QA.makeApp(locale, extra: ["-snippetsTabStyle.v1", "keyboard"])
        stage.launch()
        XCTAssertTrue(stage.wait(for: .runningForeground, timeout: 30))
        QA.dismissLaunchPrompt(stage, locale)
        sleep(2)
        QA.dump(stage, "locale-\(locale.code)-stage", in: self)
        hits += QALocaleCheck.problems(in: stage, locale: locale).map { "[stage] \($0)" }

        let joined = hits.joined(separator: "\n")
        QA.note("locale-\(locale.code)-hits", joined, in: self)
        XCTAssertTrue(hits.isEmpty, "\(locale.code) 에서 번역 안 된 글 \(hits.count)건:\n\(joined)")
    }
}

// MARK: - 글 검사

enum QALocaleCheck {
    /// 사용자가 만든 데이터(시험이 남긴 한글 단축어 등)와 고유명사는 검사에서 뺀다.
    static let allowed = ["Pro", "iCloud", "Face ID", "ClipKeyboard", "CrocoClip", "PIN", "IBAN", "QR",
                          "Apple", "iPhone", "iPad", "Mac", "URL", "Siri", "OCR", "Plus", "App Store", "Safari",
                          // 다른 앱 이름(고유명사)과, 꾸밈 아이콘에 시스템이 붙인 이름(번역 대상이 아니라 접근성 쪽 일로 따로 적는다)
                          "Rainbow of Desire", "Rereminder", "Rainbow Craft", "Instagram", "Time Machine", "Itunes U", "Macbook", "Time", "Machine",
                          // 시스템 자판의 키 이름(폰의 자판 언어를 따른다. 앱의 글이 아니다)
                          "Padding-Left", "Padding-Right", "delete", "next", "numbers", "shift", "return", "space", "dictation"]

    static func labels(in app: XCUIApplication) -> [String] {
        let text = app.debugDescription
        let re = try! NSRegularExpression(pattern: "(?:label|value|placeholderValue): '([^']*)'")
        let ns = text as NSString
        return re.matches(in: text, range: NSRange(location: 0, length: ns.length))
            .map { ns.substring(with: $0.range(at: 1)) }
    }

    static func isUserData(_ s: String) -> Bool {
        // 시험이 만든 단축어는 꼬리표 숫자(5자리 이상)를 단다. 첫 실행에 한국어로 만들어진 카테고리 '업무' · '개인' 도 사용자 데이터다.
        s.range(of: "[0-9]{5,}", options: .regularExpression) != nil || s.contains("업무") || s == "개인"
            || s.contains("@example.com")
            // 사진 시험이 담은 카드(이름이 "전화번호")와 마트에서 담은 '정산 요청'
            || s == "전화번호" || s.contains("02-555-1234") || s.contains("정산 요청") || s.contains("정산 내역")
            // 다른 QA 시험이 한국어로 넣어 둔 본문(임시함 · 미리보기에 그대로 보인다)
            || ["배송지", "씨앗 본문", "탐색 본문", "쿠폰 본문", "잠금과 무관한 글", "잠금 전에 있던 글", "테헤란로", "종류", "안녕하세요 민수님", "단추 시험 본문", "곧바로 누른 글", "받는 분", "고칠 내용", "다시 켜도 남아야", "별빛정원", "샤롯데", "12열", "백번글"].contains { s.contains($0) }
    }

    static func problems(in app: XCUIApplication, locale: QALocale) -> [String] {
        var out: [String] = []
        for s in Set(labels(in: app)) where !s.isEmpty && !isUserData(s) {
            if s.range(of: "^[a-z][a-z0-9]*([._][a-z0-9]+)+$", options: .regularExpression) != nil,
               !s.contains("@") {
                out.append("키 이름: \(s)")
                continue
            }
            switch locale {
            case .ko: break
            case .en:
                if s.range(of: "[\u{AC00}-\u{D7A3}]", options: .regularExpression) != nil { out.append("한글: \(s)") }
            case .ar:
                if s.range(of: "[\u{AC00}-\u{D7A3}]", options: .regularExpression) != nil { out.append("한글: \(s)"); continue }
                var stripped = s
                for a in allowed.sorted(by: { $0.count > $1.count }) { stripped = stripped.replacingOccurrences(of: a, with: "") }
                let hasArabic = stripped.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) }
                let hasLatinWord = stripped.range(of: "[A-Za-z]{4,}", options: .regularExpression) != nil
                if hasLatinWord && !hasArabic { out.append("영어 그대로: \(s)") }
            }
        }
        return out.sorted()
    }
}
