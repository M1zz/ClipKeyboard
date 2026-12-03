//
//  TypedPhrases.swift
//  ClipKeyboard / ClipKeyboardExtension
//
//  **자판으로 같은 말을 여러 번 쳤다면, 그 말은 단축어가 되고 싶은 것이다.**
//
//  `FrequentClips` 의 짝이다. 그쪽은 '최근' 에서 꺼내 넣은 글을, 이쪽은 우리 자판으로 직접 친 말을 센다.
//  말 하나는 리턴을 누르거나 앱이 입력칸을 비울 때(보내기) 끝난다. 그 줄 하나가 센 말이다.
//  `listMinimum` 번 넘게 친 말은 앱 '임시함' 의 "자주 친 말" 칸에 올라 단축어로 만들자고 권한다.
//
//  사용자 요청에서 왔다(2026-12): "자판으로 직접 친 표현도 세자. 보안에 최대한 저촉되지 않게,
//  대신 앱에서 강조해 줘. 우리는 서버가 없다, 어디에도 보내지 않는다."
//
//  지키는 것:
//  ⚠️ 이 기기 App Group 의 UserDefaults 에만 둔다. 동기화 · 백업 · 통계 어디에도 싣지 않는다.
//  ⚠️ 한 번만 친 말은 글로 남기지 않는다. 지문(SHA256 앞 8바이트)과 횟수만 둔다.
//     같은 말을 두 번째 칠 때 비로소 글을 적는다(임시함에 보이려면 글이 있어야 하므로).
//  ⚠️ 숫자가 넷 이상 든 말(카드 · 계좌 · 전화 · 인증번호), 이메일 · 주소(URL) 는 세지 않는다(`phrase(from:)`).
//     번호 · 이메일 · 주소 · 이름을 받는 칸과 비밀번호 · 인증번호 칸도 세지 않는다(`countsField`).
//  ⚠️ 기본은 꺼져 있다. 설정에서 켠 사람만 센다(`KeyboardPrefs.learnsTypedPhrases`).
//  ⚠️ 30일 동안 다시 치지 않은 말은 버린다. 끄면 센 것도 다 지운다(`forgetAll`).
//  ⚠️ 판정은 순수 함수다(`TypedPhrasesTests`). 키보드는 세고, 앱은 보여 주기만 한다.
//

import Foundation
import CryptoKit
import UIKit

enum TypedPhrases {

    /// 이만큼 쳐야 임시함에 오른다. 친 말은 복사한 글보다 흔들리므로 `FrequentClips.listMinimum` 보다 높다.
    static let listMinimum = 3
    /// 세어 두는 말의 수 상한. 넘치면 가장 오래 안 친 것부터 버린다.
    static let capacity = 300
    /// 이만큼 다시 치지 않은 말은 버린다. 복사 기록 보관 기간과 같다.
    static let lifetime: TimeInterval = TimeInterval(SmartClipboardHistory.retentionDays) * 24 * 60 * 60
    /// 센 말의 길이. 짧은 말은 치는 편이 빠르고, 긴 글은 말이 아니라 글이다.
    static let lengthRange = 8...80

    struct Entry: Codable, Equatable {
        var count: Int
        var last: Date
        /// 두 번째 칠 때 적는다. 한 번만 친 말은 nil 이다.
        var text: String?
    }

    struct Ledger: Codable, Equatable {
        /// 지문 → 센 것.
        var entries: [String: Entry] = [:]
        /// 단축어로 저장했거나 지운 말의 지문. 다시 세지 않는다.
        var settled: Set<String> = []
    }

    // MARK: - 거르기

    /// 친 줄에서 셀 말을 꺼낸다. 세지 않을 말이면 nil.
    static func phrase(from line: String) -> String? {
        let text = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard lengthRange.contains(text.count), !text.contains("\n") else { return nil }
        // 번호(카드 · 계좌 · 전화 · 인증번호 · 주민번호)가 든 말은 세지 않는다.
        guard text.filter(\.isNumber).count < 4 else { return nil }
        // 이메일 · 주소(URL).
        let lower = text.lowercased()
        guard !lower.contains("@"), !lower.contains("://"), !lower.contains("www.") else { return nil }
        // 글자가 하나도 없는 줄(기호 · 이모지만)은 말이 아니다.
        guard text.contains(where: \.isLetter) else { return nil }
        return text
    }

