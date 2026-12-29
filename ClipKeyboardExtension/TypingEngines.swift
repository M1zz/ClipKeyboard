//
//  TypingEngines.swift
//  ClipKeyboard
//
//  **자판의 글자 넣기.** 키를 누르면 엔진이 받아 입력칸에 무엇을 넣고 지울지 정한다.
//
//  ⚠️ 언어가 무엇을 쓰는지는 `TypingLanguage.engine` 이 정한다. 화면(`TypingKeyboardView`)은
//     어느 엔진인지 모른 채 `input` · `backspace` · `commit` 만 부른다.
//  ⚠️ 조합 중인 낱말은 **밑줄 친 글**(marked text)로 보인다(`ComposingText`). 밑줄을 못 그리는
//     입력칸(키보드 탭의 무대 · 시험)은 같은 길로 지웠다 다시 쓴다(`TypingInputProxy` 기본 구현).
//

import UIKit

// MARK: - 방금 넣은 것 되돌리기

/// 한 번 눌러 통째로 넣은 글. 잘못 눌렀을 때 그 글만 걷고 원래 글로 돌아간다.
///
/// 왜: 자판 위 칩은 맨 윗줄 키 바로 위에 선다. 잘못 누르면 긴 글이 통째로 들어가는데, 걷어 낼 길이
/// 한 글자씩 지우는 것뿐이었다(2026-12 사용자 의견).
struct InsertionUndo: Equatable {
    let id = UUID()
    /// 실제로 들어간 글. 지우기로 지운 만큼 줄어든다.
    var text: String
    /// 넣은 뒤 캐럿이 글 끝에서 얼마나 앞에 섰는가(`{커서}` · 배운 자리).
    var caretFromEnd = 0
    /// 넣으면서 지운 낱말. 되돌리면 다시 적는다.
    var replacedWord = ""
    /// 단축어면 그 id. 센 것도 함께 무른다.
    var memoID: UUID?

    /// 캐럿 앞 · 뒤에 있어야 할 글.
    var head: String { String(text.dropLast(caretFromEnd)) }
    var tail: String { String(text.suffix(caretFromEnd)) }

    /// 넣은 글이 캐럿 자리에 그대로 있는가. 캐럿을 옮겼거나 글이 바뀌었으면 엉뚱한 글을 지우게 되므로 되돌리지 않는다.
    ///
    /// ⚠️ 입력칸은 캐럿 앞뒤를 지금 문단만, 길면 잘라서 준다. 받은 만큼만 견준다.
    func matches(before: String?, after: String?) -> Bool {
        let before = before ?? "", after = after ?? ""
        let headFits = head.isEmpty || before.hasSuffix(head)
            || (before.isEmpty ? head.last == "\n" : head.hasSuffix(before))
        let tailFits = tail.isEmpty || after.hasPrefix(tail)
            || (after.isEmpty ? tail.first == "\n" : tail.hasPrefix(after))
        return headFits && tailFits
    }
}

// MARK: - 입력칸

/// 자판 → 입력칸. 진짜 키보드는 `KeyboardViewController`, 키보드 탭의 무대는 `InAppKeyboardHost` 가 구현한다.
protocol TypingInputProxy: AnyObject {
    func insertText(_ text: String)
    func deleteBackward()
    func insertNewline()

    /// ⚠️ **지구본 키에 쓰지 말 것.** 이 API 는 글자 키보드만 순서대로 돌고
    ///    **이모지 키보드는 건너뛴다.** 타사 키보드를 함께 쓰는 사람이 지구본을
    ///    눌러도 이모지가 나오지 않던 원인이 이것이었다.
    ///    지구본은 `attachInputModeSwitch(to:)` 로 붙인다.
    func advanceToNextInputMode()

    /// 지구본 키에 iOS 표준 전환 동작을 붙인다.
    ///
    /// 탭이면 다음 키보드, 길게 누르면 **이모지를 포함한** 키보드 목록이 뜬다.
    /// 이 동작은 `handleInputModeList(from:with:)` 가 붙은 UIControl 에서만 나온다.
    func attachInputModeSwitch(to button: UIButton)

    func cursorRight()
    /// 커서를 글자 수만큼 옮긴다(왼쪽은 음수). 스페이스를 누른 채 옆으로 밀 때 쓴다.
    func moveCursor(by offset: Int)
    func clearAll()
    /// 방금 통째로 넣은 글을 걷고 원래 글로 돌린다. 그 글이 그 자리에 없으면 아무것도 지우지 않고 false.
    func undoInsertion(_ undo: InsertionUndo) -> Bool

    /// 조합 중인 글을 `shown` 에서 `text` 로 바꿔 보인다. 진짜 키보드는 밑줄 친 글(marked text)로 보이고,
    /// 밑줄을 못 그리는 입력칸(무대 · 시험)은 기본 구현처럼 지웠다 다시 쓴다.
    func setComposingText(_ text: String, replacing shown: String)
    /// 조합을 끝낸다. 밑줄 친 글을 그대로 확정한다.
    func finishComposingText()
    /// 조합을 끝내되 `text` 로 확정한다. 밑줄 글 `shown` 이 그 글로 바뀐다.
    func finishComposingText(with text: String, replacing shown: String)

    /// 커서 앞 글. 자판이 문장 첫 글자에서 Shift 를 저절로 켤지 가를 때 본다. 모르면 nil.
    var typingContextBefore: String? { get }
    /// 입력칸이 바라는 대문자 규칙(기본 키보드가 문장 첫 글자를 대문자로 올리는 근거).
    var typingAutocapitalization: UITextAutocapitalizationType { get }
}

extension TypingInputProxy {
    func undoInsertion(_ undo: InsertionUndo) -> Bool { false }

    /// 밑줄이 없는 입력칸: 앞부분이 같으면 다른 부분만 지우고 쓴다.
    func setComposingText(_ text: String, replacing shown: String) {
        let old = Array(shown)
        let new = Array(text)
        var same = 0
        while same < old.count, same < new.count, old[same] == new[same] { same += 1 }
        for _ in same..<old.count { deleteBackward() }
        if same < new.count { insertText(String(new[same...])) }
    }

    func finishComposingText() {}

    func finishComposingText(with text: String, replacing shown: String) {
        setComposingText(text, replacing: shown)
        finishComposingText()
    }

