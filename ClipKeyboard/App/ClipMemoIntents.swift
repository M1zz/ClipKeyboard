//
//  ClipMemoIntents.swift
//  ClipKeyboard
//
//  단축어 하나하나를 Siri · Spotlight · 단축어 앱이 알아보게 한다.
//
//  "Siri야, 클립키보드에서 계좌번호 복사해줘". 앱을 열지 않고 그 값이 클립보드에 들어간다.
//  "Siri야, 클립키보드에서 계좌번호 알려 줘". 값을 말해 주고 글로 돌려준다(단축어에서 메시지 · 메일로 이어진다).
//  Spotlight 에서 이름을 쳐도 나오고, 누르면 앱이 열리며 복사된다(위젯을 누른 것과 같다).
//
//  ⚠️ 싣는 것은 **보통 단축어뿐**이다. 보안 단축어는 음성 명령이나 검색 결과로 새면 안 되고,
//     템플릿 · 스택은 값을 그대로 붙여 봐야 쓸 수 없다(빈칸을 채우거나 차례로 넣어야 한다).
//  ⚠️ 색인에는 **이름과 카테고리만** 넣는다. 값(계좌번호 같은 것)은 Spotlight 에 올리지 않는다.
//  ⚠️ 복사는 잠금 해제를 요구한다. 잠긴 폰에 대고 말해서 값을 꺼내는 일이 없어야 한다.
//

import AppIntents
import CoreSpotlight
import Foundation
#if os(iOS)
import UIKit
#endif

// MARK: - 단축어

struct ClipMemoEntity: IndexedEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("단축어", comment: "Siri/Spotlight: the kind of item ClipKeyboard stores (a saved snippet)")
    )
    static let defaultQuery = ClipMemoQuery()

    let id: UUID
    let title: String
    let category: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", subtitle: "\(category)")
    }

    var attributeSet: CSSearchableItemAttributeSet {
        let set = defaultAttributeSet
        set.keywords = [category]
        return set
    }

    init(_ memo: Memo) {
        id = memo.id
        title = memo.title
        category = memo.category
    }

    /// Siri 에 실어도 되는 단축어인가 (머리말).
    static func isOffered(_ memo: Memo) -> Bool {
        !memo.isSecure && !memo.isTemplate && memo.stackItems.isEmpty && !memo.value.isEmpty
            && !memo.title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    static func offeredMemos() -> [Memo] {
        let memos = (try? MemoStore.shared.load(type: .memo)) ?? []
        return memos.filter(isOffered)
    }

    /// Spotlight 색인을 지금 단축어 목록에 맞춘다. 지운 것이 남지 않게 통째로 다시 싣는다.
    static func reindex() async {
        let entities = offeredMemos().map(ClipMemoEntity.init)
        let index = CSSearchableIndex.default()
        try? await index.deleteAppEntities(ofType: ClipMemoEntity.self)
        try? await index.indexAppEntities(entities)
        // "○○ 복사해줘" 의 ○○ 자리에 들어갈 이름이 바뀌었다고 Siri 에 알린다.
        ClipKeyboardAppShortcuts.updateAppShortcutParameters()
    }
}

struct ClipMemoQuery: EntityStringQuery {
    func entities(for identifiers: [UUID]) async throws -> [ClipMemoEntity] {
        let wanted = Set(identifiers)
        return ClipMemoEntity.offeredMemos().filter { wanted.contains($0.id) }.map(ClipMemoEntity.init)
    }

    func entities(matching string: String) async throws -> [ClipMemoEntity] {
        let query = string.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return try await suggestedEntities() }
        return ClipMemoEntity.offeredMemos()
            .filter { $0.title.localizedCaseInsensitiveContains(query) || $0.category.localizedCaseInsensitiveContains(query) }
            .map(ClipMemoEntity.init)
    }

    /// 즐겨찾기 먼저, 그다음 많이 쓴 순서.
    func suggestedEntities() async throws -> [ClipMemoEntity] {
        ClipMemoEntity.offeredMemos()
            .sorted { ($0.isFavorite ? 1 : 0, $0.clipCount) > ($1.isFavorite ? 1 : 0, $1.clipCount) }
            .prefix(30)
            .map(ClipMemoEntity.init)
    }
}

// MARK: - 복사

/// 단축어 값을 클립보드에 넣는다. 앱을 띄우지 않는다.
struct CopyClipMemoIntent: AppIntent {
    static let title = LocalizedStringResource("단축어 복사", comment: "Siri: copy a saved snippet's value")
    static let description = IntentDescription(
        LocalizedStringResource("저장한 단축어의 값을 클립보드에 복사합니다.", comment: "Siri: copy snippet description")
    )
    static let openAppWhenRun = false
    static let authenticationPolicy = IntentAuthenticationPolicy.requiresAuthentication

