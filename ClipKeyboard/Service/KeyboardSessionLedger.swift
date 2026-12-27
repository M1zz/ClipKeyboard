//
//  KeyboardSessionLedger.swift
//  ClipKeyboard / ClipKeyboardExtension
//
//  **키보드를 열었다가 아무것도 넣지 않고 닫았다면, 찾다가 포기한 것이다.**
//
//  왜 필요한가: 키보드 비콘(`kb.beacon`)은 키보드가 **떴다**는 것만 안다. 뜬 뒤에 무엇을
//  넣었는지는 모른다. 그래서 "열 번 열고 한 번 넣는 사람" 과 "열 번 열고 열 번 넣는 사람" 이
//  같은 숫자로 보였다. 앞사람은 원하는 것을 못 찾고 있다.
//
//  판정: 최근 7일, 닫힌 판이 다섯 이상이고, 그중 셋 이상(40% 이상)이 **3초 넘게 열려 있다가
//  아무것도 안 넣고** 닫혔다.
//
//  ⚠️ 3초 미만은 세지 않는다. 지구본을 눌러 다른 키보드로 **지나가는** 것은 찾다 포기한 게 아니다.
//  ⚠️ 글자를 직접 친 판도 세지 않는다. 단축어를 안 넣었을 뿐 키보드는 제 할 일을 했다.
//
//  하는 일: 키보드 빠른 줄에 **많이 쓴 것**을 얹는다(`QuickRowPlanner`). 말을 걸지는 않는다.
//
//  ⚠️ 남기는 것은 시각과 참·거짓 두 개뿐이다. 무엇을 쳤는지는 남기지 않는다.
//

import Foundation
#if canImport(UIKit)
import UIKit
#endif

enum KeyboardSessionLedger {

    /// 키보드가 한 번 뜬 판.
    struct Session: Codable, Equatable {
        var openedAt: Date
        var closedAt: Date?
        /// 단축어를 넣었는가.
        var inserted: Bool = false
        /// 글자를 직접 쳤는가.
        var typed: Bool = false
    }

    /// 남기는 판 수. 판정은 최근 7일만 보니 이 정도면 넉넉하다.
    static let limit = 20

    enum Threshold {
        static let windowDays = 7
        static let sessionsMin = 5
        static let abandonsMin = 3
        static let abandonShare = 0.4
        /// 이보다 짧게 열렸다 닫힌 판은 지나간 것이다.
        static let lingerSeconds: TimeInterval = 3
    }

    private static var defaults: UserDefaults? { AppGroup.defaults }

    // MARK: - 기록 (키보드가 부른다)

    /// 키보드가 떴다.
    static func begin(now: Date = Date()) {
        var sessions = load()
        // 닫힘을 못 받은 판이 남아 있으면(프로세스가 죽었다) 판정에서 빠지게 둔다.
        sessions.append(Session(openedAt: now))
        save(sessions)
    }

    /// 단축어를 넣었다.
    static func noteInserted() { updateOpen { $0.inserted = true } }

    /// 글자를 직접 쳤다. 한 판에 한 번만 부르면 된다(`KeyboardViewController.sessionTypedNoted`).
    static func noteTyped() { updateOpen { $0.typed = true } }

    /// 키보드가 내려갔다.
    static func end(now: Date = Date()) { updateOpen { $0.closedAt = now } }

    static func load() -> [Session] {
        guard let data = defaults?.data(forKey: DefaultsKey.keyboardSessionLedger) else { return [] }
        return (try? JSONDecoder().decode([Session].self, from: data)) ?? []
    }

    private static func updateOpen(_ change: (inout Session) -> Void) {
        var sessions = load()
        guard let index = sessions.indices.last, sessions[index].closedAt == nil else { return }
        change(&sessions[index])
        save(sessions)
    }

    private static func save(_ sessions: [Session]) {
        let trimmed = Array(sessions.suffix(limit))
        guard let data = try? JSONEncoder().encode(trimmed) else { return }
        defaults?.set(data, forKey: DefaultsKey.keyboardSessionLedger)
    }

    // MARK: - 판정

    /// 찾다가 포기한 판인가 - **순수 함수.**
    static func isAbandoned(_ session: Session) -> Bool {
        guard let closedAt = session.closedAt else { return false }
        guard !session.inserted, !session.typed else { return false }
        return closedAt.timeIntervalSince(session.openedAt) >= Threshold.lingerSeconds
    }

    /// 요즘 원하는 것을 못 찾고 있는가 - **순수 함수.**
    static func isStruggling(_ sessions: [Session], now: Date) -> Bool {
        let from = now.addingTimeInterval(-TimeInterval(Threshold.windowDays) * 86_400)
        let recent = sessions.filter { $0.closedAt != nil && $0.openedAt >= from && $0.openedAt <= now }
        guard recent.count >= Threshold.sessionsMin else { return false }
        let abandons = recent.filter(isAbandoned).count
        guard abandons >= Threshold.abandonsMin else { return false }
        return Double(abandons) / Double(recent.count) >= Threshold.abandonShare
    }
}

// MARK: - 빠른 줄

