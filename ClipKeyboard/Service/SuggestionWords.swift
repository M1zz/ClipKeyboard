//
//  SuggestionWords.swift
//  ClipKeyboard / ClipKeyboardExtension
//
//  **사람이 직접 넣어 둔 추천 낱말.** 자판으로 앞부분을 치면 위 띠에 칩으로 서고, 누르면 그 낱말이 들어간다.
//
//  사용자 요청에서 왔다(2026-12): "앱에서 사용자가 직접 키보드를 치다가 추천으로 뜰 여러 단어들을 설정할 수 있게."
//  단축어로 만들 만큼은 아닌 낱말(이름 · 회사 · 전문 용어 · 자주 틀리는 말)을 목록을 어지럽히지 않고 둔다.
//
//  ⚠️ 이 기기 App Group 에만 둔다. 키보드와 앱이 같이 읽는다.
//  ⚠️ 맞추기는 `TypedShortcut.picks(words:)` 에 있다. 여기는 목록을 다듬고 저장만 한다(순수 함수 + 저장).
//

import Foundation

enum SuggestionWords {

    /// 낱말 하나의 길이 상한. 그보다 긴 글은 단축어로 둔다.
    static let maxLength = 60
    /// 목록 상한. 띠는 칩 셋만 세우므로 이보다 많으면 찾기만 느려진다.
    static let capacity = 300

    // MARK: - 다듬기

    /// 앞뒤 빈칸을 빼고, 빈 줄 · 줄바꿈이 든 것 · 너무 긴 것 · 한 글자 낱말은 버린다.
    /// 같은 낱말(대소문자 무시)은 처음 것만 둔다. 순서는 넣은 순서 그대로.
    static func cleaned(_ words: [String]) -> [String] {
        var seen = Set<String>()
        return words
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 2 && $0.count <= maxLength && !$0.contains("\n") }
            .filter { seen.insert($0.lowercased()).inserted }
            .prefix(capacity)
            .map { $0 }
    }

    /// 한 칸에 쉼표나 줄바꿈으로 여럿을 붙여 넣어도 낱낱으로 나눈다.
    static func split(_ text: String) -> [String] {
        text.components(separatedBy: CharacterSet(charactersIn: ",\n、，"))
    }

    /// `words` 뒤에 `text` 의 낱말들을 더한다.
    static func adding(_ text: String, to words: [String]) -> [String] {
        cleaned(words + split(text))
    }

    // MARK: - 저장 (App Group)

    static func load(from defaults: UserDefaults? = AppGroup.defaults) -> [String] {
        defaults?.stringArray(forKey: DefaultsKey.keyboardSuggestionWords) ?? []
    }

    static func save(_ words: [String], to defaults: UserDefaults? = AppGroup.defaults) {
        defaults?.set(cleaned(words), forKey: DefaultsKey.keyboardSuggestionWords)
    }
}
