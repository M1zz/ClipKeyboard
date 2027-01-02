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

    /// 화면의 모든 글(이름 · 값). debugDescription 은 긴 값을 "Section B, Row 12,..." 처럼 줄이므로 티켓 칸에는 쓰지 않는다.
    private func screenText() -> String { app.debugDescription }

    /// 칸 하나의 온전한 값. 빈칸이면 안내 글(placeholder)이 값으로 나오므로 빈 글로 바꾼다.
    private func field(_ label: String, file: StaticString = #filePath, line: UInt = #line) -> String {
        let f = app.textFields[label].firstMatch
        XCTAssertTrue(f.waitForExistence(timeout: 5), "'\(label)' 칸이 없다", file: file, line: line)
        let v = f.value as? String ?? ""
        return v == f.placeholderValue ? "" : v
    }

    /// 날짜 · 시각 고르개의 온전한 값(오후 7:30, 2027. 1. 23. 꼴).
    private func when(_ label: String) -> String {
        app.buttons[label].firstMatch.value as? String ?? ""
    }

    /// 티켓 이름은 이름표가 없는 맨 위 칸이라 안내 글로 찾는다.
    private func ticketTitle(_ placeholder: String) -> String {
        app.textFields.matching(NSPredicate(format: "placeholderValue == %@", placeholder)).firstMatch.value as? String ?? ""
    }

    /// 읽은 칸을 기록으로 남긴다(통과해도 무엇이 채워졌는지 사람이 본다).
    private func noteFields(_ name: String, title: String, date: String, labels: [String]) {
        let lines = ["제목: \(ticketTitle(title))", "날짜: \(when(date))"] + labels.map { "\($0): \(app.textFields[$0].firstMatch.value as? String ?? "없음")" }
        QA.note(name, lines.joined(separator: "\n"), in: self)
    }

    /// 티켓 사진을 고르면 날짜 · 시각 · 좌석이 채워진 화면이 뜨고, 저장하면 다시 켠 뒤에도 좌석이 남는다.
    func testKoreanTicketFillsDateAndSeat() throws {
        start(.ko)
        pickFirstPhoto(add: "단축어 추가", item: "사진 골라서 만들기")
        QA.dump(app, "ticket-ko-read", in: self)
        noteFields("ticket-ko-fields", title: "제목", date: "날짜 및 시간 선택기", labels: ["장소", "좌석", "예매번호"])
        let seat = field("좌석"), date = when("날짜 및 시간 선택기")
        XCTAssertTrue(ticketTitle("제목").contains("별빛정원"), "티켓 이름이 채워지지 않았다")
        XCTAssertTrue(seat.contains("12열") && seat.contains("7번"), "좌석이 채워지지 않았다: \(seat)")
        XCTAssertTrue(date.contains("1월 23일") || date.contains("2027. 1. 23"), "날짜가 채워지지 않았다: \(date)")
        XCTAssertTrue(date.contains("7:30"), "시각이 채워지지 않았다: \(date)")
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
        // 키의 이름이 아니라 입력창에 든 글을 본다(넣은 글은 입력창의 값으로만 나온다).
        let typed = app.staticTexts["입력창"].firstMatch.value as? String ?? ""
        QA.note("ticket-ko-typed", typed, in: self)
        XCTAssertTrue(typed.contains("12열"), "키보드에서 눌렀는데 좌석이 글로 들어가지 않았다. 입력창: \(typed)")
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
        noteFields("ticket-en-fields", title: "Title", date: "Date and Time Picker", labels: ["Place", "Seat", "Booking number"])
        let seat = field("Seat"), date = when("Date and Time Picker")
        let hits = QALocaleCheck.problems(in: app, locale: .en)
        XCTAssertTrue(hits.isEmpty, hits.joined(separator: "\n"))
        XCTAssertTrue(ticketTitle("Title").contains("Starlight Garden"), "티켓 이름이 채워지지 않았다")
        XCTAssertTrue(date.contains("1/23/27") || date.contains("Jan 23") || date.contains("January 23"), "날짜가 채워지지 않았다: \(date)")
        XCTAssertTrue(date.contains("7:30"), "시각이 채워지지 않았다: \(date)")
        XCTAssertTrue(seat.contains("Row 12") && seat.contains("Seat 7"), "좌석이 채워지지 않았다: \(seat)")
        XCTAssertEqual(field("Booking number"), "T2701234567", "예매번호가 사진과 다르다")
    }

    /// 좌석이 "Seat: B12" 로 짧게 적힌 영어 티켓. 그림에는 Feb 13, 2027 8:00 PM.
    func testEnglishTicketWithShortSeat() throws {
        start(.en)
        pickFirstPhoto(add: "Add snippet", item: "New Snippet from Photo Library")
        QA.dump(app, "ticket-en-short", in: self)
        let date = when("Date and Time Picker")
        XCTAssertTrue(ticketTitle("Title").contains("City Jazz Festival"), "시험 준비: 짧은 좌석 티켓 사진이 골라지지 않았다")
        XCTAssertTrue(date.contains("2/13/27") || date.contains("Feb 13"), "날짜가 채워지지 않았다: \(date)")
        XCTAssertEqual(field("Seat"), "B12", "좌석이 채워지지 않았다")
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
        XCTAssertEqual(field("예매번호"), "T2701234567", "예매번호가 사진과 다르다")
    }

    /// 글자와 숫자가 섞인 항공권 예약번호. 그림에는 예약번호 K8F2QZ, 좌석 23A, 2027년 2월 11일 09:40.
    func testFlightTicketKeepsReservationCode() throws {
        start(.ko)
        pickFirstPhoto(add: "단축어 추가", item: "사진 골라서 만들기")
        QA.dump(app, "ticket-flight", in: self)
        noteFields("ticket-flight-fields", title: "제목", date: "날짜 및 시간 선택기", labels: ["장소", "좌석", "예매번호"])
        let date = when("날짜 및 시간 선택기")
        XCTAssertEqual(field("좌석"), "23A", "좌석이 채워지지 않았다")
        XCTAssertTrue(date.contains("2027. 2. 11") || date.contains("2월 11일"), "날짜가 채워지지 않았다: \(date)")
        XCTAssertEqual(field("예매번호"), "K8F2QZ", "예약번호가 채워지지 않았다")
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

    /// 결제 안내의 왼쪽 위 X.
    private func closePaywall() {
        for l in ["닫기", "xmark", "Close", "나중에"] {
            let b = app.buttons[l].firstMatch
            if b.exists && b.isHittable { b.tap(); return }
        }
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
        // 켜자마자 결제 안내가 떠 있으면 닫고 첫 화면으로 나온다(닫을 수 없으면 쓰던 것을 못 쓰게 되는 것).
        let plus = app.buttons["단축어 추가"].firstMatch
        if !plus.isHittable {
            closePaywall(); sleep(2)
            QA.dump(app, "limit-home-closed", in: self)
            XCTAssertTrue(plus.isHittable, "100번 넣은 뒤 켜자마자 뜬 결제 안내를 닫고 첫 화면으로 갈 수 없다")
        }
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
        if !editor {
            closePaywall(); sleep(2)
            QA.dump(app, "limit-create-closed", in: self)
            XCTAssertTrue(plus.isHittable, "새로 만들기에서 뜬 결제 안내를 닫고 첫 화면으로 돌아올 수 없다")
        }
        app.terminate()
        // 만들어 둔 것은 그대로 넣을 수 있다.
        app = QA.makeApp(.ko, paid: false, extra: ["-snippetsTabStyle.v1", "keyboard"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko)
        XCTAssertTrue(key.waitForExistence(timeout: 10)); key.tap(); sleep(1)
        QA.dump(app, "limit-insert-after", in: self)
        let typed = app.descendants(matching: .any).matching(NSPredicate(format: "value BEGINSWITH %@", body)).firstMatch
        XCTAssertTrue(typed.exists, "100번 넣은 뒤 만들어 둔 단축어를 넣을 수 없다")
    }

    /// 100번을 다 쓴 뒤 새로 만들어 저장하면 어떻게 되는지 본다. testAfterHundredInsertsOldSnippetsStillWork 가 남긴 횟수가 필요하다.
    /// 한도는 개수로도 정해질 수 있어 막히는지 여부는 기록만 하고, 막혔으면 나올 수 있는지 · 저장됐으면 정말 남는지를 단언한다.
    func testSavingNewSnippetAfterLimit() throws {
        app = QA.makeApp(.ko, paid: false, extra: ["-snippetsTabStyle.v1", "list"])
        app.launch(); QA.dismissLaunchPrompt(app, .ko); sleep(2)
        let plus = app.buttons["단축어 추가"].firstMatch
        if !plus.isHittable { closePaywall(); sleep(2) }
        let title = "한도뒤 \(QA.tag())"
        QAFlow.openNewShortcut(app)
        let name = app.textFields["키보드에 표시할 이름"]
        name.tap(); name.typeText(title)
        QAFlow.typeBody(app, "한도 뒤에 만든 글")
        app.buttons["저장"].firstMatch.tap(); sleep(3)
        QA.dump(app, "limit-saved", in: self)
        let blocked = !plus.isHittable
        QA.note("limit-save-log", "100번 넣은 뒤 저장: \(blocked ? "막힘" : "저장됨")", in: self)
        if blocked {
            closePaywall(); sleep(2)
            QA.dump(app, "limit-saved-closed", in: self)
            XCTAssertTrue(plus.isHittable || app.buttons["취소"].firstMatch.isHittable, "저장이 막힌 뒤 돌아갈 길이 없다")
        } else {
            app.terminate()
            app = QA.makeApp(.ko, extra: ["-snippetsTabStyle.v1", "list"])
            app.launch(); QA.dismissLaunchPrompt(app, .ko)
            let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
            XCTAssertTrue(QA.scrollTo(card, in: app), "저장된 것처럼 닫혔는데 다시 켠 목록에 없다")
        }
    }
}
