//
//  KeyboardSessionLedgerTests.swift
//  ClipKeyboardTests
//
//  "찾다가 포기한 판" 판정과 키보드 빠른 줄의 순서.
//

import Testing
import Foundation
import UIKit
@testable import ClipKeyboard

struct KeyboardSessionLedgerTests {

    private let now = Date(timeIntervalSince1970: 1_790_000_000)

    private func session(_ minutesAgo: Double, open seconds: TimeInterval,
                         inserted: Bool = false, typed: Bool = false) -> KeyboardSessionLedger.Session {
        let opened = now.addingTimeInterval(-minutesAgo * 60)
        return .init(openedAt: opened, closedAt: opened.addingTimeInterval(seconds), inserted: inserted, typed: typed)
    }

    // MARK: - 포기한 판

    @Test("열어 두었다가 아무것도 안 넣고 닫으면 포기한 판이다")
    func lingeringWithoutInsertIsAbandoned() {
        #expect(KeyboardSessionLedger.isAbandoned(session(1, open: 8)))
    }

    @Test("지구본으로 지나간 판은 포기가 아니다")
    func passingThroughIsNotAbandoned() {
        #expect(!KeyboardSessionLedger.isAbandoned(session(1, open: 1)))
    }

    @Test("넣었거나 직접 쳤으면 포기가 아니다")
    func insertedOrTypedIsNotAbandoned() {
        #expect(!KeyboardSessionLedger.isAbandoned(session(1, open: 20, inserted: true)))
        #expect(!KeyboardSessionLedger.isAbandoned(session(1, open: 20, typed: true)))
    }

    @Test("아직 안 닫힌 판은 판정하지 않는다")
    func openSessionIsNotAbandoned() {
        #expect(!KeyboardSessionLedger.isAbandoned(.init(openedAt: now)))
    }

    // MARK: - 요즘 못 찾는가

    @Test("일주일에 다섯 판 중 셋을 포기하면 못 찾고 있는 것이다")
    func strugglingThreshold() {
        let sessions = [session(10, open: 9), session(20, open: 9), session(30, open: 9),
                        session(40, open: 5, inserted: true), session(50, open: 5, inserted: true)]
        #expect(KeyboardSessionLedger.isStruggling(sessions, now: now))
    }

    @Test("판이 적으면 판단하지 않는다")
    func tooFewSessions() {
        let sessions = [session(10, open: 9), session(20, open: 9), session(30, open: 9)]
        #expect(!KeyboardSessionLedger.isStruggling(sessions, now: now))
    }

    @Test("대부분 넣었으면 가끔 닫은 것은 괜찮다")
    func mostlySuccessful() {
        var sessions = (0..<10).map { session(Double($0) * 10, open: 5, inserted: true) }
        sessions += [session(200, open: 9), session(210, open: 9), session(220, open: 9)]
        #expect(!KeyboardSessionLedger.isStruggling(sessions, now: now))
    }

    @Test("일주일보다 오래된 판은 보지 않는다")
    func oldSessionsIgnored() {
        let eightDays = 8.0 * 24 * 60
        let sessions = (0..<6).map { session(eightDays + Double($0), open: 9) }
        #expect(!KeyboardSessionLedger.isStruggling(sessions, now: now))
    }

    // MARK: - 빠른 줄

    private func memo(_ title: String, uses: Int = 0, lastUsedDaysAgo: Double? = nil) -> Memo {
        var m = Memo(title: title, value: title,
                     lastUsedAt: lastUsedDaysAgo.map { now.addingTimeInterval(-$0 * 86_400) })
        m.clipCount = uses
        return m
    }

    @Test("지금 쓸 차례가 최근보다 앞에 선다")
    func dueFirst() {
        let recent = memo("recent", uses: 1, lastUsedDaysAgo: 1)
        let invoice = memo("invoice", uses: 3, lastUsedDaysAgo: 30)
        let plan = QuickRowPlanner.plan(memos: [recent, invoice], dueIDs: [invoice.id], struggling: false, now: now)
        #expect(plan.map(\.memoID) == [invoice.id, recent.id])
        #expect(plan.first?.reason == .due)
    }

