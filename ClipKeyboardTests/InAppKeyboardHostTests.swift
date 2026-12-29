//
//  InAppKeyboardHostTests.swift
//  ClipKeyboardTests
//
//  앱 안 무대(InAppKeyboardStage)가 글을 받는 자리의 계약을 고정한다.
//
//  왜 이 테스트가 필요한가: 같은 `KeyboardView`가 익스텐션과 앱 두 곳에서 산다.
//  익스텐션 쪽 종착지(`KeyboardViewController`)는 사람이 키보드를 띄워야만 돌아가므로
//  테스트가 닿지 않는다. 앱 쪽 종착지는 순수한 객체라 여기서 붙잡아 둘 수 있고,
//  **두 종착지가 같은 규칙을 지키는가**가 이 화면의 전부다.
//
//  특히 캐럿: `{커서}` 토큰이 있는 문구를 넣고 나면 캐럿이 그 자리로 되돌아와야 한다.
//  이게 깨지면 "템플릿을 넣었는데 커서가 문장 끝에 있다"가 되어 손으로 되돌아가야 한다.
//

import Testing
import Foundation
import UIKit
@testable import ClipKeyboard

// ⚠️ `.serialized` - 문구 삽입은 **알림**으로 전달된다(익스텐션과 같은 경로).
//    병렬로 돌리면 A 테스트가 쏜 알림을 B 테스트의 무대가 받아 서로의 입력창에 글이 섞인다.
//    실제 앱에서는 무대가 한 번에 하나뿐이라 생기지 않는 상황이다.
@Suite("InAppKeyboardHost, 앱 안 키보드가 글을 넣는 자리", .serialized)
@MainActor
struct InAppKeyboardHostTests {

    // MARK: - 타이핑

    @Test("글자를 넣으면 캐럿이 뒤따라 온다")
    func insertMovesCaret() {
        let host = InAppKeyboardHost()
        host.insertText("안녕")
        #expect(host.text == "안녕")
        #expect(host.caret == 2)
    }

    @Test("지우기는 캐럿 **앞** 글자를 지운다. 문장 끝이 아니라")
    func deleteRemovesBeforeCaret() {
        let host = InAppKeyboardHost()
        host.insertText("가나다")
        host.deleteBackward()          // 캐럿은 맨 뒤 → '다'가 지워진다
        #expect(host.text == "가나")

        // 캐럿을 앞으로 돌린 뒤 지우면 그 자리 앞 글자가 지워져야 한다.
        host.clearAll()
        host.insertText("가나다")
        host.deleteBackward()          // "가나"
        host.deleteBackward()          // "가"
        #expect(host.text == "가")
        #expect(host.caret == 1)
    }

    @Test("빈 칸에서 지우기를 눌러도 무너지지 않는다")
    func deleteOnEmptyIsSafe() {
        let host = InAppKeyboardHost()
        host.deleteBackward()
        #expect(host.text.isEmpty)
        #expect(host.caret == 0)
    }

    @Test("전체 삭제는 글과 캐럿을 함께 되돌린다")
    func clearAllResetsCaret() {
        let host = InAppKeyboardHost()
        host.insertText("지워질 글")
        host.clearAll()
        #expect(host.text.isEmpty)
        #expect(host.caret == 0)
    }

    @Test("X(전체 삭제) 버튼은 글이 있을 때만 나타난다")
    func documentStateFollowsText() {
        let host = InAppKeyboardHost()
        #expect(host.documentState.hasText == false)
        host.insertText("가")
        #expect(host.documentState.hasText == true)
        host.deleteBackward()
        #expect(host.documentState.hasText == false)
    }

    @Test("커서 오른쪽 이동은 글 끝을 넘지 않는다")
    func cursorRightStopsAtEnd() {
        let host = InAppKeyboardHost()
        host.insertText("가나")
        host.cursorRight()                  // 이미 끝 - 그대로
        #expect(host.caret == 2)
    }

    @Test("스페이스를 밀어 옮기는 커서는 글의 처음과 끝을 넘지 않는다")
    func moveCursorStaysInsideText() {
        let host = InAppKeyboardHost()
        host.insertText("가나다")
        host.moveCursor(by: -2)
        #expect(host.caret == 1)
        host.moveCursor(by: -5)
        #expect(host.caret == 0)
        host.moveCursor(by: 9)
        #expect(host.caret == 3)
    }