    /// 모르는 입력칸에서는 저절로 대문자를 켜지 않는다(시험용 가짜 입력칸 등).
    var typingContextBefore: String? { nil }
    var typingAutocapitalization: UITextAutocapitalizationType { .none }
}

// MARK: - 엔진

/// 키를 받아 글자를 넣는 것. 언어마다 하나.
protocol TypingEngine: AnyObject {
    /// 글자 키 하나.
    func input(_ key: String)
    /// 지우기. 조합 중이면 한 단계 되돌리고, 아니면 입력칸의 한 글자를 지운다.
    func backspace()
    /// 조합을 끝낸다(스페이스 · 보내기 · 언어 바꾸기 · 층 바꾸기 앞에서).
    func commit()
    /// 새 입력칸으로 왔다. 조합 상태만 비운다(이미 들어간 글자는 그대로).
    func reset()
    /// 조합 중인 글자가 있는가. 스페이스가 조합을 끝내기만 할지 빈칸도 넣을지 가른다.
    var isComposing: Bool { get }
    /// 지금 고를 수 있는 후보(일본어 한자 · 중국어 한자). 없으면 빈 배열.
    var candidates: [String] { get }
    /// 후보 하나를 고른다.
    func selectCandidate(at index: Int)
}

extension TypingEngine {
    var candidates: [String] { [] }
    func selectCandidate(at index: Int) {}
}

/// 엔진을 만드는 곳. 화면은 언어만 알고 여기서 엔진을 받는다.
enum TypingEngineFactory {
    static func make(for language: TypingLanguage,
                     proxy: TypingInputProxy,
                     koreanLayout: KoreanTypingLayout,
                     dictionary: ConversionDictionary? = nil) -> TypingEngine {
        switch language.engine {
        case .direct:
            return DirectTypingEngine(proxy: proxy)
        case .hangul:
            return HangulTypingEngine(proxy: proxy, layout: koreanLayout)
        case .telex:
            return TelexTypingEngine(proxy: proxy)
        case .kana:
            return KanaTypingEngine(proxy: proxy, dictionary: dictionary)
        case .pinyin, .zhuyin:
            return ReadingTypingEngine(proxy: proxy, dictionary: dictionary)
        }
    }
}

/// 한국어 자판 모양. 설정(`DefaultsKey.keyboardKoreanLayout`)에 rawValue 로 남는다.
enum KoreanTypingLayout: String, CaseIterable {
    case dubeolsik, cheonjiin
}

/// 조합 중인 글자. 지금 입력칸에 무엇을 보여 두었는지 기억한다.
///
/// ⚠️ 진짜 키보드에서는 밑줄 친 글(marked text)로 보인다. 기본 키보드처럼 짓고 있는 낱말 아래에
///    밑줄이 생기고, 키 하나에 입력칸을 한 번만 건드린다(예전에는 지우기 + 쓰기로 두 번).
private struct ComposingText {
    private(set) var shown: String = ""

    mutating func show(_ next: String, on proxy: TypingInputProxy) {
        guard next != shown else { return }
        proxy.setComposingText(next, replacing: shown)
        shown = next
    }

    /// 보이던 것을 그대로 확정한다.
    mutating func commit(on proxy: TypingInputProxy) {
        if !shown.isEmpty { proxy.finishComposingText() }
        shown = ""
    }

    /// `final` 로 확정한다. 비었으면 보이던 글을 지우기만 한다.
    ///
    /// ⚠️ 밑줄을 먼저 고치고(`show`) 확정하면 안 된다. 진짜 입력칸에는 고친 밑줄이 남고 확정한 글이 또 들어가,
    ///    천지인으로 "어떤" + ㄱ 을 치고 지우면 "어떤떤" 이 됐다(2026-11 사용자 신고, 실제 키보드로 재현).
    ///    밑줄 자리에 한 번에 넣는다. 일본어 · 중국어 후보를 고르는 길도 같은 이유로 여기를 지난다.
    mutating func commit(_ final: String, on proxy: TypingInputProxy) {
        guard !final.isEmpty else {
            show("", on: proxy)
            return
        }
        proxy.finishComposingText(with: final, replacing: shown)
        shown = ""
    }

    /// 새 입력칸으로 왔다. 입력칸에는 손대지 않고 잊는다.
    mutating func drop() { shown = "" }
}

// MARK: - 바로 넣기

final class DirectTypingEngine: TypingEngine {
    private let proxy: TypingInputProxy
    init(proxy: TypingInputProxy) { self.proxy = proxy }

    var isComposing: Bool { false }
    func input(_ key: String) { proxy.insertText(key) }
    func backspace() { proxy.deleteBackward() }
    func commit() {}
    func reset() {}
}

// MARK: - 한글

/// 두벌식은 `HangulComposer`, 천지인은 `CheonjiinInput` 이 그 위에서 돈다.
///
/// ⚠️ 조합기는 입력칸이 아니라 짓는 글자 버퍼(`HangulWordBuffer`)에 쓴다. 키 하나가 끝나면
///    **아직 바뀔 수 있는 음절만** 밑줄 친 글로 보이고, 그 앞은 확정한다(`settle`). 기본 키보드처럼
///    밑줄은 한 글자 아래에만 선다(2026-10 사용자: "한 글자 아래에서만 밑줄이 쳐져야지").
///    조합기가 입력칸에 바로 지우고 쓰던 때는 키 하나에 입력칸을 두세 번 건드려서
///    빨리 치면 늦게 따라왔고, 짓는 글자에 밑줄도 없었다(2026-10 사용자 신고).
final class HangulTypingEngine: TypingEngine {
    private let composer = HangulComposer()
    private let cheonjiin = CheonjiinInput()
    private let word = HangulWordBuffer()
    private var text = ComposingText()
    private let layout: KoreanTypingLayout

    private weak var proxyTyping: TypingInputProxy?

    init(proxy: TypingInputProxy, layout: KoreanTypingLayout) {
        self.layout = layout
        self.proxyTyping = proxy
        composer.proxy = word
        cheonjiin.composer = composer
    }

    var isComposing: Bool { !word.text.isEmpty }