    @Test("많이 쓴 것은 찾다 포기하는 사람에게만 얹는다")
    func frequentOnlyWhenStruggling() {
        let heavy = memo("heavy", uses: 40, lastUsedDaysAgo: 20)
        let recent = memo("recent", uses: 1, lastUsedDaysAgo: 1)
        let calm = QuickRowPlanner.plan(memos: [heavy, recent], dueIDs: [], struggling: false, now: now)
        #expect(calm.map(\.memoID) == [recent.id])

        let struggling = QuickRowPlanner.plan(memos: [heavy, recent], dueIDs: [], struggling: true, now: now)
        #expect(struggling.map(\.memoID) == [heavy.id, recent.id])
        #expect(struggling.first?.reason == .frequent)
    }

    @Test("같은 단축어는 한 번만, 다섯 개까지, 키보드에 없는 것은 빼고")
    func dedupeLimitAndVisibility() {
        let memos = (0..<8).map { memo("m\($0)", uses: 5, lastUsedDaysAgo: Double($0) * 0.1) }
        let hidden = UUID()
        let plan = QuickRowPlanner.plan(memos: memos, dueIDs: [hidden, memos[3].id], struggling: true, now: now)
        #expect(plan.count == QuickRowPlanner.limit)
        #expect(Set(plan.map(\.memoID)).count == plan.count)
        #expect(!plan.map(\.memoID).contains(hidden))
        #expect(plan.first?.memoID == memos[3].id)
    }
}

// MARK: - 이 칸에 맞는 단축어

struct FieldFitTests {

    private let now = Date(timeIntervalSince1970: 1_790_000_000)

    @Test("꼬리표가 말한 칸만 알아본다. 숫자 자판만으로는 짐작하지 않는다")
    func kindComesFromTheFieldOnly() {
        #expect(FieldFit.kind(contentType: .creditCardNumber, keyboardType: .numberPad) == .creditCard)
        #expect(FieldFit.kind(contentType: .emailAddress, keyboardType: nil) == .email)
        #expect(FieldFit.kind(contentType: .fullStreetAddress, keyboardType: nil) == .address)
        #expect(FieldFit.kind(contentType: nil, keyboardType: .emailAddress) == .email)
        #expect(FieldFit.kind(contentType: nil, keyboardType: .numberPad) == nil)
        #expect(FieldFit.kind(contentType: nil, keyboardType: .default) == nil)
        #expect(FieldFit.kind(contentType: .oneTimeCode, keyboardType: .numberPad) == nil)
    }

    @Test("카드번호 칸에는 카드 단축어만, 많이 쓴 것부터")
    func matchesByKindMostUsedFirst() {
        var card = Memo(title: "신한카드", value: "1234-5678-9012-3456", autoDetectedType: .creditCard)
        card.clipCount = 1
        var card2 = Memo(title: "국민카드", value: "9876-5432-1098-7654", autoDetectedType: .creditCard)
        card2.clipCount = 5
        let mail = Memo(title: "회사 메일", value: "me@example.com", autoDetectedType: .email)
        let template = Memo(title: "카드 안내", value: "{이름}님 카드", templateVariables: ["이름"], autoDetectedType: .creditCard)

        let ids = FieldFit.matchingIDs(memos: [card, mail, template, card2], kind: .creditCard)
        #expect(ids == [card2.id, card.id])
    }

    @Test("종류가 비어 있는 옛 단축어는 주어진 분류로 판정한다")
    func untypedMemosUseTheClassifier() {
        let old = Memo(title: "메일", value: "old@example.com")
        let ids = FieldFit.matchingIDs(memos: [old], kind: .email) { _ in .email }
        #expect(ids == [old.id])
    }

