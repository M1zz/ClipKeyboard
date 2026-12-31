//
//  QAButtonTests.swift
//  ClipKeyboardUITests
//
//  주요 화면의 누를 수 있는 것을 하나씩 눌러, 죽는 것 · 반응 없는 것 · 돌아갈 길 없는 화면을 잡는다.
//  결제 · 지우기 · 바깥으로 나가는 링크는 누르지 않는다(이름으로 거른다). 한국어로 고정.
//

import XCTest

final class QAButtonTests: XCTestCase {

    private var app: XCUIApplication!

    /// 누르지 않을 것: 결제 · 지우기 · 초기화 · 바깥 링크 · 메일 · 평가 · 공유.
    static let unsafe = ["구매", "결제", "구독", "응원", "선물", "복원", "삭제", "지우기", "초기화", "모두",
                         "문의", "메일", "평가", "리뷰", "공유", "웹", "이용약관", "개인정보", "가이드", "켜기",
                         "설정 앱", "로그아웃", "App Store", "의견 보내기", "백업", "가져오기", "내보내기", "인스타그램", "피드백"]

    override func setUpWithError() throws {
        continueAfterFailure = true
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        QA.dismissLaunchPrompt(app, .ko)
    }

    private func isSafe(_ e: XCUIElement) -> Bool {
        let l = e.label
        return !l.isEmpty && !Self.unsafe.contains { l.contains($0) }
    }