    func input(_ key: String) {
        guard let proxy = proxyTyping else { return }
        switch layout {
        case .dubeolsik:
            guard key.count == 1, let jamo = key.first, HangulWordBuffer.isJamo(jamo) else {
                commit()
                proxy.insertText(key)
                return
            }
            composer.input(jamo)
        case .cheonjiin:
            if key == CheonjiinInput.advanceKey {
                // 끊을 자음 돌림이 없으면 기본 10키처럼 커서를 한 칸 옮긴다.
                if !cheonjiin.advance() {
                    commit()
                    proxy.cursorRight()
                }
                return
            }
            guard CheonjiinInput.handles(key) else {
                commit()
                proxy.insertText(key)
                return
            }
            cheonjiin.tap(key)
        }
        settle(on: proxy)
    }

    func backspace() {
        guard let proxy = proxyTyping else { return }
        guard isComposing else {
            cheonjiin.reset()
            proxy.deleteBackward()
            return
        }
        switch layout {
        case .dubeolsik: composer.backspace()
        case .cheonjiin: cheonjiin.backspace()
        }
        settle(on: proxy)
    }

    func commit() {
        if layout == .cheonjiin { cheonjiin.commit() }
        composer.commit()
        guard let proxy = proxyTyping else { return }
        text.commit(word.text, on: proxy)
        word.text = ""
    }

    func reset() {
        cheonjiin.reset()
        composer.reset()
        word.text = ""
        text.drop()
    }

    /// 아직 바뀔 수 있는 꼬리(짓는 음절 · 모음이 못 된 점)만 밑줄로 두고, 그 앞은 확정한다.
    ///
    /// 꼬리 앞의 글자는 조합기가 다시 고칠 일이 없다(받침을 옮기는 것도 짓는 음절에서만 일어난다).
    private func settle(on proxy: TypingInputProxy) {
        let tailLength = (composer.isComposing ? 1 : 0) + (layout == .cheonjiin ? cheonjiin.pendingLength : 0)
        var headLength = max(0, word.text.count - tailLength)
        // 천지인이 되돌아갈 모습을 들고 있으면 그 음절부터는 아직 확정하지 않는다(간 + ㅅ → ㅎ 이 갆 이 되게).
        if layout == .cheonjiin, let stable = cheonjiin.stableLength { headLength = min(headLength, max(0, stable)) }
        let head = String(word.text.prefix(headLength))
        let tail = String(word.text.dropFirst(headLength))
        if !head.isEmpty {
            text.commit(head, on: proxy)
            word.text = tail
            cheonjiin.didCommitPrefix(head.count)
        }
        text.show(tail, on: proxy)
        if tail.isEmpty { finishWord(on: proxy) }
    }

    /// 짓던 글자를 확정하고 다음 글자를 새로 짓는다.
    private func finishWord(on proxy: TypingInputProxy) {
        text.commit(on: proxy)
        word.text = ""
    }
}

/// 짓고 있는 한 낱말. 조합기가 입력칸 대신 여기에 쓰고 지운다.
final class HangulWordBuffer: HangulInputProxy {
    var text = ""
    func insertText(_ text: String) { self.text += text }
    func deleteBackward() { if !text.isEmpty { text.removeLast() } }

    /// 한글 자모인가(ㄱ ~ ㆎ, 천지인의 ㆍ 포함). 아니면 낱말을 끝내고 그대로 넣는다.
    static func isJamo(_ ch: Character) -> Bool {
        guard let scalar = ch.unicodeScalars.first, ch.unicodeScalars.count == 1 else { return false }
        return (0x3131...0x318E).contains(scalar.value)
    }
}

// MARK: - 베트남어 Telex

/// Telex 규칙으로 한 낱말을 모은다.
///
/// - 모양: aa → â, aw → ă, ee → ê, oo → ô, ow → ơ, uw → ư, uow → ươ, dd → đ, 홀로 w → ư
/// - 성조: s 날카로운(á) · f 내리는(à) · r 물음(ả) · x 물결(ã) · j 무거운(ạ) · z 지우기
/// - 같은 키를 한 번 더 누르면 되돌리고 그 글자를 그대로 친다(ss → s, aaa → aa).
/// 낱말은 스페이스 · 기호 · 언어 바꾸기에서 끝난다.
final class TelexTypingEngine: TypingEngine {
    private let proxy: TypingInputProxy
    private var text = ComposingText()
    /// 모양까지만 붙은 글자들(성조 없음).
    private var letters: [Character] = []
    private var tone: VietTone = .none

    init(proxy: TypingInputProxy) { self.proxy = proxy }

    var isComposing: Bool { !letters.isEmpty }

    func input(_ key: String) {
        guard key.count == 1, let ch = key.first, ch.isLetter else {
            commit()
            proxy.insertText(key)
            return
        }
        apply(ch)
        text.show(VietSyllable.render(letters: letters, tone: tone), on: proxy)
    }

    func backspace() {
        guard !letters.isEmpty else {
            proxy.deleteBackward()
            return
        }
        letters.removeLast()
        if letters.isEmpty { tone = .none }
        text.show(VietSyllable.render(letters: letters, tone: tone), on: proxy)
        if letters.isEmpty { text.commit(on: proxy) }
    }

    func commit() {
        letters.removeAll()
        tone = .none
        text.commit(on: proxy)
    }

    func reset() {
        letters.removeAll()
        tone = .none
        text.drop()
    }