    @Test("칸에 맞는 단축어가 빠른 줄 맨 앞에 선다")
    func fitsComeFirstInQuickRow() {
        let due = Memo(title: "보고", value: "주간 보고")
        let card = Memo(title: "카드", value: "1234-5678-9012-3456", autoDetectedType: .creditCard)
        let plan = QuickRowPlanner.plan(memos: [due, card], dueIDs: [due.id], fitIDs: [card.id],
                                        struggling: false, now: now)
        #expect(plan.first == .init(memoID: card.id, reason: .fits))
        #expect(plan.count == 2)
    }
}

struct TypedShortcutTests {

    @Test("커서 바로 앞의 낱말만 본다. 띄어 쓴 뒤면 없다")
    func lastWordIsRightBeforeCursor() {
        #expect(TypedShortcut.lastWord(in: "안녕하세요 주소") == "주소")
        #expect(TypedShortcut.lastWord(in: "주소 ") == "")
        #expect(TypedShortcut.lastWord(in: "첫 줄\nㅈㅅ") == "ㅈㅅ")
        #expect(TypedShortcut.lastWord(in: nil) == "")
    }

    @Test("단축어 이름이나 텍스트 대치를 치면 칩이 선다. 이름과 같은 것이 먼저")
    func typedNameSuggestsShortcut() {
        var home = Memo(title: "주소지", value: "서울시 중구 세종대로 110")
        home.clipCount = 9
        let office = Memo(title: "주소", value: "서울시 강남구 테헤란로 1")
        let sorry = TypedShortcut.Replacement(shortcut: "ㅈㅅ", phrase: "죄송합니다")

        let picks = TypedShortcut.picks(for: "주소", memos: [home, office], replacements: [sorry])
        #expect(picks.map(\.memoID) == [office.id, home.id])
        #expect(picks.first?.typed == "주소")

        let replaced = TypedShortcut.picks(for: "ㅈㅅ", memos: [], replacements: [sorry])
        #expect(replaced == [.init(typed: "ㅈㅅ", title: "죄송합니다", text: "죄송합니다", memoID: nil)])
    }

    @Test("텍스트 대치는 단축과 똑같이 친 낱말만 스페이스에서 바꾼다. 연락처 이름 · 앞부분은 안 바꾼다")
    func textReplacementOnSpace() {
        let omw = TypedShortcut.Replacement(shortcut: "omw", phrase: "On my way!")
        let sorry = TypedShortcut.Replacement(shortcut: "ㅈㅅ", phrase: "죄송합니다")
        let contact = TypedShortcut.Replacement(shortcut: "김서연", phrase: "김서연")
        let all = [omw, sorry, contact]

        #expect(TypedShortcut.replacement(for: "omw", in: all) == omw)
        #expect(TypedShortcut.replacement(for: "OMW", in: all) == omw)
        #expect(TypedShortcut.replacement(for: "ㅈㅅ", in: all) == sorry)
        #expect(TypedShortcut.replacement(for: "om", in: all) == nil)
        #expect(TypedShortcut.replacement(for: "김서연", in: all) == nil)
        #expect(TypedShortcut.replacement(for: "", in: all) == nil)
    }