/// 키보드 맨 위 빠른 줄(칩)에 무엇을 어떤 순서로 세울지.
///
/// 예전에는 "최근 1주에 쓴 것" 하나였다. 이제 세 갈래가 자리를 나눈다.
///
/// | 순서 | 갈래 | 왜 |
/// | --- | --- | --- |
/// | 0 | 이 칸에 맞는 것 (`FieldFit`) | 칸이 카드번호를 받는다고 말했으면 그게 지금 필요한 것이다 |
/// | 1 | 지금 쓸 차례 (`UsageRhythm`) | 달력이 정한 순간은 미리 알 수 있다 |
/// | 2 | 붙박이 (`PersonaEdition.anchors`, 5.1.5) | 요청이 와야 생기는 순간은 언제 올지 몰라, 늘 같은 자리에 둔다 |
/// | 3 | 많이 쓴 것 (찾다 포기하는 사람에게만) | 못 찾는 사람에게 필요한 건 최근이 아니라 늘 쓰던 것이다 |
/// | 4 | 최근 1주 | 예전 그대로 |
///
/// ⚠️ 정렬 규칙은 여기 한 곳에만 둔다(`KeyboardMemoFeed` 와 같은 이유).
enum QuickRowPlanner {

    enum Reason: Equatable {
        /// 입력칸이 받는 것과 종류가 맞는 단축어(`FieldFit`)
        case fits
        case due
        /// 판이 붙박아 둔 것(계좌·송금 정보·명함·학번). `PersonaEdition.anchors`
        case anchor
        case frequent
        case recent
    }

    struct Item: Equatable {
        let memoID: UUID
        let reason: Reason
    }

    static let limit = 5
    /// 많이 쓴 것으로 치려면 적어도 이만큼은 써야 한다.
    static let frequentMinUses = 2
    /// 많이 쓴 것은 이만큼만 얹는다. 최근 쓴 것까지 밀어내면 예전 줄을 믿던 사람이 헷갈린다.
    static let frequentMax = 2

    /// - Parameters:
    ///   - memos: 키보드에 실제로 보이는 단축어(무료 한도로 자른 뒤).
    ///   - dueIDs: 지금 쓸 차례인 단축어(`UsageRhythm.dueMemoIDs`).
    ///   - anchorIDs: 판이 붙박아 둔 단축어(`QuickRowAnchors.load`).
    ///   - struggling: 요즘 찾다가 포기하는가(`KeyboardSessionLedger.isStruggling`).
    ///   - fitIDs: 지금 입력칸에 맞는 단축어(`FieldFit.matchingIDs`). 맨 앞에 선다.
    static func plan(memos: [Memo], dueIDs: [UUID], anchorIDs: [UUID] = [], fitIDs: [UUID] = [],
                     struggling: Bool, now: Date) -> [Item] {
        let ids: Set<UUID> = Set(memos.map(\.id))
        var seen = Set<UUID>()
        var items: [Item] = []

        func push(_ id: UUID, _ reason: Reason) {
            guard items.count < limit, ids.contains(id), seen.insert(id).inserted else { return }
            items.append(Item(memoID: id, reason: reason))
        }

        fitIDs.forEach { push($0, .fits) }
        dueIDs.forEach { push($0, .due) }
        anchorIDs.forEach { push($0, .anchor) }

        if struggling {
            let used = memos.filter { $0.clipCount >= frequentMinUses }
            let frequent = used.sorted(by: byUsesDescending)
            frequent.prefix(frequentMax).forEach { push($0.id, .frequent) }
        }

        let weekAgo = now.addingTimeInterval(-7 * 86_400)
        let recent = memos.filter { ($0.lastUsedAt ?? .distantPast) >= weekAgo }
        recent.sorted(by: byLastUsedDescending).forEach { push($0.id, .recent) }

        return items
    }

    private static func byUsesDescending(_ a: Memo, _ b: Memo) -> Bool {
        if a.clipCount != b.clipCount { return a.clipCount > b.clipCount }
        return a.id.uuidString < b.id.uuidString
    }

    private static func byLastUsedDescending(_ a: Memo, _ b: Memo) -> Bool {
        let left: Date = a.lastUsedAt ?? .distantPast
        let right: Date = b.lastUsedAt ?? .distantPast
        return left > right
    }
}

// MARK: - 붙박이

/// 판이 키보드 빠른 줄에 붙박아 둔 단축어(App Group). **앱이 적고 키보드가 읽는다.**
///
/// 쓰임새 판정(`PersonaResolver`)과 판(`PersonaEdition`)은 앱에만 있다. 키보드까지 끌고 가면
/// 익스텐션이 목록 전체를 분류하느라 뜨는 시간이 늘어난다. 그래서 결과인 id 만 건넨다.
enum QuickRowAnchors {

    private static var defaults: UserDefaults? { AppGroup.defaults }

    static func load() -> [UUID] {
        (defaults?.stringArray(forKey: DefaultsKey.quickRowAnchors) ?? []).compactMap(UUID.init(uuidString:))
    }