    /// 이 입력칸에서 친 말을 셀까. 무엇을 받는지 말하는 칸(번호 · 이메일 · 주소 · 이름)과
    /// 비밀번호 · 인증번호 칸, 검색창은 세지 않는다.
    static func countsField(contentType: UITextContentType?, keyboardType: UIKeyboardType?) -> Bool {
        if FieldFit.kind(contentType: contentType, keyboardType: keyboardType) != nil { return false }
        if let contentType, [.password, .newPassword, .oneTimeCode, .username].contains(contentType) { return false }
        switch keyboardType ?? .default {
        case .default, .asciiCapable, .twitter: return true
        default: return false
        }
    }

    // MARK: - 지문

    static func fingerprint(_ text: String) -> String {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return SHA256.hash(data: Data(normalized.utf8)).prefix(8)
            .map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - 세기

    /// `phrase` 를 한 번 쳤다. `phrase(from:)` 를 거친 말을 넣는다.
    static func recording(_ phrase: String, at now: Date, in ledger: Ledger) -> Ledger {
        let key = fingerprint(phrase)
        guard !ledger.settled.contains(key) else { return ledger }
        var next = pruned(ledger, now: now)
        var entry = next.entries[key] ?? Entry(count: 0, last: now, text: nil)
        entry.count += 1
        entry.last = now
        if entry.count >= 2 { entry.text = phrase }
        next.entries[key] = entry
        if next.entries.count > capacity,
           let oldest = next.entries.filter({ $0.key != key }).min(by: { $0.value.last < $1.value.last })?.key {
            next.entries[oldest] = nil
        }
        return next
    }

    /// 단축어로 저장했거나 지웠다. 그 말은 다시 세지 않는다.
    static func settling(_ text: String, in ledger: Ledger) -> Ledger {
        let key = fingerprint(text)
        var next = ledger
        next.entries[key] = nil
        next.settled.insert(key)
        return next
    }

    /// 오래 안 친 말을 버린다.
    static func pruned(_ ledger: Ledger, now: Date) -> Ledger {
        var next = ledger
        next.entries = ledger.entries.filter { now.timeIntervalSince($0.value.last) < lifetime }
        return next
    }

    // MARK: - 판정

    /// 임시함에 올릴 말. 많이 친 순, 같으면 최근에 친 순. 이미 단축어인 말은 뺀다.
    static func ranked(ledger: Ledger, savedValues: Set<String>, now: Date) -> [(text: String, count: Int)] {
        let saved = Set(savedValues.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) })
        return pruned(ledger, now: now).entries.values
            .filter { $0.count >= listMinimum }
            .compactMap { entry -> (text: String, count: Int, last: Date)? in
                guard let text = entry.text, !saved.contains(text) else { return nil }
                return (text, entry.count, entry.last)
            }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.last > $1.last }
            .map { (text: $0.text, count: $0.count) }
    }

    // MARK: - 저장 (App Group, 이 기기에만)

    static func load(from defaults: UserDefaults? = AppGroup.defaults) -> Ledger {
        guard let data = defaults?.data(forKey: DefaultsKey.keyboardTypedPhrases),
              let ledger = try? JSONDecoder().decode(Ledger.self, from: data) else { return Ledger() }
        return ledger
    }

    static func save(_ ledger: Ledger, to defaults: UserDefaults? = AppGroup.defaults) {
        guard let data = try? JSONEncoder().encode(ledger) else { return }
        defaults?.set(data, forKey: DefaultsKey.keyboardTypedPhrases)
    }

    /// 키보드가 한 줄을 끝냈다. 꺼져 있거나 셀 말이 아니면 아무것도 하지 않는다.
    static func note(line: String, now: Date = Date()) {
        guard KeyboardPrefs.learnsTypedPhrases.value(), let phrase = phrase(from: line) else { return }
        save(recording(phrase, at: now, in: load()))
    }

    static func forgetAll() {
        AppGroup.defaults?.removeObject(forKey: DefaultsKey.keyboardTypedPhrases)
    }
}
