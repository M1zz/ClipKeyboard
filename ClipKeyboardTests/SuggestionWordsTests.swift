//
//  SuggestionWordsTests.swift
//  ClipKeyboardTests
//
//  사람이 넣어 둔 추천 낱말(`SuggestionWords`)과 띠에 세우기(`TypedShortcut.picks(words:)`).
//

import Testing
import Foundation
@testable import ClipKeyboard

struct SuggestionWordsTests {

    @Test func 쉼표와_줄바꿈으로_여럿을_한_번에_넣는다() {
        #expect(SuggestionWords.adding("클립키보드, 크로코클립\n 테헤란로 ", to: []) == ["클립키보드", "크로코클립", "테헤란로"])
    }

    @Test func 빈칸_한_글자_겹치는_낱말은_버린다() {
        #expect(SuggestionWords.adding(" , 가, ClipKeyboard, clipkeyboard", to: ["ClipKeyboard"]) == ["ClipKeyboard"])
        #expect(SuggestionWords.cleaned([String(repeating: "가", count: SuggestionWords.maxLength + 1)]).isEmpty)
    }

    @Test func 앞부분을_치면_띠에_선다() {
        let picks = TypedShortcut.picks(for: "크로", memos: [], replacements: [], words: ["크로코클립", "클립키보드"])
        #expect(picks.map(\.text) == ["크로코클립"])
        #expect(picks.first?.typed == "크로")
        #expect(picks.first?.memoID == nil)
    }

    @Test func 한_글자나_가운데_다_친_낱말로는_서지_않는다() {
        let words = ["크로코클립"]
        #expect(TypedShortcut.picks(for: "크", memos: [], replacements: [], words: words).isEmpty)
        #expect(TypedShortcut.picks(for: "코클", memos: [], replacements: [], words: words).isEmpty)
        #expect(TypedShortcut.picks(for: "크로코클립", memos: [], replacements: [], words: words).isEmpty)
    }

    @Test func 추천_낱말은_단축어_이름보다_먼저_선다() {
        let memo = Memo(title: "크로스백 주문", value: "크로스백 1개 주문합니다")
        let picks = TypedShortcut.picks(for: "크로", memos: [memo], replacements: [], words: ["크로코클립"])
        #expect(picks.map(\.text) == ["크로코클립", "크로스백 1개 주문합니다"])
    }
}