    static func save(_ ids: [UUID]) {
        defaults?.set(ids.map(\.uuidString), forKey: DefaultsKey.quickRowAnchors)
    }
}

// MARK: - 이 칸에 맞는 단축어

/// 입력칸이 **무엇을 받는 칸인지** 알려 줄 때, 그 종류의 단축어를 고른다.
///
/// 키보드는 화면도, 상대가 보낸 글도 못 본다. 대신 iOS 가 입력칸의 꼬리표(`textContentType`,
/// 웹 폼의 `autocomplete` 도 여기로 온다)와 자판 종류(`keyboardType`)를 건넨다.
/// 그 둘이 말해 주는 칸에서만 움직인다. 말해 주지 않는 칸에서는 아무것도 하지 않는다.
///
/// ⚠️ 칸에 쓴 글은 보지 않는다. 판정은 꼬리표와 단축어 쪽 종류(`Memo.autoDetectedType`)만 쓴다.
/// ⚠️ 종류가 비어 있는 옛 단축어만 그 자리에서 분류한다. 결과는 키보드가 들고 있다가 다시 쓴다.
enum FieldFit {

    enum Kind: String, Equatable {
        case creditCard, email, phone, address, postalCode, url, name
        /// 카드 유효기간 칸. 단축어 종류가 아니라 카드 단축어의 이어지는 단계가 맞는다(`CardDetails`).
        case cardExpiry

        /// 이 칸에 넣을 만한 단축어 종류.
        var itemTypes: Set<ClipboardItemType> {
            switch self {
            case .creditCard: return [.creditCard]
            case .email: return [.email]
            case .phone: return [.phone]
            case .address: return [.address]
            case .postalCode: return [.postalCode]
            case .url: return [.url]
            case .name: return [.name]
            case .cardExpiry: return []
            }
        }
    }

    #if canImport(UIKit)
    /// 꼬리표가 먼저, 없으면 자판 종류. 둘 다 말이 없으면 nil - **모르는 칸에서는 짐작하지 않는다.**
    ///
    /// ⚠️ 숫자 자판(`numberPad`)은 보지 않는다. 카드번호 · 인증번호 · 금액이 다 그 자판이라
    ///    카드를 띄우면 셋 중 둘은 틀린다. 전화 자판은 iOS 가 다른 키보드를 쓰게 하지 않아 올 일이 없다.
    static func kind(contentType: UITextContentType?, keyboardType: UIKeyboardType?) -> Kind? {
        if let contentType {
            switch contentType {
            case .creditCardNumber: return .creditCard
            case .creditCardExpiration: return .cardExpiry
            case .emailAddress: return .email
            case .telephoneNumber: return .phone
            case .fullStreetAddress, .streetAddressLine1: return .address
            case .postalCode: return .postalCode
            case .URL: return .url
            case .name: return .name
            default: break
            }
        }
        switch keyboardType {
        case .emailAddress?: return .email
        case .URL?: return .url
        default: return nil
        }
    }

    /// 이 칸의 **자리표.** 넣던 자리를 배울 때 쓰는 열쇠다(`ContextSuggest`).
    ///
    /// 키보드는 어느 앱 위에 떠 있는지 알 길이 없다(iOS 가 알려 주지 않는다). 알 수 있는 것은 칸이
    /// 스스로 말한 것뿐이다: 꼬리표 · 자판 종류 · 리턴 키 이름. 셋 다 말이 없는 평범한 칸은 nil 이다
    /// (거기서 배우면 "늘 많이 쓰는 것" 과 다를 바 없다). 암호 · 인증번호 칸에서는 배우지 않는다.
    static func signature(contentType: UITextContentType?, keyboardType: UIKeyboardType?,
                          returnKeyType: UIReturnKeyType?) -> String? {
        if let contentType, [.password, .newPassword, .oneTimeCode].contains(contentType) { return nil }
        let tag = contentType?.rawValue ?? ""
        let keys = keyboardType ?? .default
        let enter = returnKeyType ?? .default
        guard !tag.isEmpty || keys != .default || enter != .default else { return nil }
        return "\(tag)|\(keys.rawValue)|\(enter.rawValue)"
    }
    #endif

    /// 이 칸에 맞는 것들. 단축어 통째(`matchingIDs`)가 먼저, 그다음 스택에서 이 칸에 맞는 **한 단계.**
    ///
    /// 카드번호에 유효기간을 딸려 둔 단축어는 스택이다. 카드번호 칸에서는 번호 단계가, 유효기간 칸에서는
    /// 유효기간 단계가 선다. 주소를 우편번호 · 기본 · 상세로 쌓아 둔 것도 같은 길로 칸마다 맞는 단계가 선다.
    /// 잠근 스택은 값을 볼 수 없어 세우지 않는다.
    /// - Parameter typeOfText: 스택 단계의 글을 분류하는 길. 키보드가 결과를 들고 있게 밖에서 준다.
    static func picks(memos: [Memo], kind: Kind,
                      typeOf: (Memo) -> ClipboardItemType? = { $0.autoDetectedType },
                      typeOfText: (String) -> ClipboardItemType?) -> [ContextSuggest.Pick] {
        let whole = matchingIDs(memos: memos, kind: kind, typeOf: typeOf)
            .map { ContextSuggest.Pick(memoID: $0, step: nil, reason: .fits) }
        let steps: [ContextSuggest.Pick] = memos
            .filter { $0.isStack && !$0.isSecure && !$0.isTemplate && $0.contentType == .text }
            .sorted { $0.clipCount != $1.clipCount ? $0.clipCount > $1.clipCount : $0.title < $1.title }
            .compactMap { memo in
                let index = memo.stackValues.firstIndex { raw in
                    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !text.isEmpty, !SecureMemoCrypto.isEncrypted(text) else { return false }
                    if kind == .cardExpiry { return CardDetails.isExpiry(text) }
                    return typeOfText(text).map(kind.itemTypes.contains) ?? false
                }
                return index.map { ContextSuggest.Pick(memoID: memo.id, step: $0, reason: .fits) }
            }
        return whole + steps
    }