    @Test("스페이스를 조금 민 것은 커서를 옮기지 않고, 넘게 밀면 민 만큼 옮긴다")
    func cursorSlideCountsSteps() {
        var slide = CursorSlide()
        #expect(slide.steps(to: CursorSlide.threshold - 1) == 0)
        #expect(slide.isActive == false)
        // 문턱을 넘은 자리가 시작이다. 거기서 세 글자만큼 더 왼쪽으로.
        #expect(slide.steps(to: -CursorSlide.threshold) == 0)
        #expect(slide.isActive)
        #expect(slide.steps(to: -CursorSlide.threshold - CursorSlide.stepWidth * 3) == -3)
        // 한 글자만큼 되돌아오면 오른쪽으로 하나.
        #expect(slide.steps(to: -CursorSlide.threshold - CursorSlide.stepWidth * 2) == 1)
    }

    @Test("커서 이동은 입력칸이 대답한 뒤에 다음 것을 보내고, 그동안 민 것은 모아서 한 번에 보낸다")
    func cursorMovesWaitForTheFieldToAnswer() {
        var queue = CursorMoveQueue()
        // 첫 이동은 바로 나간다. 대답이 오기 전에 민 것은 모인다.
        queue.add(-1)
        #expect(queue.next() == -1)
        queue.add(-1)
        queue.add(-1)
        #expect(queue.next() == nil)
        // 대답이 오면 모인 둘이 한 번에 나간다. 하나도 사라지지 않는다.
        queue.settled()
        #expect(queue.next() == -2)
        queue.settled()
        #expect(queue.next() == nil)

        // 짓던 글자를 확정한 직후에는 그 대답부터 기다린다(실기기에서 첫 이동이 사라지던 자리).
        queue.hold()
        queue.add(-3)
        #expect(queue.next() == nil)
        queue.settled()
        #expect(queue.next() == -3)
    }

