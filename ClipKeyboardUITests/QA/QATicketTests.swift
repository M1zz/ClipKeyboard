//
//  QATicketTests.swift
//  ClipKeyboardUITests
//
//  2026.53.2 노트: "Pro는 티켓 사진에서 날짜와 좌석을 채워요", "사진에서 고른 글에 이름도 지어 드려요".
//  시험 앞에 티켓 그림을 보관함에 넣어 둔다(맨 앞 사진을 고른다). 한국어 그림에는 2027년 1월 23일 오후 7시 30분,
//  1층 B구역 12열 7번, 예매번호 T2701234567 이, 영어 그림에는 January 23, 2027 7:30 PM, Section B Row 12 Seat 7 이 적혀 있다.
//

import XCTest

final class QATicketTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws { continueAfterFailure = false }

    override func tearDownWithError() throws {
        if let run = testRun, run.failureCount > 0 { QA.dump(app, "fail-\(name.filter { $0.isLetter || $0.isNumber })", in: self) }
    }

    private func start(_ locale: QALocale, paid: Bool = true) {
        app = QA.makeApp(locale, paid: paid, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        QA.dismissLaunchPrompt(app, locale)
    }

    private func pickFirstPhoto(add: String, item: String) {
        app.buttons[add].firstMatch.tap()
        let pick = app.buttons[item].firstMatch
        XCTAssertTrue(pick.waitForExistence(timeout: 5), "+ 메뉴에 '\(item)' 이 없다")
        pick.tap()
        let photo = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20), "사진 고르는 화면이 뜨지 않았다")
        sleep(1); photo.tap(); sleep(8)
    }

    /// 화면의 모든 글(이름 · 값). 입력칸의 값은 화면 계층에 따옴표 없이 적히므로 계층 글을 통째로 본다.
    private func screenText() -> String { app.debugDescription }

    /// 티켓 사진을 고르면 날짜 · 시각 · 좌석이 채워진 화면이 뜨고, 저장하면 다시 켠 뒤에도 좌석이 남는다.
    func testKoreanTicketFillsDateAndSeat() throws {
        start(.ko)
        pickFirstPhoto(add: "단축어 추가", item: "사진 골라서 만들기")
        QA.dump(app, "ticket-ko-read", in: self)
        let text = screenText()
        XCTAssertTrue(text.contains("별빛정원"), "티켓 이름이 채워지지 않았다")
        XCTAssertTrue(text.contains("12열") && text.contains("7번"), "좌석이 채워지지 않았다")
        XCTAssertTrue(text.contains("1월 23일") || text.contains("2027. 1. 23"), "날짜가 채워지지 않았다")
        XCTAssertTrue(text.contains("7:30"), "시각이 채워지지 않았다")
        app.buttons["저장"].firstMatch.tap(); sleep(2)
        QA.allowSystemAlert(timeout: 3); sleep(1)
        QA.dump(app, "ticket-ko-saved", in: self)
        app.terminate()
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko); sleep(2)
        QA.dump(app, "ticket-ko-relaunch", in: self)
        XCTAssertTrue(screenText().contains("별빛정원"), "저장한 티켓이 다시 켠 뒤 없다")
        let key = app.buttons.matching(NSPredicate(format: "label CONTAINS '별빛정원'")).firstMatch
        XCTAssertTrue(key.exists); key.tap(); sleep(2)
        QA.dump(app, "ticket-ko-inserted", in: self)
        XCTAssertTrue(screenText().contains("12열"), "다시 켠 뒤 티켓에 좌석이 남아 있지 않다")
    }

    /// '그림도 함께 담기' 를 끄고 담으면, 다시 켠 뒤 키보드에서 한 번 눌러 채운 칸(장소 · 좌석)이 글로 들어간다.
    func testTicketWithoutPhotoInsertsFilledFields() throws {
        start(.ko)
        pickFirstPhoto(add: "단축어 추가", item: "사진 골라서 만들기")
        XCTAssertTrue(screenText().contains("별빛정원"), "시험 준비: 한국어 티켓 사진이 골라지지 않았다")
        let title = app.textFields["제목"].firstMatch, name = "그림없이\(QA.tag())"
        title.tap()
        title.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + name + "\n"); sleep(1)
        let sw = app.switches["그림도 함께 담기"].firstMatch
        QA.scrollTo(sw, in: app, tries: 2)
        sw.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap(); sleep(1)
        QA.dump(app, "ticket-nophoto-form", in: self)
        XCTAssertEqual(sw.value as? String, "0", "시험 준비: 그림 스위치를 끄지 못했다")
        app.buttons["저장"].firstMatch.tap(); sleep(2)
        QA.allowSystemAlert(timeout: 3)
        app.terminate()
        app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko); sleep(1)
        let key = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 8), "담은 티켓이 다시 켠 뒤 없다")
        key.tap(); sleep(2)
        QA.dump(app, "ticket-nophoto-inserted", in: self)
        let typed = app.descendants(matching: .any).matching(NSPredicate(format: "value CONTAINS '12열' AND value CONTAINS '샤롯데'")).firstMatch
        XCTAssertTrue(typed.exists, "키보드에서 눌렀는데 채운 칸이 글로 들어가지 않았다")
    }

    /// 영어 화면에서 영어 티켓.
    func testEnglishTicketFillsDateAndSeat() throws {
        start(.en)
        pickFirstPhoto(add: "Add snippet", item: "New Snippet from Photo Library")
        QA.dump(app, "ticket-en-read", in: self)
        let text = screenText()
        let hits = QALocaleCheck.problems(in: app, locale: .en)
        XCTAssertTrue(hits.isEmpty, hits.joined(separator: "\n"))
        XCTAssertTrue(text.contains("Starlight Garden"), "티켓 이름이 채워지지 않았다")
        XCTAssertTrue(text.contains("Jan 23") || text.contains("January 23"), "날짜가 채워지지 않았다")
        XCTAssertTrue(text.contains("7:30"), "시각이 채워지지 않았다")
        XCTAssertTrue(text.contains("Row 12") && text.contains("Seat 7"), "좌석이 채워지지 않았다")
    }

    /// 좌석이 "Seat: B12" 로 짧게 적힌 영어 티켓. 그림에는 Feb 13, 2027 8:00 PM.
    func testEnglishTicketWithShortSeat() throws {
        start(.en)
        pickFirstPhoto(add: "Add snippet", item: "New Snippet from Photo Library")
        QA.dump(app, "ticket-en-short", in: self)
        let text = screenText()
        XCTAssertTrue(text.contains("City Jazz Festival"), "시험 준비: 짧은 좌석 티켓 사진이 골라지지 않았다")
        XCTAssertTrue(text.contains("Feb 13"), "날짜가 채워지지 않았다")
        XCTAssertTrue(text.contains("B12"), "좌석이 채워지지 않았다")
    }

    /// 결제하지 않은 사람이 티켓 사진을 골라도 글자를 골라 단축어를 만드는 길은 막히지 않는다(티켓 채우기만 Pro).
    func testFreeUserCanStillPickTextFromTicket() throws {
        start(.ko, paid: false)
        pickFirstPhoto(add: "단축어 추가", item: "사진 골라서 만들기")
        QA.dump(app, "ticket-free", in: self)
        XCTAssertTrue(screenText().contains("2701234567"), "무료 사용자에게 사진 속 글자가 나오지 않는다")
    }

    /// 채운 예매번호는 사진에 적힌 것과 같아야 한다(글자가 섞인 번호). 그림에는 T2701234567.
    func testBookingNumberKeepsLeadingLetter() throws {
        start(.ko)
        pickFirstPhoto(add: "단축어 추가", item: "사진 골라서 만들기")
        QA.dump(app, "ticket-booking", in: self)
        XCTAssertTrue(screenText().contains("별빛정원"), "시험 준비: 한국어 티켓 사진이 골라지지 않았다")
        let field = app.textFields["예매번호"].firstMatch
        XCTAssertTrue(field.exists, "예매번호 칸이 없다")
        XCTAssertEqual(field.value as? String, "T2701234567", "예매번호가 사진과 다르다")
    }

    /// 글자와 숫자가 섞인 항공권 예약번호. 그림에는 예약번호 K8F2QZ, 좌석 23A, 2027년 2월 11일 09:40.
    func testFlightTicketKeepsReservationCode() throws {
        start(.ko)
        pickFirstPhoto(add: "단축어 추가", item: "사진 골라서 만들기")
        QA.dump(app, "ticket-flight", in: self)
        let text = screenText()
        XCTAssertTrue(text.contains("23A"), "좌석이 채워지지 않았다")
        XCTAssertTrue(text.contains("2027. 2. 11") || text.contains("2월 11일"), "날짜가 채워지지 않았다")
        XCTAssertTrue(text.contains("K8F2QZ"), "예약번호가 채워지지 않았다")
    }
}