    @Parameter(title: LocalizedStringResource("단축어", comment: "Siri: snippet parameter"),
               description: LocalizedStringResource("값을 복사할 단축어", comment: "Siri: snippet parameter description"),
               requestValueDialog: IntentDialog(LocalizedStringResource("어떤 단축어를 복사할까요?", comment: "Siri: ask which snippet")))
    var memo: ClipMemoEntity

    init() {}
    init(memo: ClipMemoEntity) { self.memo = memo }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let copied = ClipMemoCopier.copy(memo.id) else {
            return .result(dialog: IntentDialog(LocalizedStringResource("그 단축어를 찾지 못했어요.", comment: "Siri: snippet not found")))
        }
        // 화면 없이 깨어난 실행이면 여기서 닫는다 (`AddQuickNoteIntent` 와 같은 이유).
        await MainActor.run { LaunchGuard.closeIfBackgroundLaunch("copy-clip-memo-intent") }
        return .result(dialog: IntentDialog(LocalizedStringResource("‘\(copied)’을 복사했어요.", comment: "Siri: snippet copied. Argument is the snippet name")))
    }
}

/// 단축어 값을 말해 주고 글로 돌려준다. 단축어 앱에서는 다음 동작(메시지 보내기 · 메일)의 입력이 된다.
/// 복사와 같은 단축어만, 같은 잠금 해제 조건으로 내준다.
struct GetClipMemoValueIntent: AppIntent {
    static let title = LocalizedStringResource("단축어 값 가져오기", comment: "Siri/Shortcuts: get a saved snippet's value as text")
    static let description = IntentDescription(
        LocalizedStringResource("저장한 단축어의 값을 알려 주고, 다음 동작에 글로 넘깁니다.", comment: "Siri: get snippet value description")
    )
    static let openAppWhenRun = false
    static let authenticationPolicy = IntentAuthenticationPolicy.requiresAuthentication

    @Parameter(title: LocalizedStringResource("단축어", comment: "Siri: snippet parameter"),
               requestValueDialog: IntentDialog(LocalizedStringResource("어떤 단축어를 알려 드릴까요?", comment: "Siri: ask which snippet to tell")))
    var memo: ClipMemoEntity

    init() {}

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        guard let taken = ClipMemoCopier.take(memo.id) else {
            return .result(value: "", dialog: IntentDialog(LocalizedStringResource("그 단축어를 찾지 못했어요.", comment: "Siri: snippet not found")))
        }
        await MainActor.run { LaunchGuard.closeIfBackgroundLaunch("get-clip-memo-value-intent") }
        return .result(
            value: taken.text,
            dialog: IntentDialog(LocalizedStringResource("‘\(taken.title)’ 알려 드릴게요. \(taken.text)", comment: "Siri: tells a snippet's value. Arguments: snippet name, value"))
        )
    }
}

/// Spotlight 에서 단축어를 누르면 앱이 열리며 복사된다. 위젯을 누른 것과 같다.
struct OpenClipMemoIntent: OpenIntent {
    static let title = LocalizedStringResource("단축어 열기", comment: "Siri/Spotlight: open a snippet")
    static let description = IntentDescription(
        LocalizedStringResource("앱을 열고 고른 단축어의 값을 복사합니다.", comment: "Siri: open snippet description")
    )

    @Parameter(title: LocalizedStringResource("단축어", comment: "Siri: snippet parameter"),
               description: LocalizedStringResource("값을 복사할 단축어", comment: "Siri: snippet parameter description"))
    var target: ClipMemoEntity

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        _ = ClipMemoCopier.copy(target.id)
        return .result()
    }
}

// MARK: - 실제로 복사하는 곳

enum ClipMemoCopier {
    /// 값을 클립보드에 넣고 그 단축어 이름을 돌려준다. 못 찾거나 실어선 안 되는 단축어면 nil.
    static func copy(_ id: UUID) -> String? {
        guard let taken = take(id) else { return nil }
        #if os(iOS)
        UIPasteboard.general.string = taken.text
        #endif
        return taken.title
    }

    /// 내줄 값을 꺼낸다(복사 · 값 가져오기가 같이 쓴다). 못 찾거나 실어선 안 되는 단축어면 nil.
    static func take(_ id: UUID) -> (title: String, text: String)? {
        guard let memo = ((try? MemoStore.shared.load(type: .memo)) ?? []).first(where: { $0.id == id }),
              ClipMemoEntity.isOffered(memo), !memo.isUnusable else { return nil }
        let text = memo.textToUse()
        // 쓰면 지우기 코드는 Siri 로 줬어도 준 것이다. 그 줄을 지운다.
        MemoStore.shared.consumeIfNeeded(memo, copiedText: text)
        return (memo.title, text)
    }
}
