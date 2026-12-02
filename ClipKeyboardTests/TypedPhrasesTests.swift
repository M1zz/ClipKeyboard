//
//  TypedPhrasesTests.swift
//  ClipKeyboardTests
//
//  자판으로 자주 친 말을 임시함에 올리는 판정(`TypedPhrases`).
//

import Testing
import Foundation
import UIKit
@testable import ClipKeyboard

struct TypedPhrasesTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let phrase = "확인하고 바로 연락드릴게요"

    private func typed(_ text: String, _ times: Int, in ledger: TypedPhrases.Ledger = .init(),
                       at date: Date? = nil) -> TypedPhrases.Ledger {
        (0..<times).reduce(ledger) { l, _ in TypedPhrases.recording(text, at: date ?? now, in: l) }
    }

    @Test func 세_번_쳐야_임시함에_오른다() {
        #expect(TypedPhrases.ranked(ledger: typed(phrase, 2), savedValues: [], now: now).isEmpty)
        let ranked = TypedPhrases.ranked(ledger: typed(phrase, 3), savedValues: [], now: now)
        #expect(ranked.map(\.text) == [phrase])
        #expect(ranked.first?.count == 3)
    }

    @Test func 한_번만_친_말은_글로_남지_않는다() {
        let once = typed(phrase, 1)
        #expect(once.entries.values.allSatisfy { $0.text == nil })
        let data = try! JSONEncoder().encode(once)
        #expect(!String(decoding: data, as: UTF8.self).contains(phrase))
        #expect(typed(phrase, 2).entries.values.first?.text == phrase)
    }

    @Test func 번호_이메일_주소가_든_말은_세지_않는다() {
        #expect(TypedPhrases.phrase(from: "카드 1234 5678 9012 3456 입니다") == nil)
        #expect(TypedPhrases.phrase(from: "인증번호는 482913 이에요") == nil)
        #expect(TypedPhrases.phrase(from: "메일은 hello@example.com 으로 주세요") == nil)
        #expect(TypedPhrases.phrase(from: "여기 보세요 https://example.com") == nil)
        #expect(TypedPhrases.phrase(from: "ㅋㅋ") == nil)              // 짧다
        #expect(TypedPhrases.phrase(from: "!!!!!!!!!!!!") == nil)      // 글자가 없다
        #expect(TypedPhrases.phrase(from: "  \(phrase) \n") == phrase)
        #expect(TypedPhrases.phrase(from: "3시에 회의실에서 봬요") != nil)  // 숫자 셋까지는 괜찮다
    }

    @Test func 번호_비밀번호_검색_칸은_세지_않는다() {
        #expect(TypedPhrases.countsField(contentType: nil, keyboardType: .default))
        #expect(!TypedPhrases.countsField(contentType: .password, keyboardType: .default))
        #expect(!TypedPhrases.countsField(contentType: .oneTimeCode, keyboardType: .default))
        #expect(!TypedPhrases.countsField(contentType: .creditCardNumber, keyboardType: .default))
        #expect(!TypedPhrases.countsField(contentType: nil, keyboardType: .numberPad))
        #expect(!TypedPhrases.countsField(contentType: nil, keyboardType: .emailAddress))
        #expect(!TypedPhrases.countsField(contentType: nil, keyboardType: .webSearch))
    }

    @Test func 저장하거나_지운_말은_다시_세지_않는다() {
        let settled = TypedPhrases.settling(phrase, in: typed(phrase, 5))
        #expect(TypedPhrases.ranked(ledger: typed(phrase, 5, in: settled), savedValues: [], now: now).isEmpty)
    }

    @Test func 이미_단축어인_말은_올리지_않는다() {
        #expect(TypedPhrases.ranked(ledger: typed(phrase, 4), savedValues: [phrase + "\n"], now: now).isEmpty)
    }

    @Test func 한_달_안_친_말은_버린다() {
        let old = typed(phrase, 5, at: now.addingTimeInterval(-TypedPhrases.lifetime - 60))
        #expect(TypedPhrases.ranked(ledger: old, savedValues: [], now: now).isEmpty)
        #expect(TypedPhrases.pruned(old, now: now).entries.isEmpty)
    }

    @Test func 많이_친_순서로_선다() {
        let other = "오늘도 좋은 하루 보내세요"
        let ledger = typed(other, 4, in: typed(phrase, 3))
        #expect(TypedPhrases.ranked(ledger: ledger, savedValues: [], now: now).map(\.text) == [other, phrase])
    }
}