    /// 키 하나를 규칙에 맞춰 반영한다. 시험에서 바로 부를 수 있게 남긴다.
    func apply(_ ch: Character) {
        let lower = Character(ch.lowercased())
        let upper = ch.isUppercase

        // 성조 키(낱말에 모음이 있을 때만)
        if let newTone = VietTone(key: lower), VietSyllable.hasVowel(letters) {
            if newTone == .none {
                if tone != .none { tone = .none; return }
            } else if tone == newTone {
                // 같은 성조를 또 누르면 성조를 빼고 그 글자를 친다(ss → s).
                tone = .none
                letters.append(ch)
                return
            } else {
                tone = newTone
                return
            }
        }

        // 같은 모음을 또 치면 모자(^)를 씌운다: aa → â, ee → ê, oo → ô.
        // 바로 앞 글자가 아니어도 된다(tienef → tiến). 그 모음 뒤로 모음이 없을 때만.
        if "aeo".contains(lower), let i = Self.lastIndex(of: lower, in: letters, onlyFollowedByConsonants: true) {
            let target: Character = lower == "a" ? "â" : lower == "e" ? "ê" : "ô"
            Self.replace(&letters, at: i, with: target)
            return
        }
        // 모자를 한 번 더 치면 벗기고 그 글자를 친다: â + a → aa.
        if "aeo".contains(lower), let last = letters.last {
            let base: [Character: Character] = ["â": "a", "ê": "e", "ô": "o"]
            if let plain = base[Character(last.lowercased())], plain == lower {
                Self.replace(&letters, at: letters.count - 1, with: plain)
                letters.append(ch)
                return
            }
        }
        // dd → đ. 첫소리 d 에만 붙는다(dungd → đung).
        if lower == "d", let first = letters.first {
            let firstLower = Character(first.lowercased())
            if firstLower == "d" { Self.replace(&letters, at: 0, with: "đ"); return }
            if firstLower == "đ", letters.count == 1 { Self.replace(&letters, at: 0, with: "d"); letters.append(ch); return }
        }
        // w: 낱말 안의 uo → ươ, 아니면 마지막 a · o · u → ă · ơ · ư. 이미 붙었으면 벗기고 w 를 친다.
        if lower == "w" {
            let lowered = letters.map { Character($0.lowercased()) }
            if let undo = lowered.lastIndex(where: { "ăơư".contains($0) }), !Self.hasVowel(after: undo, in: lowered) || lowered[undo] == "ơ" {
                let base: [Character: Character] = ["ă": "a", "ơ": "o", "ư": "u"]
                if lowered[undo] == "ơ", undo > 0, lowered[undo - 1] == "ư" {
                    Self.replace(&letters, at: undo - 1, with: "u")
                }
                Self.replace(&letters, at: undo, with: base[lowered[undo]]!)
                letters.append(ch)
                return
            }
            if let o = lowered.lastIndex(of: "o"), o > 0, lowered[o - 1] == "u" {
                Self.replace(&letters, at: o - 1, with: "ư")
                Self.replace(&letters, at: o, with: "ơ")
                return
            }
            if let i = lowered.lastIndex(where: { "aou".contains($0) }) {
                let target: Character = lowered[i] == "a" ? "ă" : lowered[i] == "o" ? "ơ" : "ư"
                Self.replace(&letters, at: i, with: target)
                return
            }
            // 홀로 친 w 는 ư (Telex 관례).
            letters.append(upper ? "Ư" : "ư")
            return
        }
        letters.append(ch)
    }

    /// 지금 보이는 낱말(시험용).
    var rendered: String { VietSyllable.render(letters: letters, tone: tone) }

    /// 대소문자를 지키며 바꾼다.
    private static func replace(_ letters: inout [Character], at index: Int, with c: Character) {
        letters[index] = letters[index].isUppercase ? Character(c.uppercased()) : c
    }

    /// `vowel` 과 같은(모자 없는) 마지막 모음. `onlyFollowedByConsonants` 면 그 뒤에 모음이 없어야 한다.
    private static func lastIndex(of vowel: Character, in letters: [Character], onlyFollowedByConsonants: Bool) -> Int? {
        let lowered = letters.map { Character($0.lowercased()) }
        guard let i = lowered.lastIndex(of: vowel) else { return nil }
        if onlyFollowedByConsonants, hasVowel(after: i, in: lowered) { return nil }
        return i
    }

    private static func hasVowel(after index: Int, in lowered: [Character]) -> Bool {
        lowered.indices.contains(where: { $0 > index && VietSyllable.vowels.contains(lowered[$0]) })
    }
}

enum VietTone: Equatable {
    case none, acute, grave, hook, tilde, dot

    init?(key: Character) {
        switch key {
        case "s": self = .acute
        case "f": self = .grave
        case "r": self = .hook
        case "x": self = .tilde
        case "j": self = .dot
        case "z": self = .none
        default: return nil
        }
    }

    /// 결합 부호. 모음 뒤에 붙인 뒤 NFC 로 합친다.
    var combining: String {
        switch self {
        case .none: return ""
        case .acute: return "\u{0301}"
        case .grave: return "\u{0300}"
        case .hook: return "\u{0309}"
        case .tilde: return "\u{0303}"
        case .dot: return "\u{0323}"
        }
    }
}

/// 베트남어 음절에 성조를 어디에 얹는지.
enum VietSyllable {
    static let vowels: Set<Character> = ["a", "ă", "â", "e", "ê", "i", "o", "ô", "ơ", "u", "ư", "y"]
    /// 모양이 붙은 모음. 있으면 성조는 여기에 간다.
    static let marked: Set<Character> = ["ă", "â", "ê", "ô", "ơ", "ư"]

    static func isVowel(_ c: Character) -> Bool { vowels.contains(Character(c.lowercased())) }

    static func hasVowel(_ letters: [Character]) -> Bool { letters.contains(where: isVowel) }

    /// 성조가 갈 글자 자리.
    static func tonePosition(_ letters: [Character]) -> Int? {
        let lower = letters.map { Character($0.lowercased()) }
        guard var start = lower.firstIndex(where: { vowels.contains($0) }) else { return nil }
        // qu · gi 의 u · i 는 첫소리의 일부다(그 뒤에 모음이 더 있을 때).
        if start > 0, start + 1 < lower.count, vowels.contains(lower[start + 1]) {
            let prev = lower[start - 1]
            if (prev == "q" && lower[start] == "u") || (prev == "g" && lower[start] == "i") { start += 1 }
        }
        var end = start
        while end + 1 < lower.count, vowels.contains(lower[end + 1]) { end += 1 }
        let cluster = Array(start...end)
        // 모양 붙은 모음이 있으면 거기(ươ 는 ơ).
        if let markedIndex = cluster.last(where: { marked.contains(lower[$0]) }) { return markedIndex }
        if cluster.count == 1 { return cluster[0] }
        // 모음 뒤에 끝소리가 있으면 마지막 모음, 없으면 셋이면 가운데 · 둘이면 앞.
        let hasFinal = end + 1 < lower.count
        if hasFinal { return cluster.last }
        return cluster.count >= 3 ? cluster[1] : cluster[0]
    }

    static func render(letters: [Character], tone: VietTone) -> String {
        guard tone != .none, let pos = tonePosition(letters) else { return String(letters) }
        var out = ""
        for (i, c) in letters.enumerated() {
            out.append(c)
            if i == pos { out += tone.combining }
        }
        return out.precomposedStringWithCanonicalMapping
    }
}

// MARK: - 일본어(로마자 → 가나)

