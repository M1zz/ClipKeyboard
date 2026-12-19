//
//  SavedDraft.swift
//  ClipKeyboard
//
//  임시 저장(드래프트) 모델 - 메모를 만들다가 저장하지 않고 나간 미완성 입력을 보관한다.
//  + 메뉴의 "임시 저장 보기"에서 나열하고, 탭하면 이어서 작성할 수 있다.
//

import Foundation

struct SavedDraft: Codable, Identifiable, Equatable {
    let id: UUID
    var keyword: String
    var value: String
    var hint: String
    var category: String
    var isSecure: Bool
    var isFavorite: Bool
    var savedAt: Date

    init(id: UUID = UUID(),
         keyword: String,
         value: String,
         hint: String = "",
         category: String = "텍스트",
         isSecure: Bool = false,
         isFavorite: Bool = false,
         savedAt: Date = Date()) {
        self.id = id
        self.keyword = keyword
        self.value = value
        self.hint = hint
        self.category = category
        self.isSecure = isSecure
        self.isFavorite = isFavorite
        self.savedAt = savedAt
    }

    /// 목록에 보여줄 제목 - 제목이 있으면 제목, 없으면 본문 앞부분.
    var displayTitle: String {
        let k = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        if !k.isEmpty { return k }
        let firstLine = value.components(separatedBy: "\n").first ?? value
        let trimmed = firstLine.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty
            ? NSLocalizedString("제목 없음", comment: "Draft without a title")
            : String(trimmed.prefix(30))
    }

    /// 목록 부제 - 본문 미리보기(한 줄).
    var previewLine: String {
        let firstLine = value.components(separatedBy: "\n").first ?? value
        return firstLine.trimmingCharacters(in: .whitespaces)
    }

    /// 키보드 '임시 저장' 탭에 세울 것. 넣을 본문이 있는 것만, 최근에 둔 순서 그대로.
    ///
    /// ⚠️ 잠근 단축어로 만들던 것은 세우지 않는다. 키보드는 남 앞에서도 열리고,
    ///    잠근 단축어는 원래 PIN 을 거쳐야 꺼낼 수 있다. 만들다 만 것이라고 그 문을 비켜 가면 안 된다.
    static func keyboardShelf(_ drafts: [SavedDraft]) -> [SavedDraft] {
        drafts.filter { !$0.isSecure && !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// 키보드에서 "단축어로 저장" 을 눌렀을 때 담을 임시 저장. 담을 글이 없으면 nil.
    ///
    /// 키보드에서는 한 번 누르는 것이 전부라 이름도 종류도 묻지 않는다. 나머지는 앱에서 이어 만든다.
    /// 같은 글을 이미 담아 두었으면 새로 만들지 않고 그것을 맨 위로 올린다(두 번 눌러도 하나다).
    static func fromKeyboard(_ text: String, existing: [SavedDraft], now: Date = Date()) -> SavedDraft? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        if var same = existing.first(where: { $0.value == value && !$0.isSecure }) {
            same.savedAt = now
            return same
        }
        return SavedDraft(keyword: "", value: value, savedAt: now)
    }
}