    @Test("한 단축에 문구가 여럿이면 스페이스에서 바꾸지 않고, 칩에 모두 세운다")
    func textReplacementWithSeveralPhrases() {
        let home = TypedShortcut.Replacement(shortcut: "ㅈㅅ", phrase: "서울시 강남구 1")
        let office = TypedShortcut.Replacement(shortcut: "ㅈㅅ", phrase: "서울시 중구 2")
        let twice = TypedShortcut.Replacement(shortcut: "omw", phrase: "On my way!")

        #expect(TypedShortcut.replacement(for: "ㅈㅅ", in: [home, office]) == nil)
        #expect(TypedShortcut.picks(for: "ㅈㅅ", memos: [], replacements: [home, office]).map(\.text)
                == ["서울시 강남구 1", "서울시 중구 2"])
        // 같은 줄이 두 번 들어온 사전은 문구가 하나다.
        #expect(TypedShortcut.replacement(for: "omw", in: [twice, twice]) == twice)
    }

    @Test("한 글자로는 앞부분을 맞추지 않고, 잠근 · 템플릿 단축어는 세우지 않는다")
    func quietWhenUnsure() {
        let home = Memo(title: "주소", value: "서울시 중구")
        var locked = Memo(title: "카드", value: "1234")
        locked.isSecure = true
        let template = Memo(title: "카드 안내", value: "{이름}님", templateVariables: ["이름"])

        #expect(TypedShortcut.picks(for: "주", memos: [home], replacements: []).isEmpty)
        #expect(TypedShortcut.picks(for: "카드", memos: [locked, template], replacements: []).isEmpty)
    }

    @Test("내용 앞부분을 세 글자부터 치면 그 단축어가 서고, 누르면 내용 전체가 들어간다. 잠근 것은 안 선다")
    func typedValuePrefixSuggestsShortcut() {
        let email = Memo(title: "이메일", value: "leeo@kakao.com")
        var secret = Memo(title: "비밀", value: "leeo@secret.com")
        secret.isSecure = true

        let picks = TypedShortcut.picks(for: "leeo@", memos: [email, secret], replacements: [])
        #expect(picks == [.init(typed: "leeo@", title: "이메일", text: "leeo@kakao.com", memoID: email.id)])
        #expect(TypedShortcut.picks(for: "LEE", memos: [email], replacements: []).map(\.memoID) == [email.id])
        #expect(TypedShortcut.picks(for: "le", memos: [email], replacements: []).isEmpty, "두 글자는 너무 짧다")
        #expect(TypedShortcut.picks(for: "leeo@kakao.com", memos: [email], replacements: []).isEmpty, "다 친 것은 바꿀 것이 없다")
    }
}

struct TypedShortcutContainsTests {