    /// 이 칸에 맞는 단축어의 id. 많이 쓴 것이 앞이다.
    ///
    /// 템플릿 · 스택 · 그림 단축어는 뺀다(칸 하나에 값 하나를 넣는 자리다).
    /// - Parameter typeOf: 종류가 비어 있는 단축어를 분류하는 길. 키보드가 결과를 들고 있게 밖에서 준다.
    static func matchingIDs(memos: [Memo], kind: Kind,
                            typeOf: (Memo) -> ClipboardItemType? = { $0.autoDetectedType }) -> [UUID] {
        memos
            .filter { !$0.isTemplate && !$0.isStack && $0.contentType == .text }
            .filter { memo in typeOf(memo).map(kind.itemTypes.contains) ?? false }
            .sorted { $0.clipCount != $1.clipCount ? $0.clipCount > $1.clipCount : $0.title < $1.title }
            .map(\.id)
    }
}

// MARK: - 치면 떠오르는 단축어

/// 자판으로 친 마지막 낱말이 단축어의 이름 · 내용에 들어 있거나 아이폰 텍스트 대치와 맞으면 맨 위 띠에 칩으로 세운다.
///
/// ⚠️ **단축어는 바꿔 넣지 않고 제안만 한다.** 단축어 이름은 "주소" 같은 평범한 낱말이 많아서,
///    스페이스에 저절로 바꾸면 그냥 그 낱말을 쓰려던 사람이 놀란다. 칩은 무시하면 그만이다.
///    아이폰 텍스트 대치는 사람이 "이렇게 치면 바꿔 달라" 고 넣어 둔 것이라 스페이스에서 바꾼다
///    (`replacement(for:in:)`, 기본 키보드와 같다. 설정에서 끌 수 있다).
/// ⚠️ 잠근 · 템플릿 · 스택 · 그림 단축어는 세우지 않는다. 그 단축어는 PIN · 빈칸 창을 거치는데,
///    친 낱말을 먼저 지운 뒤 창을 닫으면 낱말만 사라진다.
enum TypedShortcut {

    /// 아이폰 설정 ▸ 키보드 ▸ 텍스트 대치의 한 줄(`UILexicon`).
    struct Replacement: Equatable {
        let shortcut: String
        let phrase: String
    }

    struct Pick: Equatable {
        /// 지울 낱말(친 그대로).
        let typed: String
        /// 칩에 보일 이름.
        let title: String
        /// 넣을 글.
        let text: String
        /// 단축어면 그 id(사용 횟수를 센다), 텍스트 대치면 nil.
        let memoID: UUID?
        /// 스택의 한 단계만 넣을 때 그 자리(`ContextSuggest`). 보통은 nil 이다.
        var step: Int? = nil
    }

    /// 커서 바로 앞의 낱말. 띄어쓰기 · 줄바꿈 뒤면 빈 문자열이다.
    static func lastWord(in context: String?) -> String {
        guard let context else { return "" }
        let word = context.reversed().prefix { !$0.isWhitespace && !$0.isNewline }
        return word.count > 24 ? "" : String(word.reversed())
    }

    /// 스페이스에서 바꿀 텍스트 대치. 단축과 **똑같이** 친 낱말만(대소문자 · 전각 반각은 가리지 않는다).
    /// 단축과 문구가 같은 줄(연락처 이름)은 바꿀 것이 없어 고르지 않는다.
    /// 한 단축에 문구가 여럿이면 바꾸지 않는다. 띠의 칩에서 사람이 고른다(사용자 피드백 2026-12:
    /// 여러 문구를 건 단축이 스페이스마다 엉뚱한 문구로 바뀌었다).
    static func replacement(for word: String, in replacements: [Replacement]) -> Replacement? {
        guard !word.isEmpty else { return nil }
        let matches = replacements.filter {
            $0.phrase != word && $0.shortcut.compare(word, options: [.caseInsensitive, .widthInsensitive]) == .orderedSame
        }
        guard Set(matches.map(\.phrase)).count == 1 else { return nil }
        return matches.first
    }