/// 로마자를 치면 히라가나로 바꾼다. 사전이 있으면 그 읽기로 한자 후보를 낸다.
/// 플릭 자판(`KanaFlickInput`)은 가나를 바로 넣는다. 읽기와 후보는 두 자판이 같이 쓴다.
///
/// ⚠️ 사전은 앱이 필요할 때 받아 App Group 에 둔다(`ConversionDictionary`). 없으면 가나까지만 친다.
final class KanaTypingEngine: TypingEngine {
    private let proxy: TypingInputProxy
    private let dictionary: ConversionDictionary?
    private var text = ComposingText()
    /// 확정 전 읽기(가나)와 아직 가나가 못 된 로마자.
    private(set) var kana: String = ""
    private(set) var pending: String = ""

    init(proxy: TypingInputProxy, dictionary: ConversionDictionary?) {
        self.proxy = proxy
        self.dictionary = dictionary
    }

    var isComposing: Bool { !kana.isEmpty || !pending.isEmpty }

    var candidates: [String] {
        guard pending.isEmpty, !kana.isEmpty, let dictionary else { return [] }
        return dictionary.candidates(for: kana, limit: 30)
    }

    func input(_ key: String) {
        if key == KanaFlickInput.modifierKey {
            // 플릭 자판의 탁점 · 작은 글자 키. 짓고 있는 마지막 가나만 돌린다(확정한 글자는 건드리지 않는다).
            flushPending()
            guard let last = kana.last, let next = KanaFlickInput.modified(last) else { return }
            kana.removeLast()
            kana.append(next)
        } else if KanaFlickInput.isKana(key) {
            // 플릭 자판은 가나를 바로 준다.
            flushPending()
            kana += key
        } else if key == "-" && isComposing {
            flushPending()
            kana += "ー"
        } else if key.count == 1, let ch = key.first, ch.isASCII, ch.isUppercase {
            // Shift 로 친 영문 대문자는 가나로 바꾸지 않고 그대로 넣는다(기본 키보드와 같다).
            commit()
            proxy.insertText(key)
            return
        } else if key.count == 1, let ch = key.first, ch.isASCII, ch.isLetter {
            pending += ch.lowercased()
            let (out, rest) = Romaji.convert(pending)
            kana += out
            pending = rest
        } else {
            commit()
            proxy.insertText(key)
            return
        }
        render()
    }

    func backspace() {
        if !pending.isEmpty {
            pending.removeLast()
        } else if !kana.isEmpty {
            kana.removeLast()
        } else {
            proxy.deleteBackward()
            return
        }
        render()
        if !isComposing { text.commit(on: proxy) }
    }

    func commit() {
        flushPending()
        text.commit(kana + pending, on: proxy)
        kana = ""
        pending = ""
    }

    func reset() {
        kana = ""
        pending = ""
        text.drop()
    }

    func selectCandidate(at index: Int) {
        let list = candidates
        guard list.indices.contains(index) else { return }
        text.commit(list[index], on: proxy)
        dictionary?.noteChosen(list[index], for: kana)
        kana = ""
        pending = ""
    }

    /// 끝에 남은 n 은 ん 으로, 나머지 로마자는 그대로 둔다.
    private func flushPending() {
        if pending == "n" || pending == "nn" { kana += "ん"; pending = "" }
        kana += pending
        pending = ""
    }

    private func render() { text.show(kana + pending, on: proxy) }
}

/// 헵번 · 훈령 둘 다 받는 로마자 → 히라가나.
enum Romaji {
    private static let table: [String: String] = {
        var t: [String: String] = [
            "a": "あ", "i": "い", "u": "う", "e": "え", "o": "お",
            "ka": "か", "ki": "き", "ku": "く", "ke": "け", "ko": "こ",
            "ga": "が", "gi": "ぎ", "gu": "ぐ", "ge": "げ", "go": "ご",
            "sa": "さ", "si": "し", "shi": "し", "su": "す", "se": "せ", "so": "そ",
            "za": "ざ", "zi": "じ", "ji": "じ", "zu": "ず", "ze": "ぜ", "zo": "ぞ",
            "ta": "た", "ti": "ち", "chi": "ち", "tu": "つ", "tsu": "つ", "te": "て", "to": "と",
            "da": "だ", "di": "ぢ", "du": "づ", "de": "で", "do": "ど",
            "na": "な", "ni": "に", "nu": "ぬ", "ne": "ね", "no": "の",
            "ha": "は", "hi": "ひ", "hu": "ふ", "fu": "ふ", "he": "へ", "ho": "ほ",
            "ba": "ば", "bi": "び", "bu": "ぶ", "be": "べ", "bo": "ぼ",
            "pa": "ぱ", "pi": "ぴ", "pu": "ぷ", "pe": "ぺ", "po": "ぽ",
            "ma": "ま", "mi": "み", "mu": "む", "me": "め", "mo": "も",
            "ya": "や", "yu": "ゆ", "yo": "よ",
            "ra": "ら", "ri": "り", "ru": "る", "re": "れ", "ro": "ろ",
            "wa": "わ", "wi": "うぃ", "we": "うぇ", "wo": "を",
            "nn": "ん", "n'": "ん",
            "fa": "ふぁ", "fi": "ふぃ", "fe": "ふぇ", "fo": "ふぉ",
            "va": "ゔぁ", "vi": "ゔぃ", "vu": "ゔ", "ve": "ゔぇ", "vo": "ゔぉ",
            "la": "ぁ", "li": "ぃ", "lu": "ぅ", "le": "ぇ", "lo": "ぉ",
            "xa": "ぁ", "xi": "ぃ", "xu": "ぅ", "xe": "ぇ", "xo": "ぉ",
            "ltu": "っ", "xtu": "っ", "lya": "ゃ", "lyu": "ゅ", "lyo": "ょ", "xya": "ゃ", "xyu": "ゅ", "xyo": "ょ",
            "sha": "しゃ", "shu": "しゅ", "she": "しぇ", "sho": "しょ",
            "cha": "ちゃ", "chu": "ちゅ", "che": "ちぇ", "cho": "ちょ",
            "ja": "じゃ", "ju": "じゅ", "je": "じぇ", "jo": "じょ",
            "tsa": "つぁ", "thi": "てぃ", "dhi": "でぃ",
        ]
        // 요음: kya, gya, sya, zya(jya), tya, dya, nya, hya, bya, pya, mya, rya
        let youon: [(String, String)] = [("k", "き"), ("g", "ぎ"), ("s", "し"), ("z", "じ"), ("j", "じ"),
                                          ("t", "ち"), ("c", "ち"), ("d", "ぢ"), ("n", "に"), ("h", "ひ"),
                                          ("b", "び"), ("p", "ぴ"), ("m", "み"), ("r", "り")]
        for (c, base) in youon {
            t["\(c)ya"] = base + "ゃ"
            t["\(c)yu"] = base + "ゅ"
            t["\(c)yo"] = base + "ょ"
        }
        return t
    }()