    @Test("한 글자로는 아무 칩도 서지 않는다. 이름이 그 한 글자와 똑같아도, 텍스트 대치여도")
    func oneCharacterNeverSuggests() {
        let pie = Memo(title: "apple pie", value: "사과 파이 레시피")
        let a = Memo(title: "a", value: "한 글자 이름의 단축어")
        let home = Memo(title: "집", value: "서울시 중구")
        let one = TypedShortcut.Replacement(shortcut: "ㅇ", phrase: "응")

        #expect(TypedShortcut.picks(for: "a", memos: [pie, a], replacements: []).isEmpty,
                "apple pie 를 저장해 둔 사람이 a 를 칠 때마다 칩이 서면 방해만 된다")
        #expect(TypedShortcut.picks(for: "집", memos: [home], replacements: []).isEmpty)
        #expect(TypedShortcut.picks(for: "ㅇ", memos: [], replacements: [one]).isEmpty)
        #expect(TypedShortcut.picks(for: "ap", memos: [pie], replacements: []).map(\.memoID) == [pie.id])
    }

    @Test("이름 안쪽 낱말의 앞은 두 글자부터, 낱말 한가운데는 세 글자부터 맞춘다")
    func titleContainingTypedWordSuggests() {
        let pie = Memo(title: "apple pie", value: "사과 파이 레시피")
        let office = Memo(title: "회사주소", value: "서울시 강남구 테헤란로 1")

        #expect(TypedShortcut.picks(for: "pi", memos: [pie], replacements: []).map(\.memoID) == [pie.id])
        #expect(TypedShortcut.picks(for: "pp", memos: [pie], replacements: []).isEmpty, "가운데 두 글자는 우연히 걸린다")
        #expect(TypedShortcut.picks(for: "ppl", memos: [pie], replacements: []).map(\.memoID) == [pie.id])
        #expect(TypedShortcut.picks(for: "주소", memos: [office], replacements: []).isEmpty)
        #expect(TypedShortcut.picks(for: "사주소", memos: [office], replacements: []).map(\.memoID) == [office.id])
    }

    @Test("내용 안쪽 낱말의 앞은 세 글자부터, 낱말 한가운데는 네 글자부터 맞춘다")
    func valueContainingTypedWordSuggests() {
        let address = Memo(title: "배송지", value: "서울시 강남구 테헤란로 152")

        #expect(TypedShortcut.picks(for: "강남", memos: [address], replacements: []).isEmpty)
        #expect(TypedShortcut.picks(for: "강남구", memos: [address], replacements: []).map(\.memoID) == [address.id])
        #expect(TypedShortcut.picks(for: "헤란로", memos: [address], replacements: []).isEmpty)
        #expect(TypedShortcut.picks(for: "테헤란로", memos: [address], replacements: []).map(\.memoID) == [address.id])
    }

    @Test("가까운 것이 먼저다: 이름과 같다, 이름이 그것으로 시작한다, 이름 안쪽, 내용 순")
    func closerMatchComesFirst() {
        let byValue = Memo(title: "배송지", value: "주소는 서울시 중구")
        let inside = Memo(title: "회사 주소", value: "강남구")
        let prefixed = Memo(title: "주소지", value: "마포구")
        let exact = Memo(title: "주소", value: "종로구")

        let picks = TypedShortcut.picks(for: "주소", memos: [byValue, inside, prefixed, exact], replacements: [], limit: 4)
        #expect(picks.map(\.memoID) == [exact.id, prefixed.id, inside.id])
        let longer = TypedShortcut.picks(for: "주소는", memos: [byValue, inside], replacements: [])
        #expect(longer.map(\.memoID) == [byValue.id])
    }

    @Test("글 안에서 맞는 자리를 가른다")
    func placeOfWord() {
        #expect(TypedShortcut.place(of: "app", in: "Apple pie") == .start)
        #expect(TypedShortcut.place(of: "pie", in: "apple pie") == .wordStart)
        #expect(TypedShortcut.place(of: "ppl", in: "apple pie") == .inside)
        #expect(TypedShortcut.place(of: "le", in: "apple lemon") == .wordStart, "가운데와 낱말 앞에 다 있으면 낱말 앞으로 친다")
        #expect(TypedShortcut.place(of: "kiwi", in: "apple pie") == nil)
    }
}

struct ShortcutLearningTests {

    @Test("배울 낱말은 치는 낱말, 없으면 띄어 쓰기 전 낱말. 줄 바꿈 뒤 · 숫자만은 배우지 않는다")
    func learnsTheWordBeforeTheSnippet() {
        #expect(ShortcutLearning.key(before: "택배 주소는") == "주소는")
        #expect(ShortcutLearning.key(before: "택배 주소는 ") == "주소는")
        #expect(ShortcutLearning.key(before: "Address ") == "address")
        #expect(ShortcutLearning.key(before: "주소는\n") == nil)
        #expect(ShortcutLearning.key(before: "번호 1234 ") == nil)
        #expect(ShortcutLearning.key(before: nil) == nil)
    }

    @Test("같은 짝이 두 번 넘게 나와야 꺼내고, 많이 넣은 것이 먼저다")
    func suggestsAfterRepeats() {
        let home = UUID(), office = UUID()
        var table = ShortcutLearning.Table()
        table = ShortcutLearning.noting(table, key: "주소는", memoID: home)
        #expect(ShortcutLearning.memoIDs(for: "주소는", in: table).isEmpty)
        table = ShortcutLearning.noting(table, key: "주소는", memoID: home)
        for _ in 0..<3 { table = ShortcutLearning.noting(table, key: "주소는", memoID: office) }
        #expect(ShortcutLearning.memoIDs(for: "주소는", in: table) == [office, home])
    }