    /// 배운 단축어들을 칩으로(`ShortcutLearning`). 칩을 눌러도 지울 낱말이 없으면 `typed` 는 빈 글이다.
    static func learnedPicks(ids: [UUID], typed: String, memos: [Memo], limit: Int = 3) -> [Pick] {
        let byID = Dictionary(memos.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return ids.compactMap { byID[$0] }
            .filter { !$0.isSecure && !$0.isTemplate && !$0.isStack && !$0.isUnusable && $0.contentType == .text }
            .prefix(limit)
            .map { Pick(typed: typed, title: $0.title, text: $0.value, memoID: $0.id) }
    }

    /// 칩을 세우는 데 필요한 글자 수. **한 글자로는 아무것도 세우지 않는다.**
    /// "apple pie" 를 저장해 둔 사람이 a 를 칠 때마다 칩이 서면 방해만 된다(사용자 2026-11).
    static let wordMinimum = 2
    /// 내용 앞부분으로 맞추는 데 필요한 글자 수. "le" 처럼 짧으면 아무 글이나 걸린다.
    static let valuePrefixMinimum = 3
    /// 낱말 한가운데에서 맞추려면 앞부분보다 한 글자 더 쳐야 한다. 가운데는 우연히 걸리기 쉽다.
    static let insideExtra = 1

    /// 글 안에서 낱말이 맞는 자리.
    enum Place: Int, Comparable {
        /// 글의 맨 앞.
        case start
        /// 안쪽 낱말의 앞("apple pie" 의 pie).
        case wordStart
        /// 낱말 한가운데("회사주소" 의 주소).
        case inside

        static func < (a: Place, b: Place) -> Bool { a.rawValue < b.rawValue }
    }

    /// `word` 가 `text` 의 어디에 들어 있는가. 여러 군데면 가장 앞선 종류를 고른다. **순수 함수.**
    static func place(of word: String, in text: String) -> Place? {
        let options: String.CompareOptions = [.caseInsensitive, .widthInsensitive]
        var best: Place?
        var from = text.startIndex
        while from < text.endIndex, let found = text.range(of: word, options: options, range: from..<text.endIndex) {
            let here: Place
            // ⚠️ 대소문자 · 폭을 무시한 찾기는 글자 묶음(결합 문자 · 이모지) **안쪽**에서 시작하는
            //    자리를 돌려줄 수 있다. 그 자리가 첫 글자 안이면 `index(before:)` 가 맨 앞을 넘어 죽는다.
            //    글자 경계로 맞춘 뒤 판단하고, 경계가 아니면 낱말 한가운데로 본다.
            let head = text.rangeOfComposedCharacterSequence(at: found.lowerBound).lowerBound
            if found.lowerBound == text.startIndex {
                here = .start
            } else if head != found.lowerBound || head == text.startIndex {
                here = .inside
            } else {
                let before = text[text.index(before: head)]
                here = (before.isWhitespace || before.isNewline || before.isPunctuation) ? .wordStart : .inside
            }
            best = min(best ?? here, here)
            if best == .start { break }
            from = text.index(after: found.lowerBound)
        }
        return best
    }

    /// 낱말에 맞는 칩들. 두 글자부터 찾는다. 가까운 것이 먼저다.
    ///
    /// | 차례 | 무엇 | 글자 수 |
    /// | --- | --- | --- |
    /// | 1 | 이름 · 텍스트 대치와 똑같다 | 2 |
    /// | 2 | 이름이 그 낱말로 시작한다 | 2 |
    /// | 3 | 이름 안쪽 낱말이 그 낱말로 시작한다 | 2 |
    /// | 4 | 내용이 그 낱말로 시작한다 | 3 |
    /// | 5 | 이름의 낱말 한가운데에 들어 있다 | 3 |
    /// | 6 | 내용 안쪽 낱말이 그 낱말로 시작한다 | 3 |
    /// | 7 | 내용의 낱말 한가운데에 들어 있다 | 4 |
    ///
    /// 내용으로 맞추기: 사용자 요청(2026-11). "leeo@" 까지 치면 단축어 내용 "leeo@kakao.com" 이 칩으로 서고,
    /// 누르면 친 낱말을 지우고 내용 전체가 들어간다. 잠근 단축어는 이름처럼 내용으로도 꺼내지 않는다.
    /// 들어 있는 것으로 맞추기: 사용자 요청(2026-11). 이름 · 내용에 친 글이 **들어 있으면** 선다.
    /// 추천 낱말(`SuggestionWords`): 사용자 요청(2026-12). 사람이 직접 넣어 둔 낱말이 친 낱말로 **시작하면**
    /// 똑같은 것 바로 다음에 선다. 사람이 일부러 넣어 둔 것이라 단축어 이름보다 앞이다.
    static func picks(for word: String, memos: [Memo], replacements: [Replacement],
                      words: [String] = [], limit: Int = 3) -> [Pick] {
        guard word.count >= wordMinimum else { return [] }
        let options: String.CompareOptions = [.caseInsensitive, .widthInsensitive]
        func same(_ a: String) -> Bool { a.compare(word, options: options) == .orderedSame }

        let usable = memos
            .filter { !$0.isSecure && !$0.isTemplate && !$0.isStack && !$0.isUnusable && $0.contentType == .text }
            .sorted { $0.clipCount > $1.clipCount }
        func pick(_ memo: Memo) -> Pick {
            Pick(typed: word, title: memo.title.isEmpty ? memo.value : memo.title, text: memo.value, memoID: memo.id)
        }
        /// 이름에서 그 자리에 맞는 단축어(이름과 똑같은 것은 뺀다).
        func byTitle(_ place: Place, minimum: Int) -> [Pick] {
            guard word.count >= minimum else { return [] }
            return usable.filter { !$0.title.isEmpty && !same($0.title) && Self.place(of: word, in: $0.title) == place }.map(pick)
        }
        /// 내용에서 그 자리에 맞는 단축어. 다 친 것은 바꿀 것이 없다.
        func byValue(_ place: Place, minimum: Int) -> [Pick] {
            guard word.count >= minimum else { return [] }
            return usable.filter { $0.value.count > word.count && Self.place(of: word, in: $0.value) == place }.map(pick)
        }

        let exact = replacements.filter { same($0.shortcut) }.map { Pick(typed: word, title: $0.phrase, text: $0.phrase, memoID: nil) }
            + usable.filter { !$0.title.isEmpty && same($0.title) }.map(pick)
        let suggested = words
            .filter { !same($0) && Self.place(of: word, in: $0) == .start }
            .map { Pick(typed: word, title: $0, text: $0, memoID: nil) }
        let ordered = exact
            + suggested
            + byTitle(.start, minimum: wordMinimum)
            + byTitle(.wordStart, minimum: wordMinimum)
            + byValue(.start, minimum: valuePrefixMinimum)
            + byTitle(.inside, minimum: wordMinimum + insideExtra)
            + byValue(.wordStart, minimum: valuePrefixMinimum)
            + byValue(.inside, minimum: valuePrefixMinimum + insideExtra)

        var seen = Set<String>()
        return ordered
            .filter { $0.text != word && seen.insert($0.text).inserted }
            .prefix(limit)
            .map { $0 }
    }
}

// MARK: - 키보드가 배우기

/// 어떤 낱말 뒤에 어떤 단축어를 넣었는지 세어 두었다가, 다음에 그 낱말을 치면 그 단축어를 띠에 먼저 꺼낸다.
///
/// 예: "주소는 " 까지 치고 '배송지' 를 두 번 넣었으면, 다음에 "주소는 " 을 치는 순간 띠에 '배송지' 가 선다.
///
/// ⚠️ 친 글은 남기지 않는다. 단축어를 넣은 그 자리의 **낱말 하나**(소문자로)와 단축어 id 횟수만 센다.
///    숫자만인 낱말(카드번호 · 전화번호 조각)은 배우지 않는다.
/// ⚠️ 두 번 넘게 같은 짝이 나와야 꺼낸다. 한 번은 우연이다.
/// ⚠️ 낱말은 300개까지. 넘치면 가장 적게 쓴 낱말부터 잊는다.
enum ShortcutLearning {
    typealias Table = [String: [String: Int]]

