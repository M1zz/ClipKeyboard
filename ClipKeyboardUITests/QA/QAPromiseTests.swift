//
//  QAPromiseTests.swift
//  ClipKeyboardUITests
//
//  스토어 설명 · 릴리즈 노트가 약속했지만 QACoreTests 가 보지 않는 것: 바깥에서 복사한 글의 분류,
//  스택, 보안 단축어, 찾기, 무료 한도. 한국어로 고정.
//

import XCTest

final class QAPromiseTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func start(paid: Bool = true) {
        app = QA.makeApp(.ko, paid: paid, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        QA.dismissLaunchPrompt(app, .ko)
    }

    /// 만들기 화면의 스위치를 켠다. 자판이 떠 있으면 스위치가 자판 뒤에 있어도 누를 수 있다고 나오므로, 자판 위로 올린 뒤 누르고 켜진 것을 본다.
    @discardableResult
    private func turnOn(_ label: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let sw = app.switches[label].firstMatch
        for _ in 0..<6 where !sw.exists || sw.frame.maxY > 490 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.45))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.27)))
            sleep(1)
        }
        sw.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap(); sleep(1)
        XCTAssertTrue(["1", "켬"].contains(sw.value as? String ?? ""), "'\(label)' 스위치를 눌렀는데 켜지지 않았다", file: file, line: line)
        return sw
    }

    override func tearDownWithError() throws {
        if let run = testRun, run.failureCount > 0 { QA.dump(app, "fail-\(name.filter { $0.isLetter || $0.isNumber })", in: self) }
    }

    // MARK: - 사진 (2026.53.2 노트)

    /// "찍어 둔 사진을 골라 단축어를 만들어요": 글자가 든 사진(시험 전에 보관함에 넣어 둔 것, 맨 앞)을 고르면 그 글자로 만들 수 있다.
    func testPhotoTextBecomesSnippet() throws {
        start()
        app.buttons["단축어 추가"].firstMatch.tap()
        let pick = app.buttons["사진 골라서 만들기"].firstMatch
        XCTAssertTrue(pick.waitForExistence(timeout: 5), "+ 메뉴에 사진 골라서 만들기가 없다")
        pick.tap()
        let photo = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 15), "사진 고르는 화면이 뜨지 않았다")
        photo.tap(); sleep(8)
        QA.dump(app, "promise-photo-picked", in: self)
        let read = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'galaxy2027' OR value CONTAINS 'galaxy2027'")).firstMatch
        XCTAssertTrue(read.waitForExistence(timeout: 10), "사진 속 글자가 화면에 나오지 않는다")
        // 찾은 값 하나를 골라 저장하고, 다시 켠 키보드 미리보기의 키(이름, 내용)에 그 값이 있는지 본다.
        // 비밀번호를 고르면 보안 단축어로 잠겨 내용이 보이지 않으므로(맞는 동작) 전화번호를 고른다.
        app.buttons["전화번호, 02-555-1234"].firstMatch.tap(); sleep(1)
        QA.dump(app, "promise-photo-chosen", in: self)
        app.buttons["저장"].firstMatch.tap(); sleep(3)
        app.terminate()
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko); sleep(1)
        QA.dump(app, "promise-photo-saved", in: self)
        let key = app.buttons.matching(NSPredicate(format: "label CONTAINS '02-555-1234'")).firstMatch
        XCTAssertTrue(key.exists, "사진에서 고른 값이 다시 켠 뒤 단축어로 남아 있지 않다")
    }

    // MARK: - 바깥에서 복사한 글

    static let samples = [("전화번호", "010-2345-6789"), ("주소", "서울특별시 강남구 테헤란로 123"),
                          ("카드번호", "4111 1111 1111 1111"), ("IBAN", "DE89370400440532013000")]

    /// 임시함에 네 가지가 다 있고, 보통 글(문서 표시)과 다른 종류 표시가 붙었는지 본다.
    private func assertInboxClassifies() {
        let inbox = app.tabBars.buttons["임시함"].firstMatch
        XCTAssertTrue(inbox.waitForExistence(timeout: 8), "복사했는데 임시함 탭이 없다")
        inbox.tap(); sleep(2)
        QA.dump(app, "promise-classify", in: self)
        var log: [String] = []
        for (kind, text) in Self.samples {
            // 카드번호는 가려서 보일 수 있어 끝 네 자리로도 찾는다.
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", text, String(text.suffix(4)))).firstMatch
            guard row.exists else { log.append("✗ \(kind): 임시함에 없다"); continue }
            let f = row.frame.insetBy(dx: -4, dy: -4)
            let icon = app.images.allElementsBoundByIndex.first { f.contains($0.frame) && $0.identifier != "plus" }?.identifier ?? "없음"
            log.append("\(icon == "doc.text" || icon == "없음" ? "✗" : "·") \(kind): 아이콘 \(icon), 보이는 글 \(row.label)")
        }
        QA.note("promise-classify-log", log.joined(separator: "\n"), in: self)
        XCTAssertFalse(log.contains { $0.hasPrefix("✗") }, log.joined(separator: "\n"))
    }

    /// 복사한 전화번호 · 주소 · 카드번호 · IBAN 을 알아보고 종류 표시를 붙인다. (앱 안에서 카드를 눌러 복사한 글로 본다.)
    func testCopiesAreClassified() throws {
        start()
        let t = QA.tag()
        for (kind, text) in Self.samples {
            let title = "종류\(kind) \(t)"
            QAFlow.createShortcut(app, title: title, body: text); sleep(1)
            let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
            XCTAssertTrue(QA.scrollTo(card, in: app), "카드가 없다"); card.tap(); sleep(2)
        }
        assertInboxClassifies()
    }

    /// 여러 모양의 주소를 복사했을 때 어느 것을 주소로 알아보는지 본다. 둘째 것은 앱이 만들기 화면에 예로 보여 주는 주소다.
    func testAddressesAreClassified() throws {
        start()
        let t = QA.tag()
        let list = ["서울특별시 강남구 테헤란로 123", "서울 마포구 월드컵북로 396", "경기도 성남시 분당구 판교역로 235, 101동 202호",
                    "부산광역시 해운대구 우동 1408번지", "1600 Amphitheatre Parkway, Mountain View, CA 94043"]
        for (i, text) in list.enumerated() {
            QAFlow.createShortcut(app, title: "주소\(i) \(t)", body: text); sleep(1)
            let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "주소\(i) \(t)")).firstMatch
            XCTAssertTrue(QA.scrollTo(card, in: app), "카드가 없다"); card.tap(); sleep(2)
        }
        app.tabBars.buttons["임시함"].firstMatch.tap(); sleep(2)
        QA.dump(app, "promise-addresses", in: self)
        var log: [String] = []
        for text in list {
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
            guard row.exists else { log.append("✗ 임시함에 없다: \(text)"); continue }
            let f = row.frame.insetBy(dx: -4, dy: -4)
            let icon = app.images.allElementsBoundByIndex.first { f.contains($0.frame) && $0.identifier != "plus" }?.identifier ?? "없음"
            log.append("\(icon == "doc.text" || icon == "없음" ? "✗" : "·") \(icon): \(text)")
        }
        QA.note("promise-addresses-log", log.joined(separator: "\n"), in: self)
        XCTAssertFalse(log.contains { $0.hasPrefix("✗") }, log.joined(separator: "\n"))
    }

    /// 글자 뒤에 여섯 자리 숫자가 붙은 보통 글을 전화번호로 알아보지 않는다. (2027-01-02 에 전화기 표시가 붙었던 글 그대로.)
    func testTextWithDigitsIsNotPhone() throws {
        start()
        let t = QA.tag()
        let list = ["첫줄281612", "둘째줄281612", "받는 분 기억값272874"]
        for (i, text) in list.enumerated() {
            QAFlow.createShortcut(app, title: "숫자글\(i) \(t)", body: text); sleep(1)
            let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "숫자글\(i) \(t)")).firstMatch
            XCTAssertTrue(QA.scrollTo(card, in: app), "카드가 없다"); card.tap(); sleep(2)
        }
        app.tabBars.buttons["임시함"].firstMatch.tap(); sleep(2)
        QA.dump(app, "promise-notphone", in: self)
        var log: [String] = []
        for text in list {
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
            guard row.exists else { log.append("✗ 임시함에 없다: \(text)"); continue }
            let f = row.frame.insetBy(dx: -4, dy: -4)
            let icon = app.images.allElementsBoundByIndex.first { f.contains($0.frame) && $0.identifier != "plus" }?.identifier ?? "없음"
            log.append("\(icon.hasPrefix("phone") || icon == "없음" ? "✗" : "·") \(icon): \(text)")
        }
        QA.note("promise-notphone-log", log.joined(separator: "\n"), in: self)
        XCTAssertFalse(log.contains { $0.hasPrefix("✗") }, log.joined(separator: "\n"))
    }

    /// 다른 앱에서 복사한 글도 임시함에 들어온다(2026.51.1 노트).
    func testOutsideCopiesAreClassified() throws {
        #if targetEnvironment(simulator)
        // 앱은 켜질 때 클립보드를 읽으려 하지만 시뮬레이터(iOS 27.0)가 붙여넣기 허용 창을 띄우지 못하고 거절한다
        // (pasted: "CFUserNotification authorization failure", PBErrorDomain 13). 앱 탓인지 가릴 수 없다.
        throw XCTSkip("시뮬레이터가 붙여넣기 허용 창을 띄우지 못한다. 실기기에서 볼 것")
        #else
        start()
        for (_, text) in Self.samples {
            XCTAssertTrue(QA.copyInAnotherApp(text), "시험 준비: 클립보드에 글을 넣지 못했다")
            app.activate()
            QA.allowSystemAlert(timeout: 3); sleep(2)
        }
        assertInboxClassifies()
        #endif
    }

    // MARK: - 되돌리기 (2026.53.1 노트)

    /// 키보드에서 넣은 글을 실행 취소로 한 번에 되돌린다.
    func testInsertedTextCanBeUndone() throws {
        start()
        let title = "되돌릴 \(QA.tag())", body = "한 번에 사라질 글 \(QA.tag())"
        QAFlow.createShortcut(app, title: title, body: body)
        app.terminate()
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko)
        let key = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 10)); key.tap()
        // 단축어 키도 이름에 내용을 달고 있으므로, 입력칸은 값이 내용과 똑같은 요소로 찾는다.
        let typed = app.descendants(matching: .any).matching(NSPredicate(format: "value == %@ OR label == %@", body, body)).firstMatch
        XCTAssertTrue(typed.waitForExistence(timeout: 5), "입력칸에 글이 들어가지 않았다")
        let undo = app.buttons["실행 취소"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 3), "실행 취소 단추가 없다")
        undo.tap(); sleep(1)
        QA.dump(app, "promise-undo", in: self)
        XCTAssertFalse(typed.exists, "실행 취소를 눌렀는데 넣은 글이 남아 있다")
    }

    /// 미리보기 키보드를 자판으로 바꿔 두벌식으로 치면 "한글" 이 조합돼 들어간다.
    /// (기존 시험 testTypingKeyboardComposesHangul 은 안내를 건너뛰는 인자가 모자라 안내 화면에 덮인다.)
    func testKeyboardTypesHangul() throws {
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "keyboard", "-keyboardTypingLanguages.v1", "ko,en",
                                      "-keyboardTypingCurrent.v1", "ko", "-keyboardKoreanLayout", "dubeolsik"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko)
        func any(_ label: String) -> XCUIElement {
            app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
        }
        XCTAssertTrue(any("자판").waitForExistence(timeout: 10), "단축어 판에 자판 키가 없다")
        // 많이 쓴 상태면 켠 지 몇 초 뒤 응원 안내가 올라와 자판을 가린다.
        if app.buttons["다음에"].firstMatch.waitForExistence(timeout: 6) { app.buttons["다음에"].firstMatch.tap(); sleep(1) }
        any("자판").tap()
        XCTAssertTrue(any("ㅎ").waitForExistence(timeout: 5), "자판으로 바뀌지 않았다")
        for key in ["ㅎ", "ㅏ", "ㄴ", "ㄱ", "ㅡ", "ㄹ"] { any(key).tap() }
        let typed = app.descendants(matching: .any).matching(NSPredicate(format: "value CONTAINS '한글' OR label == '한글'")).firstMatch
        let ok = typed.waitForExistence(timeout: 5)
        QA.dump(app, "promise-hangul", in: self)
        XCTAssertTrue(ok, "입력칸에 '한글' 이 들어가지 않았다")
        any("단축어").tap()
        XCTAssertTrue(any("자판").waitForExistence(timeout: 5), "단축어 판으로 돌아오지 않았다")
    }

    // MARK: - 찾기

    /// 찾기에 본문의 낱말을 치면 그 단축어가 나오고, 다른 것은 사라진다.
    func testSearchFindsByBody() throws {
        start()
        let t = QA.tag()
        QAFlow.createShortcut(app, title: "찾을것 \(t)", body: "은하수 \(t)")
        QAFlow.createShortcut(app, title: "다른것 \(t)", body: "바닷가 \(t)")
        app.buttons["검색"].firstMatch.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "찾기 칸이 없다")
        field.tap(); field.typeText("은하수 \(t)"); sleep(2)
        QA.dump(app, "promise-search", in: self)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "찾을것 \(t)")).firstMatch.exists, "본문으로 찾았는데 단축어가 없다")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "다른것 \(t)")).firstMatch.isHittable, "맞지 않는 단축어가 함께 나온다")
    }

    // MARK: - 무료

    /// "단축어를 100번 넣을 때까지 모든 기능이 무료": 결제하지 않은 사람이 열 개를 넘겨(12개) 만들어도 막히지 않는다.
    func testFreeUserCanMakeMoreThanTen() throws {
        start(paid: false)
        let t = QA.tag()
        for i in 1...12 { QAFlow.createShortcut(app, title: "무료\(i)번 \(t)", body: "무료 본문 \(i)") }
        QAFlow.relaunch(app)
        let last = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "무료12번 \(t)")).firstMatch
        XCTAssertTrue(QA.scrollTo(last, in: app), "열두 번째 단축어가 다시 켠 목록에 없다")
    }

    // MARK: - 쓰면 지우기 · 만료일

    /// '쓰면 지우기': 누를 때마다 윗줄 하나가 복사되고 그 줄은 지워진다. 지운 것은 다시 켠 뒤에도 돌아오지 않는다.
    func testUseAndEraseGivesOneLineEachTime() throws {
        start()
        let t = QA.tag(), title = "한줄씩 \(QA.tag())"
        QAFlow.openNewShortcut(app)
        app.textFields["키보드에 표시할 이름"].typeText(title)
        QAFlow.typeBody(app, "첫줄\(t)\n둘째줄\(t)\n셋째줄\(t)")
        turnOn("쓰면 지우기")
        QA.dump(app, "promise-erase-editor", in: self)
        app.buttons["저장"].firstMatch.tap(); sleep(2)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        var got: [String] = []
        for i in 0..<2 {
            XCTAssertTrue(QA.scrollTo(card, in: app), "카드가 없다")
            card.tap(); sleep(2)
            QA.dump(app, "promise-erase-\(i)", in: self)
            got.append(QA.pasteboardViaApp(app) ?? "없음")
            app.terminate(); start()
        }
        XCTAssertEqual(got, ["첫줄\(t)", "둘째줄\(t)"], "누를 때마다 다음 줄이 나와야 한다")
    }

    /// 만료일을 켜고 저장하면 다시 켠 뒤 수정 화면에도 켜져 있다.
    func testExpirySurvivesRelaunch() throws {
        start()
        let title = "만료 \(QA.tag())"
        QAFlow.openNewShortcut(app)
        app.textFields["키보드에 표시할 이름"].typeText(title)
        QAFlow.typeBody(app, "쿠폰 본문")
        let sw = turnOn("만료일")
        QA.allowSystemAlert(timeout: 2)
        QA.dump(app, "promise-expiry-editor", in: self)
        app.buttons["저장"].firstMatch.tap(); sleep(2)
        QA.allowSystemAlert(timeout: 2)
        QAFlow.relaunch(app)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(QA.scrollTo(card, in: app), "만료일을 켠 단축어가 다시 켠 목록에 없다")
        QA.dump(app, "promise-expiry-home", in: self)
        card.press(forDuration: 1.2)
        app.buttons["수정"].firstMatch.tap()
        XCTAssertTrue(app.textFields["키보드에 표시할 이름"].waitForExistence(timeout: 10))
        QA.scrollTo(sw, in: app)
        QA.dump(app, "promise-expiry-reopened", in: self)
        XCTAssertTrue(["1", "켬"].contains(sw.value as? String ?? ""), "만료일이 꺼져 있다: \(sw.value ?? "?")")
    }

    // MARK: - 보안 · 스택

    /// 보안 단축어는 다시 켠 뒤에도 잠겨 있고, 한 번 눌러도 인증 없이는 내용이 복사되지 않는다. (푸는 것은 실물 얼굴 · 암호가 필요해 보지 않는다.)
    func testSecureSnippetNeedsAuthentication() throws {
        start()
        let title = "잠금 \(QA.tag())", secret = "비밀번호 \(QA.tag())"
        QAFlow.openNewShortcut(app)
        app.textFields["키보드에 표시할 이름"].typeText(title)
        QAFlow.typeBody(app, secret)
        turnOn("보안 단축어")
        app.buttons["저장"].firstMatch.tap(); sleep(2)
        // 잠기지 않은 카드를 먼저 복사해 클립보드에 아는 글을 두고, 잠긴 카드를 누른 뒤에도 그 글 그대로인지 본다.
        let plain = "보통 \(QA.tag())", known = "잠금과 무관한 글 \(QA.tag())"
        QAFlow.createShortcut(app, title: plain, body: known); sleep(1)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", plain)).firstMatch.tap(); sleep(2)
        QAFlow.relaunch(app)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(QA.scrollTo(card, in: app), "보안 단축어가 다시 켠 목록에 없다")
        XCTAssertTrue(card.label.contains("보안"), "다시 켠 뒤 잠금 표시가 없다: \(card.label)")
        XCTAssertFalse(app.debugDescription.contains(secret), "잠긴 내용이 첫 화면에 그대로 보인다")
        card.tap(); sleep(3)
        QA.dump(app, "promise-secure-tap", in: self)
        app.terminate(); start()
        XCTAssertEqual(QA.pasteboardViaApp(app), known, "인증하지 않았는데 클립보드가 바뀌었다")
    }

    /// 카드를 다른 카드에 끌어 놓아 스택을 만들고, 키보드에서 누를 때마다 순서대로 들어간다.
    func testStackInsertsInOrder() throws {
        start()
        let t = QA.tag()
        QAFlow.createShortcut(app, title: "뒤 \(t)", body: "두번째값\(t)")
        QAFlow.createShortcut(app, title: "앞 \(t)", body: "첫번째값\(t)")
        let front = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "앞 \(t)")).firstMatch
        QA.scrollTo(front, in: app); front.press(forDuration: 1.2)
        let make = app.buttons["끌어서 스택 만들기"].firstMatch
        XCTAssertTrue(make.waitForExistence(timeout: 5), "카드 메뉴에 스택 만들기가 없다")
        make.tap(); sleep(2)
        // 끌기는 누르는 길이에 따라 스크롤로 읽히기도 한다. 사람이 하듯 몇 가지 길이로 해 보고, 카드가 하나로 묶이면 멈춘다.
        func cards(_ name: String) -> [XCUIElement] {
            app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", "\(name) \(t)")).allElementsBoundByIndex.filter { $0.isHittable }
        }
        func drag() {
            guard let from = cards("뒤").last, let to = cards("앞").last else { return }
            from.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                .press(forDuration: 0.7, thenDragTo: to.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), withVelocity: .default, thenHoldForDuration: 0.6)
            sleep(2)
        }
        // 끌어 놓으면 "묶기" 를 한 번 더 묻는다. 처음에는 바깥을 눌러 그만두고(그림으로 남긴다), 다시 끌어 묶는다.
        let bind = app.buttons["묶기"].firstMatch
        drag()
        XCTAssertTrue(bind.exists, "카드를 다른 카드 위에 끌어 놓았는데 묶을지 묻지 않는다")
        QA.dump(app, "promise-stack-ask", in: self)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap(); sleep(5)
        QA.dump(app, "promise-stack-cancelled", in: self)
        drag()
        XCTAssertTrue(bind.exists, "그만둔 뒤 다시 끌어 놓으니 묶을지 묻지 않는다")
        bind.tap(); sleep(2)
        QA.dump(app, "promise-stack-made", in: self)
        app.buttons["완료"].firstMatch.tap(); sleep(2)
        QA.dump(app, "promise-stack-home", in: self)
        app.terminate()
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko)
        let key = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "앞", t)).firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 10), "키보드 판에 스택 키가 없다")
        key.tap(); sleep(2)
        QA.dump(app, "promise-stack-key1", in: self)
        key.tap(); sleep(2)
        QA.dump(app, "promise-stack-key2", in: self)
        // 두 값이 순서대로 들어간 입력칸(단축어 키의 이름과 헷갈리지 않게 두 값이 다 든 것을 찾는다)
        let both = app.descendants(matching: .any).matching(NSPredicate(format: "value MATCHES %@ OR label MATCHES %@",
            "(?s).*첫번째값\(t).*두번째값\(t).*", "(?s)첫번째값\(t).*두번째값\(t).*")).firstMatch
        XCTAssertTrue(both.exists, "스택 키를 두 번 눌렀는데 두 값이 순서대로 들어가지 않았다")
    }

    // MARK: - 단축어 마트 · 일괄 가져오기

    private func openPlusItem(_ prefix: String) {
        app.buttons["단축어 추가"].firstMatch.tap()
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 5), "+ 메뉴에 '\(prefix)' 가 없다")
        b.tap(); sleep(2)
    }

    /// 단축어 마트에서 고른 것이 첫 화면에 서고 다시 켠 뒤에도 있다.
    func testMartItemLandsOnHome() throws {
        start()
        openPlusItem("단축어 마트")
        // 단축어를 여럿 만든 뒤에는 쓰임새에 맞는 칸(일반 등)이 먼저 열린다. 전체 칸에서 찾는다.
        let all = app.buttons["전체"].firstMatch
        if all.waitForExistence(timeout: 2) { all.tap(); sleep(1) }
        let item = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '정산 요청,'")).firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), "마트에 '정산 요청' 이 없다")
        item.tap(); sleep(3)
        QA.dump(app, "promise-mart-picked", in: self)
        let use = app.buttons["이거 쓰기"].firstMatch
        XCTAssertTrue(use.exists, "고른 단축어를 담는 '이거 쓰기' 단추가 없다")
        use.tap(); sleep(3)
        QA.dump(app, "promise-mart-saved", in: self)
        QAFlow.relaunch(app)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '정산 요청'")).firstMatch
        XCTAssertTrue(QA.scrollTo(card, in: app), "마트에서 고른 '정산 요청' 이 다시 켠 첫 화면에 없다")
    }

    /// 여러 줄을 한꺼번에 넣으면 줄마다 하나씩 임시함에 담기고(단추 이름이 "임시함에 3개") 다시 켠 뒤에도 있다.
    func testBulkImportMakesSnippets() throws {
        start()
        let t = QA.tag()
        openPlusItem("한번에 많은")
        let box = app.textViews.firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 5), "붙여넣는 칸이 없다")
        box.tap(); box.typeText("사과\(t)\n포도\(t)\n감귤\(t)"); sleep(2)
        QA.dump(app, "promise-bulk-typed", in: self)
        let save = app.buttons["임시함에 3개"].firstMatch
        XCTAssertTrue(save.exists && save.isEnabled, "세 줄을 넣었는데 '임시함에 3개' 단추가 없다")
        save.tap(); sleep(3)
        QA.dump(app, "promise-bulk-saved", in: self)
        QAFlow.relaunch(app)
        let inbox = app.tabBars.buttons["임시함"].firstMatch
        XCTAssertTrue(inbox.waitForExistence(timeout: 8), "임시함 탭이 없다")
        inbox.tap(); sleep(2)
        QA.dump(app, "promise-bulk-inbox", in: self)
        for w in ["사과", "포도", "감귤"] {
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "\(w)\(t)")).firstMatch
            XCTAssertTrue(row.exists, "'\(w)' 줄이 다시 켠 임시함에 없다")
        }
    }

    /// 단축어를 만든 뒤에도 첫 화면이 밀리지 않는다. 맨 위 키보드 켜기 띠의 자리로 본다.
    /// (기존 시험 testCreatingShortcutKeepsListInPlace 는 새 첫 안내가 화면을 덮어 건너뛴다.)
    func testListStaysInPlaceAfterCreate() throws {
        start()
        let banner = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '아직 다른 앱에서는'")).firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: 10), "키보드 켜기 띠가 없다")
        let before = banner.frame.minY
        QAFlow.createShortcut(app, title: "제자리 \(QA.tag())", body: "안녕하세요"); sleep(1)
        XCTAssertEqual(banner.frame.minY, before, accuracy: 1, "단축어를 만든 뒤 첫 화면이 밀렸다")
    }

    /// 아이디와 비밀번호를 두 줄로 넣고 칸을 떠나면 로그인으로 알아본다.
    /// (기존 시험 testAddShortcutPreviewsKeyAndRecognizesLogin 은 이름 칸이 머리줄 뒤로 숨은 것을 누르려다 실패한다.)
    func testLoginIsRecognized() throws {
        start()
        QAFlow.openNewShortcut(app)
        QAFlow.typeBody(app, "me@example.com\nhunter22")
        let name = app.textFields["키보드에 표시할 이름"]
        // 내용을 치면 화면이 올라가 이름 칸이 머리줄 뒤에 숨는다(그래도 누를 수 있다고 나온다). 끌어내려 놓고 누른다.
        for _ in 0..<4 where name.frame.minY < 130 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.25))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.45)))
            sleep(1)
        }
        name.tap(); sleep(1)
        XCTAssertEqual(name.value(forKey: "hasKeyboardFocus") as? Bool, true, "시험 준비: 이름 칸으로 옮겨 가지 못했다")
        let seen = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '알아본 모양' AND label CONTAINS '로그인'")).firstMatch
        let ok = seen.waitForExistence(timeout: 5)
        QA.dump(app, "promise-login-left", in: self)
        XCTAssertTrue(ok, "로그인으로 알아보지 못했다. 이름 칸: \(name.value ?? "")")
    }
}
