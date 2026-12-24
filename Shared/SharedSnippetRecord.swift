//
//  SharedSnippetRecord.swift
//  ClipKeyboard / ClipKeyboardShareExtension / ClipKeyboardActionExtension
//
//  공유 · 동작 확장이 `memos.data` 에 적는 단축어 한 칸. 앱의 `Memo` 디코더가 그대로 읽는다.
//  앱도 이 파일을 컴파일한다. 시험이 "앱이 정말 이렇게 읽는가" 를 볼 수 있게.
//

import Foundation

enum SharedSnippetRecord {

    /// 새면 곤란한 값을 어떻게 둘 것인가. 앱에서 새로 만들 때와 같은 규칙이다
    /// (`MemoAddViewModel.recognizePattern` · `noteValueShape`).
    struct Protection: Equatable {
        /// 생체 인증으로 잠그고 파일에는 암호문으로 적는다.
        var locked = false
        /// iCloud 백업 · 동기화에 싣지 않는다.
        var deviceOnly = false

        static func suggested(for suggestion: ShortcutSuggestion, lockAvailable: Bool) -> Protection {
            Protection(locked: suggestion.isSensitive && lockAvailable,
                       deviceOnly: suggestion.kind == .creditCard)
        }
    }

    /// 단축어 한 칸. **잠그기로 했는데 암호화하지 못하면 nil 이다.** 부르는 쪽은 저장하지 않는다.
    ///
    /// ⚠️ 못 잠갔다고 맨글로 저장하지 않는다. 잠갔다고 믿는 카드번호가 파일에 그대로 놓인다.
    static func make(id: String, title: String, value: String, steps: [String], category: String,
                     contentType: String, imageFileNames: [String], protection: Protection,
                     expiresAt: Date? = nil,
                     now: Date = Date(), encrypt: (String) -> String?) -> [String: Any]? {
        var storedValue = steps.first ?? value
        var storedSteps = steps
        if protection.locked {
            guard let lockedValue = encrypt(storedValue) else { return nil }
            let lockedSteps = steps.compactMap(encrypt)
            guard lockedSteps.count == steps.count else { return nil }
            storedValue = lockedValue
            storedSteps = lockedSteps
        }

        // 빠진 키는 앱의 관용적 디코더가 기본값으로 채운다(Memo.init(from:)).
        var record: [String: Any] = [
            "id": id,
            "title": title,
            "value": storedValue,
            "lastEdited": now.timeIntervalSinceReferenceDate,
            "category": category,
            "contentType": contentType,
            "imageFileNames": imageFileNames,
            "isFavorite": false
        ]
        // 옛 키 `comboValues` 로 적는다. 앱이 이름 없는 칸으로 옮겨 읽는다.
        if !storedSteps.isEmpty { record["comboValues"] = storedSteps }
        if protection.locked { record["isSecure"] = true }
        if protection.deviceOnly { record["deviceOnly"] = true }
        if let expiresAt { record["expiresAt"] = expiresAt.timeIntervalSinceReferenceDate }
        return record
    }

    /// 이름을 안 적었을 때의 이름.
    /// ⚠️ 새면 곤란한 값이면 그 값으로 이름 짓지 않는다. 이름은 잠기지 않고 목록과 키보드에 보인다.
    static func title(_ typed: String, value: String, suggestion: ShortcutSuggestion) -> String {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return suggestion.isSensitive ? suggestion.title : String(value.prefix(20))
    }
}

// MARK: - 확장이 보는 요금제

enum ExtensionAccess {
    /// Pro 가 열려 있는가. 앱이 적어 둔 답이 먼저다(`ProFeatureManager.mirrorForExtensions`).
    static func isProOpen(in store: UserDefaults) -> Bool {
        if let answer = store.object(forKey: DefaultsKey.extensionProOpen) as? Bool { return answer }
        // 업데이트하고 앱을 아직 안 열었다. 산 기록이면 무엇이든 본다(지금 요금제 · 예전 Pro · 유료 앱 시절 구매).
        // 하나라도 빠뜨리면 산 사람의 사진을 말없이 안 읽는다.
        return store.integer(forKey: DefaultsKey.purchasedTier) >= 2   // AccessTier.pro
            || store.bool(forKey: DefaultsKey.proStatus) || store.bool(forKey: DefaultsKey.wasProAtV3)
    }
}