    static let minimumCount = 2
    static let maxKeys = 300

    /// 커서 앞에서 배울 낱말: 치는 중인 낱말, 없으면 띄어 쓰기 전 낱말. 줄을 바꿨으면 없다.
    static func key(before context: String?) -> String? {
        guard let context, context.last != "\n" else { return nil }
        var word = TypedShortcut.lastWord(in: context)
        if word.isEmpty {
            let trimmed = String(context.reversed().drop { $0 == " " }.reversed())
            guard trimmed.count < context.count else { return nil }
            word = TypedShortcut.lastWord(in: trimmed)
        }
        let key = word.lowercased()
        guard !key.isEmpty, key.count <= 24, !key.allSatisfy({ $0.isNumber || $0.isPunctuation }) else { return nil }
        return key
    }

    /// 짝 하나를 센다. **순수 함수.**
    static func noting(_ table: Table, key: String, memoID: UUID) -> Table {
        var next = table
        next[key, default: [:]][memoID.uuidString, default: 0] += 1
        if next.count > maxKeys,
           let weakest = next.min(by: { $0.value.values.reduce(0, +) < $1.value.values.reduce(0, +) })?.key,
           weakest != key {
            next[weakest] = nil
        }
        return next
    }

    /// 이 낱말 뒤에 자주 넣은 단축어들. 많이 넣은 것부터. **순수 함수.**
    static func memoIDs(for key: String, in table: Table) -> [UUID] {
        (table[key] ?? [:])
            .filter { $0.value >= minimumCount }
            .sorted { $0.value > $1.value }
            .compactMap { UUID(uuidString: $0.key) }
    }

    // MARK: 저장 (App Group)

    private static var defaults: UserDefaults? { AppGroup.defaults }

    static var table: Table {
        defaults?.dictionary(forKey: DefaultsKey.keyboardLearnedPicks) as? Table ?? [:]
    }

    /// 마지막으로 센 짝. 잘못 눌러 되돌리면 센 것도 무른다. 안 그러면 잘못 누른 칩이 더 자주 선다.
    private static var lastNoted: (key: String, memoID: UUID)?

