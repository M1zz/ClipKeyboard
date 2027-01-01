//
//  BasicScenarioTests.swift
//  ClipKeyboardTests
//
//  **기본 사용 시나리오가 처음부터 끝까지 도는지** 본다. 부품 하나가 아니라 이어진 길이다.
//
//    앱에서 단축어를 만든다 → 키보드 목록에 실린다 → 키보드에서 누르면 입력칸에 들어간다
//    → 앱 목록에 쓴 횟수가 오른다 → 고치면 키보드도 새 값을 넣는다 → 지우면 키보드에서도 사라진다
//    그리고 템플릿 · 스택 · 보안 · 복사한 것 저장이 같은 길을 끝까지 가는지.
//
//  ⚠️ 여기 있는 시험 이름은 docs/engineering/USER_JOURNEYS.md 의 표에 걸려 있다.
//     이름을 바꾸거나 지우면 scripts/check_journeys.sh 가 커밋을 막는다.
//
//  왜 필요한가: 부품 시험(저장소 · 분류 · 템플릿 치환 · 키보드 입력칸)은 각자 통과하는데,
//  그 사이의 이음매(같은 App Group 파일을 보는가, 같은 id 로 쓴 횟수를 올리는가, 알림 이름이
//  맞는가)가 끊기면 사용자는 "키보드에 아무것도 안 나와요"를 겪는다. 이 파일은 그 이음매만 본다.
//
//  무엇을 진짜로 쓰나:
//   - 만들기 · 고치기: `MemoAddViewModel.saveMemo` (저장 화면이 부르는 그대로)
//   - 키보드 목록: `KeyboardMemoFeed` (익스텐션과 앱 무대가 같이 쓰는 정렬)
//   - 키보드에서 누르기: `.addTextEntry` 알림 → `InAppKeyboardHost`
//     (`KeyboardView.insertMemo` 가 쏘는 알림을 `KeyboardViewController` 와 같은 순서로 받는 곳.
//      진짜 익스텐션은 키보드를 띄워야만 돌아서 시험이 닿지 않는다)
//   - 앱 목록: `ClipKeyboardListViewModel`
//   - 저장: 시뮬레이터의 실제 App Group 파일. 가짜 저장소를 쓰지 않는다
//

import XCTest
import UserNotifications
import SwiftUI
import UniformTypeIdentifiers
import LeeoKit
@testable import ClipKeyboard

@MainActor
final class BasicScenarioTests: XCTestCase {

    private var groupDefaults: UserDefaults? { AppGroup.defaults }

    override func setUp() {
        super.setUp()
        try? MemoStore.shared.save(memos: [], type: .memo, recordHistory: false)
        // 손으로 정한 순서가 남아 있으면 키보드 정렬 시험이 그 순서를 본다.
        groupDefaults?.removeObject(forKey: DefaultsKey.memoManualOrderActiveV1)
        groupDefaults?.removeObject(forKey: DefaultsKey.memoManualOrderV1)
    }

    override func tearDown() {
        try? MemoStore.shared.save(memos: [], type: .memo, recordHistory: false)
        clipMemos = []
        super.tearDown()
    }

    // MARK: - 시나리오 1: 만들고, 키보드에서 쓰고, 고치고, 지운다

    func test_만든_단축어를_키보드에서_쓰고_고치고_지운다() async throws {
        // 1. 앱에서 만든다 (화면은 "저장됨" 을 1초 보여 준 뒤 닫힌다)
        let closed = expectation(description: "저장하면 저장 화면이 닫혀야 한다")
        let add = makeAddViewModel()
        add.keyword = "회사 메일"
        add.value = "leeo@kakao.com"
        add.saveMemo { closed.fulfill() }

        await fulfillment(of: [closed], timeout: 3)
        let saved = try XCTUnwrap(stored(titled: "회사 메일"), "저장한 단축어가 파일에 있어야 한다")
        XCTAssertEqual(saved.value, "leeo@kakao.com")
        XCTAssertEqual(saved.clipCount, 0)

        // 2. 키보드 목록에 실린다
        XCTAssertEqual(KeyboardMemoFeed.reload(), 1)
        XCTAssertEqual(clipMemos.first?.id, saved.id, "키보드가 앱과 같은 파일을 봐야 한다")

        // 3. 키보드에서 누르면 입력칸에 들어간다
        let host = InAppKeyboardHost(typesOut: false)
        tapOnKeyboard(clipMemos[0])
        await settle()
        XCTAssertEqual(host.text, "leeo@kakao.com")

        // 4. 앱 목록에 쓴 횟수가 오른다
        let list = ClipKeyboardListViewModel()
        list.loadMemos()
        let used = try XCTUnwrap(list.memos.first { $0.id == saved.id })
        XCTAssertEqual(used.clipCount, 1, "키보드에서 쓴 것이 앱 목록에 보여야 한다")
        XCTAssertNotNil(used.lastUsedAt)

        // 5. 앱에서 고치면 키보드는 새 값을 넣는다 (새 단축어가 생기지 않는다)
        let edit = makeAddViewModel(editing: used)
        edit.value = "leeo@company.com"
        edit.saveMemo {}

        XCTAssertEqual(try MemoStore.shared.load(type: .memo).count, 1, "고치기가 새 단축어를 만들면 안 된다")
        KeyboardMemoFeed.reload()
        XCTAssertEqual(clipMemos.first?.id, saved.id, "고쳐도 같은 단축어여야 한다(쓴 횟수 · 순서가 이어진다)")

        host.clearAll()
        tapOnKeyboard(clipMemos[0])
        await settle()
        XCTAssertEqual(host.text, "leeo@company.com")
        XCTAssertEqual(stored(titled: "회사 메일")?.clipCount, 2, "고친 뒤에도 쓴 횟수가 이어져야 한다")

        // 6. 앱에서 지우면 키보드에서도 사라진다
        list.loadMemos()
        let index = try XCTUnwrap(list.memos.firstIndex { $0.id == saved.id })
        list.deleteMemo(at: IndexSet(integer: index))

        XCTAssertEqual(KeyboardMemoFeed.reload(), 0, "지운 단축어가 키보드에 남으면 안 된다")
        host.stop()
    }

    // MARK: - 시나리오 1-1: 쓰면 지우기 - 교환 코드는 윗줄부터 하나씩 나가고, 다 쓰면 "다 씀" 으로 남아 되살린다

    func test_쓰면_지우기_단축어는_윗줄부터_하나씩_나가고_다_쓰면_다_씀으로_남아_되살린다() async throws {
        // 1. 코드 두 개를 줄바꿈으로 넣고 쓰면 지우기를 켠다
        let add = makeAddViewModel()
        add.keyword = "교환 코드"
        add.value = "AAAA-1111\n\n BBBB-2222 \nCCCC-3333"
        add.consumesOnUse = true
        add.saveMemo {}

        let saved = try XCTUnwrap(stored(titled: "교환 코드"))
        XCTAssertTrue(saved.consumesOnUse)
        XCTAssertEqual(saved.remainingUses, 3, "빈 줄은 세지 않는다")
        XCTAssertEqual(KeyboardMemoFeed.reload(), 1)

        // 2. 키보드에서 누르면 첫 줄 하나만 들어가고, 그 줄은 지워진다
        let host = InAppKeyboardHost(typesOut: false)
        tapOnKeyboard(clipMemos[0])
        await settle()
        XCTAssertEqual(host.text, "AAAA-1111", "윗줄 하나만 들어가야 한다. 코드 전부가 나가면 안 된다")

        let afterOne = try XCTUnwrap(stored(titled: "교환 코드"), "두 줄 남았으니 아직 있어야 한다")
        XCTAssertEqual(afterOne.value, "BBBB-2222\nCCCC-3333", "나간 줄은 지워지고 공백도 걷혀야 한다")
        XCTAssertEqual(afterOne.clipCount, 1, "쓴 횟수는 그대로 센다")
        XCTAssertEqual(afterOne.remainingUses, 2)

        // 3. Siri 로 복사해 준 것도 준 것이다 - 그 줄도 지워진다
        XCTAssertEqual(ClipMemoCopier.copy(saved.id), "교환 코드")
        let afterSiri = try XCTUnwrap(stored(titled: "교환 코드"))
        XCTAssertEqual(afterSiri.value, "CCCC-3333", "Siri 가 복사한 코드가 남아 있으면 같은 코드가 두 사람에게 간다")

        // 4. 마지막 줄을 써도 단축어는 "다 씀" 으로 남는다. 나간 줄은 쓴 줄에 차례로 쌓인다
        host.clearAll()
        KeyboardMemoFeed.reload()
        tapOnKeyboard(clipMemos[0])
        await settle()
        XCTAssertEqual(host.text, "CCCC-3333")
        let usedUp = try XCTUnwrap(stored(titled: "교환 코드"), "다 써도 남아야 되살릴 수 있다")
        XCTAssertTrue(usedUp.isUsedUp)
        XCTAssertEqual(usedUp.remainingUses, 0)
        XCTAssertEqual(usedUp.usedLines, "AAAA-1111\nBBBB-2222\nCCCC-3333")
        XCTAssertNil(MemoStore.consumed(usedUp), "다 쓴 것은 더 뺄 줄이 없다")
        XCTAssertTrue(TypedShortcut.picks(for: "교환 코드", memos: [usedUp], replacements: []).isEmpty,
                      "다 쓴 단축어가 띠에 서면 빈 글이 들어간다")
        host.stop()

        // 5. 편집에서 잘못 쓴 줄 하나(BBBB)를 되살리면 다음에 가장 먼저 나간다
        let edit = makeAddViewModel(editing: usedUp)
        XCTAssertEqual(edit.usedLines, ["AAAA-1111", "BBBB-2222", "CCCC-3333"])
        edit.restoreUsedLine(at: 1)
        XCTAssertEqual(edit.value, "BBBB-2222")
        edit.saveMemo {}
        let restored = try XCTUnwrap(stored(titled: "교환 코드"))
        XCTAssertEqual(restored.remainingUses, 1)
        XCTAssertEqual(restored.usedLines, "AAAA-1111\nCCCC-3333", "되살리지 않은 줄은 쓴 줄로 남는다(쿠폰이 두 번 안 나가게)")

        // 6. 모두 되살리면 처음 넣었던 차례로 돌아온다
        let again = makeAddViewModel(editing: restored)
        again.restoreAllUsedLines()
        XCTAssertEqual(again.value, "AAAA-1111\nCCCC-3333\nBBBB-2222")
        XCTAssertTrue(again.usedLines.isEmpty)
    }

    func test_잠근_쓰면_지우기_단축어도_한_줄씩_풀어_넣고_파일에는_평문이_없다() async throws {
        let add = makeAddViewModel()
        add.keyword = "선물 코드"
        add.value = "GIFT-0001\nGIFT-0002"
        add.isSecure = true
        add.consumesOnUse = true
        add.saveMemo {}

        let saved = try XCTUnwrap(stored(titled: "선물 코드"))
        XCTAssertTrue(SecureMemoCrypto.isEncrypted(saved.value))
        XCTAssertFalse(rawMemoFile().contains("GIFT-000"), "파일 어디에도 평문이 있으면 안 된다")
        XCTAssertEqual(saved.remainingUses, 2, "잠근 것도 풀어서 센다")

        // 키보드는 PIN 뒤 푼 값의 윗줄 하나를 쏜다(`KeyboardView.insertMemo`)
        let host = InAppKeyboardHost(typesOut: false)
        let opened = try XCTUnwrap(SecureMemoCrypto.decrypt(saved.value))
        NotificationCenter.default.post(name: .addTextEntry, object: saved.textToUse(plain: opened), userInfo: ["memoId": saved.id])
        await settle()
        XCTAssertEqual(host.text, "GIFT-0001")

        let afterOne = try XCTUnwrap(stored(titled: "선물 코드"))
        XCTAssertTrue(SecureMemoCrypto.isEncrypted(afterOne.value), "지운 뒤에도 잠겨 있어야 한다")
        XCTAssertEqual(SecureMemoCrypto.decrypt(afterOne.value), "GIFT-0002")
        XCTAssertFalse(rawMemoFile().contains("GIFT-000"))
        XCTAssertEqual(afterOne.remainingUses, 1)
        XCTAssertTrue(afterOne.usedLines.map(SecureMemoCrypto.isEncrypted) ?? false, "쓴 줄도 잠겨 있어야 한다")
        host.stop()
    }

    // MARK: - 시나리오 1-2: 앱에는 고치러 들어온다 - 설정에서 뒤집으면 누르면 메뉴, 꾹 누르면 복사

    func test_Siri로_단축어_값을_물으면_글로_돌려주고_보안_단축어는_내주지_않는다() throws {
        let add = makeAddViewModel()
        add.keyword = "계좌번호"
        add.value = "국민 123-456-789"
        add.saveMemo {}
        let secure = makeAddViewModel()
        secure.keyword = "카드 비밀번호"
        secure.value = "1234"
        secure.isSecure = true
        secure.saveMemo {}

        let account = try XCTUnwrap(stored(titled: "계좌번호"))
        let taken = try XCTUnwrap(ClipMemoCopier.take(account.id), "보통 단축어는 Siri 가 값을 말해 줄 수 있어야 한다")
        XCTAssertEqual(taken.title, "계좌번호")
        XCTAssertEqual(taken.text, "국민 123-456-789", "다음 동작(메시지 보내기)에 그대로 넘어갈 값")

        let card = try XCTUnwrap(stored(titled: "카드 비밀번호"))
        XCTAssertNil(ClipMemoCopier.take(card.id), "보안 단축어는 음성 · 단축어로 새면 안 된다")
    }

    func test_설정에서_뒤집으면_카드를_누르면_메뉴가_열리고_꾹_눌러야_복사된다() {
        // 기본은 꺼짐이다. 쓰던 사람의 손이 업데이트로 바뀌면 안 된다
        XCTAssertFalse(AppPrefs.cardTapOpensMenu.fallback, "기본은 누르면 복사여야 한다")
        XCTAssertEqual(MemoCardGesture.tap.action(tapOpensMenu: false), .copy)
        XCTAssertEqual(MemoCardGesture.longPress.action(tapOpensMenu: false), .menu)

        // 켜면 뒤집힌다. 고치려고 누른 한 번에 쓰면 지우기의 윗줄이 지워지면 안 된다
        XCTAssertEqual(MemoCardGesture.tap.action(tapOpensMenu: true), .menu,
                       "뒤집었는데 누르면 복사되면 쓰면 지우기 단축어의 윗줄이 지워진다")
        XCTAssertEqual(MemoCardGesture.longPress.action(tapOpensMenu: true), .copy,
                       "뒤집어도 복사에 닿는 길은 남아야 한다")

        // 설정 화면과 목록이 같은 키를 본다(앱 안에서만 쓰므로 표준 UserDefaults)
        let std = UserDefaults.standard
        let before = std.object(forKey: AppPrefs.cardTapOpensMenu.key)
        defer { std.set(before, forKey: AppPrefs.cardTapOpensMenu.key) }
        std.removeObject(forKey: AppPrefs.cardTapOpensMenu.key)
        XCTAssertFalse(AppPrefs.cardTapOpensMenu.value(in: std))
        std.set(true, forKey: AppPrefs.cardTapOpensMenu.key)
        XCTAssertTrue(AppPrefs.cardTapOpensMenu.value(in: std))
    }

    // MARK: - 시나리오 2: 즐겨찾기한 것이 키보드 맨 앞에 선다

    func test_즐겨찾기한_단축어가_키보드_맨_앞에_선다() throws {
        for (title, value) in [("집 주소", "서울시 강남구 테헤란로 1"), ("계좌", "카카오뱅크 3333-01-1234567"), ("인사", "안녕하세요")] {
            let add = makeAddViewModel()
            add.keyword = title
            add.value = value
            add.saveMemo {}
        }
        XCTAssertEqual(KeyboardMemoFeed.reload(), 3)

        let list = ClipKeyboardListViewModel()
        list.loadMemos()
        let home = try XCTUnwrap(list.memos.first { $0.title == "집 주소" })
        list.toggleFavorite(memoId: home.id)

        KeyboardMemoFeed.reload()
        XCTAssertEqual(clipMemos.first?.title, "집 주소", "앱에서 즐겨찾기하면 키보드 맨 앞에 와야 한다")
    }

    // MARK: - 시나리오 3: 템플릿은 빈칸을 물어보고, 채운 글을 넣는다

    func test_템플릿은_빈칸을_채워야_들어간다() async throws {
        // 1. 앱에서 템플릿을 만든다
        let add = makeAddViewModel()
        add.keyword = "발송 안내"
        add.value = "{이름}님, 주문하신 {상품} 오늘 보냈습니다"
        add.isTemplate = true
        add.saveMemo {}

        let template = try XCTUnwrap(stored(titled: "발송 안내"))
        XCTAssertTrue(template.isTemplate)
        KeyboardMemoFeed.reload()

        // 2. 키보드에서 누르면 바로 넣지 않고 빈칸을 물어본다
        let host = InAppKeyboardHost(typesOut: false)
        var asked: [String] = []
        let token = NotificationCenter.default.addObserver(forName: .showTemplateInput, object: nil, queue: .main) { note in
            asked = note.userInfo?["placeholders"] as? [String] ?? []
        }
        defer { NotificationCenter.default.removeObserver(token) }

        tapOnKeyboard(clipMemos[0])
        await settle()
        XCTAssertTrue(host.text.isEmpty, "빈칸이 있는 채로 넣으면 {이름} 이 그대로 붙여넣어진다")
        XCTAssertEqual(asked, ["{이름}", "{상품}"], "채울 칸을 순서대로 물어봐야 한다")

        // 3. 빈칸 창: 다 채워야 입력하기가 눌린다
        let state = TemplateInputState()
        state.originalText = template.value
        state.placeholders = asked
        state.inputs = Dictionary(uniqueKeysWithValues: asked.map { ($0, "") })
        state.inputs["{이름}"] = "이영훈"
        state.updateAllPlaceholdersFilled()
        XCTAssertFalse(state.allPlaceholdersFilled)
        XCTAssertEqual(TemplateInputState.nextUnfilled(in: asked, inputs: state.inputs, after: "{이름}"), "{상품}")

        state.inputs["{상품}"] = "키보드"
        state.updateAllPlaceholdersFilled()
        XCTAssertTrue(state.allPlaceholdersFilled)
        XCTAssertEqual(state.previewText, "이영훈님, 주문하신 키보드 오늘 보냈습니다")

        // 4. 입력하기 → 채운 글이 들어가고 쓴 횟수가 오른다
        NotificationCenter.default.post(
            name: .templateInputComplete,
            object: nil,
            userInfo: ["text": template.value, "inputs": state.inputs, "memoId": template.id]
        )
        await settle()
        XCTAssertEqual(host.text, "이영훈님, 주문하신 키보드 오늘 보냈습니다")
        XCTAssertEqual(stored(titled: "발송 안내")?.clipCount, 1)
        host.stop()
    }

    // MARK: - 시나리오 4: 이름이나 내용이 없으면 저장되지 않는다

