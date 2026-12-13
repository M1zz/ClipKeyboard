//
//  QAFlow.swift
//  ClipKeyboardUITests
//
//  한국어 화면에서 사람이 하는 일을 묶은 것(만들기 등). 문구로 찾으므로 한국어로 연 앱에만 쓴다.
//

import XCTest

enum QAFlow {
    static func bodyField(_ app: XCUIApplication) -> XCUIElement {
        let field = app.textFields["붙여넣을 내용"]
        return field.exists ? field : app.textViews["붙여넣을 내용"]
    }

    /// 내용 칸은 처음 누를 때 한 줄 칸에서 여러 줄 편집기로 바뀔 수 있어, 초점이 잡힐 때까지 다시 누른다.
    static func typeBody(_ app: XCUIApplication, _ text: String) {
        for _ in 0..<4 {
            let b = bodyField(app)
            b.tap()
            usleep(600_000)
            let target = bodyField(app)
            if (target.value(forKey: "hasKeyboardFocus") as? Bool) == true {
                target.typeText(text); return
            }
        }
        bodyField(app).typeText(text)
    }

    static func openNewShortcut(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let add = app.buttons["단축어 추가"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 20), "첫 화면에 + 가 없다", file: file, line: line)
        add.tap()
        let create = app.buttons["새 단축어 만들기"].firstMatch
        if create.waitForExistence(timeout: 5) { create.tap() }
        // 방금 복사한 글이 있으면 그 글로 만들지 먼저 묻는다. 빈 단축어로 시작한다.
        let blank = app.buttons["빈 단축어로 시작"].firstMatch
        if blank.waitForExistence(timeout: 2) { blank.tap() }
        XCTAssertTrue(app.textFields["키보드에 표시할 이름"].waitForExistence(timeout: 15),
                      "새 단축어 화면이 열리지 않았다", file: file, line: line)
    }

    /// 새 단축어를 만들고 저장한다. 저장 뒤 화면이 닫혔는지까지 본다.
    static func createShortcut(_ app: XCUIApplication, title: String, body: String,
                               file: StaticString = #filePath, line: UInt = #line) {
        openNewShortcut(app, file: file, line: line)
        let name = app.textFields["키보드에 표시할 이름"]
        name.tap()
        name.typeText(title)
        typeBody(app, body)
        // 이름을 내용에서 다시 채우는 일이 있어, 저장 직전 이름이 그대로인지 본다.
        let save = app.buttons["저장"].firstMatch
        XCTAssertTrue(save.isEnabled, "저장 단추가 꺼져 있다", file: file, line: line)
        save.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: 10), "저장 뒤에도 만들기 화면이 남아 있다", file: file, line: line)
    }

    static func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 30)
        sleep(2)
        QA.dismissLaunchPrompt(app, .ko)
    }
}