    /// 짝 하나를 도로 뺀다. **순수 함수.**
    static func unnoting(_ table: Table, key: String, token: String) -> Table {
        var next = table
        guard let count = next[key]?[token] else { return table }
        next[key]?[token] = count > 1 ? count - 1 : nil
        if next[key]?.isEmpty == true { next[key] = nil }
        return next
    }

    static func undoLast(memoID: UUID) {
        guard let last = lastNoted, last.memoID == memoID else { return }
        lastNoted = nil
        defaults?.set(unnoting(table, key: last.key, token: memoID.uuidString), forKey: DefaultsKey.keyboardLearnedPicks)
    }

    static func note(_ key: String, memoID: UUID) {
        guard KeyboardPrefs.learnsPicks.value() else { return }
        lastNoted = (key, memoID)
        defaults?.set(noting(table, key: key, memoID: memoID), forKey: DefaultsKey.keyboardLearnedPicks)
    }

    static func memoIDs(for key: String) -> [UUID] {
        guard KeyboardPrefs.learnsPicks.value() else { return [] }
        return memoIDs(for: key, in: table)
    }

    static func forgetAll() {
        defaults?.removeObject(forKey: DefaultsKey.keyboardLearnedPicks)
        ContextSuggest.forgetAll()
    }
}

// MARK: - 떠올리기 전에 내밀기

/// 지금 이 자리에 넣을 법한 것을 **사람이 찾기 전에** 고른다. 네 가지 근거를 확실한 순서로 본다.
///
/// | 순서 | 근거 | 예 |
/// | --- | --- | --- |
/// | 1 | 방금 넣은 스택의 다음 단계 | 카드번호를 넣었으면 유효기간, 그다음 비밀번호 앞 2자리 |
/// | 2 | 넣던 순서 (배운 것) | 이름 다음에 늘 전화번호를 넣었다 |
/// | 3 | 넣던 자리 (배운 것) | 이런 칸에서는 늘 이것을 넣었다 |
/// | 4 | 칸이 말한 종류 (`FieldFit`) | 이메일 칸이면 이메일 |
///
/// ⚠️ 친 글도, 넣은 값도 남기지 않는다. 세는 것은 단축어 id(와 단계 번호) · 칸의 자리표뿐이다.
/// ⚠️ 한 번은 우연이다. 배운 것은 같은 짝이 두 번 나와야 꺼낸다(`minimumCount`).
/// ⚠️ 순서는 `followWindow` 안에 이어 넣은 것만 센다. 한참 뒤에 넣은 것은 이어 넣은 것이 아니다.
enum ContextSuggest {

    enum Reason: Equatable { case next, follows, place, fits }

    /// 내밀 것 하나. 단축어 통째거나(`step == nil`) 스택의 한 단계다.
    struct Pick: Equatable {
        let memoID: UUID
        let step: Int?
        let reason: Reason

        var token: String { ContextSuggest.token(memoID: memoID, step: step) }
    }

    /// 방금 넣은 것.
    struct Last: Equatable {
        let token: String
        let at: Date
    }

    typealias Table = [String: [String: Int]]

    static let minimumCount = 2
    static let maxKeys = 300
    static let followWindow: TimeInterval = 180
    static let limit = 3

    // MARK: 이름표

    static func token(memoID: UUID, step: Int?) -> String {
        step.map { "\(memoID.uuidString)#\($0)" } ?? memoID.uuidString
    }

    static func parse(_ token: String) -> (memoID: UUID, step: Int?)? {
        let parts = token.split(separator: "#", maxSplits: 1)
        guard let first = parts.first, let id = UUID(uuidString: String(first)) else { return nil }
        return (id, parts.count > 1 ? Int(parts[1]) : nil)
    }

    // MARK: 세기 (순수 함수)

    static func noting(_ table: Table, key: String, token: String) -> Table {
        var next = table
        next[key, default: [:]][token, default: 0] += 1
        if next.count > maxKeys,
           let weakest = next.min(by: { $0.value.values.reduce(0, +) < $1.value.values.reduce(0, +) })?.key,
           weakest != key {
            next[weakest] = nil
        }
        return next
    }

    static func tokens(for key: String, in table: Table) -> [String] {
        (table[key] ?? [:])
            .filter { $0.value >= minimumCount }
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .map(\.key)
    }

    /// 방금 넣은 것 뒤에 이것을 넣었다. 창 안에 이어 넣은 다른 것만 센다.
    static func notingFollow(_ table: Table, last: Last?, token: String, now: Date) -> Table {
        guard let last, last.token != token, now.timeIntervalSince(last.at) <= followWindow else { return table }
        return noting(table, key: last.token, token: token)
    }

    // MARK: 고르기 (순수 함수)