    func test_이름이나_내용이_없으면_저장되지_않는다() async {
        // 공백·줄바꿈만 있는 것도 빈 것이다. 키보드에 누를 게 없는 키가 선다.
        let cases = [("빈 단축어", ""), ("", "제목 없는 내용"),
                     ("공백 단축어", "   "), ("줄바꿈 단축어", "\n\n"), ("  ", "제목이 공백")]
        for (title, value) in cases {
            var dismissed = false
            let add = makeAddViewModel()
            add.keyword = title
            add.value = value
            add.saveMemo { dismissed = true }
            try? await Task.sleep(for: .milliseconds(1_200))

            XCTAssertTrue(add.showAlert, "무엇이 빠졌는지 알려야 한다")
            XCTAssertFalse(dismissed, "저장되지 않았는데 화면이 닫히면 저장된 줄 안다")
        }
        XCTAssertEqual((try? MemoStore.shared.load(type: .memo))?.count, 0)
        XCTAssertEqual(KeyboardMemoFeed.reload(), 0)
    }

    // MARK: - 시나리오 5: 스택은 값들을 순서대로 넣는다

    func test_스택은_값을_순서대로_넣는다() async throws {
        let add = makeAddViewModel()
        add.keyword = "배송지"
        add.value = "홍길동"
        add.continuations = [ContinuationStep(text: "010-1234-5678"), ContinuationStep(text: "서울시 강남구")]
        add.saveMemo {}

        var stack = try XCTUnwrap(stored(titled: "배송지"))
        XCTAssertEqual(stack.stackValues, ["홍길동", "010-1234-5678", "서울시 강남구"])
        // 사이 간격(기본 2초)은 시험에서 기다릴 까닭이 없다.
        var memos = try MemoStore.shared.load(type: .memo)
        memos[0].stackInterval = 0.05
        try MemoStore.shared.save(memos: memos, type: .memo, recordHistory: false)
        stack = try XCTUnwrap(stored(titled: "배송지"))

        let host = InAppKeyboardHost(typesOut: false)
        tapOnKeyboard(stack)
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertEqual(host.text, "홍길동010-1234-5678서울시 강남구", "값이 빠지거나 순서가 바뀌면 안 된다")
        XCTAssertEqual(stored(titled: "배송지")?.clipCount, 1, "스택은 한 번 쓴 것으로 센다")
        host.stop()
    }

    // MARK: - 시나리오 6: 보안 단축어는 파일에 평문으로 남지 않는다

    func test_보안_단축어는_파일에_평문이_없고_키보드는_원래_값을_넣는다() async throws {
        try XCTSkipUnless(SecureMemoCrypto.isKeyAvailable || SecureMemoCrypto.encrypt("probe") != nil,
                          "이 시뮬레이터에서 키체인 키를 만들 수 없다")
        let secret = "M12345678"
        let add = makeAddViewModel()
        add.keyword = "여권번호"
        add.value = secret
        add.isSecure = true
        add.saveMemo {}

        let saved = try XCTUnwrap(stored(titled: "여권번호"))
        XCTAssertTrue(saved.isSecure)
        XCTAssertTrue(SecureMemoCrypto.isEncrypted(saved.value), "보안 단축어가 평문으로 적혀 있다")
        XCTAssertFalse(rawMemoFile().contains(secret), "파일 어디에도 평문이 있으면 안 된다")

        // 키보드는 인증 뒤 풀어서 넣는다(`KeyboardView.insertMemo` 가 푼 값을 쏜다).
        let host = InAppKeyboardHost(typesOut: false)
        let opened = try XCTUnwrap(SecureMemoCrypto.decrypt(saved.value))
        NotificationCenter.default.post(name: .addTextEntry, object: opened, userInfo: ["memoId": saved.id])
        await settle()
        XCTAssertEqual(host.text, secret, "암호문(smenc1:...)이 붙여넣어지면 안 된다")
        host.stop()
    }

    // MARK: - 시나리오 7: 복사한 것 → 분류 → 단축어로 저장 → 키보드

    func test_복사한_것을_단축어로_저장하면_키보드에_실린다() async throws {
        try? ClipboardHistoryStore.shared.save([])
        defer { try? ClipboardHistoryStore.shared.save([]) }

        try ClipboardHistoryStore.shared.add(content: "leeo@kakao.com")
        let copied = try XCTUnwrap(ClipboardHistoryStore.shared.load().first)
        XCTAssertEqual(copied.detectedType, .email, "복사한 이메일은 이메일로 분류돼야 한다")

        var memos = try MemoStore.shared.load(type: .memo)
        memos.append(SaveToMemoSheet.makeSnippet(from: copied, title: "메일", category: "기본", isSecure: false))
        try MemoStore.shared.save(memos: memos, type: .memo)

        KeyboardMemoFeed.reload()
        let snippet = try XCTUnwrap(clipMemos.first { $0.title == "메일" })
        let host = InAppKeyboardHost(typesOut: false)
        tapOnKeyboard(snippet)
        await settle()
        XCTAssertEqual(host.text, "leeo@kakao.com")
        host.stop()
    }

    /// 카드번호를 복사해 저장하면 창이 보안을 스스로 켠다. 그때 값이 평문으로 적히던 버그가 있었다.
    func test_복사한_카드번호를_보안으로_저장하면_암호화된다() throws {
        try XCTSkipUnless(SecureMemoCrypto.encrypt("probe") != nil, "이 시뮬레이터에서 키체인 키를 만들 수 없다")
        let card = SmartClipboardHistory(content: "4111 1111 1111 1111", detectedType: .creditCard, confidence: 0.95)

        let memo = SaveToMemoSheet.makeSnippet(from: card, title: "카드", category: "카드", isSecure: true)

        XCTAssertTrue(memo.isSecure)
        XCTAssertTrue(SecureMemoCrypto.isEncrypted(memo.value), "보안으로 저장했는데 평문이다")
        XCTAssertEqual(SecureMemoCrypto.decrypt(memo.value), "4111 1111 1111 1111")
    }

    // MARK: - 시나리오 9: 무료로 다 쓰다가, 문턱을 넘으면 만든 것은 그대로 · 새로 만들기만 한도

    func test_문턱을_넘어도_만든_것은_그대로고_새로_만들기에서만_결제를_묻는다() async throws {
        try XCTSkipIf(ProFeatureManager.isPro || ProFeatureManager.isGrandfathered || ProFeatureManager.isInTrial,
                      "이 기기가 이미 Pro 라 문턱 뒤를 볼 수 없다")
        let group = AppGroup.defaults
        let savedCount = group?.object(forKey: DefaultsKey.freeUseCount)
        defer {
            if let savedCount { group?.set(savedCount, forKey: DefaultsKey.freeUseCount) }
            else { group?.removeObject(forKey: DefaultsKey.freeUseCount) }
        }
        group?.set(0, forKey: DefaultsKey.freeUseCount)

        // 1. 무료 기간: 무료 한도(10개)를 훌쩍 넘겨 만들 수 있다
        for index in 0..<(ProFeatureManager.freeMemoLimit + 2) {
            let add = makeAddViewModel()
            add.keyword = "문구 \(index)"
            add.value = "값 \(index)"
            add.saveMemo {}
            XCTAssertFalse(add.showPaywall, "무료 기간에 결제 화면이 뜨면 안 된다(\(index + 1)번째)")
        }
        let made = ProFeatureManager.freeMemoLimit + 2
        XCTAssertEqual(try MemoStore.shared.load(type: .memo).count, made)

        // 2. 문턱을 넘는다 (키보드에서 넣은 횟수가 쌓인 것과 같다)
        group?.set(FreeUse.threshold, forKey: DefaultsKey.freeUseCount)
        XCTAssertFalse(FreeUse.isActive)

        // 3. 만든 것은 키보드에 전부 실리고, 누르면 들어간다
        KeyboardMemoFeed.reload()
        XCTAssertEqual(ProFeatureManager.memosWithinLimit(clipMemos).count, made,
                       "무료 기간에 만든 것을 문턱 뒤에 가리면 고장처럼 보인다")
        let host = InAppKeyboardHost(typesOut: false)
        tapOnKeyboard(clipMemos[0])
        await settle()
        XCTAssertFalse(host.text.isEmpty, "문턱 뒤에도 넣기는 된다")
        host.stop()

        // 4. 새로 만들기에서만 결제를 묻는다
        let add = makeAddViewModel()
        add.keyword = "새 문구"
        add.value = "새 값"
        add.saveMemo {}
        XCTAssertTrue(add.showPaywall, "한도를 넘은 새로 만들기에서 결제 화면이 떠야 한다")
        XCTAssertNil(stored(titled: "새 문구"), "결제 전에는 저장되지 않는다")
    }

    // MARK: - 시나리오 10: 복사한 것을 담아 두면 키보드 '최근' 탭에 한 달 남는다

    /// 사용자 요청: 잠깐 쓸 것을 한 주에서 한 달 담아 두고, 키보드 첫 탭에서 바로 꺼내 쓴다.
    /// 키보드의 담기 버튼과 앱의 자동 수집은 같은 파일에 쓰고, '최근' 탭은 그 파일을 읽는다.
    func test_담아_둔_것은_키보드_최근_탭에_30일_남는다() throws {
        try ClipboardHistoryStore.shared.save([])
        defer { try? ClipboardHistoryStore.shared.save([]) }

        let now = Date()
        let day: TimeInterval = 24 * 60 * 60
        let threeWeeks = SmartClipboardHistory(content: "3주 전에 담은 주소",
                                               copiedAt: now.addingTimeInterval(-21 * day))
        let tooOld = SmartClipboardHistory(content: "한 달 넘은 것",
                                           copiedAt: now.addingTimeInterval(-31 * day))
        try ClipboardHistoryStore.shared.save([threeWeeks, tooOld])

        // 키보드에서 담기를 누른 것과 같은 길
        try ClipboardHistoryStore.shared.add(content: "방금 담은 송장번호")

        let recents = SmartClipboardHistory.keyboardRecents(try ClipboardHistoryStore.shared.load(),
                                                            now: now)
        XCTAssertEqual(recents.first?.content, "방금 담은 송장번호", "방금 담은 것이 맨 위에 서야 한다")
        XCTAssertTrue(recents.contains { $0.content == "3주 전에 담은 주소" }, "한 달 안의 것은 남아야 한다")
        XCTAssertFalse(recents.contains { $0.content == "한 달 넘은 것" }, "보관 기간이 지난 것은 사라져야 한다")
    }

    /// 만들다 만 단축어(임시 저장)가 키보드에도 탭으로 선다(2026-11 사용자 요청).
    /// 앱에서 저장하지 않고 나간 글이 키보드 '임시 저장' 탭에 보이고, 잠근 것은 보이지 않으며,
    /// 키보드에서 지우면 앱의 임시 저장에서도 사라진다(같은 파일을 쓴다).
    func test_만들다_만_단축어는_키보드_임시_저장_탭에_서고_지우면_앱에서도_사라진다() {
        let saved = DraftStore.loadFromDisk()
        defer { DraftStore.loadFromDisk().forEach { DraftStore.shared.remove($0.id) }; saved.reversed().forEach { DraftStore.shared.save($0) } }
        saved.forEach { DraftStore.shared.remove($0.id) }

        let open = SavedDraft(keyword: "회의 안내", value: "내일 10시 3층 회의실에서 뵙겠습니다")
        let locked = SavedDraft(keyword: "공동현관", value: "1234#", isSecure: true)
        let blank = SavedDraft(keyword: "제목만", value: "  ")
        [open, locked, blank].forEach { DraftStore.shared.save($0) }

        let shelf = SavedDraft.keyboardShelf(DraftStore.loadFromDisk())
        XCTAssertEqual(shelf.map(\.id), [open.id], "본문이 있는 열린 것만 키보드에 서야 한다")
        XCTAssertEqual(KeyboardShelfRow(draft: open).text, open.value, "누르면 본문이 그대로 들어가야 한다")

        // 키보드에서 밀어 지운 것과 같은 길
        DraftStore.shared.remove(open.id)
        XCTAssertFalse(DraftStore.loadFromDisk().contains { $0.id == open.id }, "앱의 임시 저장에서도 사라져야 한다")
        XCTAssertTrue(SavedDraft.keyboardShelf(DraftStore.loadFromDisk()).isEmpty, "남은 것이 없으면 탭이 내려간다")
    }

    /// 단축어가 될 만한 것은 앱 아래 '임시함' 탭에 모인다(2026-11 사용자 요청: "목록이랑 설정 탭 밖에 없는데
    /// 단축어의 후보지들이 들어있는 임시 탭이 없네"). 후보가 없으면 탭이 서지 않고, 이미 단축어인 글은 후보가 아니며,
    /// 키보드에서 자주 넣은 글이 맨 위 칸에 서고, 단축어로 저장하면 키보드도 다시 묻지 않는다.
    func test_단축어_후보는_임시함_탭에_모이고_없으면_탭이_서지_않는다() throws {
        try ClipboardHistoryStore.shared.save([])
        let key = DefaultsKey.keyboardFrequentClips
        let savedLedger = AppGroup.defaults?.object(forKey: key)
        defer {
            try? ClipboardHistoryStore.shared.save([])
            AppGroup.defaults?.set(savedLedger, forKey: key)
        }
        AppGroup.defaults?.removeObject(forKey: key)

        // 후보가 없으면 탭이 없다(첫날 사람은 목록 · 설정 두 칸).
        XCTAssertFalse(ShortcutCandidates.showsTab(drafts: [], quickNotes: [], clips: [], saved: []))
        XCTAssertTrue(ShortcutCandidates.showsTab(drafts: [SavedDraft(keyword: "", value: "만들다 만 글")], quickNotes: [], clips: [], saved: []))
        XCTAssertTrue(ShortcutCandidates.showsTab(drafts: [], quickNotes: [QuickNote()], clips: [], saved: []))

        // 복사한 글이 담기면 탭이 선다. 이미 단축어인 글뿐이면 서지 않는다.
        try ClipboardHistoryStore.shared.add(content: "우리은행 1002-123-456789")
        ShortcutCandidates.shared.reload()
        let clips = ShortcutCandidates.shared.clips
        XCTAssertTrue(ShortcutCandidates.showsTab(drafts: [], quickNotes: [], clips: clips, saved: []))
        XCTAssertFalse(ShortcutCandidates.showsTab(drafts: [], quickNotes: [], clips: clips, saved: ["우리은행 1002-123-456789"]),
                       "이미 단축어인 글은 후보가 아니다")

        // 키보드 '최근' 에서 두 번 넣으면 '자주 넣은 글' 칸에 서고, 배지에 센다.
        for _ in 0..<2 {
            FrequentClips.save(FrequentClips.recordingUse(of: "우리은행 1002-123-456789", in: FrequentClips.load(from: AppGroup.defaults)),
                               to: AppGroup.defaults)
        }
        ShortcutCandidates.shared.reload()
        let frequent = ShortcutCandidates.shared.frequent(saved: [])
        XCTAssertEqual(frequent.first?.count, 2)
        XCTAssertTrue(ShortcutCandidates.shared.otherClips(saved: [], excluding: Set(frequent.map(\.clip.id))).isEmpty,
                      "자주 넣은 글은 아래 '복사한 글' 칸에 또 서지 않는다")
        XCTAssertEqual(ShortcutCandidates.badge(drafts: 0, quickNotes: 0, frequent: frequent.count), 1)

        // 단축어로 저장하면 키보드도 그 글로는 다시 묻지 않는다.
        ShortcutCandidates.shared.noteSaved(try XCTUnwrap(frequent.first?.clip))
        XCTAssertTrue(ShortcutCandidates.shared.frequent(saved: []).isEmpty)
        XCTAssertNil(FrequentClips.suggestion(among: clips, ledger: FrequentClips.load(from: AppGroup.defaults), savedValues: []))
    }

    /// 자판 없이 단축어 · 클립보드만 쓰고 싶은 사람은 설정에서 자판 버튼을 감춘다(2026-12 사용자 의견).
    /// 기본은 보인다(지금까지의 모습). 설정 검색으로 찾을 수 있다.
    func test_자판_버튼은_설정에서_감출_수_있다() {
        let key = KeyboardPrefs.showsTypingKey.key
        let saved = AppGroup.defaults?.object(forKey: key)
        defer { AppGroup.defaults?.set(saved, forKey: key) }

        AppGroup.defaults?.removeObject(forKey: key)
        XCTAssertTrue(KeyboardPrefs.showsTypingKey.value(), "처음에는 자판 버튼이 보인다")
        AppGroup.defaults?.set(false, forKey: key)
        XCTAssertFalse(KeyboardPrefs.showsTypingKey.value(), "키보드는 이 값을 읽어 자판 버튼을 감춘다")
        XCTAssertTrue(SettingsDirectory.search(NSLocalizedString("자판 버튼 보이기", comment: "")).contains { $0.id == "keyboard.showsTypingKey" })
    }

    /// 앱 설정에서 넣어 둔 추천 낱말이 키보드 띠에 서고, 누르면 그 낱말이 들어간다(2026-12 사용자 요청).
    /// 지우면 더는 서지 않는다.
    func test_설정에서_넣은_추천_낱말이_키보드_띠에_선다() throws {
        let key = DefaultsKey.keyboardSuggestionWords
        let saved = AppGroup.defaults?.object(forKey: key)
        defer { AppGroup.defaults?.set(saved, forKey: key) }

        // 설정 화면이 부르는 길 그대로: 한 칸에 여럿을 넣고 저장한다.
        SuggestionWords.save(SuggestionWords.adding("크로코클립, 테헤란로", to: []))
        // 키보드가 뜰 때 읽는 길 그대로.
        let words = SuggestionWords.load()
        XCTAssertEqual(words, ["크로코클립", "테헤란로"])
        let pick = try XCTUnwrap(TypedShortcut.picks(for: "테헤", memos: [], replacements: [], words: words).first)
        XCTAssertEqual(pick.text, "테헤란로")
        XCTAssertEqual(pick.typed, "테헤", "칩을 누르면 친 '테헤' 를 지우고 낱말을 넣는다")

        // 지우면 서지 않는다.
        SuggestionWords.save(words.filter { $0 != "테헤란로" })
        XCTAssertTrue(TypedShortcut.picks(for: "테헤", memos: [], replacements: [], words: SuggestionWords.load()).isEmpty)
    }