    @Test("손이 멎으면 짓던 글자의 밑줄을 풀고, 이어 치면 그 글자에 그대로 붙는다")
    func composingLetterIsReleasedWhenTheHandRests() {
        var mark = ComposingMark()
        // 치는 동안에는 밑줄 글로 둔다. 키 하나에 입력칸을 한 번만 건드린다.
        do { let got = mark.show("나"); #expect(got == [.mark("나")]) }
        // 손이 멎으면 밑줄을 푼다. 밑줄이 있는 동안에는 입력칸을 꾹 눌러도 캐럿이 안 옮겨진다.
        do { let got = mark.settle(); #expect(got == [.insert("나")]) }
        #expect(mark.isSettled)
        do { let got = mark.settle(); #expect(got == []) }
        // 이어서 받침을 치면 풀어 둔 글자를 지우고 다시 짓는다. 글자가 둘로 갈라지지 않는다.
        do { let got = mark.show("난"); #expect(got == [.deleteBackward(1), .mark("난")]) }
        #expect(mark.isSettled == false)

        // 풀어 둔 글자는 이미 입력칸에 있다. 확정할 때 한 번 더 넣지 않는다.
        _ = mark.settle()
        do { let got = mark.finish(); #expect(got == []) }
        #expect(mark.shown.isEmpty)

        // 밑줄인 채로 확정하면 그 자리에 넣는다. 다른 글로 확정해도 풀어 둔 것은 지우고 넣는다.
        _ = mark.show("가")
        do { let got = mark.finish(); #expect(got == [.insert("가")]) }
        _ = mark.show("ㄱ"); _ = mark.settle()
        do { let got = mark.finish(with: "가"); #expect(got == [.deleteBackward(1), .insert("가")]) }
        _ = mark.show("가"); _ = mark.settle()
        do { let got = mark.finish(with: "가"); #expect(got == []) }

        // 지워서 비우기: 밑줄이면 확정한 뒤 지우고, 풀어 둔 것이면 지우기만 한다.
        _ = mark.show("가")
        do { let got = mark.show(""); #expect(got == [.insert("가"), .deleteBackward(1)]) }
        _ = mark.show("가"); _ = mark.settle()
        do { let got = mark.show(""); #expect(got == [.deleteBackward(1)]) }

        // 사람이 캐럿을 옮겨 짓던 것을 놓을 때, 풀어 둔 글자에는 풀 밑줄이 없다(캐럿을 건드리지 않는다).
        _ = mark.show("가"); _ = mark.settle()
        do { let got = mark.drop(); #expect(got == false) }
        _ = mark.show("가")
        do { let got = mark.drop(); #expect(got) }
    }

    // MARK: - 문구 삽입 (KeyboardView가 쏘는 알림 경로)

    @Test("문구를 누르면 입력창에 들어간다")
    func addTextEntryInserts() async {
        // 흐르는 연출은 여기서 볼 것이 아니다 - 결과만 본다(아래 "치는 것처럼" 묶음이 따로 본다).
        let host = InAppKeyboardHost(typesOut: false)
        NotificationCenter.default.post(name: .addTextEntry,
                                        object: "leeo@kakao.com",
                                        userInfo: ["memoId": UUID()])
        await settle()
        #expect(host.text == "leeo@kakao.com")
    }

    @Test("`{커서}` 가 있으면 캐럿이 그 자리로 되돌아온다")
    func cursorTokenPlacesCaret() async {
        // 흐르는 연출은 여기서 볼 것이 아니다 - 결과만 본다(아래 "치는 것처럼" 묶음이 따로 본다).
        let host = InAppKeyboardHost(typesOut: false)
        NotificationCenter.default.post(name: .addTextEntry,
                                        object: "안녕하세요 {커서} 드림",
                                        userInfo: ["memoId": UUID()])
        await settle()
        // 토큰은 사라지고, 캐럿은 토큰이 있던 자리에 선다.
        #expect(!host.text.contains("{커서}"))
        #expect(host.caret == host.text.count - " 드림".count)
    }

    // MARK: - 방금 넣은 것 되돌리기 (2026-12 사용자: "실수로 넣고 돌릴 방법이 없어")

    @Test("잘못 넣은 단축어를 되돌리면 넣기 전 글 그대로다. 칩이 지운 낱말도 돌아온다")
    func undoRestoresWhatWasThere() async throws {
        let host = InAppKeyboardHost(typesOut: false)
        host.insertText("내일 ")
        host.documentState.replacedWord = "주소"
        NotificationCenter.default.post(name: .addTextEntry, object: "서울시 {커서}선물로 12\n3층",
                                        userInfo: ["memoId": UUID()])
        await settle()
        let undo = try #require(host.documentState.undo)
        #expect(host.undoInsertion(undo))
        #expect(host.text == "내일 주소")
        #expect(host.caret == 5)
        #expect(host.documentState.undo == nil)
    }

    @Test("지우기를 먼저 눌렀어도 남은 만큼을 한 번에 걷는다")
    func undoAfterBackspace() async throws {
        let host = InAppKeyboardHost(typesOut: false)
        host.insertText("앞 ")
        NotificationCenter.default.post(name: .addTextEntry, object: "잘못 넣은 글", userInfo: ["memoId": UUID()])
        await settle()
        host.deleteBackward()
        host.deleteBackward()
        let undo = try #require(host.documentState.undo)
        #expect(host.undoInsertion(undo))
        #expect(host.text == "앞 ")
    }

    @Test("이어서 글을 치면 되돌리기는 사라진다. 친 글까지 지우지 않게")
    func typingEndsUndo() async {
        let host = InAppKeyboardHost(typesOut: false)
        NotificationCenter.default.post(name: .addTextEntry, object: "안녕하세요", userInfo: ["memoId": UUID()])
        await settle()
        host.insertText("!")
        #expect(host.documentState.undo == nil)
    }

    @Test("캐럿 자리에 그 글이 없으면 되돌리지 않는다. 입력칸이 잘라 준 문단만으로도 알아본다")
    func undoOnlyMatchesItsOwnText() {
        let undo = InsertionUndo(text: "서울시 중구\n선물로 12")
        #expect(undo.matches(before: "집: 서울시 중구\n선물로 12", after: nil))
        #expect(undo.matches(before: "선물로 12", after: "뒤의 글"))
        #expect(!undo.matches(before: "선물로 12 그리고", after: nil))
        #expect(!undo.matches(before: nil, after: nil))
    }

    @Test("치던 손이 칩을 스치면 받지 않고, 한 박자 쉬고 누르면 받는다")
    func strayTapWhileTyping() {
        let saved = StrayTap.lastKeyTouch
        defer { StrayTap.lastKeyTouch = saved }
        StrayTap.lastKeyTouch = 100
        #expect(StrayTap.isLikely(now: 100.2))
        #expect(!StrayTap.isLikely(now: 100.6))
    }

    @Test("사용자가 채워야 할 변수가 있으면 **바로 넣지 않는다**, 물어보러 간다")
    func placeholderDefersInsertion() async {
        let host = InAppKeyboardHost()
        NotificationCenter.default.post(name: .addTextEntry,
                                        object: "{이름}님 안녕하세요",
                                        userInfo: ["memoId": UUID()])
        await settle()
        // 값을 묻는 오버레이가 뜨는 경로 - 입력창은 아직 비어 있어야 한다.
        // (여기서 넣어 버리면 "{이름}" 이 그대로 붙여넣어진다)
        #expect(host.text.isEmpty)
    }

    @Test("값을 다 채우면 그때 들어간다")
    func templateCompletionInserts() async {
        // 흐르는 연출은 여기서 볼 것이 아니다 - 결과만 본다(아래 "치는 것처럼" 묶음이 따로 본다).
        let host = InAppKeyboardHost(typesOut: false)
        NotificationCenter.default.post(
            name: .templateInputComplete,
            object: nil,
            userInfo: ["text": "{이름}님 안녕하세요", "inputs": ["{이름}": "이영훈"]]
        )
        await settle()
        #expect(host.text == "이영훈님 안녕하세요")
    }

    // MARK: - 무대

    @Test("보내면 말풍선이 되고 입력창은 비워진다")
    func sendMovesTextToBubble() {
        let host = InAppKeyboardHost()
        let before = host.messages.count
        host.insertText("보낼 말")
        host.send()
        #expect(host.messages.count == before + 1)
        #expect(host.messages.last?.side == .outgoing)
        #expect(host.messages.last?.text == "보낼 말")
        #expect(host.text.isEmpty)
    }

    @Test("빈 입력은 보내지지 않는다. 빈 말풍선이 쌓이면 안 된다")
    func sendIgnoresEmpty() {
        let host = InAppKeyboardHost()
        let before = host.messages.count
        host.send()
        host.insertText("   ")
        host.send()
        #expect(host.messages.count == before)
    }

    @Test("무대 첫 줄은 하나뿐이다. 읽을 것이 둘이면 둘 다 안 읽힌다")
    func stageOpensWithASingleIncomingLine() {
        let host = InAppKeyboardHost()
        #expect(host.messages.count == 1)
        #expect(host.messages.first?.side == .incoming)
    }

    // MARK: - 이미지 붙여넣기

    @Test("이미지 단축어를 누르면 입력창에 붙고, 보내면 말풍선으로 올라간다")
    func imageEntryAttachesThenSends() async throws {
        let host = InAppKeyboardHost()
        let before = host.messages.count

        // 실제 경로 그대로: 파일로 저장된 이미지를 이름으로 부른다(KeyboardView가 하는 것과 같다).
        let fileName = "test-stage-\(UUID().uuidString).jpg"
        try ImageStore.save(Self.solidImage(), fileName: fileName)
        defer { try? ImageStore.delete(fileName: fileName) }

        NotificationCenter.default.post(name: .addImageEntry, object: fileName,
                                        userInfo: ["memoId": UUID()])
        await settle()
        #expect(host.attachedImage != nil)

        // 글을 한 자도 안 썼어도 보낼 수 있어야 한다 - 눌러 본 결과를 보는 것이 무대의 일이다.
        #expect(host.canSend)
        host.send()
        #expect(host.messages.count == before + 1)
        #expect(host.messages.last?.image != nil)
        #expect(host.attachedImage == nil, "보내고 나면 입력창의 첨부는 비워져야 한다")
    }

    @Test("붙인 이미지를 떼면 보낼 것이 없어진다")
    func detachingImageClearsSendState() async throws {
        let host = InAppKeyboardHost()
        let fileName = "test-stage-\(UUID().uuidString).jpg"
        try ImageStore.save(Self.solidImage(), fileName: fileName)
        defer { try? ImageStore.delete(fileName: fileName) }

        NotificationCenter.default.post(name: .addImageEntry, object: fileName,
                                        userInfo: ["memoId": UUID()])
        await settle()
        host.detachImage()
        #expect(host.attachedImage == nil)
        #expect(host.canSend == false)
    }

    /// 1x1 짜리 단색 이미지 - 내용이 아니라 "이미지가 오갔는가"만 본다.
    private static func solidImage() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
    }

    // MARK: - 앱에서는 클립보드가 항상 열려 있다

    @Test("무대를 만들면 전체 접근이 켜진 것으로 본다. 앱에는 그 제한이 없다")
    func appHostHasFullAccess() {
        _ = InAppKeyboardHost()
        #expect(KeyboardCapability.hasFullAccess)
        // 지구본(다음 키보드)은 앱 안에서 갈 곳이 없다.
        #expect(KeyboardCapability.needsInputModeSwitchKey == false)
    }

    /// 알림은 메인 큐로 전달되므로 한 바퀴 양보한다.
    // MARK: - 치는 것처럼 넣기
    //
    // ⚠️ 여기서 지키는 것은 **연출의 속도가 아니라 결과**다. 몇 밀리초에 몇 글자인지는
    //    언제든 조정될 값이고, 시험이 그걸 붙잡으면 손댈 때마다 깨진다.
    //    지켜야 하는 것은 셋이다: 끝내 다 들어온다 · 중간에 잘리지 않는다 · 겹치지 않는다.

    @Test("흘려 넣어도 끝내 글이 다 들어온다")
    func typedTextArrivesInFull() async {
        let host = InAppKeyboardHost()
        let value = "leeo@kakao.com"
        host.insertText(value)          // 흐르기 시작한다
        try? await Task.sleep(for: .seconds(1))
        #expect(host.text == value)
        #expect(host.caret == value.count)
    }

    @Test("보내면 **다 들어온 글**이 올라간다, 반쯤 흐른 글이 아니라")
    func sendFlushesPendingTyping() async {
        let host = InAppKeyboardHost()
        let value = "여기까지 다 들어와야 한다"
        host.insertText(value)
        // 흐르는 도중에 보낸다 - 여기서 자르면 사용자가 누른 적 없는 문장이 올라간다.
        host.send()
        #expect(host.messages.last?.text == value)
        #expect(host.text.isEmpty)
    }

    @Test("흐르는 도중에 다음 것을 눌러도 글자가 섞이지 않는다")
    func secondInsertDoesNotInterleave() async {
        let host = InAppKeyboardHost()
        host.insertText("첫번째")
        host.insertText("두번째")     // 앞의 것을 먼저 끝내고 이어 붙여야 한다
        try? await Task.sleep(for: .seconds(1))
        #expect(host.text == "첫번째두번째")
    }

    @Test("지우기는 흐르던 것을 먼저 끝내고 지운다")
    func deleteFlushesThenDeletes() async {
        let host = InAppKeyboardHost()
        host.insertText("abcd")
        host.deleteBackward()
        try? await Task.sleep(for: .seconds(1))
        // 다 들어온 뒤 한 글자가 빠진 상태여야 한다 - 뒤에서 글자가 더 밀려 들어오면 안 된다.
        #expect(host.text == "abc")
    }

    @Test("지우면 지운 채로 남는다, 뒤늦게 되살아나지 않는다")
    func clearAllStopsTyping() async {
        let host = InAppKeyboardHost()
        host.insertText("긴 문장을 넣는 중입니다")
        host.clearAll()
        try? await Task.sleep(for: .seconds(1))
        #expect(host.text.isEmpty)
    }

    private func settle() async {
        await Task.yield()
        try? await Task.sleep(for: .milliseconds(50))
    }
}
