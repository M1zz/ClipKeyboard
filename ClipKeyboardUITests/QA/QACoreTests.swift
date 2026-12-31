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

    /// 카드를 한 번 누른다. 복사 대신 메뉴 판이 뜨면 true 를 돌려주고 메뉴의 '복사' 로 이어 간다.
    @discardableResult
    private func use(_ title: String) -> Bool {
        let c = card(title)
        XCTAssertTrue(QA.scrollTo(c, in: app), "카드 '\(title)' 가 보이지 않는다")
        c.tap()
        let menuCopy = app.buttons["복사"].firstMatch
        if app.buttons["삭제"].firstMatch.waitForExistence(timeout: 2), menuCopy.exists {
            menuCopy.tap()
            return true
        }
        return false
    }

    /// 지금 클립보드에 든 글: 새 단축어 화면의 붙여넣기 단추로 내용 칸에 넣어 읽는다(실기기에서는 시험 쪽이 클립보드를 못 읽는다).
    private func pastedText() -> String? {
        QAFlow.openNewShortcut(app)
        let paste = app.buttons["붙여넣기"].firstMatch
        XCTAssertTrue(paste.waitForExistence(timeout: 5), "새 단축어 화면에 붙여넣기 단추가 없다")
        paste.tap()
        QA.allowPaste()
        sleep(1)
        let v = QAFlow.bodyField(app).value as? String
        QA.dump(app, "core-pasted", in: self)
        return v
    }

    private func settingsTab() -> XCUIElement {
        let t = QA.settingsTab(app)
        XCTAssertTrue(t.waitForExistence(timeout: 10), "설정 탭이 없다")
        return t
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

    /// 카드를 한 번 누르면 내용이 클립보드에 들어간다(탭 한 번). 설정 '카드를 누르면 메뉴 열기' 가 꺼진 것을 먼저 본다.
    func testTapCopiesBody() throws {
        let title = "복사 \(QA.tag())"
        let body = "복사될 내용 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: body)
        settingsTab().tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '단축어,'")).firstMatch
        XCTAssertTrue(QA.scrollTo(row, in: app), "설정에 단축어 줄이 없다")
        row.tap()
        let sw = app.switches["카드를 누르면 메뉴 열기"].firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 5), "카드 메뉴 켜기 줄이 없다")
        let menuSetting = (sw.value as? String) ?? "?"
        QA.note("core-tap-menu-setting", "카드를 누르면 메뉴 열기 = \(menuSetting)", in: self)
        app.tabBars.buttons["square.grid.2x2"].firstMatch.tap()
        let menuOpened = use(title)
        sleep(1)
        QA.dump(app, "core-after-tap", in: self)
        let pasted = pastedText()
        XCTAssertEqual(pasted, body, "카드를 눌러 복사했는데 붙여넣으니 다른 글이다")
        if ["0", "끔"].contains(menuSetting) {
            XCTAssertFalse(menuOpened, "설정 '카드를 누르면 메뉴 열기' 가 꺼져 있는데(\(menuSetting)) 카드를 한 번 누르니 복사 대신 메뉴가 떴다")
        }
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
        use(title)
        sleep(1)
        QA.dump(app, "core-template-sheet", in: self)
        let field = app.textFields["값 입력"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "빈칸 값을 묻는 화면이 뜨지 않았다")
        field.tap()
        field.typeText("민수")
        // 오른쪽 위 복사 단추(이름 모름: 문서 모양 아이콘). 키보드의 돌아가기로 넘기는 길도 본다.
        let copy = app.buttons.matching(NSPredicate(format: "identifier CONTAINS 'doc.on' OR label CONTAINS '복사'")).firstMatch
        if copy.exists && copy.isHittable { copy.tap() } else { field.typeText("\n") }
        sleep(1)
        QA.dump(app, "core-template-after", in: self)
        XCTAssertEqual(pastedText(), "안녕하세요 민수님", "빈칸을 채운 글이 클립보드에 들어가지 않았다")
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
        // 실기기에서는 시험 쪽이 클립보드에 글을 넣지 못한다. 앱 안에서 이메일이 든 단축어를 복사해 기록에 들어오는지 본다.
        let email = "qa\(QA.tag())@example.com"
        QAFlow.createShortcut(app, title: "메일 \(QA.tag())", body: email)
        let t = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '메일 '")).firstMatch
        XCTAssertTrue(QA.scrollTo(t, in: app))
        t.tap()
        if app.buttons["삭제"].firstMatch.waitForExistence(timeout: 2) { app.buttons["복사"].firstMatch.tap() }
        sleep(1)
        QAFlow.relaunch(app)
        // 복사한 것이 생기면 아래에 임시함 탭이 선다. 다시 켠 뒤에도 거기 남아 있는지 본다.
        let inbox = app.tabBars.buttons["임시함"].firstMatch
        XCTAssertTrue(inbox.waitForExistence(timeout: 10), "복사한 뒤에도 임시함 탭이 없다")
        inbox.tap()
        let item = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", email)).firstMatch
        let found = item.waitForExistence(timeout: 8)
        QA.dump(app, "core-inbox-email", in: self)
        XCTAssertTrue(found, "복사한 이메일이 임시함에 없다")
        // 이메일로 분류되면 그 줄에 봉투 아이콘이 붙는다.
        let row = item.frame
        let envelope = app.images.matching(NSPredicate(format: "identifier BEGINSWITH 'envelope'")).allElementsBoundByIndex
            .contains { row.insetBy(dx: -4, dy: -4).contains($0.frame) }
        XCTAssertTrue(envelope, "임시함의 이메일 줄에 이메일 표시(봉투)가 없다: 이메일로 분류되지 않았다")
    }

    /// 방금 만든 카드를 곧바로 한 번 누르면 복사된다(메뉴가 뜨면 안 된다. 설정 '카드를 누르면 메뉴 열기' 는 꺼 둔 기본값).
    func testTapRightAfterCreateCopies() throws {
        var opened: [String] = []
        for wait in [0, 3] {
            let title = "곧바로\(wait) \(QA.tag())"
            QAFlow.createShortcut(app, title: title, body: "곧바로 누른 글 \(wait)")
            let c = card(title)
            XCTAssertTrue(QA.scrollTo(c, in: app))
            if wait > 0 { sleep(UInt32(wait)) }
            c.tap()
            if app.buttons["삭제"].firstMatch.waitForExistence(timeout: 2) {
                opened.append("만든 뒤 \(wait)초에 눌렀을 때")
                QA.dump(app, "core-tap-opened-menu-\(wait)", in: self)
                app.buttons["취소"].firstMatch.tap()
            }
            sleep(1)
        }
        XCTAssertTrue(opened.isEmpty, "카드를 한 번 눌렀는데 복사 대신 메뉴가 떴다: \(opened.joined(separator: ", "))")
    }

    /// 첫 화면 머리의 판 바꾸기 단추: 목록 ↔ 키보드 미리보기를 오간다.
    /// 판을 실행 인자로 못박으면 단추가 쓴 값이 덮여 안 바뀌므로, 이 시험은 판 인자 없이 켠다. 두 번 눌러 처음 판으로 돌려 둔다.
    func testKeyboardButtonOpensStage() throws {
        app.terminate()
        app = QA.makeApp(.ko)
        app.launch()
        QA.dismissLaunchPrompt(app, .ko)
        let toKeyboard = app.buttons["키보드 화면"].firstMatch
        let toList = app.buttons["단축어 목록"].firstMatch
        XCTAssertTrue(toKeyboard.waitForExistence(timeout: 10) || toList.exists, "첫 화면 머리에 판 바꾸기 단추가 없다")
        let startedOnList = toKeyboard.exists
        let first = startedOnList ? toKeyboard : toList
        let second = startedOnList ? toList : toKeyboard
        first.tap()
        let ok1 = second.waitForExistence(timeout: 10)
        QA.dump(app, "core-kbbutton-after", in: self)
        XCTAssertTrue(ok1, "판 바꾸기 단추(\(startedOnList ? "키보드 화면" : "단축어 목록"))를 눌렀는데 10초 안에 판이 바뀌지 않았다")
        second.tap()
        XCTAssertTrue(first.waitForExistence(timeout: 10), "바꾼 판에서 처음 판으로 돌아오지 못했다")
    }

    /// 첫 실행 안내를 건너뛰는 실행 인자 없이 켜도, 카드를 한 번 누르면 메뉴가 아니라 복사다.
    /// (위 시험들에서 메뉴가 뜬 것이 실행 인자 탓인지 가르려는 것. 안내 화면이 카드를 가리면 확인 못 함으로 건너뛴다.)
    func testTapCopiesWithoutLaunchFlags() throws {
        let title = "인자없이 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: "인자 없이 누른 글")
        app.terminate()
        app = XCUIApplication()
        app.launchArguments += QALocale.ko.arguments + ["-snippetsTabStyle.v1", "list"]
        app.launch()
        // 인자가 없으면 첫 안내가 선다(2026-12 새 안내). 사람처럼 끝까지 지나간다.
        XCTAssertGreaterThanOrEqual(QAFirstRunTests.passGuide(app), 0, "첫 안내에서 첫 화면까지 가지 못했다")
        QA.dismissLaunchPrompt(app, .ko)
        sleep(2)
        QA.dump(app, "core-noflags-home", in: self)
        let c = card(title)
        guard QA.scrollTo(c, in: app, tries: 4), c.isHittable else {
            throw XCTSkip("실행 인자 없이 켜니 카드가 바로 보이지 않는다(첫 실행 안내 등). 확인 못 함")
        }
        c.tap()
        let menu = app.buttons["삭제"].firstMatch.waitForExistence(timeout: 2)
        QA.dump(app, "core-noflags-after-tap", in: self)
        if menu { app.buttons["취소"].firstMatch.tap() }
        XCTAssertFalse(menu, "실행 인자 없이 켠 앱에서도 카드를 한 번 누르니 복사 대신 메뉴가 떴다")
    }

    /// 템플릿에 넣었던 값이 앱을 다시 켠 뒤 고를 수 있는 값으로 남는다.
    func testTemplateValueRememberedAfterRelaunch() throws {
        let title = "값기억 \(QA.tag())"
        let value = "기억값\(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: "받는 분 {받는분}")
        use(title)
        let field = app.textFields["값 입력"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "빈칸 값을 묻는 화면이 뜨지 않았다")
        field.tap(); field.typeText(value)
        // 화면 안내: "적은 값은 이번에만 써요. 별을 누르면 다음에도 쓰게 저장돼요" 이므로 별을 누른다.
        let star = app.buttons["이 값 저장해 두기"].firstMatch
        XCTAssertTrue(star.waitForExistence(timeout: 3) && star.isEnabled, "값을 적었는데 저장해 두는 별 단추를 누를 수 없다")
        star.tap()
        let copy = app.buttons["복사"].firstMatch
        if copy.exists && copy.isHittable { copy.tap() } else { field.typeText("\n") }
        sleep(1)
        QAFlow.relaunch(app)
        use(title)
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
            settingsTab().tap()
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '단축어,'")).firstMatch
            XCTAssertTrue(QA.scrollTo(row, in: app), "설정에 단축어 줄이 없다")
            row.tap()
            let sw = app.switches["카드를 누르면 메뉴 열기"].firstMatch
            XCTAssertTrue(sw.waitForExistence(timeout: 5), "카드 메뉴 켜기 줄이 없다")
            return sw
        }
        var sw = openShortcutSettings()
        let before = (sw.value as? String) ?? "0"
        sw.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        sleep(1)
        let after = (sw.value as? String) ?? "?"
        XCTAssertNotEqual(before, after, "눌렀는데 스위치가 바뀌지 않았다")
        QAFlow.relaunch(app)
        sw = openShortcutSettings()
        let restored = (sw.value as? String) ?? "?"
        // 원래대로 돌려 둔다
        if restored != before { sw.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap() }
        XCTAssertEqual(restored, after, "다시 켠 뒤 설정이 원래대로 돌아갔다")
    }
}