    @Test("되돌리면 센 것도 무른다. 잘못 누른 칩이 더 자주 서지 않게")
    func undoUnlearns() {
        let id = UUID()
        var table = ShortcutLearning.noting([:], key: "주소", memoID: id)
        table = ShortcutLearning.noting(table, key: "주소", memoID: id)
        #expect(ShortcutLearning.memoIDs(for: "주소", in: table) == [id])
        table = ShortcutLearning.unnoting(table, key: "주소", token: id.uuidString)
        #expect(ShortcutLearning.memoIDs(for: "주소", in: table).isEmpty)
        #expect(ShortcutLearning.unnoting(table, key: "주소", token: id.uuidString).isEmpty)
    }

    @Test("배운 칩은 잠근 · 템플릿 단축어를 세우지 않는다")
    func learnedPicksSkipLocked() {
        let home = Memo(title: "배송지", value: "서울시 선물로 12")
        var locked = Memo(title: "카드", value: "1234")
        locked.isSecure = true
        let picks = TypedShortcut.learnedPicks(ids: [locked.id, home.id], typed: "", memos: [home, locked])
        #expect(picks.map(\.memoID) == [home.id])
        #expect(picks.first?.typed == "")
    }
}

// MARK: - 떠올리기 전에 내밀기

struct ContextSuggestTests {

    private let now = Date(timeIntervalSince1970: 1_790_000_000)
    private let classify: (String) -> ClipboardItemType? = {
        ClipboardClassificationService.shared.classify(content: $0).type
    }

    private func cardStack() -> Memo {
        Memo(title: "신한카드", value: "", stackValues: ["4242-4242-4242-4242", "12/27", "12"])
    }

    @Test("카드번호 칸에는 카드 스택의 번호 단계가, 유효기간 칸에는 유효기간 단계가 선다")
    func stackStepsFitTheirOwnFields() {
        let card = cardStack()
        let mail = Memo(title: "메일", value: "me@example.com", autoDetectedType: .email)
        var locked = cardStack()
        locked.isSecure = true

        #expect(FieldFit.kind(contentType: .creditCardExpiration, keyboardType: .numberPad) == .cardExpiry)
        let number = FieldFit.picks(memos: [mail, card, locked], kind: .creditCard, typeOfText: classify)
        #expect(number == [.init(memoID: card.id, step: 0, reason: .fits)])
        let expiry = FieldFit.picks(memos: [mail, card, locked], kind: .cardExpiry, typeOfText: classify)
        #expect(expiry == [.init(memoID: card.id, step: 1, reason: .fits)])
    }

    @Test("카드번호를 넣으면 다음 자리에는 유효기간이, 그다음에는 앞 2자리가 맨 앞에 선다")
    func nextStepOfTheStackComesFirst() {
        let card = cardStack()
        let mail = Memo(title: "메일", value: "me@example.com", autoDetectedType: .email)
        func plan(after step: Int, seconds: TimeInterval = 10) -> [ContextSuggest.Pick] {
            ContextSuggest.plan(memos: [card, mail],
                                last: .init(token: ContextSuggest.token(memoID: card.id, step: step),
                                            at: now.addingTimeInterval(-seconds)),
                                signature: nil, follows: [:], places: [:],
                                fits: [.init(memoID: mail.id, step: nil, reason: .fits)], now: now)
        }
        #expect(plan(after: 0).first == .init(memoID: card.id, step: 1, reason: .next))
        #expect(plan(after: 1).first == .init(memoID: card.id, step: 2, reason: .next))
        // 마지막 단계 뒤에는 이을 것이 없다. 한참 지난 뒤에도 잇지 않는다
        #expect(plan(after: 2).map(\.memoID) == [mail.id])
        #expect(plan(after: 0, seconds: 600).map(\.memoID) == [mail.id])

        // 자판 위 칩은 그 단계의 글만 넣고, 값을 이름에 적지 않는다
        let chips = ContextSuggest.typedPicks(plan(after: 1), memos: [card, mail])
        #expect(chips.first?.text == "12")
        #expect(chips.first?.step == 2)
        #expect(chips.first?.title == "신한카드 3/3")
    }