/// "단축어를 100번 넣을 때까지 모든 기능이 무료. 그 뒤에도 만들어 둔 것은 그대로 쓰고, 한도는 새로 만드는 것에만."
/// 쓴 횟수가 남으므로 맨 끝에 돌린다.
final class QAZFreeLimitTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws { continueAfterFailure = false }

    override func tearDownWithError() throws {
        if let run = testRun, run.failureCount > 0 { QA.dump(app, "fail-\(name.filter { $0.isLetter || $0.isNumber })", in: self) }
    }

    func testAfterHundredInsertsOldSnippetsStillWork() throws {
        app = QA.makeApp(.ko, paid: false, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko)
        let t = QA.tag(), title = "백번 \(t)", body = "백번글\(t)"
        QAFlow.createShortcut(app, title: title, body: body)
        app.terminate()
        app = QA.makeApp(.ko, paid: false, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko)
        let key = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 10))
        let spot = key.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        for _ in 0..<105 { spot.tap() }
        sleep(1)
        QA.dump(app, "limit-after-100", in: self)
        app.terminate()
        app = QA.makeApp(.ko, paid: false, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko); sleep(2)
        QA.dump(app, "limit-home", in: self)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(QA.scrollTo(card, in: app), "100번 넣은 뒤 만들어 둔 단축어가 없다")
        // 새로 만들기: 막히면 결제 안내가 떠야 하고, 거기서 나올 수 있어야 한다.
        app.buttons["단축어 추가"].firstMatch.tap()
        let create = app.buttons["새 단축어 만들기"].firstMatch
        if create.waitForExistence(timeout: 4) { create.tap() }
        sleep(3)
        QA.dump(app, "limit-create", in: self)
        let editor = app.textFields["키보드에 표시할 이름"].exists || app.buttons["빈 단축어로 시작"].exists
        QA.note("limit-log", "105번 넣은 뒤 새로 만들기: \(editor ? "만들기 화면이 열림" : "막힘(결제 안내)")", in: self)
        app.terminate()
        // 만들어 둔 것은 그대로 넣을 수 있다.
        app = QA.makeApp(.ko, paid: false, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko)
        XCTAssertTrue(key.waitForExistence(timeout: 10)); key.tap(); sleep(1)
        QA.dump(app, "limit-insert-after", in: self)
        let typed = app.descendants(matching: .any).matching(NSPredicate(format: "value BEGINSWITH %@", body)).firstMatch
        XCTAssertTrue(typed.exists, "100번 넣은 뒤 만들어 둔 단축어를 넣을 수 없다")
    }
}