    private static let maxKey = 3

    /// 앞에서부터 바꿀 수 있는 만큼 바꾸고, 아직 모자란 로마자를 남긴다.
    static func convert(_ input: String) -> (kana: String, rest: String) {
        var out = ""
        var rest = Substring(input)
        while !rest.isEmpty {
            // 같은 자음 둘(n 제외) → っ
            if rest.count >= 2 {
                let a = rest[rest.startIndex], b = rest[rest.index(after: rest.startIndex)]
                if a == b, a != "n", a.isLetter, !"aiueo".contains(a) {
                    out += "っ"
                    rest = rest.dropFirst()
                    continue
                }
                // nn: 뒤에 모음 · y 가 오면 첫 n 만 ん(konnichiha → こんにちは), 아니면 둘이 ん.
                if a == "n", b == "n" {
                    let third = rest.dropFirst(2).first
                    if let third, "aiueoy".contains(third) {
                        out += "ん"
                        rest = rest.dropFirst()
                    } else if third == nil {
                        break
                    } else {
                        out += "ん"
                        rest = rest.dropFirst(2)
                    }
                    continue
                }
                // n 다음에 모음 · y 가 아닌 자음 → ん
                if a == "n", !"aiueony'".contains(b) {
                    out += "ん"
                    rest = rest.dropFirst()
                    continue
                }
            }
            var matched = false
            for len in stride(from: min(maxKey, rest.count), through: 1, by: -1) {
                let piece = String(rest.prefix(len))
                if let kana = table[piece] {
                    out += kana
                    rest = rest.dropFirst(len)
                    matched = true
                    break
                }
            }
            if matched { continue }
            // 더 칠 수 있는 앞부분이면 기다린다.
            if table.keys.contains(where: { $0.hasPrefix(String(rest)) && $0 != String(rest) }) || rest == "n" {
                break
            }
            // 어느 것도 못 되는 글자는 그대로 내보낸다.
            out.append(rest.removeFirst())
        }
        return (out, String(rest))
    }
}

// MARK: - 중국어(병음 · 주음)

/// 읽기(병음 알파벳 · 주음 기호)를 모아 사전에서 한자 후보를 낸다.
/// 사전이 없으면 읽기 그대로 넣는다.
///
/// 후보는 읽기의 앞부분만 바꿀 수도 있다("nihaoma" 에서 你好 를 고르면 "ma" 가 남는다).
/// 남은 읽기는 밑줄 친 채로 다음 후보를 기다린다.
final class ReadingTypingEngine: TypingEngine {
    private let proxy: TypingInputProxy
    private let dictionary: ConversionDictionary?
    private var text = ComposingText()
    private(set) var reading: String = ""
    /// 같은 읽기로 사전을 두 번 뒤지지 않는다(그리기 · 고르기 · 끝내기가 모두 후보를 묻는다).
    private var found: (reading: String, list: [ConversionMatch])?

    /// 주음 성조 기호. 사전은 성조 없이 찾는다.
    private static let tones: Set<Character> = ["ˊ", "ˇ", "ˋ", "˙"]
    private static let candidateLimit = 50

    init(proxy: TypingInputProxy, dictionary: ConversionDictionary?) {
        self.proxy = proxy
        self.dictionary = dictionary
    }

    var isComposing: Bool { dictionary != nil && !reading.isEmpty }

    var candidates: [String] { matches.map(\.text) }

    private var matches: [ConversionMatch] {
        guard let dictionary, !reading.isEmpty else { return [] }
        if let found, found.reading == reading { return found.list }
        let key = String(reading.filter { !Self.tones.contains($0) })
        let list = dictionary.matches(for: key, limit: Self.candidateLimit)
        found = (reading, list)
        return list
    }

    func input(_ key: String) {
        guard dictionary != nil else {
            proxy.insertText(key)
            return
        }
        // Shift 로 친 영문 대문자는 읽기에 넣지 않고 그대로 넣는다(기본 키보드와 같다).
        guard key.count == 1, let ch = key.first, ch.isLetter || Self.tones.contains(ch), !ch.isUppercase else {
            commit()
            proxy.insertText(key)
            return
        }
        reading += String(ch)
        text.show(reading, on: proxy)
    }

    func backspace() {
        guard !reading.isEmpty else {
            proxy.deleteBackward()
            return
        }
        reading.removeLast()
        text.show(reading, on: proxy)
        if reading.isEmpty { text.commit(on: proxy) }
    }

    /// 고르지 않고 끝내면 첫 후보로, 후보가 없으면 읽기 그대로 둔다.
    func commit() {
        // 첫 후보가 앞부분만 바꾸면 남은 읽기에서 또 첫 후보를 고른다. 읽기는 고를 때마다 줄어든다.
        while !reading.isEmpty, !matches.isEmpty {
            let before = reading.count
            selectCandidate(at: 0)
            if reading.count >= before { break }
        }
        reading = ""
        found = nil
        text.commit(on: proxy)
    }

    func reset() {
        reading = ""
        found = nil
        text.drop()
    }

    func selectCandidate(at index: Int) {
        let list = matches
        guard list.indices.contains(index) else { return }
        let match = list[index]
        let (used, rest) = split(reading, afterKeyCount: match.consumed)
        text.commit(match.text, on: proxy)
        dictionary?.noteChosen(match.text, for: used)
        reading = rest
        found = nil
        if !rest.isEmpty { text.show(rest, on: proxy) }
    }

    /// 읽기를 사전 글자 `count` 개(성조 빼고 센다)에서 자른다. 바로 뒤의 성조는 앞쪽에 붙는다.
    /// 앞쪽은 성조를 뺀 것(사전의 읽기), 뒤쪽은 친 그대로.
    private func split(_ reading: String, afterKeyCount count: Int) -> (used: String, rest: String) {
        var used = ""
        var index = reading.startIndex
        while index < reading.endIndex {
            let ch = reading[index]
            let isTone = Self.tones.contains(ch)
            if !isTone, used.count >= count { break }
            if !isTone { used.append(ch) }
            index = reading.index(after: index)
        }
        return (used, String(reading[index...]))
    }
}