    /// 한 단계 들어간 화면에서 돌아온다. 돌아갈 길이 없으면 false.
    private func goBack() -> Bool {
        let back = app.navigationBars.buttons.firstMatch
        if back.exists && back.isHittable { back.tap(); sleep(1); return true }
        for l in ["닫기", "취소", "완료"] {
            let b = app.buttons[l].firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(1); return true }
        }
        app.swipeDown(velocity: .fast); sleep(1)
        return true
    }

    /// 설정 갈래마다 들어가, 그 안의 줄(스위치 아닌 단추)을 하나씩 눌러 본다.
    func testSettingsButtons() throws {
        let settings = QA.settingsTab(app)
        XCTAssertTrue(settings.waitForExistence(timeout: 10))
        settings.tap(); sleep(1)
        let sections = ["키보드,", "단축어,", "화면과 표시,", "사용 기록", "내 데이터,", "사용법과 문의,"]
        var log: [String] = []
        for prefix in sections {
            settings.tap(); sleep(1)
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
            guard QA.scrollTo(row, in: app, tries: 3) else { log.append("✗ 설정에 '\(prefix)' 줄이 없다"); continue }
            row.tap(); sleep(2)
            let pageTitle = app.navigationBars.firstMatch.identifier
            let inner = app.buttons.allElementsBoundByIndex
                .filter { $0.isHittable && $0.frame.minY > 120 && $0.frame.minY < 830 && $0.elementType == .button }
                .filter { isSafe($0) }
                .map { $0.label }
            log.append("■ \(prefix) (\(pageTitle)) 단추 \(inner.count)개")
            for (i, label) in Set(inner).sorted().enumerated() {
                let b = app.buttons[label].firstMatch
                guard b.exists && b.isHittable else { continue }
                let before = app.debugDescription.count
                b.tap(); sleep(2)
                if app.state != .runningForeground {
                    log.append("  ✗ '\(label)' 누르고 앱이 죽었다")
                    QA.dump(app, "btn-crash-\(prefix)\(i)", in: self)
                    XCTFail("'\(prefix)' 의 '\(label)' 을 누르자 앱이 꺼졌다")
                    app.launch(); QA.dismissLaunchPrompt(app, .ko)
                    break
                }
                let changed = app.debugDescription.count != before
                log.append("  \(changed ? "·" : "?") '\(label)'\(changed ? "" : " 눌러도 화면 변화 없음")")
                if !changed { QA.dump(app, "btn-nochange-\(prefix.filter { $0.isLetter })-\(i)", in: self) }
                // 들어간 화면이면 돌아온다(같은 화면 안에서 바뀐 것이면 제목이 그대로다)
                if app.navigationBars.firstMatch.identifier != pageTitle { _ = goBack() }
                if app.navigationBars.firstMatch.identifier != pageTitle { _ = goBack() }
                if app.navigationBars.firstMatch.identifier != pageTitle {
                    log.append("  ✗ '\(label)' 에서 '\(pageTitle)' 로 돌아오지 못했다")
                    QA.dump(app, "btn-stuck-\(prefix.filter { $0.isLetter })-\(i)", in: self)
                    break
                }
            }
            _ = goBack()
        }
        let joined = log.joined(separator: "\n")
        QA.note("buttons-settings", joined, in: self)
        XCTAssertFalse(joined.contains("✗"), joined)
    }

    /// 첫 화면: 키보드 단추 · + 메뉴의 항목 · 카드 길게 누르기 메뉴의 항목.
    func testHomeButtons() throws {
        var log: [String] = []
        let title = "단추 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: "단추 시험 본문")

        let kb = app.buttons["키보드 화면"].firstMatch
        XCTAssertTrue(kb.waitForExistence(timeout: 5))
        let before = app.debugDescription
        kb.tap(); sleep(2)
        QA.dump(app, "btn-home-keyboard", in: self)
        log.append("키보드 화면 단추: \(app.debugDescription == before ? "? 눌러도 화면 변화 없음" : "바뀜")")
        if app.buttons["단축어 목록"].firstMatch.exists { app.buttons["단축어 목록"].firstMatch.tap(); sleep(1) }
        else if app.buttons["키보드 화면"].firstMatch.exists && app.debugDescription != before { app.buttons["키보드 화면"].firstMatch.tap(); sleep(1) }

        // + 메뉴 항목
        for item in ["단축어 마트", "한번에 많은", "빈칸 관리", "사진 골라서"] {
            let add = app.buttons["단축어 추가"].firstMatch
            guard add.waitForExistence(timeout: 5) else { log.append("✗ + 가 사라졌다"); break }
            add.tap(); sleep(1)
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", item)).firstMatch
            guard b.waitForExistence(timeout: 3) else { log.append("- '\(item)' 메뉴에 없음"); app.tap(); continue }
            b.tap(); sleep(2)
            XCTAssertEqual(app.state, .runningForeground, "'\(item)' 을 누르자 앱이 꺼졌다")
            QA.dump(app, "btn-add-\(item.filter { $0.isLetter })", in: self)
            let back = add.waitForExistence(timeout: 1) && add.isHittable
            log.append("· '\(item)' 열림\(back ? " (화면 변화 없음?)" : "")")
            if !back { _ = goBack() }
            if !app.buttons["단축어 추가"].firstMatch.waitForExistence(timeout: 3) { _ = goBack() }
            if !app.buttons["단축어 추가"].firstMatch.waitForExistence(timeout: 3) {
                log.append("✗ '\(item)' 에서 첫 화면으로 돌아오지 못했다")
                QA.dump(app, "btn-stuck-add-\(item.filter { $0.isLetter })", in: self)
                app.terminate(); app.launch(); QA.dismissLaunchPrompt(app, .ko)
            }
        }

        // 카드 메뉴 항목 (삭제는 빼고)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        if QA.scrollTo(card, in: app) {
            card.press(forDuration: 1.2); sleep(1)
            QA.dump(app, "btn-card-menu", in: self)
            if !app.buttons["취소"].firstMatch.exists {
                log.append("? 카드를 1.2초 길게 눌렀는데 메뉴가 뜨지 않아 2.5초로 다시 눌렀다")
                card.press(forDuration: 2.5); sleep(1)
                QA.dump(app, "btn-card-menu-2", in: self)
            }
            let items = ["즐겨찾기 추가", "카테고리에 추가", "여러 개 고르기", "끌어서 스택 만들기", "순서 바꾸기", "QR 코드로 보여 주기", "수정", "템플릿으로 만들기"]
                .filter { app.buttons[$0].firstMatch.exists }
            log.append("카드 메뉴: \(items.joined(separator: " / "))")
            if app.buttons["취소"].firstMatch.exists { app.buttons["취소"].firstMatch.tap() }
            else { log.append("✗ 카드를 1.2초 길게 눌렀는데 메뉴가 뜨지 않았다") }
            sleep(1)
            for item in items {
                let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
                guard QA.scrollTo(c, in: app) else { log.append("✗ 카드가 사라졌다(\(item) 뒤)"); break }
                c.press(forDuration: 1.2); sleep(1)
                let b = app.buttons[item].firstMatch
                guard b.waitForExistence(timeout: 3) else { log.append("- 카드 메뉴에 '\(item)' 없음"); if app.buttons["취소"].firstMatch.exists { app.buttons["취소"].firstMatch.tap() }; continue }
                b.tap(); sleep(2)
                XCTAssertEqual(app.state, .runningForeground, "카드 메뉴 '\(item)' 을 누르자 앱이 꺼졌다")
                QA.dump(app, "btn-card-\(item.filter { $0.isLetter })", in: self)
                log.append("· 카드 '\(item)'")
                // 하위 메뉴(작은 판)만 뜬 경우: 바깥을 눌러 닫고 메뉴의 취소로 나온다.
                if app.buttons["취소"].firstMatch.exists && !app.buttons["취소"].firstMatch.isHittable {
                    app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.07)).tap(); sleep(1)
                }
                if !app.buttons["단축어 추가"].firstMatch.isHittable { _ = goBack() }
                if app.alerts.count > 0 { app.alerts.buttons.firstMatch.tap() }
                if !app.buttons["단축어 추가"].firstMatch.waitForExistence(timeout: 3) || !app.buttons["단축어 추가"].firstMatch.isHittable { _ = goBack() }
                if !app.buttons["단축어 추가"].firstMatch.isHittable {
                    log.append("✗ 카드 '\(item)' 에서 첫 화면으로 돌아오지 못했다")
                    QA.dump(app, "btn-stuck-card-\(item.filter { $0.isLetter })", in: self)
                    app.terminate(); app.launch(); QA.dismissLaunchPrompt(app, .ko)
                }
            }
        }
        let joined = log.joined(separator: "\n")
        QA.note("buttons-home", joined, in: self)
        XCTAssertFalse(joined.contains("✗"), joined)
    }
}
