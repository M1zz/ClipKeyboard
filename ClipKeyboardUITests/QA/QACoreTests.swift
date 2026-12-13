//
//  QACoreTests.swift
//  ClipKeyboardUITests
//
//  스토어 설명이 약속한 일을 첫 화면에서 결과가 보일 때까지 따라간다.
//  저장은 강제로 끄고 다시 켠 뒤에 본다. 한국어로 고정(문구로 찾는다), 목록 판으로 연다.
//

import XCTest

final class QACoreTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        QA.dismissLaunchPrompt(app, .ko)
    }

    override func tearDownWithError() throws {
        if let run = testRun, run.failureCount > 0 { QA.dump(app, "fail-\(name.filter { $0.isLetter || $0.isNumber })", in: self) }
    }

    private func card(_ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", title, title + ",")).firstMatch
    }

    private func openCardMenu(_ title: String) {
        let c = card(title)
        XCTAssertTrue(QA.scrollTo(c, in: app), "카드 '\(title)' 가 보이지 않는다")
        c.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["삭제"].firstMatch.waitForExistence(timeout: 5), "길게 눌러도 메뉴가 뜨지 않았다")
    }

    // MARK: - 단축어

    /// 만든 단축어가 첫 화면에 서고, 앱을 강제로 끄고 다시 켜도 남아 있다.
    func testCreatedShortcutSurvivesRelaunch() throws {
        let title = "저장확인 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: "다시 켜도 남아야 합니다")
        XCTAssertTrue(QA.scrollTo(card(title), in: app), "만든 단축어가 첫 화면에 없다")
        QAFlow.relaunch(app)
        XCTAssertTrue(QA.scrollTo(card(title), in: app), "다시 켠 뒤 단축어가 사라졌다")
    }

    /// 카드를 한 번 누르면 내용이 클립보드에 들어간다(탭 한 번).
    func testTapCopiesBody() throws {
        let title = "복사 \(QA.tag())"
        let body = "복사될 내용 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: body)
        UIPasteboard.general.string = "비어 있음"
        let c = card(title)
        XCTAssertTrue(QA.scrollTo(c, in: app))
        c.tap()
        sleep(1)
        XCTAssertEqual(UIPasteboard.general.string, body, "카드를 눌렀는데 클립보드에 내용이 없다")
    }

    /// 고친 이름이 다시 켠 뒤에도 남고, 옛 이름은 없다.
    func testEditSurvivesRelaunch() throws {
        let tag = QA.tag()
        let old = "고치기전 \(tag)"
        let new = "고친후 \(tag)"
        QAFlow.createShortcut(app, title: old, body: "고칠 내용")
        openCardMenu(old)
        app.buttons["수정"].firstMatch.tap()
        let name = app.textFields["키보드에 표시할 이름"]
        XCTAssertTrue(name.waitForExistence(timeout: 10), "수정 화면이 열리지 않았다")
        name.tap()
        // 이름 칸을 비우고 새 이름
        if let v = name.value as? String, !v.isEmpty {
            name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 2))
        }
        name.typeText(new)
        app.buttons["저장"].firstMatch.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: 10), "저장 뒤에도 수정 화면이 남아 있다")
        XCTAssertTrue(QA.scrollTo(card(new), in: app), "고친 이름이 보이지 않는다")
        QAFlow.relaunch(app)
        XCTAssertTrue(QA.scrollTo(card(new), in: app), "다시 켠 뒤 고친 이름이 없다")
        XCTAssertFalse(card(old).exists, "다시 켠 뒤 옛 이름이 남아 있다")
    }

    /// 지운 단축어는 다시 켠 뒤에도 돌아오지 않는다.
    func testDeleteSurvivesRelaunch() throws {
        let title = "지울것 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: "지울 내용")
        openCardMenu(title)
        app.buttons["삭제"].firstMatch.tap()
        // 확인을 한 번 더 물으면 거기서도 삭제
        let confirm = app.alerts.buttons["삭제"].firstMatch
        if confirm.waitForExistence(timeout: 3) { confirm.tap() }
        let sheetConfirm = app.sheets.buttons["삭제"].firstMatch
        if sheetConfirm.waitForExistence(timeout: 1) { sheetConfirm.tap() }
        XCTAssertTrue(card(title).waitForNonExistence(timeout: 10), "삭제했는데 카드가 남아 있다")
        QAFlow.relaunch(app)
        sleep(1)
        XCTAssertFalse(card(title).exists, "다시 켠 뒤 지운 단축어가 돌아왔다")
    }

    // MARK: - 템플릿

    /// {빈칸} 이 있는 단축어를 누르면 값을 묻고, 넣은 값으로 채운 글이 클립보드에 들어간다.
    func testTemplateFillsPlaceholder() throws {
        let title = "템플릿 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: "안녕하세요 {받는분}님")
        let c = card(title)
        XCTAssertTrue(QA.scrollTo(c, in: app))
        c.tap()
        let field = app.textFields["값 입력"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "빈칸 값을 묻는 화면이 뜨지 않았다")
        QA.dump(app, "core-template-sheet", in: self)
        UIPasteboard.general.string = "비어 있음"
        field.tap()
        field.typeText("민수")
        // 오른쪽 위 복사 단추(이름 모름: 문서 모양 아이콘). 키보드의 돌아가기로 넘기는 길도 본다.
        let copy = app.buttons.matching(NSPredicate(format: "identifier CONTAINS 'doc.on' OR label CONTAINS '복사'")).firstMatch
        if copy.exists && copy.isHittable { copy.tap() } else { field.typeText("\n") }
        sleep(1)
        XCTAssertEqual(UIPasteboard.general.string, "안녕하세요 민수님", "빈칸을 채운 글이 클립보드에 들어가지 않았다")
    }

    // MARK: - 앱 안 키보드

    /// 키보드 판에서 단축어 키를 누르면 입력칸에 내용이 들어간다(다른 앱 안 키보드의 대역).
    /// 키보드 판은 실행 인자로 연다(목록 판의 키보드 단추는 판을 바꾸지 않는 경우가 있어 따로 본다).
    func testKeyboardPreviewInsertsShortcut() throws {
        let title = "키입력 \(QA.tag())"
        let body = "키보드로 들어갈 글 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: body)
        app.terminate()
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch()
        QA.dismissLaunchPrompt(app, .ko)
        let key = app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", title, title + ",")).firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 10), "키보드 판에 방금 만든 단축어 키가 없다")
        QA.dump(app, "core-keyboard-stage", in: self)
        if !key.isHittable { _ = QA.scrollTo(key, in: app, tries: 3) }
        key.tap()
        sleep(1)
        let typed = app.descendants(matching: .any).matching(NSPredicate(format: "value CONTAINS %@ OR label CONTAINS %@", body, body)).firstMatch
        QA.dump(app, "core-keyboard-after-key", in: self)
        XCTAssertTrue(typed.waitForExistence(timeout: 5), "키를 눌렀는데 입력칸에 글이 들어가지 않았다")
    }

    // MARK: - 스마트 클립보드

    /// 복사해 둔 이메일이 임시함에 들어오고 이메일로 분류된다.
    func testCopiedEmailLandsInInboxAsEmail() throws {
        let email = "qa\(QA.tag())@example.com"
        app.terminate()
        UIPasteboard.general.string = email
        app.launch()
        QA.dismissLaunchPrompt(app, .ko)
        QA.allowPaste()
        let inbox = app.tabBars.buttons["tray.full"].firstMatch
        let inboxAny = inbox.exists ? inbox : app.tabBars.buttons["임시함"].firstMatch
        XCTAssertTrue(inboxAny.waitForExistence(timeout: 10), "임시함 탭이 없다")
        inboxAny.tap()
        QA.allowPaste()
        let item = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", email, email)).firstMatch
        let found = item.waitForExistence(timeout: 8)
        QA.dump(app, "core-inbox-email", in: self)
        XCTAssertTrue(found, "복사한 이메일이 임시함에 없다")
        let typeTag = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '이메일'")).firstMatch
        XCTAssertTrue(typeTag.exists, "복사한 이메일이 이메일로 분류되지 않았다")
    }

    /// 템플릿에 넣었던 값이 앱을 다시 켠 뒤 고를 수 있는 값으로 남는다.
    func testTemplateValueRememberedAfterRelaunch() throws {
        let title = "값기억 \(QA.tag())"
        let value = "기억값\(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: "받는 분 {받는분}")
        var c = card(title)
        XCTAssertTrue(QA.scrollTo(c, in: app))
        c.tap()
        let field = app.textFields["값 입력"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "빈칸 값을 묻는 화면이 뜨지 않았다")
        field.tap(); field.typeText(value)
        let copy = app.buttons["복사"].firstMatch
        if copy.exists && copy.isHittable { copy.tap() } else { field.typeText("\n") }
        sleep(1)
        QAFlow.relaunch(app)
        c = card(title)
        XCTAssertTrue(QA.scrollTo(c, in: app))
        c.tap()
        XCTAssertTrue(app.textFields["값 입력"].firstMatch.waitForExistence(timeout: 5))
        let remembered = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", value)).firstMatch
        let ok = remembered.waitForExistence(timeout: 3)
        QA.dump(app, "core-template-remembered", in: self)
        XCTAssertTrue(ok, "다시 켠 뒤 지난번에 넣은 값이 고를 수 있는 값으로 남아 있지 않다")
    }

    // MARK: - 설정 저장

    /// 설정의 켜고 끄기가 다시 켠 뒤에도 남는다. 끝나면 원래 값으로 돌린다.
    func testSettingToggleSurvivesRelaunch() throws {
        func openShortcutSettings() -> XCUIElement {
            app.tabBars.buttons["gearshape"].firstMatch.tap()
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '단축어,'")).firstMatch
            XCTAssertTrue(QA.scrollTo(row, in: app), "설정에 단축어 줄이 없다")
            row.tap()
            let sw = app.switches["카드를 누르면 메뉴 열기"].firstMatch
            XCTAssertTrue(sw.waitForExistence(timeout: 5), "카드 메뉴 켜기 줄이 없다")
            return sw
        }
        var sw = openShortcutSettings()
        let before = (sw.value as? String) ?? "0"
        sw.switches.firstMatch.tap()
        sleep(1)
        let after = (sw.value as? String) ?? "?"
        XCTAssertNotEqual(before, after, "눌렀는데 스위치가 바뀌지 않았다")
        QAFlow.relaunch(app)
        sw = openShortcutSettings()
        let restored = (sw.value as? String) ?? "?"
        // 원래대로 돌려 둔다
        if restored != before { sw.switches.firstMatch.tap() }
        XCTAssertEqual(restored, after, "다시 켠 뒤 설정이 원래대로 돌아갔다")
    }
}