// MARK: - 변환 사전(일본어 · 중국어)

/// 후보 하나. `consumed` 는 이 후보가 바꾸는 읽기의 글자 수(앞에서부터).
struct ConversionMatch: Equatable {
    let text: String
    let consumed: Int
}

/// 읽기 → 후보 사전. 중국어는 키보드에 든 파일을 읽는다(`MappedConversionDictionary`).
/// 일본어는 아직 없다(`docs/engineering/TYPING_KEYBOARD.md` 의 4단계).
protocol ConversionDictionary: AnyObject {
    func candidates(for reading: String, limit: Int) -> [String]
    /// 읽기의 앞부분만 바꾸는 후보까지. 기본은 `candidates` 그대로(읽기 전체를 바꾼다).
    func matches(for reading: String, limit: Int) -> [ConversionMatch]
    /// 사용자가 고른 것. 다음에 같은 읽기에서 앞에 세운다.
    func noteChosen(_ word: String, for reading: String)
}

extension ConversionDictionary {
    func matches(for reading: String, limit: Int) -> [ConversionMatch] {
        candidates(for: reading, limit: limit).map { ConversionMatch(text: $0, consumed: reading.count) }
    }
}

// MARK: - 손자리 배우기

/// 그 사람 손에 맞게 키 사이 경계를 옮겨, 옆 키가 눌리는 일을 줄인다.
///
/// 왜: 자판은 키를 네모로 나눠 받는다. 손이 늘 한쪽으로 쏠리는 사람은 같은 옆 키를 자꾸 누른다
/// (2026-12 사용자: "두벌식에서 옆 키가 자꾸 눌려"). iOS 의 한국어 맞춤법 사전은 오타를 하나도
/// 못 잡아서(기기에서 재 봄) 낱말로 고치는 길은 없다. 대신 **지우기를 신호로 쓴다**
/// (사용자: "백스페이스를 눌렀다는 건 오타가 있었다는 것").
/// 글자를 치고, 바로 지우고, 바로 옆 키를 누르면 처음 손자리는 옆 키를 노린 것이다.
/// 그 손자리가 옆 키에 들어가도록 두 키 사이 경계를 그쪽으로 조금 옮긴다.
///
/// 배운 것이 없으면 닿은 키 그대로다(네모와 같다). 옮긴 경계가 지나쳤으면 반대로 고쳐 칠 때 되돌아온다.
///
/// ⚠️ 같은 줄의 양옆만 본다. 줄 사이는 키가 엇갈려 있어 어느 키를 노렸는지 가를 수 없다.
/// ⚠️ 적는 것은 숫자뿐이다. 무엇을 쳤는지는 남지 않는다.
struct KeyTouchModel: Equatable {
    /// "줄:칸" → 그 칸과 오른쪽 칸 사이 경계를 옮긴 만큼(키 폭 단위, 오른쪽이 +).
    private(set) var shifts: [String: Double] = [:]
    /// 방금 친 글자. 바로 지우면 오타였다는 신호다.
    private var pending: Tap?
    /// 방금 지운 글자. 다음에 옆 키를 누르면 그 손자리는 옆 키의 것이다.
    private var retracted: Tap?

    struct Tap: Equatable {
        let row: Int
        let column: Int
        /// 줄 안에서 손이 닿은 자리. 닿은 칸 번호 + 키 가운데에서 벗어난 만큼.
        let position: Double
    }

    /// 경계는 키 폭의 30% 넘게는 옮기지 않는다. 양쪽에서 다 밀려도 키 가운데 40% 는 늘 그 키다.
    static let maxShift = 0.3
    /// 고쳐 칠 때마다 경계가 그 손자리 쪽으로 절반씩 다가간다. 두세 번이면 넘어간다.
    static let rate = 0.5
    /// 경계는 손자리를 이만큼 지나서 선다. 꼭 그 자리에 서면 같은 손자리가 반반으로 갈린다.
    static let margin = 0.05

    init(shifts: [String: Double] = [:]) {
        self.shifts = shifts.mapValues { min(max($0, -Self.maxShift), Self.maxShift) }
    }

    private static func id(_ row: Int, _ column: Int) -> String { "\(row):\(column)" }

    /// `column` 칸과 그 오른쪽 칸 사이 경계의 자리.
    private func boundary(_ row: Int, _ column: Int) -> Double {
        Double(column) + 0.5 + (shifts[Self.id(row, column)] ?? 0)
    }

    /// 손이 `column` 칸의 가운데에서 `shift`(키 폭 단위)만큼 벗어난 곳에 닿았다. 어느 칸으로 볼까.
    func resolve(row: Int, column: Int, shift: Double, columns: Int) -> Int {
        let position = Double(column) + shift
        if column > 0, position < boundary(row, column - 1) { return column - 1 }
        if column < columns - 1, position >= boundary(row, column) { return column + 1 }
        return column
    }

    /// 글자를 쳤다. `column` 은 들어간 글자의 칸, `position` 은 손이 닿은 자리.
    /// - Returns: 고쳐 친 것에서 배웠으면 true(부르는 쪽이 저장한다).
    @discardableResult
    mutating func typed(row: Int, column: Int, position: Double) -> Bool {
        var learned = false
        // 지운 바로 그 줄의 바로 옆 키를 눌렀다: 처음 손자리는 이 키를 노린 것이다.
        if let wrong = retracted, wrong.row == row, abs(wrong.column - column) == 1 {
            let left = min(wrong.column, column)
            let nominal = Double(left) + 0.5
            // 노린 키가 왼쪽이면 경계가 손자리의 오른쪽에, 오른쪽이면 왼쪽에 서야 한다.
            let wanted = wrong.position - nominal + (column == left ? Self.margin : -Self.margin)
            let bounded = min(max(wanted, -Self.maxShift), Self.maxShift)
            let now = shifts[Self.id(row, left)] ?? 0
            shifts[Self.id(row, left)] = now + Self.rate * (bounded - now)
            learned = true
        }
        retracted = nil
        pending = Tap(row: row, column: column, position: position)
        return learned
    }

    /// 지우기를 눌렀다. 글자 바로 뒤의 한 번만 신호다. 이어서 지우면 무엇을 고치는지 알 수 없다.
    mutating func backspaced() {
        retracted = pending
        pending = nil
    }