    /// 자판으로 같은 말을 세 번 넘게 치면 임시함 '자주 친 말' 칸에 서고, 저장하면 다시 세지 않는다(2026-12 사용자 요청).
    /// 기본은 꺼져 있어 설정에서 켠 사람만 센다. 끄면 센 것도 지운다. 번호가 든 말은 처음부터 세지 않는다.
    func test_자판으로_자주_친_말은_임시함에_오르고_끄면_지워진다() throws {
        let ledgerKey = DefaultsKey.keyboardTypedPhrases
        let prefKey = KeyboardPrefs.learnsTypedPhrases.key
        let savedLedger = AppGroup.defaults?.object(forKey: ledgerKey)
        let savedPref = AppGroup.defaults?.object(forKey: prefKey)
        defer {
            AppGroup.defaults?.set(savedLedger, forKey: ledgerKey)
            AppGroup.defaults?.set(savedPref, forKey: prefKey)
            ShortcutCandidates.shared.reload()
        }
        AppGroup.defaults?.removeObject(forKey: ledgerKey)
        AppGroup.defaults?.removeObject(forKey: prefKey)

        let phrase = "확인하고 바로 연락드릴게요"
        // 기본은 꺼져 있다. 설정에서 켜기 전에는 세지 않는다.
        for _ in 0..<3 { TypedPhrases.note(line: phrase) }
        XCTAssertTrue(TypedPhrases.load().entries.isEmpty, "켜기 전에는 세지 않는다")
        AppGroup.defaults?.set(true, forKey: prefKey)

        // 키보드가 줄을 끝낼 때 부르는 길 그대로(`TypedPhrases.note`). 두 번은 아직 오르지 않는다.
        TypedPhrases.note(line: phrase)
        TypedPhrases.note(line: phrase)
        TypedPhrases.note(line: "카드 1234 5678 9012 3456")
        ShortcutCandidates.shared.reload()
        XCTAssertTrue(ShortcutCandidates.shared.typed(saved: []).isEmpty)
        XCTAssertEqual(TypedPhrases.load().entries.count, 1, "번호가 든 말은 세지 않는다")

        // 세 번째에 오르고, 탭이 서고, 배지에 센다.
        TypedPhrases.note(line: phrase)
        ShortcutCandidates.shared.reload()
        let typed = ShortcutCandidates.shared.typed(saved: [])
        XCTAssertEqual(typed.map(\.text), [phrase])
        XCTAssertTrue(ShortcutCandidates.showsTab(drafts: [], quickNotes: [], clips: [], typed: typed.count, saved: []))
        XCTAssertEqual(ShortcutCandidates.badge(drafts: 0, quickNotes: 0, frequent: 0, typed: typed.count), 1)

        // 단축어로 저장하면 내려가고, 또 쳐도 다시 세지 않는다.
        ShortcutCandidates.shared.noteSaved(SmartClipboardHistory(content: phrase))
        for _ in 0..<3 { TypedPhrases.note(line: phrase) }
        ShortcutCandidates.shared.reload()
        XCTAssertTrue(ShortcutCandidates.shared.typed(saved: []).isEmpty)

        // 끄면 세지 않는다. 설정 화면은 끌 때 `forgetAll` 로 센 것도 지운다.
        AppGroup.defaults?.set(false, forKey: prefKey)
        TypedPhrases.forgetAll()
        for _ in 0..<3 { TypedPhrases.note(line: "오늘도 좋은 하루 보내세요") }
        XCTAssertTrue(TypedPhrases.load().entries.isEmpty)
    }

    /// '최근' 에서 같은 글을 세 번 넣으면 단축어로 저장할지 한 번 묻는다(2026-11 사용자 요청).
    /// 답하면 다시 묻지 않고, 이미 단축어인 글은 묻지 않는다. 기록은 키보드를 다시 띄워도 이어진다.
    func test_최근에서_같은_글을_세_번_넣으면_단축어로_저장할지_묻는다() throws {
        try ClipboardHistoryStore.shared.save([])
        let key = DefaultsKey.keyboardFrequentClips
        let savedLedger = AppGroup.defaults?.object(forKey: key)
        defer {
            try? ClipboardHistoryStore.shared.save([])
            AppGroup.defaults?.set(savedLedger, forKey: key)
        }
        AppGroup.defaults?.removeObject(forKey: key)

        try ClipboardHistoryStore.shared.add(content: "서울시 마포구 월드컵로 12, 3층")
        let recents = SmartClipboardHistory.keyboardRecents(try ClipboardHistoryStore.shared.load())
        let text = try XCTUnwrap(recents.first?.content)

        // 키보드가 넣을 때마다 세고 저장한다. 판이 새로 떠도(다시 읽어도) 이어진다.
        for _ in 0..<2 {
            FrequentClips.save(FrequentClips.recordingUse(of: text, in: FrequentClips.load(from: AppGroup.defaults)),
                               to: AppGroup.defaults)
        }
        XCTAssertNil(FrequentClips.suggestion(among: recents, ledger: FrequentClips.load(from: AppGroup.defaults), savedValues: []),
                     "두 번으로는 묻지 않는다")
        FrequentClips.save(FrequentClips.recordingUse(of: text, in: FrequentClips.load(from: AppGroup.defaults)),
                           to: AppGroup.defaults)
        let ledger = FrequentClips.load(from: AppGroup.defaults)
        XCTAssertEqual(FrequentClips.suggestion(among: recents, ledger: ledger, savedValues: [])?.content, text,
                       "세 번 넣으면 물어야 한다")
        XCTAssertNil(FrequentClips.suggestion(among: recents, ledger: ledger, savedValues: [text]),
                     "이미 단축어인 글은 묻지 않는다")

        FrequentClips.save(FrequentClips.settling(text, in: ledger), to: AppGroup.defaults)
        XCTAssertNil(FrequentClips.suggestion(among: recents, ledger: FrequentClips.load(from: AppGroup.defaults), savedValues: []),
                     "답한 뒤에는 다시 묻지 않는다")
    }

    /// 키보드에 '최근' 이 있으면 목록 탭에도 맨 앞에 선다(사용자: "키보드에는 최근이 생겼는데
    /// 목록 탭에는 안 생겼네"). 같은 설정 하나로 켜고 끄며, 앱이 스스로 옮길 때는 '최근' 에 세우지 않는다.
    @MainActor
    func test_키보드에_최근이_있으면_목록_탭에도_맨_앞에_선다() {
        let key = KeyboardPrefs.showRecentClipsTab.key
        let saved = AppGroup.defaults?.object(forKey: key)
        defer { AppGroup.defaults?.set(saved, forKey: key) }

        AppGroup.defaults?.set(true, forKey: key)
        let list = ClipKeyboardListViewModel()
        XCTAssertEqual(list.allCategoryTabs.first, .recent, "'최근' 은 키보드처럼 맨 앞이어야 한다")
        XCTAssertTrue(list.memos(for: .recent).isEmpty, "'최근' 은 단축어 페이지가 아니다")
        XCTAssertNotEqual(list.landingTab(in: list.allCategoryTabs), .recent,
                          "고른 탭이 접혔을 때 복사 기록 앞에 세우면 안 된다")

        AppGroup.defaults?.set(false, forKey: key)
        XCTAssertFalse(list.allCategoryTabs.contains(.recent), "키보드에서 끄면 목록에서도 사라져야 한다")
    }

