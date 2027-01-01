//
//  QAFirstRunTests.swift
//  ClipKeyboardUITests
//
//  앱을 새로 깐 사람의 첫 안내부터 자기 단축어를 만들어 쓰기까지. 건너뛰는 실행 인자를 쓰지 않는다.
//  앱을 지우고 돌려야 한다(안내가 이미 끝난 기기면 건너뜀): xcrun simctl uninstall <기기> com.Ysoup.TokenMemo
//

import XCTest

final class QAFirstRunTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDownWithError() throws {
        if let run = testRun, run.failureCount > 0 { QA.dump(app, "fail-\(name.filter { $0.isLetter || $0.isNumber })", in: self) }
    }

    /// 첫 안내를 끝까지 따라간다. 단계마다 누를 수 있는 단추가 하나뿐이라, 문구가 아니라 "지금 누를 수 있는 첫 단추" 로 간다.
    /// 지나온 단계 수를 돌려준다(0 이면 안내가 뜨지 않은 것).
    static func passGuide(_ app: XCUIApplication, onStep: (Int) -> Void = { _ in }) -> Int {
        var steps = 0
        var passed = Set<String>()
        for _ in 0..<20 {
            sleep(3)
            let tab = app.tabBars.buttons.firstMatch
            if tab.exists && tab.isHittable { return steps }
            let ready = app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isEnabled && $0.isHittable && $0.frame.minY > 300 }
            // '더 알아보기' 목록이 덮고 있으면 머리의 닫기로 나온다.
            let close = app.buttons["xmark"].firstMatch
            if ready.isEmpty, close.exists, close.isHittable { onStep(steps); close.tap(); steps += 1; continue }
            // 넓은 단추 아래에 단추가 더 있으면 키보드를 켜는 화면이다(2026.53.2). 처음에는 아래 것('더 알아보기' · '나중에 다시')으로 지나가 본다.
            // 그러고도 같은 화면이면 위 단추를 눌러 시스템 설정에 갔다가, 아무것도 바꾸지 않고 앱으로 돌아온다.
            guard let first = ready.first, let last = ready.last else { continue }
            let fork = first.frame.width > 350 && ready.count > 1
            let b = fork && !passed.contains(last.label) ? last : first
            if fork { passed.insert(last.label) }
            onStep(steps)
            b.tap()
            QA.allowSystemAlert(timeout: 1)
            if app.state != .runningForeground { app.activate() }
            steps += 1
        }
        return -1
    }

    private func guide(_ locale: QALocale) throws -> [String] {
        app = XCUIApplication()
        app.launchArguments += locale.arguments
        app.launch()
        var hits: [String] = []
        let steps = Self.passGuide(app) { i in
            QA.dump(self.app, "first-\(locale.code)-\(i)", in: self)
            hits += QALocaleCheck.problems(in: self.app, locale: locale).map { "[안내 \(i)] \($0)" }
        }
        if steps == 0 { throw XCTSkip("첫 안내가 뜨지 않았다. 앱을 지우고 다시 돌려야 한다") }
        XCTAssertGreaterThan(steps, 0, "첫 안내에서 첫 화면까지 가지 못했다")
        QA.dump(app, "first-\(locale.code)-home", in: self)
        hits += QALocaleCheck.problems(in: app, locale: locale).map { "[첫 화면] \($0)" }
        return hits
    }

    /// 안내를 끝내고, 내 단축어를 만들고, 한 번 눌러 복사하고, 다시 켜도 안내가 되풀이되지 않고 단축어가 남는다.
    func testNewUserKorean() throws {
        _ = try guide(.ko)
        let title = "첫단축어 \(QA.tag())", body = "처음 만든 글 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: body)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        sleep(2)
        QA.dump(app, "first-ko-created", in: self)
        // 처음 만들면 키보드 켜는 안내가 이어진다. 시스템 설정은 바꾸지 않으므로 '나중에 다시' 로 닫는다.
        let later = app.buttons["나중에 다시"].firstMatch
        if later.waitForExistence(timeout: 12) { later.tap(); sleep(2) }
        XCTAssertTrue(QA.scrollTo(card, in: app), "처음 만든 단축어가 첫 화면에 없다")
        card.tap(); sleep(2)
        QA.dump(app, "first-ko-tapped", in: self)
        XCTAssertFalse(app.buttons["삭제"].firstMatch.exists, "한 번 눌렀는데 복사 대신 메뉴가 떴다")
        app.terminate(); app.launch(); sleep(5)
        QA.dump(app, "first-ko-relaunch", in: self)
        XCTAssertTrue(app.tabBars.buttons.firstMatch.isHittable, "다시 켜니 첫 화면이 아니라 다른 화면이 가린다")
        XCTAssertTrue(card.exists, "다시 켠 뒤 처음 만든 단축어가 없다")
        // 만들다 그만두기: 처음 쓰는 사람의 만들기 화면에서도 첫 화면으로 돌아올 수 있어야 한다.
        app.buttons["단축어 추가"].firstMatch.tap(); sleep(2)
        let create = app.buttons["새 단축어 만들기"].firstMatch
        if create.exists { create.tap(); sleep(2) }
        QA.dump(app, "first-ko-editor", in: self)
        let name = app.textFields["키보드에 표시할 이름"]
        XCTAssertTrue(name.exists, "만들기 화면이 열리지 않았다")
        let cancel = app.buttons.matching(NSPredicate(format: "label IN {'취소', '닫기'}")).firstMatch
        QA.note("first-ko-editor-cancel", "취소 · 닫기 단추: \(cancel.exists ? "있다" : "없다")", in: self)
        if cancel.exists { cancel.tap() } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.09)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        }
        XCTAssertTrue(name.waitForNonExistence(timeout: 5), "처음 쓰는 사람의 만들기 화면에서 저장하지 않고 나올 길이 없다")
        // 아까 한 번 누른 카드가 정말 복사됐는지. 처음 쓰는 사람의 만들기 화면에는 붙여넣기 단추가 없어(기능을 하나씩 꺼내 보인다)
        // 쓰던 사람 상태로 다시 켜서 클립보드에 든 글을 붙여넣어 본다.
        app.terminate()
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko)
        XCTAssertEqual(QA.pasteboardViaApp(app), body, "카드를 한 번 눌렀는데 클립보드에 그 글이 없다")
    }

    /// 영어로 새로 깐 사람: 안내가 끝까지 가고 한글이 섞이지 않는다.
    func testNewUserEnglish() throws {
        let hits = try guide(.en)
        XCTAssertTrue(hits.isEmpty, hits.joined(separator: "\n"))
    }

    /// 영어 첫 안내의 첫 단추 'Next' 를 손가락처럼 자리로 누르면 다음 장면으로 간다.
    /// (XCUITest 가 눈에 보이는 단추를 누를 수 없다고 답한 적이 있어, 정말 안 눌리는지 가르려는 것.)
    func testEnglishNextButtonRespondsToTouch() throws {
        app = XCUIApplication()
        app.launchArguments += QALocale.en.arguments
        app.launch()
        let next = app.buttons["Next"].firstMatch
        guard next.waitForExistence(timeout: 30) else { throw XCTSkip("첫 안내가 뜨지 않았다. 앱을 지우고 다시 돌려야 한다") }
        // 'Next' 는 처음부터 화면 계층에 있지만 눈에는 장면이 끝나야(약 10초) 나타난다. 다 나타난 뒤에 누른다.
        sleep(15)
        QA.note("first-en-next", "누를 수 있음(hittable): \(next.isHittable)", in: self)
        QA.dump(app, "first-en-next-before", in: self)
        next.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let gone = next.waitForNonExistence(timeout: 6)
        QA.dump(app, "first-en-next-after", in: self)
        XCTAssertTrue(gone, "'Next' 자리를 눌렀는데 다음 장면으로 넘어가지 않는다")
    }
}