    /// 글자도 지우기도 아닌 키(스페이스 · 리턴). 방금 것은 고쳐 치는 흐름이 아니다.
    mutating func interrupted() {
        pending = nil
        retracted = nil
    }
}

// MARK: - 커서 옮기기를 입력칸에 차례로 보내기

/// 커서를 옮기라는 말을 모아 두었다가, 입력칸이 앞의 것에 대답한 뒤에 다음 것을 보낸다.
///
/// ⚠️ 실기기의 입력칸은 다른 프로세스라 대답이 늦게 온다. 짓던 글자를 확정한 바로 그 자리에서,
///    또는 앞의 이동에 대답이 오기 전에 또 옮기라고 하면 그 이동이 사라진다. 시뮬레이터에서는
///    나지 않는다(2026-12 사용자 신고: 천지인에서 스페이스를 밀어도 커서가 안 간다).
struct CursorMoveQueue {
    /// 아직 보내지 않은 글자 수(왼쪽은 음수).
    private(set) var pending = 0
    /// 입력칸의 대답을 기다리는 중인가.
    private(set) var isWaiting = false

    mutating func add(_ offset: Int) { pending += offset }

    /// 방금 글을 넣었다(짓던 글자 확정). 입력칸이 대답할 때까지 옮기지 않는다.
    mutating func hold() { isWaiting = true }

    /// 지금 보낼 글자 수. 기다리는 중이거나 보낼 것이 없으면 nil. 돌려주면 대답을 기다리기 시작한다.
    mutating func next() -> Int? {
        guard !isWaiting, pending != 0 else { return nil }
        defer { pending = 0; isWaiting = true }
        return pending
    }

    /// 입력칸이 대답했다(또는 기다릴 만큼 기다렸다).
    mutating func settled() { isWaiting = false }
}

// MARK: - 짓는 글자를 입력칸에 두는 법 (밑줄 → 손이 멎으면 보통 글)

/// 짓는 글자를 입력칸에 어떻게 두었는지 기억하고, 바꿀 때 입력칸에 할 일을 차례로 낸다.
///
/// 치는 동안에는 밑줄 친 글(marked text)로 둔다. **손이 멎으면 밑줄을 풀어 보통 글로 둔다**(`settle`).
/// 이어서 치면 그 글자를 지우고 다시 지으므로 받침 · 획은 그대로 붙는다.
///
/// 왜: 아이폰은 밑줄 글이 있는 동안 캐럿을 그 글 안에 가둔다. 마지막 글자를 다음 키까지 밑줄로
/// 붙들고 있으면, 글을 쓰다 멈춘 사람이 입력칸을 꾹 눌러(돋보기) 캐럿을 옮길 수 없다. 쓴 글 앞이나
/// 가운데에 낱말을 끼워 넣지 못했다(2026-12 사용자 신고, 실기기에서 재현). 기본 한글 키보드는 밑줄을 쓰지 않는다.
struct ComposingMark {
    /// 입력칸에 할 일 하나.
    enum Step: Equatable {
        case deleteBackward(Int)
        /// 밑줄 친 글로 둔다(있던 밑줄 글은 바뀐다).
        case mark(String)
        /// 글을 넣는다. 밑줄 글이 있으면 그 자리가 바뀌며 확정된다.
        case insert(String)
    }

    /// 입력칸에 보여 둔 짓는 글.
    private(set) var shown = ""
    /// 밑줄을 풀어 보통 글로 두었는가.
    private(set) var isSettled = false

    /// 짓는 글을 `text` 로 바꿔 보인다.
    mutating func show(_ text: String) -> [Step] {
        defer { shown = text; isSettled = false }
        if text.isEmpty {
            guard !shown.isEmpty else { return [] }
            // ⚠️ 빈 밑줄 글로 지우지 않는다(앱에 따라 무시한다). 확정한 뒤 그 글자 수만큼 지운다.
            return (isSettled ? [] : [.insert(shown)]) + [.deleteBackward(shown.count)]
        }
        return (isSettled ? [.deleteBackward(shown.count)] : []) + [.mark(text)]
    }

    /// 손이 멎었다. 밑줄을 풀어 보통 글로 둔다. 짓는 일은 끝나지 않았다.
    mutating func settle() -> [Step] {
        guard !shown.isEmpty, !isSettled else { return [] }
        isSettled = true
        return [.insert(shown)]
    }

    /// 짓던 글을 그대로 확정한다.
    mutating func finish() -> [Step] {
        defer { shown = ""; isSettled = false }
        return shown.isEmpty || isSettled ? [] : [.insert(shown)]
    }

    /// 짓던 글 자리에 `text` 를 넣어 확정한다.
    mutating func finish(with text: String) -> [Step] {
        defer { shown = ""; isSettled = false }
        guard isSettled else { return [.insert(text)] }
        return text == shown ? [] : [.deleteBackward(shown.count), .insert(text)]
    }

    /// 입력칸의 글은 그대로 두고 짓던 것을 놓는다. 풀 밑줄이 남아 있으면 true.
    mutating func drop() -> Bool {
        defer { shown = ""; isSettled = false }
        return !shown.isEmpty && !isSettled
    }
}

// MARK: - 스페이스를 밀어 커서 옮기기

/// 스페이스를 누른 채 옆으로 민 거리를 옮길 글자 수로 바꾼다(기본 키보드의 트랙패드 자리).
struct CursorSlide {
    /// 이만큼은 밀어야 커서 옮기기로 본다. 누르다 손이 조금 미끄러진 것은 스페이스다.
    static let threshold: CGFloat = 12
    /// 글자 하나를 옮기는 거리.
    static let stepWidth: CGFloat = 8

    /// 커서를 옮기는 중인가. 이때 손을 떼면 스페이스를 넣지 않는다.
    private(set) var isActive = false
    private var origin: CGFloat = 0
    private var moved = 0

    /// 손가락이 누른 자리에서 옆으로 `dx` 만큼 갔다. 지금 더 옮길 글자 수를 돌려준다(왼쪽은 음수).
    mutating func steps(to dx: CGFloat) -> Int {
        if !isActive {
            guard abs(dx) >= Self.threshold else { return 0 }
            isActive = true
            origin = dx
        }
        let total = Int(((dx - origin) / Self.stepWidth).rounded(.towardZero))
        defer { moved = total }
        return total - moved
    }
}