    /// 동작 버튼 · 제어 센터의 '클립보드 담기': 글을 복사하고 버튼을 누르면 앱이 열리면서
    /// 방금 복사한 글이 키보드 '최근' 맨 위에 **임시 항목**으로 담긴다. 저장할지 묻지 않는다.
    /// 버튼이 앱을 여는 순간 목록의 자동 읽기는 쉰다(같이 읽으면 붙여넣기 팝업이 두 번 뜬다).
    func test_복사하고_버튼을_누르면_키보드_최근에_담긴다() async throws {
        try ClipboardHistoryStore.shared.save([])
        defer {
            try? ClipboardHistoryStore.shared.save([])
            groupDefaults?.removeObject(forKey: DefaultsKey.pendingClipboardCapture)
        }
        let copied = "CJ대한통운 6543 2109 8765"
        UIPasteboard.general.string = copied

        // 1. 버튼을 누른다 (인텐트가 하는 그대로)
        _ = try await CaptureClipboardIntent().perform()
        XCTAssertEqual(groupDefaults?.bool(forKey: DefaultsKey.pendingClipboardCapture), true,
                       "콜드 런치에서도 목록이 담을 수 있게 보류 플래그가 남아야 한다")
        XCTAssertTrue(ClipboardCapture.shouldSkipAutoRead(), "버튼으로 담는 동안 목록의 자동 읽기는 쉬어야 한다")

        // 2. 앱이 앞에 서면 목록이 플래그를 소비하고 담는다
        groupDefaults?.set(false, forKey: DefaultsKey.pendingClipboardCapture)
        let list = ClipKeyboardListViewModel()
        list.captureClipboardFromButton()
        for _ in 0..<60 where !list.showToast { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertTrue(list.showToast, "담았다고 알려야 한다")
        XCTAssertFalse(list.hasFreshClipboard, "담은 글로 '저장할까요?' 카드를 또 띄우지 않는다")

        // 3. 키보드 '최근' 맨 위에 선다
        let history = try ClipboardHistoryStore.shared.load()
        let first = try XCTUnwrap(history.first)
        XCTAssertEqual(first.content, copied)
        XCTAssertTrue(first.isTemporary, "버튼으로 담은 것은 보관 기간 뒤 지워지는 임시 항목이다")
        XCTAssertEqual(SmartClipboardHistory.keyboardRecents(history, now: Date()).first?.content, copied)
    }

    /// LeeoKit 선물 코드로 Pro 를 여는 길은 없다(지침 3.1.1). 선물은 App Store 오퍼 코드 링크로 가고, 예전에 받아 둔 사람의 Pro 는 그대로다.
    func test_선물_코드는_없고_예전에_받은_Pro_는_남는다() throws {
        // 선물 상품은 Pro 권한이 아니다. 산 사람이 Pro 가 되면 안 된다. 받는 사람은 App Store 오퍼 코드로 연다.
        let gift = try XCTUnwrap(ClipKeyboardSpec.paywall?.gift)
        XCTAssertFalse(AccessTier.proOrHigherProductIDs.contains(gift.productID), "선물을 산 사람이 Pro 가 되면 안 된다")

        let defaults = try XCTUnwrap(AppGroup.defaults)
        let saved = defaults.data(forKey: DefaultsKey.legacyGiftRedeemed)
        defer { defaults.set(saved, forKey: DefaultsKey.legacyGiftRedeemed) }

        defaults.removeObject(forKey: DefaultsKey.legacyGiftRedeemed)
        XCTAssertFalse(ProFeatureManager.hasLegacyGiftPro)

        // 예전 LeeoKit 이 남긴 기록이 있는 기기
        defaults.set(Data("{}".utf8), forKey: DefaultsKey.legacyGiftRedeemed)
        XCTAssertTrue(ProFeatureManager.hasLegacyGiftPro)
        XCTAssertTrue(ProFeatureManager.isGrandfathered, "받아 둔 선물은 평생 Pro 로 남아야 한다")
    }

    /// 다 가진 사람이 더 내는 팁(응원)은 **아무것도 열지 않는다.** 무료 사용자가 팁을 내도 Pro 가 아니고,
    /// 계약의 팁 상품은 판매 · 권한 목록과 겹치지 않는다(겹치면 팁이 Pro 를 파는 뒷문이 된다).
    func test_팁은_응원일_뿐_아무것도_열지_않는다() throws {
        let spec = try XCTUnwrap(ClipKeyboardSpec.paywall)
        let tips = try XCTUnwrap(spec.tipJar?.productIDs, "계약에 팁이 선언돼 있어야 한다")
        XCTAssertEqual(tips, StoreManager.tipProductIDs)

        XCTAssertTrue(Set(spec.productIDs).union(spec.entitlementIDs).isDisjoint(with: tips))
        XCTAssertEqual(AccessTier.purchased(from: Set(tips)), .free, "팁을 낸 사람의 트림은 그대로다")
        XCTAssertFalse(StoreManager.grantsPro(Set(tips)), "익스텐션 Pro 키도 켜지지 않는다")
        XCTAssertFalse(LeeoPreflight.audit(ClipKeyboardSpec.self).contains { $0.code.hasPrefix("tip.") })
    }

    /// 요금제 사다리(2026-10): 연 구독과 평생은 같은 칸을 열고, 졸업 · 올리기 · 패스는 Pro 를 연다.
    /// 그리고 **예전에 산 것은 그대로다.** 키보드가 보는 트림(App Group)까지 같은 답을 내는지 본다.
    func test_연_구독과_평생은_같은_칸을_열고_졸업과_패스는_Pro_를_열며_산_것은_그대로다() throws {
        let before = AccessTier.mirrored
        defer {
            if let before { AccessTier.mirror(before) } else { AccessTier.resetForTesting() }
        }
        func keyboardTier(_ owned: Set<String>, pass: Bool = false) -> AccessTier? {
            AccessTier.mirror(AccessTier.purchased(from: owned, foreverPass: pass))
            return AccessTier.mirrored
        }

        // Plus 를 연 구독으로 시작한다: 쌓기는 열리고 백업 · 잠금은 닫혀 있다. Pro 평생은 정가다.
        let plusSubscriber: Set<String> = [AccessTier.plusYearlyProductID]
        XCTAssertEqual(keyboardTier(plusSubscriber), .plus)
        XCTAssertFalse(StoreManager.grantsPro(plusSubscriber), "Plus 구독에 Pro 키가 켜지면 안 된다")
        XCTAssertEqual(PaywallAccess(purchased: .plus, hasPermanentPro: false, upgradeEligible: false).pro, .buy)

        // Pro 연 구독으로 옮긴다: Pro 다.
        let proSubscriber: Set<String> = [AccessTier.proYearlyProductID]
        XCTAssertEqual(keyboardTier(proSubscriber), .pro)
        XCTAssertTrue(StoreManager.grantsPro(proSubscriber))

        // 6개월째에 졸업가를 한 번 본다. 본 뒤에는 같은 창에서 다시 안 뜬다.
        let calendar = Calendar(identifier: .gregorian)
        let since = Date(timeIntervalSince1970: 1_767_225_600) // 2026-01-01
        let sixMonths = try XCTUnwrap(calendar.date(byAdding: .month, value: 6, to: since))
        let sub = LeeoGraduation.Subscription(productID: AccessTier.proYearlyProductID, since: since,
                                              renewsAt: calendar.date(byAdding: .year, value: 1, to: since), willRenew: true)
        XCTAssertTrue(LeeoGraduation.isDue(sub, now: sixMonths.addingTimeInterval(60), lastOffered: nil, calendar: calendar))
        XCTAssertFalse(LeeoGraduation.isDue(sub, now: sixMonths.addingTimeInterval(120),
                                            lastOffered: sixMonths.addingTimeInterval(60), calendar: calendar))

        // 졸업했다: 구독이 끝나도 평생 Pro 로 남는다.
        let graduated: Set<String> = [AccessTier.proGraduateProductID]
        XCTAssertEqual(keyboardTier(graduated.union(proSubscriber)), .pro)
        XCTAssertEqual(keyboardTier(graduated), .pro, "구독이 끝나도 졸업한 Pro 는 그대로다")
        XCTAssertTrue(AccessTier.ownsLifetimePro(graduated))

        // Plus 평생에서 올렸다: Pro 평생.
        XCTAssertEqual(keyboardTier([AccessTier.plusProductID, AccessTier.plusToProProductID]), .pro)

        // 다른 앱에서 산 언제나 평생 패스: 아무것도 안 산 이 앱에서도 Pro, 키보드도 Pro.
        XCTAssertEqual(keyboardTier([], pass: true), .pro)

        // 예전에 산 것은 그대로다: 반값 Pro · 정가 Pro · 예전 칸 상품(이제 Plus 평생).
        XCTAssertEqual(keyboardTier(["com.Ysoup.TokenMemo.pro.halfoff"]), .pro, "판매를 멈춘 반값도 권한은 그대로다")
        XCTAssertTrue(ClipKeyboardSpec.paywall?.entitlementIDs.contains("com.Ysoup.TokenMemo.pro.halfoff") ?? false)
        XCTAssertEqual(keyboardTier([StoreManager.proProductID]), .pro)
        XCTAssertEqual(keyboardTier([SlotPack.productID]), .plus)

        // 구독이 끝나고 아무것도 없으면 무료로 돌아간다.
        XCTAssertEqual(keyboardTier([]), .free)
    }

    // MARK: - Helpers

    private func makeAddViewModel(editing memo: Memo? = nil) -> MemoAddViewModel {
        let vm = MemoAddViewModel(memoRepository: MemoRepository(),
                                  editingMemo: memo)
        vm.onAppear(memoId: memo?.id,
                    insertedKeyword: memo?.title ?? "",
                    insertedValue: memo?.value ?? "",
                    insertedIsTemplate: memo?.isTemplate ?? false)
        return vm
    }

    /// 저장 파일의 원문. 평문이 새어 있는지 글자로 확인한다.
    // MARK: - 시나리오 11: 백지 첫 실행은 새 설치에만, 끝내기 전에 끄면 처음부터, 끝나면 예시 하나

    func test_백지_첫_실행은_새_설치에만_뜨고_끝내기_전에_끄면_처음부터_끝나면_예시_하나가_남는다() throws {
        let std = UserDefaults.standard
        let keys = [DefaultsKey.skinSeededV444, DefaultsKey.appLaunchCount, DefaultsKey.blankStartV1,
                    DefaultsKey.startedFreshV444, DefaultsKey.snippetsTabStyle]
        let saved = keys.map { std.object(forKey: $0) }
        // 기능 스위치도 이 시험이 쥔다. 그룹에 켜 둔 스위치가 남아 있으면(실기기의 쓰던 앱 · 앞선 실행)
        // '새 설치' 가 기능이 켜진 채로 보여 아래 isPlain 이 깨졌다.
        let groupKeys = [DefaultsKey.lessonLedger, DefaultsKey.blankStartV1]
            + AppFeature.allCases.map { DefaultsKey.featureOnPrefix + $0.rawValue }
        let savedGroup = groupKeys.map { groupDefaults?.object(forKey: $0) }
        defer {
            for (k, v) in zip(keys, saved) { std.set(v, forKey: k) }
            // ⚠️ 그룹 표식이 남으면 다른 시험이 '백지 사용자(기능 다 꺼짐)' 로 돈다
            for (k, v) in zip(groupKeys, savedGroup) { groupDefaults?.set(v, forKey: k) }
        }

        // 1. 쓰던 사람(실행 횟수가 이미 있다)에게는 아무것도 켜지지 않는다. 화면이 그대로다
        keys.forEach { std.removeObject(forKey: $0) }
        groupDefaults?.removeObject(forKey: DefaultsKey.blankStartV1)
        std.set(12, forKey: DefaultsKey.appLaunchCount)
        ClipKeyboardApp.seedDefaultSkinForNewInstalls()
        XCTAssertFalse(std.bool(forKey: DefaultsKey.blankStartV1), "기존 사용자에게 새 첫 실행이 뜨면 안 된다")
        XCTAssertTrue(FeatureSet.isOn(.template) && FeatureSet.isOn(.recent), "기존 사용자는 기능이 다 켜져 있다")
        XCTAssertFalse(FeatureSet.isPlain())

        // 2. 새 설치는 백지 첫 실행으로 열리고, 옛 튜토리얼은 켜지지 않는다(둘이 겹치면 안 된다)
        keys.forEach { std.removeObject(forKey: $0) }
        groupKeys.forEach { groupDefaults?.removeObject(forKey: $0) }
        ClipKeyboardApp.seedDefaultSkinForNewInstalls()
        XCTAssertTrue(std.bool(forKey: DefaultsKey.blankStartV1))
        XCTAssertFalse(std.bool(forKey: DefaultsKey.startedFreshV444), "옛 튜토리얼까지 켜지면 첫 실행이 둘이 된다")
        XCTAssertEqual(std.string(forKey: DefaultsKey.snippetsTabStyle), SnippetsTabStyle.list.rawValue)
        XCTAssertTrue(FeatureSet.isPlain(), "새 사용자는 기능이 다 꺼진 가장 단순한 모양으로 시작한다")

        // 3. 끝내기 전에 꺼졌으면 처음(그림)부터 다시 한다. 중간부터 이으면 맥락이 날아간다
        groupDefaults?.removeObject(forKey: DefaultsKey.lessonLedger)
        XCTAssertEqual(BlankStartView.resumeStage(), .intro)
        LessonLedger.learnAll([.intro, .copy, .paste])
        XCTAssertEqual(LessonLedger.nextFirstRunLesson(), .send)
        XCTAssertEqual(BlankStartView.resumeStage(), .intro)
        XCTAssertNil(LessonLedger.learnedAt(.copy), "처음부터 다시 하면 앞에 배운 칸도 지운다")
        // 다 끝냈으면 고르기 화면에서 연다
        LessonLedger.learnAll(Lesson.firstRun)
        XCTAssertEqual(BlankStartView.resumeStage(), .choose)

        // 처음 배운 시각은 다시 배워도 바뀌지 않는다
        let first = LessonLedger.learnedAt(.copy)
        LessonLedger.learn(.copy, at: Date().addingTimeInterval(3600))
        XCTAssertEqual(LessonLedger.learnedAt(.copy), first)

        // 4. "내 단축어 만들러 가기" 를 누르면 방금 써 본 예시 하나가 목록에 남는다. 두 번 눌러도 하나다
        BlankStartSample.insertIfNeeded()
        BlankStartSample.insertIfNeeded()
        let memos = try MemoStore.shared.load(type: .memo)
        XCTAssertEqual(memos.filter { $0.title == BlankStartSample.title }.count, 1)
        XCTAssertEqual(memos.first?.value, BlankStartSample.value)
    }

    // MARK: - 시나리오 11-1: 단축어를 안 만들어도 첫 실행 끝에서 키보드 켜기로 이어진다

    func test_첫_실행을_마치면_예시가_남고_키보드가_꺼져_있으면_켜기로_이어진다() throws {
        let std = UserDefaults.standard
        let keys = [DefaultsKey.keyboardLessonDeferred, "AppleKeyboards"]
        let saved = keys.map { std.object(forKey: $0) }
        let savedLedger = groupDefaults?.object(forKey: DefaultsKey.lessonLedger)
        defer {
            for (k, v) in zip(keys, saved) { std.set(v, forKey: k) }
            groupDefaults?.set(savedLedger, forKey: DefaultsKey.lessonLedger)
        }
        groupDefaults?.removeObject(forKey: DefaultsKey.lessonLedger)
        std.set(false, forKey: DefaultsKey.keyboardLessonDeferred)
        std.set(["ko_KR@sw=Korean;hw=Automatic"], forKey: "AppleKeyboards")

        XCTAssertTrue(BlankStartView.keepSampleAndCheckKeyboard(), "키보드가 꺼져 있으면 켜기로 이어져야 한다")
        XCTAssertTrue(KeyboardLessonBanner.isDue, "수업 중에 앱이 꺼져도 목록 위에 한 줄이 남아야 한다")
        let memos = try MemoStore.shared.load(type: .memo)
        XCTAssertTrue(memos.contains { $0.value == BlankStartSample.value }, "켠 키보드에 누를 카드가 있어야 한다")

        // 이미 켠 사람에게는 수업을 내밀지 않는다
        std.set(false, forKey: DefaultsKey.keyboardLessonDeferred)
        std.set([KeyboardInstallState.extensionBundleID], forKey: "AppleKeyboards")
        XCTAssertFalse(BlankStartView.keepSampleAndCheckKeyboard())
        XCTAssertFalse(KeyboardLessonBanner.isDue)
    }

    // MARK: - 시나리오 12: 키보드 켜기를 미루면 목록 위에 남고, 켜면 걷힌다

    func test_키보드_켜기를_미루면_켤_때까지만_목록_위에_남는다() {
        let std = UserDefaults.standard
        let savedDeferred = std.object(forKey: DefaultsKey.keyboardLessonDeferred)
        let savedKeyboards = std.object(forKey: "AppleKeyboards")
        let savedLedger = groupDefaults?.object(forKey: DefaultsKey.lessonLedger)
        defer {
            std.set(savedDeferred, forKey: DefaultsKey.keyboardLessonDeferred)
            std.set(savedKeyboards, forKey: "AppleKeyboards")
            groupDefaults?.set(savedLedger, forKey: DefaultsKey.lessonLedger)
        }
        groupDefaults?.removeObject(forKey: DefaultsKey.lessonLedger)
        std.set(["ko_KR@sw=Korean;hw=Automatic"], forKey: "AppleKeyboards")

        // 미루지 않았으면 띄우지 않는다(수업은 첫 단축어 직후 한 번 떴다)
        std.set(false, forKey: DefaultsKey.keyboardLessonDeferred)
        XCTAssertFalse(KeyboardLessonBanner.isDue)

        // "나중에 다시" → 한 줄이 선다
        std.set(true, forKey: DefaultsKey.keyboardLessonDeferred)
        XCTAssertTrue(KeyboardLessonBanner.isDue, "미뤘으면 켤 때까지 다시 알려 줘야 한다")

        // 설정에서 켰으면 걷힌다(수업을 다시 안 거쳐도)
        std.set([KeyboardInstallState.extensionBundleID], forKey: "AppleKeyboards")
        XCTAssertFalse(KeyboardLessonBanner.isDue, "켰는데 켜라는 줄이 남으면 안 된다")

        // 실습까지 마쳤으면 걷힌다
        std.set(["ko_KR@sw=Korean;hw=Automatic"], forKey: "AppleKeyboards")
        LessonLedger.learn(.keyboard)
        XCTAssertFalse(KeyboardLessonBanner.isDue)
    }

    // MARK: - 시나리오 13: 쓰는 모습이 기능을 부르면 한 번만 권한다 · 조합 · 켜면 그 자리가 생긴다

    func test_쓰는_모습이_부를_때_기능을_한_번만_권하고_켜면_그_자리가_생기고_손에_붙으면_졸업한다() {
        let std = UserDefaults.standard
        let keys = [DefaultsKey.featureNudges, DefaultsKey.blankStartV1, KeyboardPrefs.showRecentClipsTab.key,
                    DefaultsKey.blankStartGraduated]
            + AppFeature.allCases.map { DefaultsKey.featureOnPrefix + $0.rawValue }
        let saved = keys.map { groupDefaults?.object(forKey: $0) }
        let savedStd = std.object(forKey: DefaultsKey.blankStartV1)
        // ⚠️ 분류 기능은 원래 상태로 되돌린다. 끄고 끝내면 뒤에 도는 시험(여러 개 고르기)이
        //    분류가 꺼진 채로 돌아 '지금 탭' 범위가 무너졌다(2026-10 전체 시험에서 6건)
        let categoryWasOn = CategoryStore.shared.isFeatureEnabled
        defer {
            for (k, v) in zip(keys, saved) { groupDefaults?.set(v, forKey: k) }
            std.set(savedStd, forKey: DefaultsKey.blankStartV1)
            if categoryWasOn { CategoryStore.shared.enableFeature() } else { CategoryStore.shared.disableFeature() }
        }
        keys.forEach { groupDefaults?.removeObject(forKey: $0) }
        groupDefaults?.set(true, forKey: DefaultsKey.blankStartV1)

        // 1. 무엇을 권하나
        XCTAssertEqual(FeatureNudge.suggestion(saved: ("카드", "1234-5678-9012-3456"), others: []), .secure)
        XCTAssertEqual(FeatureNudge.suggestion(saved: ("인사 박", "박님 안녕하세요 문의 감사합니다"),
                                               others: [("인사 김", "김님 안녕하세요 문의 감사합니다")]), .template)
        XCTAssertEqual(FeatureNudge.suggestion(saved: ("출근 보고 2", "개발팀"), others: [("출근 보고 1", "홍길동")]), .stack)
        XCTAssertEqual(FeatureNudge.suggestion(saved: ("메일", "a@b.com"),
                                               others: (1...5).map { ("이름\($0)", "값\($0)") }), .category)
        XCTAssertNil(FeatureNudge.suggestion(saved: ("메일", "a@b.com"), others: [("집", "서울")]),
                     "부를 까닭이 없으면 아무것도 권하지 않는다")
        XCTAssertEqual(FeatureNudge.suggestion(saved: ("메일", "a@b.com"), others: [("집", "서울")], recentPastes: 3), .recent,
                       "붙여넣어 담는 일이 잦으면 '최근' 을 권한다")
        XCTAssertTrue(FeatureNudge.looksPasted(old: "", new: "서울 마포구 월드컵북로 396"))
        XCTAssertFalse(FeatureNudge.looksPasted(old: "서울", new: "서울 마"), "한두 글자씩 친 것은 붙여넣기가 아니다")

        // 2. 한 번만 · 하루에 하나
        let day = Date()
        XCTAssertTrue(FeatureNudge.mayAsk(.secure, now: day))
        FeatureNudge.record(.secure, .no, now: day)
        XCTAssertFalse(FeatureNudge.mayAsk(.secure, now: day.addingTimeInterval(86_400 * 3)), "괜찮아요 했으면 다시 묻지 않는다")
        XCTAssertFalse(FeatureNudge.mayAsk(.template, now: day), "하루에 하나까지")
        XCTAssertTrue(FeatureNudge.mayAsk(.template, now: day.addingTimeInterval(86_400)))

        // 3. 켜면 그 자리가 생긴다: 최근은 목록 · 키보드의 '최근' 스위치를, 분류는 분류 기능을 같이 켠다
        XCTAssertFalse(FeatureSet.isOn(.recent))
        FeatureSet.set(.recent, on: true)
        XCTAssertTrue(KeyboardPrefs.showRecentClipsTab.value())
        FeatureSet.set(.category, on: true)
        XCTAssertTrue(CategoryStore.shared.isFeatureEnabled)
        XCTAssertFalse(FeatureNudge.mayAsk(.recent, now: day.addingTimeInterval(86_400 * 9)), "이미 켠 기능은 권하지 않는다")

        // 5. 졸업: 손에 붙기 전에는 단순한 화면, 손에 붙거나 다섯을 다 켜면 원래 메뉴 · 탭 · 팁. 한 번 졸업하면 그대로
        XCTAssertFalse(FeatureSet.hasGraduated(level: .used), "처음 쓰는 사람은 아직 단순한 화면이다")
        XCTAssertTrue(FeatureSet.hasGraduated(level: .fluent), "손에 붙으면 숨겨 둔 메뉴가 열린다")
        XCTAssertTrue(FeatureSet.hasGraduated(level: .browsing), "한 번 졸업하면 다시 숨지 않는다")
        groupDefaults?.removeObject(forKey: DefaultsKey.blankStartGraduated)
        AppFeature.allCases.forEach { FeatureSet.set($0, on: true) }
        XCTAssertTrue(FeatureSet.hasGraduated(level: .browsing), "다섯을 다 켜면(전부 쓸래요) 졸업이다")

        // 4. 조합: 켠 것이 조합과 같으면 그 조합, 하나씩 바꾸면 어느 조합도 아니다
        XCTAssertNil(FeaturePreset.matching([.recent, .category]))
        XCTAssertEqual(FeaturePreset.matching([.template, .recent]), .reply)
        XCTAssertEqual(FeatureNudge.recommendedPreset(memos: [("문의 답장", "{이름}님 안녕하세요")]), .reply)
        XCTAssertEqual(FeatureNudge.recommendedPreset(memos: [("집", "서울")]), .simple)
    }

    private func rawMemoFile() -> String {
        guard let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppGroup.identifier)?
            .appendingPathComponent(StorageFile.memos),
              let data = try? Data(contentsOf: url) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    private func stored(titled title: String) -> Memo? {
        (try? MemoStore.shared.load(type: .memo))?.first { $0.title == title }
    }

    // MARK: - 칸 안에 내용 보이기

    /// 설정 ▸ 단축어 표시 ▸ 칸 안에 내용 보이기. 고른 적이 없는 사람은 예전 켬/끔 그대로여야 한다.
    func test_칸_안에_내용_보이기는_고르기_전에는_예전_설정을_따르고_고르면_그대로다() {
        XCTAssertEqual(ContentPreviewMode.resolve(raw: "", legacyHintEnabled: false), .off)
        XCTAssertEqual(ContentPreviewMode.resolve(raw: "", legacyHintEnabled: true), .hint)
        XCTAssertEqual(ContentPreviewMode.resolve(raw: "always", legacyHintEnabled: false), .always)
        XCTAssertEqual(ContentPreviewMode.resolve(raw: "off", legacyHintEnabled: true), .off)
        // 모르는 값(다음 버전이 쓴 값)을 만나도 죽지 않고 예전 설정으로 돌아간다.
        XCTAssertEqual(ContentPreviewMode.resolve(raw: "someday", legacyHintEnabled: true), .hint)
    }

    // MARK: - 설정 찾기

    /// 설정 맨 위 검색과 갈래 줄의 요약. 어디 있는지 몰라도 이름이나 비슷한 말로 찾아가야 한다.
    func test_설정은_이름이나_비슷한_말로_찾고_갈래_줄에_안에_든_것이_보인다() throws {
        // 시험 기기의 언어가 무엇이든 돌도록 글자는 표에서 꺼내 쓴다.
        func entry(_ id: String) throws -> SettingsEntry {
            try XCTUnwrap(SettingsDirectory.entries.first { $0.id == id }, id)
        }
        // "키보드 언어를 더하려면 어디로 가나" (2026-11 사용자 의견)
        let languages = try entry("keyboard.languages")
        XCTAssertEqual(SettingsDirectory.search(languages.title).first?.id, languages.id)
        // 이름에 없는 말(숨은 말)로도 찾는다.
        let hidden = try XCTUnwrap(languages.keywords.split(separator: ",").first).trimmingCharacters(in: .whitespaces)
        XCTAssertTrue(SettingsDirectory.search(hidden).contains { $0.id == languages.id })
        // 띄어쓰기 · 대소문자를 가리지 않는다.
        let layout = try entry("keyboard.layout")
        let squashed = layout.title.filter { !$0.isWhitespace }.uppercased()
        XCTAssertEqual(SettingsDirectory.search(squashed).first?.id, layout.id)
        // 이름이 맞는 것이 길(갈래 이름)만 맞는 것보다 앞에 선다.
        let keyboardResults = SettingsDirectory.search(SettingsCategory.keyboard.title)
        XCTAssertFalse(keyboardResults.isEmpty)
        XCTAssertTrue(SettingsDirectory.search("").isEmpty)
        XCTAssertTrue(SettingsDirectory.search("zzqqxx없는설정").isEmpty)

        // 한 줄 한 줄이 따로 찾아져야 한다. 같은 id 가 둘이면 결과 목록이 엉킨다.
        let ids = SettingsDirectory.entries.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
        // 갈래마다 검색에 걸릴 줄이 있고, 사용 기록(줄이 하나뿐)말고는 갈래 줄 아래 요약이 선다.
        for category in SettingsCategory.allCases {
            XCTAssertTrue(SettingsDirectory.entries.contains { $0.category == category }, category.rawValue)
        }
        XCTAssertEqual(SettingsCategory.keyboard.summary?.hasPrefix(languages.title), true)
        XCTAssertNil(SettingsCategory.usage.summary)
    }

    // MARK: - VoiceOver 소리 안내

    /// VoiceOver 를 켜고 들어온 사람에게만, 처음 한 번 저절로 읽는다. 다시 듣는 길을 안내 안에서 말한다.
    func test_VoiceOver_를_켜고_들어오면_한_번만_소리로_안내하고_다시_듣는_길을_말한다() {
        XCTAssertTrue(VoiceOverWelcome.isDue(voiceOverRunning: true, heard: false))
        XCTAssertFalse(VoiceOverWelcome.isDue(voiceOverRunning: true, heard: true))
        // 눈으로 보는 사람(VoiceOver 꺼짐)에게는 아무것도 하지 않는다.
        XCTAssertFalse(VoiceOverWelcome.isDue(voiceOverRunning: false, heard: false))

        let copyFirst = VoiceOverWelcome.message(cardTapOpensMenu: false)
        let menuFirst = VoiceOverWelcome.message(cardTapOpensMenu: true)
        // 안내 끝에서 다시 듣는 동작의 이름을 그대로 말해야 찾아간다.
        XCTAssertTrue(copyFirst.contains(VoiceOverWelcome.replayActionName))
        XCTAssertTrue(menuFirst.contains(VoiceOverWelcome.replayActionName))
        // 카드를 두 번 탭하면 무엇이 되는지는 설정을 따른다.
        XCTAssertNotEqual(copyFirst, menuFirst)
    }

    // MARK: - 키 색

    /// 키 색을 직접 골랐으면 키는 그 색 그대로다. 즐겨찾기 분홍 · 카테고리 색을 덧입히지 않는다.
    func test_키_색을_직접_고르면_즐겨찾기_카테고리_색을_덧입히지_않는다() {
        // "흰색으로 바꿔도 테두리가 분홍으로 남는다" (2026-11 사용자 신고)
        XCTAssertNil(KeyboardView.keyTint(category: .clipFavorite, customKeyColorChosen: true))
        // 고르지 않은 사람은 예전 그대로 즐겨찾기 · 카테고리 색이 보인다.
        XCTAssertEqual(KeyboardView.keyTint(category: .clipFavorite, customKeyColorChosen: false), .clipFavorite)
        XCTAssertNil(KeyboardView.keyTint(category: nil, customKeyColorChosen: false))
    }

    /// 템플릿 단축어 테두리는 고른 키컬러를 따른다. 보라로 박혀 있지 않다.
    func test_템플릿_테두리는_고른_키컬러를_따른다() {
        // "Blue 로 바꿔도 단축어 테두리가 분홍으로 남는다" (2026-11 사용자 신고, 즐겨찾기 없이 모두 일반)
        let template = Memo(title: "t", value: "Hello {name}", templateVariables: ["{name}"])
        XCTAssertTrue(template.isTemplate)
        let style = MemoTypeStyle.border(for: template, visualCuesVisible: true, accent: .blue)
        XCTAssertEqual(style.color, .blue)
        XCTAssertNotEqual(style.color, .purple)
        // 구분은 선 모양이 맡는다. 템플릿은 실선.
        XCTAssertTrue(style.dash.isEmpty)
        // 구분 표시를 끄면 아무것도 그리지 않는다.
        XCTAssertEqual(MemoTypeStyle.border(for: template, visualCuesVisible: false, accent: .blue).lineWidth, 0)
    }

    // MARK: - 방금 복사함 카드 (1점 리뷰 "Scam", 2026-11)

    /// 숫자만 복사하고 앱을 열면 카드가 그것을 "내 계좌번호" 라 부르며 한 번에 저장하자고 했다.
    /// 분류 규칙이 숫자 10~14자리면 무엇이든 계좌로 보는 약한 규칙이라, 주문번호에도 그랬다.
    /// 확신이 있는 카드번호는 그 이름으로 부르되 '내' 는 붙이지 않고, 카드에는 끝 네 자리만 보인다.
    func test_숫자만_복사하면_카드가_계좌번호라_부르지_않고_확실한_카드번호는_끝_네_자리만_보인다() throws {
        let list = ClipKeyboardListViewModel()

        // 1. 숫자만 (목록이 클립보드를 읽고 하는 그대로)
        let digits = "3333081234567"
        let guess = ClipboardClassificationService.shared.classify(content: digits)
        list.value = digits
        list.clipboardDetectedType = FreshClipboardPresentation.displayedType(guess.type, confidence: guess.confidence)
        XCTAssertEqual(list.clipboardDetectedType, .text, "확신 없이 계좌번호라 부르지 않는다")
        XCTAssertFalse(list.suggestedClipboardTitle.contains(ClipboardItemType.bankAccount.localizedName))
        list.saveClipboardAsMemo()
        let saved = try XCTUnwrap(try MemoStore.shared.load(type: .memo).first { $0.value == digits })
        XCTAssertFalse(saved.title.contains(ClipboardItemType.bankAccount.localizedName),
                       "원탭 저장도 '내 계좌번호' 로 저장하지 않는다")

        // 2. 체크섬이 맞는 카드번호
        let card = "4111 1111 1111 1111"
        let cardGuess = ClipboardClassificationService.shared.classify(content: card)
        let shown = FreshClipboardPresentation.displayedType(cardGuess.type, confidence: cardGuess.confidence)
        XCTAssertEqual(shown, .creditCard)
        list.value = card
        list.clipboardDetectedType = shown
        XCTAssertEqual(list.suggestedClipboardTitle, ClipboardItemType.creditCard.localizedName, "'내' 를 붙이지 않는다")
        XCTAssertEqual(FreshClipboardPresentation.preview(card, type: shown), "\u{2022}\u{2022}\u{2022}\u{2022} 1111")
    }

    // MARK: - 복사 기록 무료 한도 (페이월 노출 1.3%, 2026-11)

    /// 무료 기간이 끝난 무료 사용자의 복사 기록은 한도까지만 남고 넘친 것은 말없이 잘렸다.
    /// 한도 설명과 페이월(`LimitType.clipboardHistory`)은 있었는데 아무 데도 이어져 있지 않았다.
    /// 이제 목록 '최근' 끝에 한 줄이 서고, 누르면 그 페이월이 열린다. 저절로 뜨지는 않는다.
    func test_무료_기간이_끝나_복사_기록이_한도에_닿으면_목록_끝에서_페이월로_잇는다() throws {
        try XCTSkipIf(ProFeatureManager.isPro || ProFeatureManager.isGrandfathered || ProFeatureManager.isInTrial
                      || ProFeatureManager.purchasedTier >= .plus,
                      "이 기기가 이미 열려 있어 무료 한도를 볼 수 없다")
        let ended = FreeUsePeriodEnded()
        defer {
            ended.restore()
            try? ClipboardHistoryStore.shared.save([])
        }
        try ClipboardHistoryStore.shared.save([])
        XCTAssertFalse(ProFeatureManager.hasFullAccess)

        let limit = ProFeatureManager.freeClipboardHistoryLimit
        for index in 0..<(limit + 3) {
            try ClipboardHistoryStore.shared.add(content: "복사한 글 \(index)")
        }
        let stored = try ClipboardHistoryStore.shared.load()
        XCTAssertEqual(stored.count, limit, "무료 한도까지만 남는다(한도는 그대로다)")

        XCTAssertTrue(RecentClipsPage.showsHistoryCapNote(hasFullAccess: ProFeatureManager.hasFullAccess,
                                                          storedCount: stored.count, isFiltering: false),
                      "잘려 나가는 사람에게 목록 끝에서 알려야 한다")
        XCTAssertFalse(RecentClipsPage.showsHistoryCapNote(hasFullAccess: ProFeatureManager.hasFullAccess,
                                                           storedCount: stored.count, isFiltering: true),
                       "찾는 중에는 끼어들지 않는다")
        XCTAssertEqual(ProFeatureManager.LimitType.clipboardHistory.analyticsKey, "clipboard_history")
    }

    // MARK: - 동영상 단축어 (2026-11 중국 사용자 요청 "啥时候能快捷发视频")

    /// 동영상을 붙여 저장하면 동영상이 값인 단축어가 되고, 키보드 목록에 실리고, 누르면
    /// 클립보드에 얹힌다. 파일이 없거나(다른 기기에서 만든 것) 키보드 한도보다 크면
    /// 얹지 않고 할 말을 돌려준다. 어느 쪽도 던지거나 죽지 않는다.
    func test_동영상을_붙여_저장하면_키보드에서_누를_때_클립보드에_얹고_없거나_크면_말한다() async throws {
        // 줄이기(AVAssetExportSession)는 시험에서 돌리지 않는다. 줄인 뒤의 임시 파일을 흉내 낸다.
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("video-test-\(UUID().uuidString).mp4")
        try Data(repeating: 7, count: 1024).write(to: temp)

        // 1. 앱에서 붙여 저장한다. 글이 남아 있어도 동영상이 값이다.
        let closed = expectation(description: "저장하면 저장 화면이 닫혀야 한다")
        let add = makeAddViewModel()
        add.keyword = "인사 영상"
        add.value = "남은 글"
        add.attachedVideoURL = temp
        XCTAssertTrue(add.hasContent)
        add.saveMemo { closed.fulfill() }
        await fulfillment(of: [closed], timeout: 3)

        let saved = try XCTUnwrap(stored(titled: "인사 영상"))
        let fileName = try XCTUnwrap(saved.videoFileName)
        defer { try? VideoStore.url(fileName: fileName).map { try FileManager.default.removeItem(at: $0) } }
        XCTAssertTrue(saved.isVideo)
        XCTAssertEqual(saved.value, "", "동영상 단축어에 보이지 않는 글이 남으면 안 된다")
        XCTAssertNotNil(VideoStore.url(fileName: fileName), "App Group 으로 옮겨져야 키보드가 읽는다")
        XCTAssertFalse(FileManager.default.fileExists(atPath: temp.path), "임시 파일은 옮겨진다")
        XCTAssertEqual(MemoTypeStyle.symbolName(for: saved), AppSymbol.videoFill)

        // 2. 키보드 목록에 실린다
        XCTAssertEqual(KeyboardMemoFeed.reload(), 1)
        XCTAssertEqual(clipMemos.first?.id, saved.id)

        // 3. 누르면 클립보드에 얹힌다(키보드 · 앱 목록이 같은 문을 지난다)
        XCTAssertEqual(VideoStore.copyToPasteboard(fileName: fileName, limit: VideoStore.keyboardCopyLimit), .copied)
        XCTAssertEqual(UIPasteboard.general.data(forPasteboardType: UTType.mpeg4Movie.identifier)?.count, 1024)

        let list = ClipKeyboardListViewModel()
        list.loadMemos()
        UIPasteboard.general.string = "다른 것"
        list.finalizeCopy(memo: saved, processedValue: "")
        XCTAssertEqual(UIPasteboard.general.data(forPasteboardType: UTType.mpeg4Movie.identifier)?.count, 1024,
                       "앱 목록에서 눌러도 동영상이 얹혀야 한다")
        XCTAssertEqual(stored(titled: "인사 영상")?.clipCount, 1)

        // 4. 크거나 없으면 얹지 않고 말한다
        let tooLarge = VideoStore.copyToPasteboard(fileName: fileName, limit: 10)
        XCTAssertEqual(tooLarge, .tooLarge)
        XCTAssertNotNil(VideoStore.message(for: tooLarge))
        let missing = VideoStore.copyToPasteboard(fileName: "없는-파일.mp4", limit: VideoStore.keyboardCopyLimit)
        XCTAssertEqual(missing, .missing)
        XCTAssertNotNil(VideoStore.message(for: missing))
        XCTAssertEqual(VideoStore.copyToPasteboard(fileName: "", limit: .max), .missing)

        // 5. 동영상이 없는 단축어는 파일에 새 칸을 쓰지 않는다(옛 판 · 다른 기기 하위 호환)
        let plain = try JSONEncoder().encode(Memo(title: "글", value: "값"))
        XCTAssertFalse(String(decoding: plain, as: UTF8.self).contains("videoFileName"))
        let decoded = try JSONDecoder().decode(Memo.self, from: plain)
        XCTAssertFalse(decoded.isVideo)
    }

    // MARK: - 복사한 글로 만들기 · 공유 · 이미지 속 날짜 (2026-12-04)

    func test_복사한_글로_만들면_모양에_맞는_이름과_다듬은_값이_제안되고_더하기에서는_같은_글로_한_번만_묻는다() throws {
        let list = ClipKeyboardListViewModel()

        // 1. 링크: 사이트가 이름이 되고 추적 꼬리표가 떨어진다. 한 번 눌러 저장해도 다듬은 값이다
        let link = "https://www.example.com/item/42?utm_source=share&id=7&fbclid=abc"
        list.value = link
        list.clipboardDetectedType = .url
        XCTAssertEqual(list.suggestedClipboardTitle, "example.com")
        XCTAssertEqual(list.clipboardSuggestion.value, "https://www.example.com/item/42?id=7")
        list.saveClipboardAsMemo()
        XCTAssertNotNil(try MemoStore.shared.load(type: .memo).first { $0.value == "https://www.example.com/item/42?id=7" })

        // 2. 은행 이름이 같이 있으면 계좌라고 부르고, 그 이름을 붙인다
        let account = ShortcutSuggester.suggest(for: "국민 123456-01-234567 홍길동")
        XCTAssertEqual(account.kind, .bankAccount)
        XCTAssertTrue(account.title.hasPrefix("국민"))
        XCTAssertTrue(account.isSensitive)

        // 3. 제안기가 모르는 종류는 분류기의 이름을 쓴다
        let plain = ShortcutSuggester.suggest(for: "M12345678")
        XCTAssertEqual(ClipKeyboardListViewModel.suggestedTitle(for: plain, detectedType: .passportNumber),
                       ClipboardItemType.passportNumber.suggestedMemoTitle)

        // 4. + 를 눌렀을 때: 지금 클립보드에 있고, 저장한 적 없고, 물어본 적 없을 때만 묻는다
        let text = "회의실 예약은 총무팀에 문의해 주세요"
        func asks(current: Int = 5, saved: [String] = [], asked: String? = nil) -> Bool {
            ClipKeyboardListViewModel.shouldOfferClipboardCreate(text: text, readChangeCount: 5, currentChangeCount: current,
                                                                 savedValues: saved, askedDigest: asked)
        }
        XCTAssertTrue(asks())
        XCTAssertFalse(asks(current: 6), "그 뒤에 다른 것을 복사했으면 묻지 않는다")
        XCTAssertFalse(asks(saved: [text]), "이미 단축어로 있는 글은 묻지 않는다")
        XCTAssertFalse(asks(asked: ClipKeyboardListViewModel.clipboardDigest(text)), "같은 글로 두 번 묻지 않는다")
        XCTAssertFalse(ClipKeyboardListViewModel.shouldOfferClipboardCreate(text: nil, readChangeCount: nil, currentChangeCount: 5,
                                                                             savedValues: [], askedDigest: nil))
    }

    func test_공유로_단축어를_만들고_앱에_돌아오면_그_단축어가_있는_탭으로_가서_알린다() throws {
        // 1. 글과 링크를 따로 넘기는 앱: 짧은 한 줄은 제목, 값은 링크
        let page = ShortcutSuggester.combineShared(texts: ["오늘의 뉴스"], urls: ["https://news.example.com/1"])
        XCTAssertEqual(page.value, "https://news.example.com/1")
        XCTAssertEqual(page.title, "오늘의 뉴스")
        // 글이 링크를 이미 담고 있으면 글 그대로, 긴 글이면 아래에 링크를 붙인다
        XCTAssertEqual(ShortcutSuggester.combineShared(texts: ["보세요 https://a.example.com"], urls: ["https://a.example.com"]).value,
                       "보세요 https://a.example.com")
        XCTAssertEqual(ShortcutSuggester.combineShared(texts: ["첫 줄\n둘째 줄"], urls: ["https://b.example.com"]).value,
                       "첫 줄\n둘째 줄\nhttps://b.example.com")

        // 2. 확장이 저장하고 이름을 남겼다. 앱이 '최근' 탭을 보고 있어도 그 단축어가 있는 탭으로 간다
        let title = "공유로 온 것 \(UUID().uuidString.prefix(6))"
        var memos = try MemoStore.shared.load(type: .memo)
        memos.insert(Memo(title: title, value: "https://news.example.com/1"), at: 0)
        try MemoStore.shared.save(memos: memos, type: .memo)
        AppGroup.defaults?.set(title, forKey: DefaultsKey.sharedShortcutPendingTitle)

        let list = ClipKeyboardListViewModel()
        list.loadMemos()
        list.selectedCategoryTab = .recent
        list.consumeSharedShortcutNotice()
        XCTAssertNotEqual(list.selectedCategoryTab, .recent)
        XCTAssertTrue(list.memos(for: list.selectedCategoryTab).contains { $0.title == title })
        XCTAssertTrue(list.toastMessage.contains(title))
        XCTAssertNil(AppGroup.defaults?.string(forKey: DefaultsKey.sharedShortcutPendingTitle), "한 번 알리면 끝이다")
    }

    func test_이미지에서_읽은_글이_쿠폰이면_만료_전에_날짜만_있으면_하루_전에_알린다() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 15)))
        func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: year, month: month, day: day))!
        }

        // 1. 쿠폰: 기간이 적혀 있으면 끝나는 날이 만료일이다
        let coupon = try XCTUnwrap(ImageDateFinder.find(in: "스타벅스 아메리카노 T\n모바일 교환권\n유효기간 2026.12.01 ~ 2026.12.31",
                                                        now: now, calendar: calendar))
        XCTAssertTrue(coupon.isCoupon)
        XCTAssertEqual(coupon.date, day(2026, 12, 31))
        // 3일 전 · 하루 전 아침 9시
        let couponFires = ImageDateReminderCenter.fireDates(for: coupon.date, isCoupon: true, now: now, calendar: calendar)
        XCTAssertEqual(couponFires, [calendar.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 9))!,
                                     calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 9))!])

        // 2. 쿠폰이 아니어도 다가올 날짜가 있으면 하루 전에
        let ticket = try XCTUnwrap(ImageDateFinder.find(in: "치과 예약 안내\n12월 10일 오후 2시", now: now, calendar: calendar))
        XCTAssertFalse(ticket.isCoupon)
        XCTAssertEqual(ticket.date, day(2026, 12, 10))
        XCTAssertEqual(ImageDateReminderCenter.fireDates(for: ticket.date, isCoupon: false, now: now, calendar: calendar),
                       [calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 9))!])

        // 3. 내일이 그날이고 하루 전 아침이 이미 지났으면 그날 아침에
        XCTAssertEqual(ImageDateReminderCenter.fireDates(for: day(2026, 12, 5), isCoupon: true, now: now, calendar: calendar),
                       [calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 9))!])

        // 4. 지난 날짜뿐이거나 날짜가 없으면 알릴 것이 없다
        XCTAssertNil(ImageDateFinder.find(in: "쿠폰 유효기간 2026.11.30 까지", now: now, calendar: calendar))
        XCTAssertNil(ImageDateFinder.find(in: "영수증 합계 12,000원", now: now, calendar: calendar))
        XCTAssertEqual(ImageDateFinder.find(in: "Gift Card\nValid until Dec 31, 2026", now: now, calendar: calendar)?.date, day(2026, 12, 31))
    }

    // MARK: - 넣은 글의 모양을 알아보고 맞춘다 (2026-12 사용자 요청)

    /// 아이디 · 비밀번호를 붙여넣으면 키 하나가 차례로 넣는 로그인으로, 이메일 · 카드번호는 그 이름으로 만든다.
    /// 사람이 지은 이름은 덮지 않고, 맞춘 것은 되돌릴 수 있다. 일괄 추가도 같은 규칙이다.
    func test_넣은_글이_로그인이면_한_키가_아이디와_비밀번호를_차례로_넣고_되돌릴_수_있다() throws {
        // 1. 알아보는 모양들
        let labeled = ShortcutSuggester.suggest(for: "네이버\n아이디: leeo99\n비밀번호: abc123!")
        XCTAssertEqual(labeled.kind, .login)
        XCTAssertEqual(labeled.title, "네이버")
        XCTAssertEqual(labeled.steps, ["leeo99", "abc123!"])
        XCTAssertTrue(labeled.isSensitive)
        XCTAssertEqual(labeled.value, "네이버\n아이디: leeo99\n비밀번호: abc123!", "값 하나만 저장하는 길에서 비밀번호가 사라지면 안 된다")
        XCTAssertEqual(ShortcutSuggester.suggest(for: "PW: hunter22\nID: me@example.com").steps, ["me@example.com", "hunter22"])
        XCTAssertEqual(ShortcutSuggester.suggest(for: "me@example.com\nhunter22").kind, .login)

        // 2. 로그인이 아닌 두 줄
        XCTAssertNotEqual(ShortcutSuggester.suggest(for: "홍길동\n010-1234-5678").kind, .login)
        XCTAssertNotEqual(ShortcutSuggester.suggest(for: "me@example.com\n안녕하세요").kind, .login)
        XCTAssertNotEqual(ShortcutSuggester.suggest(for: "회의는 3시\n장소는 2층 회의실").kind, .login)

        // 3. 새 단축어 화면: 붙여넣으면 맞춰 둔다
        let add = makeAddViewModel()
        add.value = "me@example.com\nhunter22"
        add.recognizePattern()
        XCTAssertEqual(add.recognizedKind, .login)
        let loginTitle = ShortcutSuggester.suggest(for: "me@example.com\nhunter22").title
        XCTAssertTrue(loginTitle.hasSuffix("example.com"))
        XCTAssertEqual(add.keyword, loginTitle)
        XCTAssertEqual(add.value, "me@example.com")
        XCTAssertEqual(add.continuations.map(\.text), ["hunter22"])

        // 4. 되돌리면 넣은 그대로, 같은 글로 다시 맞추지 않는다
        add.undoRecognition()
        XCTAssertEqual(add.value, "me@example.com\nhunter22")
        XCTAssertTrue(add.continuations.isEmpty)
        XCTAssertEqual(add.keyword, "")
        add.recognizePattern()
        XCTAssertNil(add.recognizedKind, "되돌린 것을 다시 바꾸면 안 된다")

        // 5. 사람이 지은 이름은 덮지 않는다. 이메일은 이메일로
        let email = makeAddViewModel()
        email.keyword = "회사 메일"
        email.value = "mailto:leeo@company.com"
        email.recognizePattern()
        XCTAssertEqual(email.keyword, "회사 메일")
        XCTAssertEqual(email.value, "leeo@company.com")
        XCTAssertEqual(email.recognizedKind, .email)

        // 6. 저장하면 스택 하나
        let login = makeAddViewModel()
        login.value = "me@example.com\nhunter22"
        login.recognizePattern()
        login.saveMemo {}
        let saved = try XCTUnwrap(stored(titled: loginTitle))
        XCTAssertEqual(SecureMemoCrypto.decryptSteps(saved.stackValues), ["me@example.com", "hunter22"])

        // 6-1. 쓰는 중에 이메일로 먼저 알아봤어도, 로그인이 되면 앱이 채운 이름은 로그인 이름으로 바뀐다
        let typing = makeAddViewModel()
        typing.value = "me@example.com"
        typing.recognizePattern()
        XCTAssertEqual(typing.recognizedKind, .email)
        typing.value = "me@example.com\nhunter22"
        typing.recognizePattern()
        XCTAssertEqual(typing.recognizedKind, .login)
        XCTAssertEqual(typing.keyword, loginTitle)

        // 7. 카드 묶음: 번호 · 유효기간 · CVC 를 차례로. 카드 이름이 키 이름
        let card = ShortcutSuggester.suggest(for: "신한카드\n4111 1111 1111 1111\n12/28\nCVC 123")
        XCTAssertEqual(card.kind, .creditCard)
        XCTAssertEqual(card.title, "신한카드")
        XCTAssertEqual(card.steps, ["4111 1111 1111 1111", "12/28", "123"])
        XCTAssertTrue(card.isSensitive)
        XCTAssertTrue(ShortcutSuggester.suggest(for: "4111 1111 1111 1111").steps.isEmpty, "번호 한 줄은 그냥 카드번호")

        // 8. 연락처: 이름 · 전화번호 · 이메일을 차례로. QR 로는 연락처 카드
        let contact = ShortcutSuggester.suggest(for: "홍길동\n010-1234-5678\nhong@example.com")
        XCTAssertEqual(contact.kind, .contact)
        XCTAssertEqual(contact.title, "홍길동")
        XCTAssertEqual(contact.steps, ["홍길동", "010-1234-5678", "hong@example.com"])
        XCTAssertFalse(contact.isSensitive)
        let contactMemo = Memo(title: "홍길동", value: "홍길동", stackValues: contact.steps)
        XCTAssertTrue(QRShare.canShare(contactMemo))
        XCTAssertEqual(QRShare.payload(for: contactMemo),
                       "BEGIN:VCARD\nVERSION:3.0\nFN:홍길동\nTEL:010-1234-5678\nEMAIL:hong@example.com\nEND:VCARD")
        XCTAssertFalse(QRShare.canShare(Memo(title: "로그인", value: "a", stackValues: ["me@example.com", "hunter22"])),
                       "로그인 스택은 QR 로 담지 않는다")
        XCTAssertNotEqual(ShortcutSuggester.suggest(for: "국민\n123456-01-234567").kind, .contact)
    }

    // MARK: - QR 코드로 넘긴다 (2026-12 사용자 요청)

    /// 가진 링크 · 연락처를 상대 카메라로 넘긴다. 찍으면 바로 열려야 하니 전화번호는 걸기,
    /// 이메일은 메일 쓰기 모양으로 담는다. 보안 단축어 · 빈칸이 남은 템플릿 · 스택은 담지 않는다.
    func test_링크_전화번호_이메일은_카메라가_바로_여는_QR로_담고_보안_템플릿은_담지_않는다() throws {
        let link = Memo(title: "포트폴리오", value: " https://m1zz.github.io/ClipKeyboard ")
        let phone = Memo(title: "내 번호", value: "010-1234-5678", autoDetectedType: .phone)
        let email = Memo(title: "메일", value: "hello@example.com", autoDetectedType: .email)

        // 1. 담는 글: 링크는 그대로, 번호는 tel:, 이메일은 mailto:
        XCTAssertEqual(QRShare.payload(for: link), "https://m1zz.github.io/ClipKeyboard")
        XCTAssertEqual(QRShare.payload(for: phone), "tel:01012345678")
        XCTAssertEqual(QRShare.payload(for: email), "mailto:hello@example.com")

        // 2. 그림이 실제로 만들어진다
        XCTAssertNotNil(QRShare.image(for: QRShare.payload(for: link)))

        // 3. 담을 수 있는 것과 없는 것
        XCTAssertTrue(QRShare.canShare(link))
        XCTAssertFalse(QRShare.canShare(Memo(title: "카드", value: "smenc1:abc", isSecure: true)), "보안 단축어가 QR 로 샌다")
        XCTAssertFalse(QRShare.canShare(Memo(title: "인사", value: "안녕하세요 {이름}님", templateVariables: ["{이름}"])), "빈칸이 남은 템플릿")
        XCTAssertFalse(QRShare.canShare(Memo(title: "빈", value: "   ")))
        XCTAssertFalse(QRShare.canShare(Memo(title: "긴 글", value: String(repeating: "가", count: 500))), "카메라가 못 읽을 만큼 길다")
    }

    // MARK: - 일괄 가져오기는 임시함을 거친다 (2026-12 사용자 요청)

    /// 한 번에 수십 개를 가져오면 저장하는 순간 내 목록과 키보드가 통째로 바뀐다.
    /// 가져온 것은 임시함에서 기다리고, 고른 것 · 전부만 내 단축어에 들어가고, 버린 것은 들어가지 않는다.
    func test_일괄_가져오기는_임시함에서_기다렸다가_고른_것만_내_단축어에_들어간다() throws {
        let inbox = ImportInbox.shared
        for memo in inbox.items { try inbox.discard(memo.id) }
        defer { for memo in inbox.items { try? inbox.discard(memo.id) } }

        let kept = Memo(title: "세끼", value: "세끼: 사진 식단 일기 https://apps.apple.com/app/id6755164924")
        let dropped = Memo(title: "라포맵", value: "https://apps.apple.com/app/id6754888089")
        let rest = Memo(title: "달빛", value: "https://apps.apple.com/app/id1626715109")

        // 1. 가져오면 임시함에만 있다. 내 단축어 · 키보드는 그대로다
        try inbox.stage([kept, dropped, rest])
        XCTAssertEqual(inbox.items.map(\.id), [kept.id, dropped.id, rest.id])
        XCTAssertTrue(try MemoStore.shared.load(type: .memo).isEmpty, "가져오기만 했는데 내 단축어에 들어갔다")

        // 2. 하나를 누르면 그것만 들어가고 임시함에서 빠진다
        XCTAssertEqual(try inbox.accept([kept.id]), 1)
        XCTAssertEqual(try MemoStore.shared.load(type: .memo).map(\.id), [kept.id])
        XCTAssertFalse(inbox.items.contains { $0.id == kept.id })

        // 3. 버린 것은 들어가지 않는다
        try inbox.discard(dropped.id)

        // 4. 모두 추가는 남은 것을 뒤에 붙이고 임시함을 비운다. 두 번 눌러도 두 벌이 되지 않는다
        XCTAssertEqual(try inbox.acceptAll(), 1)
        XCTAssertEqual(try inbox.acceptAll(), 0)
        XCTAssertEqual(try MemoStore.shared.load(type: .memo).map(\.id), [kept.id, rest.id])
        XCTAssertTrue(inbox.items.isEmpty)
        XCTAssertEqual(ImportInbox.appending([rest], to: [kept, rest]).map(\.id), [kept.id, rest.id])

        // 5. 임시함 탭이 서고, 기다리는 개수가 배지에 든다
        XCTAssertTrue(ShortcutCandidates.showsTab(drafts: [], quickNotes: [], clips: [], imported: 2, saved: []))
        XCTAssertEqual(ShortcutCandidates.badge(drafts: 0, quickNotes: 0, frequent: 0, imported: 2), 2)
    }

    /// 키보드의 단축어 키를 누른 것과 같다(`KeyboardView.insertMemo` 가 쏘는 알림 그대로).
    /// 쓰면 지우기면 그쪽과 똑같이 윗줄 하나만 쏜다.
    private func tapOnKeyboard(_ memo: Memo) {
        NotificationCenter.default.post(name: .addTextEntry,
                                        object: memo.textToUse(),
                                        userInfo: ["memoId": memo.id])
    }

    private func settle() async {
        await Task.yield()
        try? await Task.sleep(for: .milliseconds(80))
    }

    // MARK: - 사진 찍어서 단축어 만들기 (2026-12 사용자 요청)

    /// 보고 옮겨 적던 것을 찍어서 바로 단축어로 만든다. 사진에서 고른 글이 새 단축어의 내용이 된다.
    /// 문질러 담거나 줄 하나를 고르면 그 글, 여러 줄을 이어 담았으면 줄 목록이 닫힐 때 줄바꿈으로 이은 글.
    /// 아무것도 안 담고 닫으면 빈 단축어가 열리지 않는다.
    func test_사진에서_고른_글이_새_단축어의_내용이_되고_안_고르면_열리지_않는다() {
        #if os(iOS)
        var draft = PhotoSnippetDraft()

        // 1. 문질러 담은 글은 그대로 내용이다(앞뒤 빈칸만 걷는다)
        XCTAssertEqual(draft.pick("  110-123-456789 \n"), "110-123-456789")

        // 2. 줄을 이어 담으면 닫힐 때 줄바꿈으로 이어진다. 한 번 쓰면 비워진다
        draft.append("서울 마포구 월드컵북로 396")
        draft.append("  누리꿈스퀘어 12층 ")
        draft.append("   ")
        XCTAssertEqual(draft.finish(), "서울 마포구 월드컵북로 396\n누리꿈스퀘어 12층")
        XCTAssertNil(draft.finish(), "같은 글로 단축어가 두 번 열린다")

        // 3. 이어 담다가 줄 하나를 고르면 고른 줄이 내용이고, 닫힐 때 또 열리지 않는다
        draft.append("신한은행")
        XCTAssertEqual(draft.pick("110-123-456789"), "110-123-456789")
        XCTAssertNil(draft.finish())

        // 4. 아무것도 안 담고 닫으면 열리지 않는다
        XCTAssertNil(draft.finish())
        XCTAssertNil(draft.pick("  \n"))

        // 5. 카메라가 없는 기기에서는 사진 보관함으로 연다
        XCTAssertEqual(PhotoTextSource.preferred,
                       UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .library)
        #endif
    }

    // MARK: - 새면 곤란한 값 (2026-12 사용자 요청)

    /// 카드번호를 저장할 때 유효기간과 비밀번호 앞 2자리를 함께 둔다. 따로 칸을 만들지 않고
    /// 이어지는 단계로 저장하므로, 키보드에서 한 키가 카드번호 · 유효기간 · 앞 2자리를 차례로 넣는다.
    func test_카드번호에_유효기간과_비밀번호_앞_2자리가_차례로_딸려_간다() {
        // 1. 적는 대로 모양이 잡힌다. 구분자는 다음 글자가 있을 때만(지울 수 있게)
        XCTAssertEqual(CardDetails.formatExpiry("1"), "1")
        XCTAssertEqual(CardDetails.formatExpiry("12"), "12")
        XCTAssertEqual(CardDetails.formatExpiry("122"), "12/2")
        XCTAssertEqual(CardDetails.formatExpiry("12/28"), "12/28")
        XCTAssertEqual(CardDetails.formatExpiry("12289"), "12/28")
        XCTAssertEqual(CardDetails.formatExpiry(CardDetails.formatExpiry("1228")), "12/28", "두 번 다듬으면 달라진다")
        XCTAssertEqual(CardDetails.formatPinPrefix("12ab34"), "12", "비밀번호 전체를 받으면 안 된다")

        // 2. 다 적은 것만 단계가 된다. 유효기간이 먼저, 앞 2자리가 다음
        XCTAssertEqual(CardDetails.steps(expiry: "12/28", pinPrefix: "34"), ["12/28", "34"])
        XCTAssertEqual(CardDetails.steps(expiry: "12/", pinPrefix: "3"), [], "적다 만 것이 저장된다")
        XCTAssertEqual(CardDetails.steps(expiry: "13/28", pinPrefix: "34"), ["34"], "13월이 저장된다")
        XCTAssertEqual(CardDetails.steps(expiry: "", pinPrefix: ""), [], "아무것도 안 적었는데 스택이 된다")

        // 3. 저장된 단축어는 한 키가 차례로 넣는 스택이다
        var memo = Memo(title: "카드", value: "1234-5678-9012-3456")
        memo.setStackValues([memo.value] + CardDetails.steps(expiry: "12/28", pinPrefix: "34"))
        XCTAssertEqual(memo.stackItems.map(\.value), ["1234-5678-9012-3456", "12/28", "34"])

        // 4. 고칠 때 다시 알아본다. 내가 더한 다른 단계는 순서 그대로 남는다
        let found = CardDetails.split(["홍길동", "12/28", "34", "56"])
        XCTAssertEqual(found.expiry, "12/28")
        XCTAssertEqual(found.pinPrefix, "34")
        XCTAssertEqual(found.rest, ["홍길동", "56"])
        XCTAssertNil(CardDetails.split(["123", "2028/12"]).expiry)
        XCTAssertNil(CardDetails.split(["123", "2028/12"]).pinPrefix)
    }

    /// CVC 는 넣고 싶은 사람만 넣는다. 넣으면 유효기간 다음에 들어가고, 잠금과 "이 기기에만 두기" 가 켜진다.
    func test_CVC는_원할_때만_넣고_넣으면_이_기기에만_잠근다() {
        // 1. 결제 화면의 칸 순서: 유효기간 · CVC · 앞 2자리. 적다 만 것은 저장하지 않는다
        XCTAssertEqual(CardDetails.steps(expiry: "12/28", cvc: "123", pinPrefix: "34"), ["12/28", "123", "34"])
        XCTAssertEqual(CardDetails.steps(expiry: "12/28", cvc: "12", pinPrefix: ""), ["12/28"], "적다 만 CVC 가 저장된다")
        XCTAssertEqual(CardDetails.formatCVC("12a345"), "1234")

        // 2. 고칠 때 다시 알아본다. 유효기간 바로 다음이 아닌 서너 자리 숫자는 사람이 더한 단계다
        let found = CardDetails.split(["12/28", "123", "34"])
        XCTAssertEqual([found.expiry, found.cvc, found.pinPrefix], ["12/28", "123", "34"])
        let own = CardDetails.split(["12/28", "홍길동", "1203"])
        XCTAssertNil(own.cvc)
        XCTAssertEqual(own.rest, ["홍길동", "1203"], "내가 더한 동 · 호수를 CVC 로 가져간다")

        // 3. CVC 를 다 적은 순간 켜진다. 사람이 끈 스위치는 다시 켜지 않는다
        let viewModel = MemoAddViewModel(memoRepository: MemoRepository())
        viewModel.cardCVC = "12"
        viewModel.noteCVC(was: "1")
        XCTAssertFalse(viewModel.deviceOnly)
        viewModel.cardCVC = "123"
        viewModel.noteCVC(was: "12")
        XCTAssertTrue(viewModel.deviceOnly)
        XCTAssertEqual(viewModel.isSecure, ProFeatureManager.isBiometricLockAvailable)
        viewModel.setDeviceOnly(false)
        viewModel.cardCVC = "124"
        viewModel.noteCVC(was: "12")
        XCTAssertFalse(viewModel.deviceOnly, "사람이 끈 것을 앱이 도로 켠다")
    }

    /// 새로 깐 사람의 단순한 편집 화면에서도 이미지를 붙일 수 있고, 붙인 것이 보인다.
    func test_단순한_편집_화면에서도_이미지를_붙이고_붙인_것이_보인다() {
        let viewModel = MemoAddViewModel(memoRepository: MemoRepository())

        // 1. 글만 있으면 글 상자 하나다. 쓰던 사람의 화면은 처음부터 원래 내용 칸이다
        XCTAssertTrue(viewModel.showsPlainContent(simple: true, attaching: false))
        XCTAssertFalse(viewModel.showsPlainContent(simple: false, attaching: false))

        // 2. 붙이기를 고른 순간 원래 내용 칸으로 바뀐다(고르기가 거기서 뜬다)
        XCTAssertFalse(viewModel.showsPlainContent(simple: true, attaching: true),
                       "붙이기를 골라도 글 상자만 남아 고를 곳이 없다")

        // 3. 붙인 그림이 있으면 다시 열어도 그림이 보인다
        viewModel.attachedImages = [ImageWrapper(image: UIImage())]
        XCTAssertTrue(viewModel.hasAttachment)
        XCTAssertFalse(viewModel.showsPlainContent(simple: true, attaching: false),
                       "이미지 단축어를 열었는데 글 상자만 보인다")

        // 4. 그림을 떼면 글 상자로 돌아온다
        viewModel.attachedImages = []
        XCTAssertTrue(viewModel.showsPlainContent(simple: true, attaching: false))
    }

    /// 카드 사진을 공유하면 카드로 알아보고 칸을 채운다. 번호는 모두 시험용 가짜 값이다.
    func test_카드_사진을_공유하면_번호와_유효기간과_CVC가_채워진다() {
        func line(_ text: String, _ x: Double, _ y: Double) -> CardPhotoLine { .init(text: text, x: x, y: y) }

        // 1. 세로 카드: 번호가 네 줄로 나뉘고, 마지막 줄 옆에 회원번호가 붙어 읽힌다
        let vertical = [
            line("9999 2222", 0.10, 0.90), line("테스트카드 the First", 0.30, 0.10),
            line("4111 DATE", 0.32, 0.40), line("1111", 0.33, 0.46), line("1111", 0.32, 0.52),
            line("1111 1234 5678 9012", 0.33, 0.58),
            line("12/28 123", 0.32, 0.66), line("고객센터 1588-0000", 0.30, 0.95)
        ]
        XCTAssertEqual(CardPhotoParser.parse(vertical),
                       CardPhotoScan(number: "4111-1111-1111-1111", expiry: "12/28", cvc: "123", name: "테스트카드 the First"))

        // 2. 가로 카드: 한 줄, 또는 높이가 같은 네 토막. 날짜가 둘이면 늦은 쪽이 유효기간이다
        let single = CardPhotoParser.parse([line("4111 1111 1111 1111", 0.1, 0.5), line("VALID FROM 01/24 THRU 01/29", 0.1, 0.6)])
        XCTAssertEqual(single?.number, "4111-1111-1111-1111")
        XCTAssertEqual(single?.expiry, "01/29")
        XCTAssertEqual(single?.cvc, "", "없는 CVC 를 지어낸다")
        let pieces = (0..<4).map { line($0 == 0 ? "4111" : "1111", 0.1 + Double($0) * 0.2, 0.5) }
        XCTAssertEqual(CardPhotoParser.parse(pieces.reversed())?.number, "4111-1111-1111-1111")
        XCTAssertEqual(CardPhotoParser.parse([line("3782 822463 10005", 0.1, 0.5)])?.number, "3782-822463-10005")

        // 3. 카드가 아니면 카드라고 하지 않는다: 검사 숫자가 틀린 번호, 전화번호, 떨어져 있는 숫자들
        // CVC 가 유효기간에 붙어 읽혀도 나눈다
        let joined = CardPhotoParser.parse([line("4111 1111 1111 1111", 0.1, 0.5), line("12/28123", 0.1, 0.6)])
        XCTAssertEqual([joined?.expiry, joined?.cvc], ["12/28", "123"])
        // 빗금이 사라지거나 1 로 읽히고, 사이가 줄표로 읽혀도 알아본다. 연도가 엉뚱하면 믿지 않는다
        for text in ["1228 123", "12128 123", "12/28-123"] {
            let scan = CardPhotoParser.parse([line("4111 1111 1111 1111", 0.1, 0.5), line(text, 0.1, 0.6)])
            XCTAssertEqual([scan?.expiry, scan?.cvc], ["12/28", "123"], text)
        }
        XCTAssertEqual(CardPhotoParser.parse([line("4111 1111 1111 1111", 0.1, 0.5), line("1299 123", 0.1, 0.6)])?.expiry, "")
        // 옆 글자가 빈칸 없이 붙은 세로 카드 · 두 줄로 나뉜 번호 · 줄표 유효기간 · 아멕스의 네 자리 보안 코드
        let glued = CardPhotoParser.parse([line("411112/28 123", 0.4, 0.40), line("1111", 0.4, 0.44), line("1111", 0.4, 0.48),
                                           line("1111112233445566", 0.4, 0.52)])
        XCTAssertEqual([glued?.number, glued?.expiry, glued?.cvc], ["4111-1111-1111-1111", "12/28", "123"])
        let halves = [line("5105 1051", 0.2, 0.4), line("0510 5100", 0.2, 0.46)]
        XCTAssertEqual(CardPhotoParser.parse(halves + [line("GOOD THRU 06-29", 0.2, 0.6)])?.expiry, "06/29")
        XCTAssertNil(CardPhotoParser.parse(halves), "유효기간이 없으면 카드라 하지 않는다")
        let amex = CardPhotoParser.parse([line("3782 82246310005", 0.1, 0.5), line("08/27", 0.4, 0.6), line("1234", 0.8, 0.4)])
        XCTAssertEqual([amex?.expiry, amex?.cvc], ["08/27", "1234"])
        // 한 번은 번호만, 한 번은 유효기간과 CVC 만 읽혔으면 합친다
        let merged = CardPhotoParser.parse(passes: [[line("4111 1111 1111 1111", 0.1, 0.5)], [line("12/28 123", 0.1, 0.6)]])
        XCTAssertEqual([merged?.number, merged?.expiry, merged?.cvc], ["4111-1111-1111-1111", "12/28", "123"])
        XCTAssertNil(CardPhotoParser.parse(passes: [[line("12/28 123", 0.1, 0.6)]]))
        XCTAssertNil(CardPhotoParser.parse([line("4111 1111 1111 1112", 0.1, 0.5)]))
        XCTAssertNil(CardPhotoParser.parse([line("010-1234-5678", 0.1, 0.5), line("12/28", 0.1, 0.6)]))
        XCTAssertNil(CardPhotoParser.parse([line("4111", 0.1, 0.1), line("1111", 0.7, 0.3), line("1111", 0.2, 0.5), line("1111", 0.9, 0.9)]))
        XCTAssertNil(CardPhotoParser.parse([]))
    }

    /// 기프티콘은 번호 · 상품 이름 · 만료일이 채워지고, 번호와 그림이 함께 담긴다.
    func test_기프티콘을_공유하면_번호와_상품명과_만료일이_채워진다() throws {
        func line(_ text: String, _ x: Double, _ y: Double, _ height: Double = 0.03) -> CardPhotoLine {
            .init(text: text, x: x, y: y, height: height)
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 24)))
        let lines = [
            line("별다방", 0.1, 0.05), line("아이스 아메리카노 T", 0.1, 0.12, 0.05), line("9912 3456 7801", 0.3, 0.6),
            line("교환처", 0.1, 0.70), line("별다방 전 매장", 0.4, 0.70),
            line("유효기간", 0.1, 0.76), line("2027년 03월 31일", 0.4, 0.76)
        ]

        // 1. 바코드가 있으면 바코드가, 없으면 적힌 번호가 쿠폰 번호다
        let coupon = try XCTUnwrap(PhotoValueFinder.find(lines: lines, codes: [.init(payload: "991234567801", isQR: false)],
                                                         now: now, calendar: calendar).coupon)
        XCTAssertEqual(coupon.code, "991234567801")
        XCTAssertEqual(coupon.name, "아이스 아메리카노 T")
        XCTAssertEqual(coupon.expiry, calendar.date(from: DateComponents(year: 2027, month: 3, day: 31)))
        XCTAssertEqual(PhotoValueFinder.find(lines: lines, codes: [], now: now, calendar: calendar).coupon?.code, "991234567801")

        // 2. 물건 포장의 바코드와 유통기한은 쿠폰이 아니다
        let package = PhotoValueFinder.find(lines: [line("고소한 우유", 0.1, 0.1), line("2027.01.05 까지", 0.1, 0.2)],
                                            codes: [.init(payload: "8801234567893", isQR: false)], now: now, calendar: calendar)
        XCTAssertNil(package.coupon)
        XCTAssertEqual(package.values.map(\.text), ["8801234567893"])

        // 3. 번호와 그림이 한 단축어로 담기고 앱이 그대로 읽는다
        let made = try XCTUnwrap(SharedSnippetRecord.make(
            id: UUID().uuidString, title: coupon.name, value: coupon.code, steps: [], category: "기본",
            contentType: "mixed", imageFileNames: ["a.jpg"], protection: .init(), encrypt: { _ in nil }))
        let memo = try XCTUnwrap(JSONDecoder().decode([Memo].self, from: JSONSerialization.data(withJSONObject: [made])).first)
        XCTAssertEqual(memo.value, "991234567801")
        XCTAssertEqual(memo.contentType, .mixed)
        XCTAssertEqual(memo.imageFileNames, ["a.jpg"])
    }

    /// 업데이트하고 앱을 아직 안 연 사람도 산 사람이면 공유한 사진을 읽는다.
    func test_앱을_열기_전에도_산_사람의_공유_사진은_읽는다() throws {
        let store = try XCTUnwrap(AppGroup.defaults)
        let keys = [DefaultsKey.extensionProOpen, DefaultsKey.purchasedTier, DefaultsKey.proStatus, DefaultsKey.wasProAtV3]
        let before = keys.map { store.object(forKey: $0) }
        defer { for (key, value) in zip(keys, before) { store.set(value, forKey: key) } }
        func open(_ values: [String: Any]) -> Bool {
            keys.forEach { store.removeObject(forKey: $0) }
            values.forEach { store.set($0.value, forKey: $0.key) }
            return ExtensionAccess.isProOpen(in: store)
        }
        XCTAssertFalse(open([:]))
        XCTAssertFalse(open([DefaultsKey.purchasedTier: AccessTier.plus.rawValue]))
        XCTAssertTrue(open([DefaultsKey.purchasedTier: AccessTier.pro.rawValue]))
        XCTAssertTrue(open([DefaultsKey.proStatus: true]))
        XCTAssertTrue(open([DefaultsKey.wasProAtV3: true]), "유료 앱 시절에 산 사람")
        // 앱이 답을 적어 두었으면 그 답이 먼저다
        XCTAssertFalse(open([DefaultsKey.extensionProOpen: false, DefaultsKey.wasProAtV3: true]))
    }

    /// 기프티콘은 만료 전에 알리고, 기간이 지나면 쓸 수 없게 하고, 지울지 묻는다.
    @MainActor
    func test_기프티콘은_만료_전에_알리고_지나면_막고_지울지_묻는다() throws {
        let calendar = Calendar.current
        func day(_ offset: Int) throws -> Date {
            try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: Date())))
        }
        UserDefaults.standard.removeObject(forKey: DefaultsKey.expiredAsked)
        defer {
            UserDefaults.standard.removeObject(forKey: DefaultsKey.expiredAsked)
            try? MemoStore.shared.save(memos: [], type: .memo, recordHistory: false)
        }

        // 1. 공유 화면이 적은 만료일을 앱이 읽고, 다시 적어도 남는다. 만료일이 없는 단축어에는 칸을 적지 않는다
        let made = try XCTUnwrap(SharedSnippetRecord.make(
            id: UUID().uuidString, title: "커피", value: "991234567801", steps: [], category: "기본", contentType: "text",
            imageFileNames: [], protection: .init(), expiresAt: try day(10), encrypt: { _ in nil }))
        let read = try XCTUnwrap(JSONDecoder().decode([Memo].self, from: JSONSerialization.data(withJSONObject: [made])).first)
        XCTAssertEqual(read.expiresAt, try day(10))
        XCTAssertEqual(try JSONDecoder().decode(Memo.self, from: JSONEncoder().encode(read)).expiresAt, try day(10))
        let plain = try XCTUnwrap(String(data: JSONEncoder().encode(Memo(title: "가", value: "나")), encoding: .utf8))
        XCTAssertFalse(plain.contains("expiresAt"), "늘 적으면 모든 단축어가 다시 올라간다")

        // 2. 알림은 3일 전과 하루 전. 이미 지난 것에는 걸지 않는다
        let requests = CouponExpiry.requests(id: "x", title: "커피", expiry: try day(10))
        XCTAssertEqual(requests.map(\.identifier), ["expiry.x.0", "expiry.x.1"])
        XCTAssertTrue(requests.allSatisfy { $0.content.body.hasPrefix("커피") })
        XCTAssertTrue(CouponExpiry.requests(id: "x", title: "커피", expiry: try day(-1)).isEmpty)

        // 3. 만료일 그날까지는 쓰고, 다음 날부터 막힌다
        var today = Memo(title: "오늘까지", value: "1"), over = Memo(title: "지난 것", value: "2"), other = Memo(title: "지난 것 둘", value: "3")
        today.expiresAt = try day(0)
        over.expiresAt = try day(-1)
        other.expiresAt = try day(-5)
        XCTAssertFalse(today.isUnusable)
        XCTAssertTrue(over.isUnusable)
        try MemoStore.shared.save(memos: [today, over, other], type: .memo, recordHistory: false)
        XCTAssertNil(ClipMemoCopier.take(over.id), "Siri 로도 나가지 않는다")

        // 4. 앱을 열면 지난 것만 모아 한 번 묻는다. 남겨 두면 다시 묻지 않지만, 누르면 또 묻는다
        let list = ClipKeyboardListViewModel()
        list.loadMemos()
        list.offerExpiredCleanup()
        let prompt = try XCTUnwrap(list.expiredPrompt)
        XCTAssertEqual(Set(prompt.memos.map(\.id)), [over.id, other.id])
        list.keepExpired(prompt)
        list.expiredPrompt = nil
        list.offerExpiredCleanup()
        XCTAssertNil(list.expiredPrompt)
        list.copyMemo(memo: over)
        XCTAssertEqual(list.expiredPrompt?.memos.map(\.id), [over.id])

        // 5. 지우면 그것만 사라진다
        list.deleteExpired(try XCTUnwrap(list.expiredPrompt))
        XCTAssertEqual(Set(try MemoStore.shared.load(type: .memo).map(\.id)), [today.id, other.id])
    }

    /// 카드도 기프티콘도 아닌 사진에서는 다시 쓸 값을 찾아 고르게 한다. 새면 곤란한 값은 표시한다.
    func test_사진을_공유하면_계좌_와이파이_전화번호를_찾아_고를_수_있다() {
        func find(_ texts: [String], _ codes: [PhotoCode] = []) -> PhotoFindings {
            PhotoValueFinder.find(lines: texts.enumerated().map { .init(text: $1, x: 0.1, y: 0.1 + Double($0) * 0.1) }, codes: codes)
        }
        // 1. 통장: 은행 · 번호 · 예금주가 한 줄로. 날짜와 고객센터 번호는 계좌가 아니다
        let passbook = find(["국민은행 저축예금 통장", "홍길동 님", "계좌번호 123456-01-123456", "신규일 2020-03-02", "고객센터 1588-9999"])
        XCTAssertEqual(passbook.values.map(\.text), ["국민 123456-01-123456 홍길동", "1588-9999"])
        XCTAssertEqual(passbook.values.map(\.isSensitive), [true, false])

        // 2. 와이파이 QR: 비밀번호를 꺼내고 이름표는 와이파이 이름. 비밀번호 속 ; 도 살린다
        let wifi = find([], [.init(payload: #"WIFI:T:WPA;S:CafeGuest;P:he\;llo1234;;"#, isQR: true)])
        XCTAssertEqual(wifi.values, [.init(label: "CafeGuest", text: "he;llo1234", isSensitive: true)])

        // 3. 명함과 송장
        XCTAssertEqual(find(["홍길동", "010-1234-5678", "hong@example.com"]).values.map(\.text), ["010-1234-5678", "hong@example.com"])
        let parcel = PhotoValueFinder.find(lines: [.init(text: "송장번호", x: 0.1, y: 0.2), .init(text: "6401-2345-6789", x: 0.5, y: 0.2)], codes: [])
        XCTAssertEqual(parcel.values, [.init(label: "송장번호", text: "6401-2345-6789", isSensitive: false)])

        // 4. 주민등록번호가 든 줄은 어디에도 내놓지 않는다
        let id = find(["홍길동", "900101-1234567"])
        XCTAssertTrue(id.values.isEmpty)
        XCTAssertEqual(id.otherLines.map(\.text), ["홍길동"])
        XCTAssertTrue(find([]).isEmpty)
    }

    /// 설정의 안내(`PhotoGuide`)에 적힌 종류는 정말로 읽힌다. 종류를 더하면 여기에도 보기를 더해야 통과한다.
    func test_이미지에서_단축어로_안내에_적힌_것은_실제로_읽힌다() throws {
        func lines(_ texts: [String]) -> [CardPhotoLine] {
            texts.enumerated().map { .init(text: $1, x: 0.1, y: 0.1 + Double($0) * 0.1) }
        }
        func values(_ texts: [String], _ codes: [PhotoCode] = []) -> [String] {
            PhotoValueFinder.find(lines: lines(texts), codes: codes).values.map(\.text)
        }
        for kind in PhotoGuide.kinds {
            switch kind.id {
            case "card":
                let card = try XCTUnwrap(CardPhotoParser.parse(lines(["4111 1111 1111 1111", "12/28 123"])))
                XCTAssertEqual([card.number, card.expiry, card.cvc], ["4111-1111-1111-1111", "12/28", "123"])
            case "coupon":
                let now = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24)))
                let coupon = try XCTUnwrap(PhotoValueFinder.find(lines: lines(["아이스 아메리카노", "쿠폰번호 991234567801", "유효기간 2027년 03월 31일"]),
                                                                 codes: [], now: now).coupon)
                XCTAssertEqual(coupon.code, "991234567801")
                XCTAssertEqual(coupon.name, "아이스 아메리카노")
                XCTAssertNotNil(coupon.expiry)
            case "ticket":
                let now = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 27)))
                let ticket = try XCTUnwrap(PhotoValueFinder.find(lines: lines(["모바일 티켓", "일시: 2027.01.15 19:30", "장소: 별빛아트홀", "좌석: 12열 7번", "예매번호: T1234567"]),
                                                                 codes: [], now: now).ticket)
                XCTAssertTrue(ticket.isComplete, "\(ticket)")
            case "account":
                XCTAssertEqual(values(["국민은행 통장", "홍길동 님", "계좌번호 123456-01-123456"]), ["국민 123456-01-123456 홍길동"])
            case "wifi":
                XCTAssertEqual(values([], [.init(payload: "WIFI:T:WPA;S:Cafe;P:hello1234;;", isQR: true)]), ["hello1234"])
                XCTAssertEqual(values(["비밀번호: hello1234"]), ["hello1234"])
            case "contact":
                let found = values(["010-1234-5678", "hong@example.com", "https://example.com/hong", "서울특별시 강남구 테헤란로 123"])
                for part in ["010-1234-5678", "hong@example.com", "example.com/hong", "테헤란로 123"] {
                    XCTAssertTrue(found.contains { $0.contains(part) }, "\(part) 를 못 찾는다: \(found)")
                }
            case "code":
                XCTAssertEqual(values(["송장번호 6401-2345-6789", "예약번호 AB12345"], [.init(payload: "8801234567893", isQR: false)]),
                               ["8801234567893", "6401-2345-6789", "AB12345"])
            default:
                XCTFail("\(kind.id): 안내에 더한 종류가 실제로 읽히는지 보기를 더한다")
            }
        }
        // 와이파이를 더 잘 쓰고 싶은 사람은 마이파이로 간다(2026-12 앱 주인 요청).
        XCTAssertEqual(PhotoGuide.kinds.filter { $0.more != nil }.map(\.id), ["wifi"])
        // 공유로 읽는 것만 Pro 다. 앱 안에서 찍어 만드는 길은 누구나 쓴다.
        XCTAssertEqual(PhotoGuide.ways.filter(\.needsPro).map(\.id), ["share"])
        // 설정에서 이름으로도, "OCR" 로도 찾는다.
        XCTAssertTrue(SettingsDirectory.search("OCR").contains { $0.id == "shortcuts.photoGuide" })
    }

    /// 글자 인식의 첫째 답이 번호 머리의 글자를 빠뜨리면 다음 답에서 되살린다. 다른 것은 건드리지 않는다.
    func test_번호_앞에서_빠진_글자를_되살린다() {
        let restore = PhotoValueFinder.restoringDroppedLetter
        XCTAssertEqual(restore("예매번호 2701234567", ["예매번호 T2701234567", "예매번 2701234567"]), "예매번호 T2701234567")
        XCTAssertEqual(restore("2701234567", ["T2701234567"]), "T2701234567")
        XCTAssertEqual(restore("예매번호 T2701234567", ["예매번호 2701234567"]), "예매번호 T2701234567")
        // 숫자 · 세로줄과 헷갈리는 글자, 짧은 숫자, 다른 데도 다른 답은 믿지 않는다
        XCTAssertEqual(restore("쿠폰번호 991234567801", ["쿠폰번호 I991234567801", "쿠폰번호 O991234567801"]), "쿠폰번호 991234567801")
        XCTAssertEqual(restore("좌석 12", ["좌석 B12"]), "좌석 12")
        XCTAssertEqual(restore("예매번호 2701234567", ["예매번호 T2701234568"]), "예매번호 2701234567")
    }

    /// 그림도 함께 담은 티켓은 키보드에서 누르면 글이 들어간다. 잠근 글 · 빈칸 틀 · 그림만 담은 것은 아니다.
    func test_글도_담은_그림은_누르면_글이_들어간다() {
        func memo(_ type: ClipboardContentType, value: String = "좌석 12열 7번", secure: Bool = false, template: Bool = false) -> Memo {
            var memo = Memo(title: "공연", value: value)
            memo.contentType = type
            memo.isSecure = secure
            memo.templateVariables = template ? ["이름"] : []
            return memo
        }
        XCTAssertTrue(memo(.mixed).entersTextWithImage)
        XCTAssertFalse(memo(.mixed, secure: true).entersTextWithImage)
        XCTAssertFalse(memo(.mixed, template: true).entersTextWithImage)
        XCTAssertFalse(memo(.mixed, value: "").entersTextWithImage)
        XCTAssertFalse(memo(.image).entersTextWithImage)
        XCTAssertFalse(memo(.text).entersTextWithImage)
    }

    /// 티켓 사진은 날짜 · 장소 · 좌석 · 예매번호가 채워지고, 가는 날에 맞춰 알린다.
    func test_티켓_사진은_날짜와_장소와_좌석과_예매번호가_채워진다() throws {
        func line(_ text: String, _ x: Double, _ y: Double, _ height: Double = 0.02) -> CardPhotoLine {
            .init(text: text, x: x, y: y, height: height)
        }
        let calendar = Calendar.current
        func moment(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) throws -> Date {
            try XCTUnwrap(calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min)))
        }
        let now = try moment(2026, 12, 27, 10)
        func read(_ lines: [CardPhotoLine]) -> PhotoFindings { PhotoValueFinder.find(lines: lines, codes: [], now: now) }

        // 1. 공연. 예매일과 취소 기한은 가는 날이 아니고, "선물하기" 가 있어도 쿠폰이 아니다
        let show = read([
            line("모바일 티켓", 0.1, 0.03, 0.03), line("2027 겨울 콘서트", 0.1, 0.10, 0.05),
            line("관람일시", 0.1, 0.20), line("2027.01.15(금) 19:30", 0.4, 0.20),
            line("장소", 0.1, 0.25), line("별빛 체육관", 0.4, 0.25),
            line("좌석", 0.1, 0.30), line("1층 B구역 12열 7번", 0.4, 0.30),
            line("예매번호", 0.1, 0.35), line("T1234567890", 0.4, 0.35),
            line("예매일 2026.12.27", 0.1, 0.40), line("취소가능일 2027.01.14 까지", 0.1, 0.45), line("선물하기", 0.1, 0.90)
        ])
        XCTAssertNil(show.coupon)
        XCTAssertEqual(show.ticket, TicketScan(name: "2027 겨울 콘서트", date: try moment(2027, 1, 15, 19, 30), hasTime: true,
                                               place: "별빛 체육관", seat: "1층 B구역 12열 7번", code: "T1234567890"))

        // 2. 기차. 해가 없는 날짜는 다가올 날이고, 떠나는 시각을 쓴다
        let train = try XCTUnwrap(read([
            line("승차권", 0.1, 0.03, 0.04), line("1월 3일 (일)", 0.1, 0.10), line("KTX 123", 0.1, 0.15),
            line("서울 → 부산", 0.1, 0.20, 0.05), line("09:00", 0.1, 0.25), line("11:42", 0.6, 0.25),
            line("호차", 0.1, 0.30), line("5호차", 0.4, 0.30), line("좌석번호", 0.1, 0.35), line("7A", 0.4, 0.35)
        ]).ticket)
        XCTAssertEqual(train, TicketScan(name: "KTX 123", date: try moment(2027, 1, 3, 9), hasTime: true,
                                         place: "서울 → 부산", seat: "5호차 7A"))

        // 3. 비행기. 값이 이름표 아래에 있다. 타는 사람의 이름은 내놓지 않는다
        let flight = try XCTUnwrap(read([
            line("BOARDING PASS", 0.1, 0.03, 0.04), line("PASSENGER", 0.1, 0.10), line("HONG/GILDONG", 0.1, 0.13),
            line("FROM", 0.1, 0.17), line("TO", 0.6, 0.17), line("ICN", 0.1, 0.21, 0.06), line("NRT", 0.6, 0.21, 0.06),
            line("FLIGHT", 0.1, 0.30), line("DATE", 0.4, 0.30), line("TIME", 0.7, 0.30),
            line("KE701", 0.1, 0.34), line("15JAN", 0.4, 0.34), line("10:05", 0.7, 0.34),
            line("GATE", 0.1, 0.40), line("SEAT", 0.4, 0.40), line("23", 0.1, 0.44), line("32A", 0.4, 0.44),
            line("BOOKING REF", 0.1, 0.50), line("ABC4DE", 0.1, 0.54)
        ]).ticket)
        XCTAssertEqual(flight, TicketScan(name: "KE701", date: try moment(2027, 1, 15, 10, 5), hasTime: true,
                                          place: "ICN → NRT", seat: "32A", code: "ABC4DE"))

        // 3-1. 영어 공연. 좌석이 이름표 없이 한 줄에 이어 적힌다. 나란한 시각을 좌석으로 읽지 않는다
        func englishSeat(_ text: String) -> String? {
            read([line("ADMIT ONE", 0.1, 0.03, 0.04), line("Date January 23, 2027 7:30 PM", 0.1, 0.10), line(text, 0.1, 0.30)]).ticket?.seat
        }
        XCTAssertEqual(englishSeat("Section B Row 12 Seat 7"), "Section B, Row 12, Seat 7")
        XCTAssertEqual(englishSeat("SEC 104, ROW G, SEATS 7-8"), "Section 104, Row G, Seat 7-8")
        XCTAssertEqual(englishSeat("Row 12 Seat 7, 8:00 PM"), "Row 12, Seat 7")
        XCTAssertEqual(englishSeat("Seat: B12"), "B12")

        // 4. 영수증 · 숙소 예약 · 지난 표는 티켓이 아니다
        XCTAssertNil(read([line("별마트", 0.1, 0.05), line("2026.12.27 14:20", 0.1, 0.1), line("주문번호 12345678", 0.1, 0.2)]).ticket)
        XCTAssertNil(read([line("예약 확정", 0.1, 0.05), line("체크인 2027.01.10 15:00", 0.1, 0.1), line("예약번호 AB12345", 0.1, 0.2)]).ticket)
        XCTAssertNil(read([line("영화 티켓", 0.1, 0.05), line("2026.11.01 19:00", 0.1, 0.1), line("좌석 G열 3번", 0.1, 0.2)]).ticket)

        // 5. 담는 글은 한 줄에 하나씩, 빈 칸은 줄도 없다
        let text = train.text(title: "부산 가는 기차").split(separator: "\n")
        XCTAssertEqual(text.count, 4)
        XCTAssertEqual(text.first, "부산 가는 기차")
        XCTAssertEqual(text.last, "5호차 7A")

        // 6. 알림은 하루 전과 그날 아침이고, 쿠폰 만료라고 말하지 않는다
        let ticketAlerts = CouponExpiry.requests(id: "x", title: "공연", expiry: try moment(2027, 1, 15, 19, 30), isTicket: true, now: now)
        XCTAssertEqual(ticketAlerts.compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.dateComponents.day }, [14, 15])
        let couponAlerts = CouponExpiry.requests(id: "x", title: "커피", expiry: try moment(2027, 1, 15), now: now)
        XCTAssertNotEqual(ticketAlerts.first?.content.title, couponAlerts.first?.content.title)
    }

    /// 사진에서 문질러 고른 글은 이름까지 지어져 있어, 맞으면 저장만 누르면 된다.
    func test_사진에서_고른_글은_이름이_지어져_있다() {
        XCTAssertEqual(ClipKeyboardListViewModel.suggestedTitle(forText: "hong@example.com"),
                       ShortcutSuggester.suggest(for: "hong@example.com").title)
        XCTAssertFalse(ClipKeyboardListViewModel.suggestedTitle(forText: "회의실은 3층 오른쪽 끝입니다").isEmpty)
    }

    /// 공유로 담은 카드번호도 앱에서 만든 것처럼 잠긴다. 예전에는 공유로 담으면 파일에 맨글로 놓였다.
    func test_공유로_담은_카드번호는_잠기고_못_잠그면_저장하지_않는다() throws {
        let text = "신한카드\n4111 1111 1111 1111\n12/28\nCVC 123"
        let suggestion = ShortcutSuggester.suggest(for: text)

        // 1. 잠금을 쓸 수 있으면 잠그고, 카드는 요금제와 상관없이 이 기기에만 둔다. 보통 글은 그대로다
        let locked = SharedSnippetRecord.Protection.suggested(for: suggestion, lockAvailable: true)
        XCTAssertEqual(locked, .init(locked: true, deviceOnly: true))
        XCTAssertEqual(SharedSnippetRecord.Protection.suggested(for: suggestion, lockAvailable: false),
                       .init(locked: false, deviceOnly: true))
        XCTAssertEqual(SharedSnippetRecord.Protection.suggested(for: ShortcutSuggester.suggest(for: "안녕하세요"), lockAvailable: true), .init())

        func record(_ encrypt: (String) -> String?) -> [String: Any]? {
            SharedSnippetRecord.make(id: UUID().uuidString, title: suggestion.title, value: text, steps: suggestion.steps,
                                     category: suggestion.category, contentType: "text", imageFileNames: [],
                                     protection: locked, encrypt: encrypt)
        }

        // 2. 파일에 적히는 어디에도 값이 맨글로 없고, 앱은 잠근 스택으로 읽는다
        let made = try XCTUnwrap(record { SecureMemoCrypto.marker + Data($0.utf8).base64EncodedString() })
        let data = try JSONSerialization.data(withJSONObject: [made])
        let raw = try XCTUnwrap(String(data: data, encoding: .utf8))
        for secret in ["4111", "12\\/28", "\"123\""] { XCTAssertFalse(raw.contains(secret), "\(secret) 가 맨글로 남는다") }
        let memo = try XCTUnwrap(JSONDecoder().decode([Memo].self, from: data).first)
        XCTAssertTrue(memo.isSecure)
        XCTAssertTrue(memo.deviceOnly)
        XCTAssertEqual(memo.stackValues.count, 3)
        XCTAssertTrue(([memo.value] + memo.stackValues).allSatisfy(SecureMemoCrypto.isEncrypted))

        // 3. 하나라도 못 잠그면 저장하지 않는다
        XCTAssertNil(record { _ in nil })
        XCTAssertNil(record { $0 == "123" ? nil : SecureMemoCrypto.marker + $0 })

        // 4. 이름을 비워도 번호가 이름이 되지 않는다(이름은 잠기지 않는다)
        let bare = "4111 1111 1111 1111"
        XCTAssertFalse(SharedSnippetRecord.title(" ", value: bare, suggestion: ShortcutSuggester.suggest(for: bare)).contains("4111"))
    }

    /// 사람이 실제로 쓰는 곳은 키보드다. 거기서는 한 번 누르는 것이 전부다: 임시 저장에 담기고,
    /// 키보드에서 바로 넣어 쓸 수 있으며, 앱을 열면 그것을 이어 만든다.
    func test_키보드에서는_한_번_눌러_임시로_담고_앱에서_이어_만든다() {
        let now = Date(timeIntervalSince1970: 5_000)

        // 1. 고른 글 · 복사한 글이 그대로 담긴다(앞뒤 빈칸만 걷는다). 이름은 묻지 않는다
        let draft = SavedDraft.fromKeyboard(" 4242-4242-4242-4242\n", existing: [], now: now)
        XCTAssertEqual(draft?.value, "4242-4242-4242-4242")
        XCTAssertEqual(draft?.keyword, "")
        XCTAssertNil(SavedDraft.fromKeyboard("  \n", existing: []), "빈 글이 담긴다")

        // 2. 담은 것은 키보드 '임시 저장' 탭에 서서 바로 넣어 쓸 수 있다
        let plain = SavedDraft.fromKeyboard("내일 3시에 뵙겠습니다", existing: [], now: now)!
        XCTAssertEqual(SavedDraft.keyboardShelf([plain]).map(\.id), [plain.id])

        // 3. 같은 글을 또 누르면 하나 더 생기지 않고 그것이 맨 위로 온다
        let other = SavedDraft(keyword: "", value: "다른 글", savedAt: now)
        let later = now.addingTimeInterval(60)
        let again = SavedDraft.fromKeyboard("4242-4242-4242-4242", existing: [other, draft!], now: later)
        XCTAssertEqual(again?.id, draft?.id)
        XCTAssertEqual(again?.savedAt, later)

        // 4. 앱에서 이어 만들 때 카드번호로 알아보고 카드 칸이 선다(종류는 앱이 값에서 다시 읽는다)
        XCTAssertEqual(ClipboardClassificationService.shared.classify(content: draft!.value).type, .creditCard)
    }

    /// 키보드에서 담은 카드번호는 이름을 붙이기 전에도 잠겨 있다: 파일에는 암호문으로 들어가고,
    /// 키보드 탭에 서지 않으며, 앱 목록에서는 끝 네 자리만 보인다. 앱에서 이어 만들 때는 원문이 돌아온다.
    func test_키보드에서_담은_카드번호는_만들기_전에도_잠겨_있다() throws {
        let card = try XCTUnwrap(SavedDraft.fromKeyboard("4242-4242-4242-4242", existing: []))
        let plain = try XCTUnwrap(SavedDraft.fromKeyboard("내일 3시에 뵙겠습니다", existing: []))

        // 1. 새면 곤란한 값만 잠근다. 보통 글은 그대로다
        XCTAssertTrue(card.isLocked)
        XCTAssertFalse(plain.isLocked)
        XCTAssertEqual(plain.sealedForDisk(), plain)

        // 2. 키보드 탭에는 서지 않는다(키보드는 남 앞에서도 열린다)
        XCTAssertEqual(SavedDraft.keyboardShelf([card, plain]).map(\.id), [plain.id])

        // 3. 목록에서는 끝 네 자리만 보인다
        XCTAssertEqual(card.displayTitle, "\u{2022}\u{2022}\u{2022}\u{2022} 4242")
        XCTAssertFalse(card.previewLine.contains("4242-4242"))

        // 4. 파일에는 암호문으로 들어가고, 앱에서 이어 만들 때는 원문이 돌아온다
        try XCTSkipUnless(SecureMemoCrypto.encrypt("probe") != nil, "이 환경에는 키체인이 없다")
        let sealed = card.sealedForDisk()
        XCTAssertTrue(SecureMemoCrypto.isEncrypted(sealed.value))
        XCTAssertFalse(sealed.value.contains("4242"))
        XCTAssertEqual(sealed.openedFromDisk(), card)

        // 5. 같은 번호를 또 눌러도 하나다(읽을 때 풀어서 견준다)
        let again = SavedDraft.fromKeyboard("4242-4242-4242-4242", existing: [try XCTUnwrap(sealed.openedFromDisk())])
        XCTAssertEqual(again?.id, card.id)
    }

    /// "이 기기에만 두기" 를 켠 단축어는 iCloud 백업 · 동기화에 실리지 않고, 이미 올라간 사본은 지워진다.
    /// 그 삭제가 되돌아오거나 백업에서 되살려도 이 기기의 단축어는 그대로 있다.
    func test_이_기기에만_두는_단축어는_iCloud에_실리지_않고_이_기기에는_남는다() throws {
        let old = Date(timeIntervalSince1970: 1_000)
        let now = Date(timeIntervalSince1970: 9_000)
        var plain = Memo(title: "인사", value: "안녕하세요")
        plain.lastEdited = old
        var card = Memo(title: "카드", value: "1234-5678-9012-3456")
        card.lastEdited = old

        // 1. 켜기 전에는 둘 다 올라가 있다
        let shadow = MemoSyncCore.buildShadow([plain, card])
        card.deviceOnly = true
        let local = [card, plain]

        // 2. 켜면 올릴 목록에서 빠지고, 이미 올라간 사본에는 삭제가 나간다
        XCTAssertEqual(MemoSyncCore.uploadable(local).map(\.id), [plain.id])
        let changes = MemoSyncCore.localChanges(current: MemoSyncCore.uploadable(local), shadow: shadow,
                                                knownTombstones: [:], now: now)
        XCTAssertTrue(changes.upserts.isEmpty)
        XCTAssertEqual(Array(changes.newTombstones.keys), [card.id])

        // 3. 그 삭제가 되돌아와도 이 기기의 단축어는 지워지지 않는다. 자리도 그대로다
        let echoed = MemoSyncCore.mergeKeepingDeviceOnly(
            local: local, localTombstones: [card.id: now],
            remote: [RemoteMemo(id: card.id, memo: nil, lastEdited: now)], now: now)
        XCTAssertEqual(echoed.memos.map(\.id), [card.id, plain.id])
        XCTAssertTrue(echoed.memos[0].deviceOnly)

        // 4. 다른 기기가 제 사본을 고쳐 다시 올리면: 사본이 둘이 되지 않고, 그쪽에 삭제를 다시 알린다
        var theirs = card
        theirs.deviceOnly = false
        theirs.value = "다른 기기에서 고친 값"
        theirs.lastEdited = now
        let later = now.addingTimeInterval(60)
        let revived = MemoSyncCore.mergeKeepingDeviceOnly(
            local: local, localTombstones: [:],
            remote: [RemoteMemo(id: card.id, memo: theirs, lastEdited: now)], now: later)
        XCTAssertEqual(revived.memos.map(\.id), [card.id, plain.id])
        XCTAssertEqual(revived.memos[0].value, "1234-5678-9012-3456")
        XCTAssertEqual(revived.tombstonesToReupload[card.id], later)

        // 5. 다른 단축어는 평소대로 병합된다
        var newer = plain
        newer.value = "반갑습니다"
        newer.lastEdited = now
        let merged = MemoSyncCore.mergeKeepingDeviceOnly(
            local: local, localTombstones: [:],
            remote: [RemoteMemo(id: plain.id, memo: newer, lastEdited: now)], now: later)
        XCTAssertEqual(merged.memos.map(\.value), ["1234-5678-9012-3456", "반갑습니다"])

        // 6. 백업에서 되살려도(목록이 통째로 바뀐다) 이 기기에만 두던 것은 남는다
        let restored = MemoSyncCore.restoring([plain], keepingDeviceOnlyFrom: local)
        XCTAssertEqual(Set(restored.map(\.id)), [plain.id, card.id])

        // 7. 껐다 켜도 남는다. 켜지 않은 단축어의 파일 모양은 바뀌지 않는다(전부 다시 올라가지 않게)
        let saved = try JSONEncoder().encode(card)
        XCTAssertTrue(try JSONDecoder().decode(Memo.self, from: saved).deviceOnly)
        let plainJSON = String(data: try JSONEncoder().encode(plain), encoding: .utf8) ?? ""
        XCTAssertFalse(plainJSON.contains("deviceOnly"))
    }

    // MARK: - 링크 미리보기 (미리 써 보기)

    /// 저장한 링크가 무슨 페이지인지 목록에서 알아본다. 스위치를 켠 사람만, 링크마다 한 번만 부른다.
    @MainActor
    func test_링크_미리보기는_켠_사람에게만_나오고_페이지를_한_번만_부른다() async throws {
        // 1. 로드맵에 스위치가 있고, 켜기 전에는 꺼져 있다
        let item = try XCTUnwrap(ClipKeyboardSpec.roadmap.first { $0.id == LinkPreviewStore.featureID })
        XCTAssertTrue(item.preview)
        XCTAssertEqual(item.status, .building)
        XCTAssertFalse(LinkPreviewStore.isOn)

        // 2. 링크 하나뿐인 단축어만 부른다. 보안 · 로그인 정보 · 집 안 기기 주소는 부르지 않는다
        func link(_ value: String, secure: Bool = false) -> URL? {
            LinkPreviewStore.link(in: Memo(title: "링크", value: value, isSecure: secure))
        }
        let url = try XCTUnwrap(link(" https://example.com/a?b=1\n"))
        XCTAssertEqual(url.absoluteString, "https://example.com/a?b=1")
        for other in ["여기 보세요 https://example.com", "http://example.com", "https://me:pw@example.com/", "https://192.168.0.1/",
                      "https://nas.local/", "https://localhost/", "https://[::1]/", "https://", "example.com"] {
            XCTAssertNil(link(other), other)
        }
        XCTAssertNil(link("https://example.com", secure: true))

        // 3. 한꺼번에 물어도, 앱을 다시 켜도 페이지는 한 번만 부른다
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        var calls = 0
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { $0.fill(CGRect(x: 0, y: 0, width: 20, height: 20)) }
        let store = LinkPreviewStore(directory: folder) { _ in
            calls += 1
            await Task.yield()
            return LinkPreview(title: "예시 페이지", image: picture)
        }
        async let first = store.preview(for: url)
        async let second = store.preview(for: url)
        let titles = await [first?.title, second?.title]
        XCTAssertEqual(titles, ["예시 페이지", "예시 페이지"])
        XCTAssertEqual(calls, 1)
        XCTAssertNotNil(store.cached(url))

        let reopened = LinkPreviewStore(directory: folder) { _ in calls += 1; return nil }
        let saved = await reopened.preview(for: url)
        XCTAssertEqual(saved?.title, "예시 페이지")
        XCTAssertNotNil(saved?.image)
        XCTAssertEqual(calls, 1)

        // 4. 못 받으면 카드는 그대로고, 보일 때마다 다시 두드리지 않는다
        let gone = try XCTUnwrap(link("https://example.com/gone"))
        for _ in 0..<2 {
            let missing = await reopened.preview(for: gone)
            XCTAssertNil(missing)
        }
        XCTAssertEqual(calls, 2)
    }

}