    @Test("이어 넣던 순서와 넣던 자리는 두 번 나와야 꺼낸다")
    func learnedOrderAndPlaceNeedRepeats() {
        let name = Memo(title: "이름", value: "홍길동")
        let phone = Memo(title: "전화", value: "010-1234-5678")
        let greeting = Memo(title: "인사", value: "안녕하세요")
        let nameToken = ContextSuggest.token(memoID: name.id, step: nil)
        let phoneToken = ContextSuggest.token(memoID: phone.id, step: nil)
        let last = ContextSuggest.Last(token: nameToken, at: now.addingTimeInterval(-20))

        // 순서: 이름 다음에 전화. 한 번은 우연이다
        var follows = ContextSuggest.notingFollow([:], last: last, token: phoneToken, now: now)
        func afterName() -> [UUID] {
            ContextSuggest.plan(memos: [name, phone, greeting], last: last, signature: nil,
                                follows: follows, places: [:], fits: [], now: now).map(\.memoID)
        }
        #expect(afterName().isEmpty)
        follows = ContextSuggest.notingFollow(follows, last: last, token: phoneToken, now: now)
        #expect(afterName() == [phone.id])
        // 같은 것을 또 넣은 것, 한참 뒤에 넣은 것은 순서로 세지 않는다
        #expect(ContextSuggest.notingFollow([:], last: last, token: nameToken, now: now).isEmpty)
        #expect(ContextSuggest.notingFollow([:], last: last, token: phoneToken, now: now.addingTimeInterval(900)).isEmpty)

        // 자리: 이런 칸에서 늘 인사를 넣었다
        let greetingToken = ContextSuggest.token(memoID: greeting.id, step: nil)
        var places = ContextSuggest.noting([:], key: "|0|4", token: greetingToken)
        func inPlace(_ signature: String?) -> [UUID] {
            ContextSuggest.plan(memos: [name, phone, greeting], last: nil, signature: signature,
                                follows: [:], places: places, fits: [], now: now).map(\.memoID)
        }
        #expect(inPlace("|0|4").isEmpty)
        places = ContextSuggest.noting(places, key: "|0|4", token: greetingToken)
        #expect(inPlace("|0|4") == [greeting.id])
        #expect(inPlace("|0|6").isEmpty)
        #expect(inPlace(nil).isEmpty)
    }

    @Test("평범한 칸과 암호 칸에는 자리표가 없다")
    func plainAndSecretFieldsHaveNoSignature() {
        #expect(FieldFit.signature(contentType: nil, keyboardType: .default, returnKeyType: .default) == nil)
        #expect(FieldFit.signature(contentType: nil, keyboardType: nil, returnKeyType: nil) == nil)
        #expect(FieldFit.signature(contentType: .password, keyboardType: .default, returnKeyType: .go) == nil)
        #expect(FieldFit.signature(contentType: .oneTimeCode, keyboardType: .numberPad, returnKeyType: nil) == nil)
        #expect(FieldFit.signature(contentType: nil, keyboardType: .default, returnKeyType: .send) != nil)
        #expect(FieldFit.signature(contentType: nil, keyboardType: .numberPad, returnKeyType: nil)
                != FieldFit.signature(contentType: nil, keyboardType: .default, returnKeyType: .search))
    }

    @Test("잠근 단축어와 지워진 단축어는 내밀지 않는다")
    func lockedAndMissingAreNotOffered() {
        var locked = Memo(title: "비밀", value: "x")
        locked.isSecure = true
        let gone = UUID()
        let picks: [ContextSuggest.Pick] = [.init(memoID: gone, step: nil, reason: .fits),
                                            .init(memoID: locked.id, step: nil, reason: .fits)]
        let planned = ContextSuggest.plan(memos: [locked], last: nil, signature: nil,
                                          follows: [:], places: [:], fits: picks, now: now)
        #expect(planned.map(\.memoID) == [locked.id])   // 빠른 줄에는 선다(누르면 PIN)
        #expect(ContextSuggest.typedPicks(planned, memos: [locked]).isEmpty)   // 자판 위 칩에는 서지 않는다
    }
}