    /// - Parameters:
    ///   - memos: 키보드에 실제로 보이는 단축어.
    ///   - last: 방금 넣은 것. 창이 지났으면 보지 않는다.
    ///   - signature: 이 칸의 자리표(`FieldFit.signature`). 평범한 칸이면 nil.
    ///   - fits: 칸 종류로 맞는 것(`FieldFit.picks`).
    static func plan(memos: [Memo], last: Last?, signature: String?,
                     follows: Table, places: Table, fits: [Pick], now: Date) -> [Pick] {
        let byID = Dictionary(memos.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var seen = Set<UUID>()
        var picks: [Pick] = []

        func push(memoID: UUID, step: Int?, _ reason: Reason) {
            guard picks.count < limit, let memo = byID[memoID], !seen.contains(memoID) else { return }
            guard !memo.isTemplate, !memo.isUnusable, memo.contentType == .text else { return }
            if let step {
                guard memo.isStack, memo.stackValues.indices.contains(step) else { return }
            }
            seen.insert(memoID)
            picks.append(Pick(memoID: memoID, step: step, reason: reason))
        }
        func push(token: String, _ reason: Reason) {
            guard let parsed = parse(token) else { return }
            push(memoID: parsed.memoID, step: parsed.step, reason)
        }

        if let last, now.timeIntervalSince(last.at) <= followWindow {
            // 1. 방금 넣은 스택의 다음 단계. 배우지 않아도 안다.
            if let parsed = parse(last.token), let step = parsed.step {
                push(memoID: parsed.memoID, step: step + 1, .next)
            }
            // 2. 이것 다음에 늘 넣던 것.
            tokens(for: last.token, in: follows).forEach { push(token: $0, .follows) }
        }
        // 3. 이런 칸에서 늘 넣던 것.
        if let signature { tokens(for: signature, in: places).forEach { push(token: $0, .place) } }
        // 4. 칸이 말한 종류.
        fits.forEach { push(memoID: $0.memoID, step: $0.step, .fits) }
        return picks
    }

    /// 자판 위 칩으로. 잠근 것은 세우지 않는다(PIN 창을 거친다). 스택 단계는 그 단계의 글만 넣는다.
    ///
    /// 단계 칩의 이름: 첫 단계는 단축어 이름, 그 뒤는 단계에 붙인 이름, 없으면 "이름 2/3".
    /// 값을 칩에 적지 않는다(비밀번호 앞 2자리가 띠에 보이면 안 된다).
    static func typedPicks(_ picks: [Pick], memos: [Memo], limit: Int = 2) -> [TypedShortcut.Pick] {
        let byID = Dictionary(memos.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return picks.compactMap { pick -> TypedShortcut.Pick? in
            guard let memo = byID[pick.memoID], !memo.isSecure else { return nil }
            guard let step = pick.step else {
                guard !memo.isStack else { return nil }
                return TypedShortcut.Pick(typed: "", title: memo.title.isEmpty ? memo.value : memo.title,
                                          text: memo.value, memoID: memo.id)
            }
            let text = memo.stackValues[step]
            guard !SecureMemoCrypto.isEncrypted(text) else { return nil }
            let key = memo.stackItems[step].key.trimmingCharacters(in: .whitespacesAndNewlines)
            let title = step == 0 ? memo.title
                : !key.isEmpty ? key
                : "\(memo.title) \(step + 1)/\(memo.stackValues.count)"
            return TypedShortcut.Pick(typed: "", title: title, text: text, memoID: memo.id, step: step)
        }
        .prefix(limit).map { $0 }
    }

    // MARK: 저장 (App Group)

    private static var defaults: UserDefaults? { AppGroup.defaults }

    static var follows: Table { defaults?.dictionary(forKey: DefaultsKey.keyboardLearnedFollows) as? Table ?? [:] }
    static var places: Table { defaults?.dictionary(forKey: DefaultsKey.keyboardLearnedPlaces) as? Table ?? [:] }

    /// 마지막으로 세기 바로 전의 표. 잘못 눌러 되돌리면 이것으로 돌아간다.
    private static var beforeLast: (token: String, follows: Table, places: Table)?

    static func undoLast(memoID: UUID) {
        guard let before = beforeLast, parse(before.token)?.memoID == memoID else { return }
        beforeLast = nil
        defaults?.set(before.follows, forKey: DefaultsKey.keyboardLearnedFollows)
        defaults?.set(before.places, forKey: DefaultsKey.keyboardLearnedPlaces)
    }

    /// 넣은 것을 센다. 켜 둔 사람만(`KeyboardPrefs.learnsPicks`, 낱말 뒤 배우기와 같은 스위치다).
    static func note(token: String, last: Last?, signature: String?, now: Date = Date()) {
        guard KeyboardPrefs.learnsPicks.value() else { return }
        beforeLast = (token, follows, places)
        defaults?.set(notingFollow(follows, last: last, token: token, now: now), forKey: DefaultsKey.keyboardLearnedFollows)
        if let signature {
            defaults?.set(noting(places, key: signature, token: token), forKey: DefaultsKey.keyboardLearnedPlaces)
        }
    }

    static func forgetAll() {
        defaults?.removeObject(forKey: DefaultsKey.keyboardLearnedFollows)
        defaults?.removeObject(forKey: DefaultsKey.keyboardLearnedPlaces)
    }
}
