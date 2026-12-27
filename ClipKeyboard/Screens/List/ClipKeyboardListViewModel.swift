//
//  ClipKeyboardListViewModel.swift
//  ClipKeyboard
//

import AppIntents
import CryptoKit
import SwiftUI
import LocalAuthentication
import TipKit
#if os(iOS)
import UIKit
import UniformTypeIdentifiers
import LeeoKit
#endif

// MARK: - BuiltInCategory

/// 앱이 미리 만들어 제공하는 "기본 제공 카테고리". 사용자가 카테고리 관리에서 켜면 탭으로 노출된다.
/// 일반(문자열) 카테고리와 달리 `memo.category` 문자열이 아니라 **메모의 타입**으로 멤버십을 판정한다.
/// (요청: 필터가 아니라 카테고리로 - 사용자에겐 카테고리와 동일하게 보이되 멤버십만 타입 기준)
enum BuiltInCategory: String, CaseIterable, Hashable {
    case templates   // 템플릿만
    case textMemos   // 메모+템플릿 (이미지·콤보 제외)
    case images      // 이미지 메모만
    case combos      // 콤보만

    var displayName: String {
        switch self {
        case .templates: return NSLocalizedString("템플릿", comment: "Built-in category: templates only")
        case .textMemos: return NSLocalizedString("단축어+템플릿", comment: "Built-in category: text memos and templates")
        case .images:    return NSLocalizedString("이미지 단축어", comment: "Built-in category: image memos only")
        case .combos:    return NSLocalizedString("스택", comment: "Built-in category: combos only")
        }
    }

    var icon: String {
        switch self {
        case .templates: return "wand.and.stars"
        case .textMemos: return "doc.text.fill"
        case .images:    return "photo.fill"
        case .combos:    return "square.stack.3d.up.fill"
        }
    }

    /// 탭 배경·인디케이터 색 (선택 칩은 공통 파랑, 이 색은 은은한 배경 틴트로만 사용).
    var tint: Color {
        switch self {
        case .templates: return .purple
        case .textMemos: return .indigo
        case .images:    return .green
        case .combos:    return .orange
        }
    }

    /// 이 카테고리에 메모가 속하는지 - 타입 기준 판정.
    func matches(_ memo: Memo) -> Bool {
        switch self {
        case .templates: return memo.isTemplate
        case .textMemos: return !memo.isStack
                              && memo.contentType != .image
                              && memo.contentType != .mixed
        case .images:    return memo.contentType == .image || memo.contentType == .mixed
        case .combos:    return memo.isStack
        }
    }
}

// MARK: - CategoryTab

enum CategoryTab: Hashable, Equatable {
    /// 맨 앞 '최근' - 복사해 담아 둔 것(단축어가 아니다). 키보드 '최근' 탭과 같은 것을 같은 설정으로 세운다
    /// (`KeyboardPrefs.showRecentClipsTab`). 사용자: "키보드에는 최근이 생겼는데 목록 탭에는 안 생겼네".
    case recent
    /// "전체" 탭 제거 후 기본 홈 탭 - 어떤 사용자 카테고리에도 속하지 않은(기본/미분류) 메모 모음.
    case basic
    /// 카테고리 기능이 꺼져 있을 때의 단일 "모든 메모" 페이지 전용. 탭 바에는 노출되지 않음.
    case all
    case favorites
    case builtIn(BuiltInCategory)
    case custom(String)

    var displayName: String {
        switch self {
        case .recent:    return NSLocalizedString("최근", comment: "Recent")
        case .basic:     return NSLocalizedString("기본", comment: "Category tab: default/basic")
        case .all:       return NSLocalizedString("전체", comment: "Category tab: all")
        case .favorites: return NSLocalizedString("즐겨찾기", comment: "Category tab: favorites")
        case .builtIn(let b): return b.displayName
        case .custom(let name): return name
        }
    }

    /// UserDefaults 저장용 안정 키 (마지막 본 탭 복원).
    var storageKey: String {
        switch self {
        case .recent:           return "__recent__"
        case .basic:            return "__basic__"
        case .all:              return "__all__"
        case .favorites:        return "__favorites__"
        case .builtIn(let b):   return "builtin:" + b.rawValue
        case .custom(let name): return "custom:" + name
        }
    }

    init?(storageKey: String) {
        switch storageKey {
        case "__recent__":    self = .recent
        case "__basic__":     self = .basic
        case "__all__":       self = .all
        case "__favorites__": self = .favorites
        default:
            let builtInPrefix = "builtin:"
            if storageKey.hasPrefix(builtInPrefix),
               let b = BuiltInCategory(rawValue: String(storageKey.dropFirst(builtInPrefix.count))) {
                self = .builtIn(b)
                return
            }
            let prefix = "custom:"
            guard storageKey.hasPrefix(prefix) else { return nil }
            let name = String(storageKey.dropFirst(prefix.count))
            guard !name.isEmpty else { return nil }
            self = .custom(name)
        }
    }

    var icon: String {
        switch self {
        case .recent:    return AppSymbol.clockArrowCirclepath
        case .basic:     return "tray.full.fill"
        case .all:       return "square.grid.2x2"
        case .favorites: return "heart.fill"
        case .builtIn(let b): return b.icon
        case .custom:    return "folder.fill"
        }
    }

    /// 칩에 삭제(x) 버튼을 숨길지 - 사용자 정의(custom)만 칩에서 삭제 가능.
    /// 기본 제공 카테고리는 카테고리 관리 화면의 토글로 끈다.
    var isBuiltIn: Bool {
        if case .custom = self { return false }
        return true
    }
}

// MARK: - ClipKeyboardListViewModel

@MainActor
final class ClipKeyboardListViewModel: ObservableObject {

    // MARK: - Data State

    @Published var memos: [Memo] = [] { didSet { invalidateTabCache() } }
    /// 디스크에서 한 번이라도 읽어 왔는가.
    ///
    /// ⚠️ `memos.isEmpty` 를 "단축어가 없는 사람"으로 읽으면 안 된다. 화면이 뜨고
    ///    읽어 오기 전까지는 누구나 비어 있어서, 그 창에 뜨는 안내는 **모든 사람에게**
    ///    한 번씩 번쩍였다 사라진다(그러면서 아래 목록을 밀어 내린다).
    @Published private(set) var hasLoadedMemos = false
    @Published var loadedData: [Memo] = [] { didSet { invalidateTabCache() } }

    /// ⚠️ **첫 화면이 그려지기 전에** 단축어를 읽어 둔다.
    ///
    /// 예전에는 목록의 `.task` 에서 처음 읽었다. 그러면 첫 몇 프레임은 빈 페이지(스크롤뷰 없음)가
    /// 그려지고, 읽고 나서야 격자(스크롤뷰)로 갈렸다. 네비게이션 바가 **새로 생긴 스크롤뷰**를
    /// 잡으면서 큰 제목이 접혔다 펼쳐졌고, 그 사이 카드가 통째로 위로 튀었다가 아래로
    /// 미끄러져 내려왔다. 앱을 켤 때마다 보이던 "단축어가 위에서 내려오는" 움직임이 이것이다(실측).
    ///
    /// 필터를 먼저 읽는 순서는 화면의 onAppear(필터) → task(단축어) 와 같게 맞춘 것이다.
    /// `.task` 의 다시 읽기는 그대로 둔다 - 탭을 오갈 때 새로 읽는 길이다.
    init() {
        loadSavedFilter()
        loadMemos()
    }

    // MARK: - Search & Filter

    @Published var searchQueryString = "" { didSet { invalidateTabCache() } }
    @Published var selectedTypeFilter: ClipboardItemType?
    @Published var showFavoritesFilter: Bool = false

    // MARK: - Reorder (수동 순서 바꾸기)

    /// 그리드 흔들기/드래그 재정렬 모드 여부.
    @Published var isReorderMode: Bool = false
    /// 재정렬 모드에서 드래그로 실시간 바뀌는 작업용 목록.
    /// 카테고리 기능이 켜져 있으면 현재 탭의 메모만, 아니면 전체 한 벌.
    @Published var reorderList: [Memo] = []

    private let manualOrderKey = DefaultsKey.memoManualOrderV1
    private let manualOrderActiveKey = DefaultsKey.memoManualOrderActiveV1

    /// 사용자가 수동 순서를 한 번이라도 지정했는지. true면 sortMemos가 수동 순서를 따른다
    /// (즐겨찾기 맨 위 고정 해제 - 사용자가 둔 순서 그대로).
    private var manualOrderActive: Bool {
        AppGroup.defaults?.bool(forKey: manualOrderActiveKey) ?? false
    }

    /// 저장된 수동 순서(메모 id 배열).
    private var manualOrder: [UUID] {
        let raw = AppGroup.defaults?.stringArray(forKey: manualOrderKey) ?? []
        return raw.compactMap { UUID(uuidString: $0) }
    }

    /// 재정렬 모드 진입 - 카테고리 기능이 켜져 있으면 현재 탭의 메모만,
    /// 아니면 전체 목록을 작업용 목록으로 복제. (메모가 많아도 지금 보는 카테고리만 재정렬)
    func enterReorderMode() {
        reorderList = scopedMemosForCurrentTab()
        withAnimation(.easeInOut(duration: 0.25)) { isReorderMode = true }
    }

    /// 지금 탭이 품은 메모. 카테고리 기능이 꺼져 있으면 탭 개념 자체가 없으므로 전체.
    ///
    /// 순서 바꾸기와 여러 개 고르기가 **같은 범위**를 쓴다. 두 모드가 다른 기준으로 모으면
    /// "여기서는 보이는데 저기서는 없는" 메모가 생긴다.
    func scopedMemosForCurrentTab() -> [Memo] {
        // '최근' 에는 단축어가 없다. 기능이 꺼진 사람도 '최근' 에 서 있으면 아무것도 고르지 않는다.
        if displayedCategoryTab == .recent { return [] }
        return CategoryStore.shared.isFeatureEnabled
            ? reorderScopeMemos(for: selectedCategoryTab)
            : loadedData
    }

    /// 탭 하나가 품은 메모 - 탭 기준으로만 모은다(검색·타입 필터는 무시해 탭의 모든 메모를 포함).
    /// loadedData가 이미 표시 순서(sortMemos)라 부분집합도 화면과 같은 순서로 나온다.
    func reorderScopeMemos(for tab: CategoryTab) -> [Memo] {
        switch tab {
        case .recent:
            return []
        case .all:
            return loadedData
        case .basic:
            // 기준은 `basicBucketMemos` 와 같아야 한다 - 화면에는 있는데 재정렬 목록에는 없으면
            // 그 메모는 순서를 바꿀 방법이 없다.
            let visible = visibleCustomCategories
            return loadedData.filter {
                CategoryBucketRule.belongsToBasicBucket(category: $0.category,
                                                        visibleCustomCategories: visible)
            }
        case .favorites:
            return loadedData.filter { $0.isFavorite }
        case .builtIn(let b):
            return loadedData.filter { b.matches($0) }
        case .custom(let name):
            return loadedData.filter { $0.category == name }
        }
    }

    /// 재정렬 화면 안내용 현재 카테고리 탭 이름. 카테고리 기능이 꺼져 있으면 nil(전체 재정렬).
    var reorderScopeName: String? {
        CategoryStore.shared.isFeatureEnabled ? selectedCategoryTab.displayName : nil
    }

    /// 재정렬 모드 종료 - 현재 순서를 영구 저장하고 닫는다.
    func exitReorderMode() {
        commitReorder()
        withAnimation(.easeInOut(duration: 0.25)) { isReorderMode = false }
    }

    /// reorderList 순서를 디스크/UserDefaults에 영구 저장. 이후 sortMemos가 이 순서를 따른다.
    /// 현재 탭의 메모만 재정렬한 경우, 전체 순서에서 그 메모들이 차지하던 슬롯만 새 순서로
    /// 치환한다 - 다른 카테고리 메모의 상대 순서는 그대로 유지.
    func commitReorder() {
        guard !reorderList.isEmpty else { return }
        let subsetIds = Set(reorderList.map(\.id))
        var newOrder = reorderList.makeIterator()
        var merged: [Memo] = []
        merged.reserveCapacity(loadedData.count)
        for memo in loadedData {
            if subsetIds.contains(memo.id) {
                if let next = newOrder.next() { merged.append(next) }
            } else {
                merged.append(memo)
            }
        }
        // 방어: loadedData에 없던 재정렬 항목이 남으면 뒤에 덧붙인다(유실 방지).
        while let leftover = newOrder.next() { merged.append(leftover) }

        let ud = AppGroup.defaults
        ud?.set(merged.map { $0.id.uuidString }, forKey: manualOrderKey)
        ud?.set(true, forKey: manualOrderActiveKey)
        loadedData = merged
        do {
            try MemoStore.shared.save(memos: loadedData, type: .memo)
            print("✅ [commitReorder] 수동 순서 저장, 재정렬 \(reorderList.count)개 / 전체 \(loadedData.count)개")
        } catch {
            print("❌ [commitReorder] 저장 실패: \(error)")
        }
        applyFilters()
    }

    // MARK: - Bulk Selection (여러 개 고르기)

    /// 여러 개 고르기 모드 여부.
    ///
    /// 왜 생겼나: 사용자 피드백.
    ///
    ///   a capacity to select multiple snippets (really cool would be to be able to
    ///   switch to select mode by means of 2 finger tap or something like that),
    ///   so that we can send multiple to a folder/category or delete them.
    ///
    /// 하나씩 꾹 눌러 지우는 길밖에 없었다. 열 개를 지우려면 같은 동작을 열 번 한다.
    @Published var isSelectionMode: Bool = false

    /// 지금 고른 것들. 화면이 아니라 **id** 를 쥔다 - 옮기거나 지운 뒤 메모 값이 바뀌어도
    /// 고른 표시가 흐트러지지 않는다.
    @Published var selectedMemoIDs: Set<UUID> = []

    /// 고를 수 있는 범위(현재 탭). 지우는 동안 목록이 발밑에서 바뀌지 않도록 찍어 둔 판이다.
    @Published var selectionList: [Memo] = []

    /// 여러 개 고르기 시작. 두 손가락 탭이나 꾹 누르기 판에서 들어온다.
    /// - Parameter preselect: 꾹 눌러 들어왔을 때 그 카드를 미리 골라 둔다
    ///   (누른 것이 안 골라진 채로 열리면 왜 눌렀는지가 사라진다).
    func enterSelectionMode(preselect: UUID? = nil) {
        selectionList = scopedMemosForCurrentTab()
        selectedMemoIDs = []
        if let preselect, selectionList.contains(where: { $0.id == preselect }) {
            selectedMemoIDs.insert(preselect)
        }
        withAnimation(.easeInOut(duration: 0.25)) { isSelectionMode = true }
    }

    func exitSelectionMode() {
        withAnimation(.easeInOut(duration: 0.25)) { isSelectionMode = false }
        selectedMemoIDs = []
        selectionList = []
    }

    func toggleSelection(_ id: UUID) {
        if selectedMemoIDs.contains(id) {
            selectedMemoIDs.remove(id)
        } else {
            selectedMemoIDs.insert(id)
        }
    }

    var selectedCount: Int { selectedMemoIDs.count }

    /// 범위에 있는 것을 **모두** 골랐는가. 빈 범위는 "모두 고름"이 아니다
    /// (빈 화면에서 전체 해제 버튼이 서 있으면 누를 것이 없다).
    var isAllSelectedInScope: Bool {
        !selectionList.isEmpty && selectedMemoIDs.count >= selectionList.count
    }

    func selectAllInScope() {
        selectedMemoIDs = Set(selectionList.map(\.id))
    }

    func deselectAll() {
        selectedMemoIDs = []
    }

    /// 고른 것들 - 화면에 보이던 순서 그대로.
    var selectedMemos: [Memo] {
        selectionList.filter { selectedMemoIDs.contains($0.id) }
    }

    /// 고른 것을 한꺼번에 지운다.
    ///
    /// ⚠️ 저장이 실패하면 **메모리를 되돌린다.** 한 개 지우기(`deleteMemo`)와 같은 약속인데,
    ///    여기서는 걸린 것이 여러 개라 되돌리지 않으면 화면에서만 사라진 메모가 무더기로 남는다.
    /// - Returns: 실제로 지운 개수. 실패하면 0.
    @discardableResult
    func deleteSelectedMemos() -> Int {
        let ids = selectedMemoIDs
        guard !ids.isEmpty else { return 0 }
        let backup = loadedData
        loadedData.removeAll { ids.contains($0.id) }
        let removed = backup.count - loadedData.count

        do {
            try MemoStore.shared.save(memos: loadedData, type: .memo)
            applyFilters()
            selectedMemoIDs = []
            selectionList.removeAll { ids.contains($0.id) }
            print("✅ [deleteSelectedMemos] \(removed)개 삭제")
            return removed
        } catch {
            print("❌ [ClipKeyboardListViewModel.deleteSelectedMemos] 삭제 저장 실패: \(error)")
            loadedData = backup
            applyFilters()
            showPlainToast(NSLocalizedString("삭제하지 못했습니다", comment: "Delete failed toast"))
            return 0
        }
    }

    /// 고른 것을 한꺼번에 다른 카테고리로 보낸다.
    ///
    /// 이미 그 카테고리에 있는 것은 세지 않는다 - "3개를 옮겼어요"라고 해 놓고 실제로는
    /// 하나도 안 움직였으면 그 말이 거짓이 된다.
    /// - Returns: 실제로 옮긴 개수. 실패하면 0.
    @discardableResult
    func moveSelectedMemos(toCategory category: String) -> Int {
        let ids = selectedMemoIDs
        guard !ids.isEmpty else { return 0 }
        let backup = loadedData
        var moved = 0
        for index in loadedData.indices where ids.contains(loadedData[index].id) {
            guard loadedData[index].category != category else { continue }
            loadedData[index].category = category
            moved += 1
        }
        guard moved > 0 else { return 0 }

        do {
            try MemoStore.shared.save(memos: loadedData, type: .memo)
            applyFilters()
            // 찍어 둔 판도 같이 갱신 - 옮긴 뒤에도 이 화면에 남아 이어서 고를 수 있다.
            for index in selectionList.indices where ids.contains(selectionList[index].id) {
                selectionList[index].category = category
            }
            print("✅ [moveSelectedMemos] \(moved)개를 '\(category)'로 이동")
            return moved
        } catch {
            print("❌ [ClipKeyboardListViewModel.moveSelectedMemos] 이동 저장 실패: \(error)")
            loadedData = backup
            applyFilters()
            showPlainToast(NSLocalizedString("변경 사항을 저장하지 못했습니다", comment: "Save failed toast"))
            return 0
        }
    }

    // MARK: - Category Tabs

    @Published var selectedCategoryTab: CategoryTab = .basic
    /// 카테고리 고르기 시트(`CategoryHomeView`)가 떠 있는가.
    /// 목록은 늘 카테고리 한 장을 보이고, 제목 옆 아래 화살표를 누르면 이 시트가 뜬다.
    /// (5.1.21 에서는 이 화면이 목록 위 단계의 홈이었다. 들어가고 나오기가 번거롭다는 판단으로 시트로 내렸다.)
    @Published var isCategoryPickerShown = false
    @Published var customCategories: [String] = [] { didSet { invalidateTabCache() } }
    /// 탭 바에서 숨길 카테고리 이름 집합. 즐겨찾기는 "__favorites__" 키 사용.
    @Published var hiddenCategoryTabs: Set<String> = [] { didSet { invalidateTabCache() } }
    /// 사용자가 카테고리 관리에서 켠 기본 제공 카테고리(타입별 모아보기). allCases 순서 유지.
    @Published var enabledBuiltInCategories: [BuiltInCategory] = [] { didSet { invalidateTabCache() } }

    // MARK: - 탭 · 페이지 캐시

    /// 탭 줄과 페이지마다의 단축어. 목록 · 검색어 · 갈래 설정이 바뀔 때만 다시 만든다.
    ///
    /// ⚠️ 목록 화면은 한 번 그릴 때 `allCategoryTabs` 를 네 번 넘게 부르고(매번 단축어 전부로
    ///    집합을 만들고 두 번 훑는다), 페이지를 미리 다 만들면서 페이지마다 `memos(for:)` 로
    ///    단축어 전부를 걸렀다. 카드 하나를 눌러도 화면 전체가 다시 계산되므로 그때마다 반복됐다.
    private var cachedTabs: [CategoryTab]?
    /// 이번 실행에 목록에서 **방금 만든** 카테고리. 비어 있어도 페이지로 선다.
    ///
    /// 왜: 사용자 카테고리는 단축어가 있어야 페이지가 선다(아래 `computeAllCategoryTabs`).
    /// 그래서 페이지 끝에서 새 카테고리를 만들면 저장은 됐는데 아무 페이지도 생기지 않아,
    /// 만들기가 안 되는 것처럼 보였다(2026-11 사용자). 만든 자리에서는 그 페이지로 데려간다.
    /// 다음 실행부터는 다른 빈 카테고리와 같은 규칙을 따른다.
    private var justCreatedCategories: Set<String> = []
    private var cachedPageMemos: [CategoryTab: [Memo]] = [:]

    private func invalidateTabCache() {
        cachedTabs = nil
        cachedPageMemos.removeAll(keepingCapacity: true)
    }

    /// 페이저에 서는 페이지들. '최근' 이 켜져 있으면 **늘 맨 앞**이다(키보드 `tabKeys` 와 같은 규칙).
    ///
    /// 카테고리 기능이 꺼진 사람은 갈래 페이지 대신 '전체' 한 장이다. 그래도 '최근' 은 선다.
    /// ⚠️ '최근' 은 캐시 바깥에서 붙인다. 설정은 키보드 레이아웃 화면에서 바뀌고, 그때 목록의
    ///    캐시를 비울 길이 없다. 값 하나 읽는 것이라 매번 읽어도 싸다.
    var allCategoryTabs: [CategoryTab] {
        let pages: [CategoryTab]
        if !CategoryStore.shared.isFeatureEnabled {
            pages = [.all]
        } else if let cachedTabs {
            pages = cachedTabs
        } else {
            pages = computeAllCategoryTabs()
            cachedTabs = pages
        }
        return showsRecentTab ? [.recent] + pages : pages
    }

    /// '최근' 페이지를 세우는가. 키보드 '최근' 탭과 **같은 설정 하나**를 본다.
    var showsRecentTab: Bool {
        KeyboardPrefs.showRecentClipsTab.value()
    }

    /// 지금 보이는 페이지. 고른 탭이 접혔으면 갈 자리(`landingTab`)다.
    var displayedCategoryTab: CategoryTab {
        let tabs = allCategoryTabs
        return tabs.contains(selectedCategoryTab) ? selectedCategoryTab : landingTab(in: tabs)
    }

    /// 오른쪽 위 + 로 만드는 단축어가 들어갈 칸. 지금 보는 페이지가 사용자 카테고리면 그 이름, 아니면 "".
    ///
    /// ⚠️ 사용자 신고: 카테고리 페이지의 + 로 만들었는데 기본으로 간다. 툴바 + 가 둘(단순 · 메뉴)인데
    ///    단순한 쪽만 칸을 비웠다. 두 + 가 어긋나지 않게 이 값 하나를 함께 읽는다.
    var newSnippetCategory: String {
        if case .custom(let name) = displayedCategoryTab { return name }
        return ""
    }

    /// 고른 탭이 없을 때 설 자리. **'최근' 은 고르지 않는다.**
    ///
    /// '최근' 이 맨 앞이라 그냥 첫 장으로 보내면, 기능을 끈 사람이나 즐겨찾기 페이지가 접힌 사람이
    /// 단축어 대신 복사 기록 앞에 선다. 거기는 손으로 넘겨 가는 곳이다.
    func landingTab(in tabs: [CategoryTab]) -> CategoryTab {
        tabs.first(where: { $0 != .recent }) ?? tabs.first ?? .basic
    }

    private func computeAllCategoryTabs() -> [CategoryTab] {
        var tabs: [CategoryTab] = []

        // 즐겨찾기: 별이 하나라도 달렸을 때만. 아무것도 없는 페이지를 한 장 끼워 두지 않는다.
        if CategoryBucketRule.showsFavoritesTab(favoriteCount: unfilteredFavoriteCount,
                                                hidden: hiddenCategoryTabs) {
            tabs.append(.favorites)
        }
        // 기본 제공 카테고리(켠 것만). 타입 기준이라 사용자가 켠 것은 비어 있어도 세운다.
        for b in enabledBuiltInCategories {
            tabs.append(.builtIn(b))
        }
        // 사용자 카테고리는 숨기지 않았고 **단축어가 하나라도 있는** 것만 세운다(키보드와 같은 규칙).
        // 예전엔 비어도 세웠다. 그러자 단축어를 다른 곳으로 옮긴 카테고리, 다른 기기에서 넘어온
        // 카테고리가 빈 페이지로 줄줄이 서서, 옆으로 넘기다 빈 화면을 계속 만났다.
        // 빈 카테고리는 카테고리 관리에 그대로 있고, 새 단축어를 만들 때 고를 수 있다.
        //
        // ⚠️ 예외: 앱이 기본으로 깔아 준 카테고리는 비어도 선다. 그 빈 페이지의 "여기에 추가"
        //    카드가 카테고리를 쓰는 입구다(`CategoryStore.defaultCategoriesKey`).
        let usedCategories = Set(loadedData.map(\.category))
            .union(CategoryStore.defaultCategories)
            .union(justCreatedCategories)
        for cat in customCategories where !hiddenCategoryTabs.contains(cat) && usedCategories.contains(cat) {
            tabs.append(.custom(cat))
        }

        // 기본은 **맨 앞**이지만, 받은 것이 없으면 쉰다. 다른 탭이 하나도 없으면 비어도 선다.
        if CategoryBucketRule.showsBasicTab(basicCount: unfilteredBasicBucketCount,
                                            otherTabCount: tabs.count) {
            tabs.insert(.basic, at: 0)
        }
        return tabs
    }

    /// 탭을 세울지 정할 때 쓰는 **거르지 않은** 즐겨찾기 수.
    ///
    /// ⚠️ `memos` 가 아니라 `loadedData` 다. 검색어를 치는 동안 탭이 사라졌다 나타나면
    ///    손가락 아래에서 페이지가 미끄러진다.
    private var unfilteredFavoriteCount: Int {
        loadedData.reduce(0) { $0 + ($1.isFavorite ? 1 : 0) }
    }

    /// 탭을 세울지 정할 때 쓰는 **거르지 않은** 기본 칸 수. 위와 같은 이유로 `loadedData` 기준이다.
    private var unfilteredBasicBucketCount: Int {
        let visible = visibleCustomCategories
        return loadedData.reduce(0) {
            $0 + (CategoryBucketRule.belongsToBasicBucket(category: $1.category,
                                                          visibleCustomCategories: visible) ? 1 : 0)
        }
    }

    /// 서 있던 탭이 접혔으면 옆 자리로 옮긴다.
    ///
    /// 마지막 즐겨찾기를 지우거나 마지막 단축어를 카테고리로 옮기면 그 탭이 접힌다.
    /// 그때 고른 탭을 그대로 두면 **어느 탭도 아닌 자리**에 서서 빈 화면만 보인다.
    func normalizeSelectedCategoryTabIfNeeded() {
        let tabs = allCategoryTabs
        guard !tabs.isEmpty, !tabs.contains(selectedCategoryTab) else { return }
        let landing = landingTab(in: tabs)
        selectedCategoryTab = landing
        UserDefaults.standard.set(landing.storageKey, forKey: Self.selectedCategoryTabKey)
        print("↔️ [CategoryTab] 서 있던 탭이 접혀 '\(landing.displayName)' 으로 옮김")
    }

    /// 갈래를 고른다.
    ///
    /// - Parameter animated: 화면을 애니메이션으로 옮길지. **손으로 넘긴 경우에는 끈다.**
    ///
    /// ⚠️ 페이저가 스스로 넘긴 것을 여기서 또 애니메이션하면 안 된다.
    ///    손가락이 이미 페이지를 끌어다 놓았는데, 그 뒤 `withAnimation` 으로 상태를 바꾸면
    ///    SwiftUI 가 **한 번 더** 전이를 건다. 그 전이가 카드들을 배경 쪽으로 흐렸다가
    ///    돌려놓아서, 카테고리를 바꿀 때마다 화면이 번쩍이는 것으로 보였다.
    ///
    ///    녹화(60fps)로 잰 값: 페이지가 멎은 뒤 프레임 105~117, 즉 **13프레임 = 0.217초**
    ///    동안 카드가 옅어졌다 돌아왔다. 아래 `0.22` 와 같은 길이다.
    ///    그 사이 배경색은 전혀 변하지 않았다(카드만 흐려졌다는 뜻이다).
    ///
    ///    탭 바에서 눌러 건너뛸 때는 옮기는 연출이 필요하므로 그때만 켠다.
    /// 그 카테고리를 보인다. 고르기 시트의 칸을 눌렀을 때, 그리고 앱이 "여기를 보라" 고 데려갈 때
    /// (저장한 단축어 보여 주기 · 새 카테고리 만들기) 모두 이 문을 지난다. 시트가 떠 있으면 닫는다.
    func selectCategoryTab(_ tab: CategoryTab, animated: Bool = true) {
        if animated {
            withAnimation(.easeInOut(duration: 0.22)) {
                selectedCategoryTab = tab
            }
        } else {
            selectedCategoryTab = tab
        }
        isCategoryPickerShown = false
        // 마지막 본 탭 기억 - 다음 실행 시 이 화면에서 시작.
        UserDefaults.standard.set(tab.storageKey, forKey: Self.selectedCategoryTabKey)
    }

    /// 방금 저장한 단축어가 **보이는 자리로** 옮겨 간다.
    ///
    /// 왜 필요한가: 사용자 피드백.
    ///
    /// > 한 개 저장하면 저장한 위치의 카테고리, 저장된 거 바로 보이는 위치로 도달하게
    /// > 해주세요. 순간 길 헤매요.
    ///
    /// 기본 탭에서 '업무'를 골라 저장하면, 저장은 됐는데 화면은 기본에 남아 있어서
    /// **만든 것이 어디로 갔는지 안 보인다.** 사라진 것처럼 보이는 것이 제일 나쁘다.
    ///
    /// ⚠️ 지금 탭에서 이미 보이면 **아무것도 하지 않는다.** 카테고리 탭에서 + 로
    ///    만든 흔한 경우가 여기다. 잘 보이는데 화면을 또 옮기면 그게 길을 헤매게 한다.
    func revealSavedMemo(id: UUID) {
        guard let saved = memos.first(where: { $0.id == id }) else { return }
        if memos(for: selectedCategoryTab).contains(where: { $0.id == id }) { return }

        func contains(_ tab: CategoryTab) -> Bool {
            memos(for: tab).contains { $0.id == id }
        }

        // ⚠️ **고른 카테고리를 먼저 본다.** `allCategoryTabs` 순서대로 찾으면 즐겨찾기·
        //    템플릿 탭이 앞에 있어서, '업무'를 골라 저장한 즐겨찾기가 즐겨찾기 탭으로
        //    끌려간다. 보이기는 하지만 **사람이 고른 자리가 아니다.**
        let chosen = CategoryTab.custom(saved.category)
        if allCategoryTabs.contains(chosen), contains(chosen) {
            selectCategoryTab(chosen)
            return
        }
        guard let destination = allCategoryTabs.first(where: contains) else { return }
        selectCategoryTab(destination)
    }

    private static let selectedCategoryTabKey = "selectedCategoryTab_v1"
    private var didRestoreCategoryTab = false

    /// 앱 시작 시 1회 - 마지막에 보던 카테고리 탭을 복원한다.
    /// 카테고리 기능이 켜져 있고, 저장된 탭이 지금도 노출 가능한 경우에만 적용
    /// (삭제·숨김된 카테고리거나 기능이 꺼져 있으면 전체에서 시작).
    func restoreSelectedCategoryTabIfNeeded() {
        guard !didRestoreCategoryTab else { return }
        didRestoreCategoryTab = true

        guard CategoryStore.shared.isFeatureEnabled,
              let raw = UserDefaults.standard.string(forKey: Self.selectedCategoryTabKey),
              let saved = CategoryTab(storageKey: raw),
              saved != .basic else { return }

        loadCustomCategories()
        if allCategoryTabs.contains(saved) {
            selectedCategoryTab = saved
            print("↩️ [restoreSelectedCategoryTab] 마지막 탭 복원: \(saved.storageKey)")
        }
    }

    /// 지금 탭 바에 **실제로 서 있는** 사용자 카테고리.
    ///
    /// ⚠️ `customCategories` 와 다르다. 저쪽은 만들어 둔 것 전부고, 이쪽은 갈 수 있는 것만이다.
    ///    기본 버킷의 기준은 반드시 이쪽이어야 한다(`CategoryBucketRule` 참고).
    var visibleCustomCategories: Set<String> {
        CategoryBucketRule.visibleCategories(all: customCategories, hidden: hiddenCategoryTabs)
    }

    /// "기본" 탭에 모이는 메모 - **갈 수 있는 어떤 카테고리 탭에도 속하지 않은** 모든 메모.
    /// (category == "기본", 빈값, 삭제된 카테고리의 고아 메모, 그리고 탭을 숨긴 카테고리의
    /// 메모까지 catch-all로 포함해 "전체" 탭이 사라져도 어떤 메모도 화면에서 누락되지 않게 한다.)
    /// 검색·타입 필터가 반영된 `memos` 기준이라 다른 탭과 동작이 일관된다.
    ///
    /// ⚠️ 판정은 `CategoryBucketRule` 한 곳에서만 한다 - 키보드도 같은 함수를 부른다.
    ///    이 규칙이 두 벌로 갈라져 있던 동안 양쪽 다 같은 구멍을 갖고 있었다.
    var basicBucketMemos: [Memo] {
        let visible = visibleCustomCategories
        return memos.filter {
            CategoryBucketRule.belongsToBasicBucket(category: $0.category,
                                                    visibleCustomCategories: visible)
        }
    }

    func memos(for tab: CategoryTab) -> [Memo] {
        if let cached = cachedPageMemos[tab] { return cached }
        let result = computeMemos(for: tab)
        cachedPageMemos[tab] = result
        return result
    }

    private func computeMemos(for tab: CategoryTab) -> [Memo] {
        switch tab {
        case .recent:
            return []
        case .basic:
            return basicBucketMemos
        case .all:
            return memos
        case .favorites:
            // 타입 필터와 무관하게 전체 데이터에서 즐겨찾기 추출.
            // 타입 필터가 켜져 있어도 즐겨찾기한 메모는 항상 표시.
            let base = searchQueryString.isEmpty ? loadedData : loadedData.filter {
                $0.title.localizedStandardContains(searchQueryString)
            }
            return base.filter { $0.isFavorite }
        case .builtIn(let b):
            // 기본 제공 카테고리 - 메모 타입 기준으로 필터. 검색은 그대로 적용.
            let base = searchQueryString.isEmpty ? loadedData : loadedData.filter {
                $0.title.localizedStandardContains(searchQueryString)
            }
            return base.filter { b.matches($0) }
        case .custom(let name):
            // 마찬가지로 타입 필터 무관하게 카테고리 기반으로만 필터.
            let base = searchQueryString.isEmpty ? loadedData : loadedData.filter {
                $0.title.localizedStandardContains(searchQueryString)
            }
            return base.filter { $0.category == name }
        }
    }

    func addCustomCategory(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !customCategories.contains(trimmed) else { return }
        // 기본·즐겨찾기 탭과 같은 이름이면 새로 만들지 않고 그 탭으로 데려간다.
        // 만들면 탭 바에 같은 이름이 둘 선다(`CategoryBucketRule.isReservedName`).
        guard !CategoryBucketRule.isReservedName(trimmed) else {
            selectedCategoryTab = .basic
            return
        }
        // 카테고리 목록의 주인은 `CategoryStore` 하나다. 여기서 App Group 에 바로 쓰면 그 저장소가
        // 들고 있는 목록이 낡아, 다음 화면(새 단축어)이 이 카테고리를 모른다.
        CategoryStore.shared.reload()
        guard CategoryStore.shared.add(trimmed) else { return }
        justCreatedCategories.insert(trimmed)
        loadCustomCategories()
        invalidateTabCache()
        selectCategoryTab(.custom(trimmed))
    }

    func deleteCustomCategory(_ name: String) {
        customCategories.removeAll { $0 == name }
        CategoryStore.forgetDefault(name)
        if case .custom(let cur) = selectedCategoryTab, cur == name {
            selectedCategoryTab = .basic
        }
        saveCustomCategories()
    }

    // MARK: - Smart Category Suggestion

    /// 제안을 띄울 최소 메모 수.
    static let categorySuggestionThreshold = 3

    /// 메모를 보고 만들 만한 카테고리를 제안한다.
    /// 자동 분류로 `category` 값은 이미 붙어 있으나 아직 사용자 카테고리 목록엔 없는 그룹 중
    /// 가장 큰 것을 고른다(임계치 이상). 메모는 이미 그 값을 가지므로 카테고리를 추가하기만
    /// 하면 곧바로 해당 탭에 모인다. (저장값은 rawValue, 표시는 호출부에서 현지화)
    var suggestedCategory: (name: String, count: Int)? {
        let excluded: Set<String> = ["기본", "텍스트", "이미지", ""]
        var counts: [String: Int] = [:]
        for memo in loadedData {
            let c = memo.category
            guard !excluded.contains(c), !customCategories.contains(c) else { continue }
            counts[c, default: 0] += 1
        }
        guard let best = counts.max(by: { $0.value < $1.value }),
              best.value >= Self.categorySuggestionThreshold else { return nil }
        return (best.key, best.value)
    }

    /// 제안 수락 - 카테고리를 추가하고 해당 탭으로 이동.
    /// 메모는 이미 분류돼 있어 추가 즉시 그 탭에 모인다.
    func acceptSuggestedCategory(_ name: String) {
        addCustomCategory(name)
        selectCategoryTab(.custom(name))
    }

    func moveMemo(_ memo: Memo, toCategory category: String) {
        guard let idx = loadedData.firstIndex(where: { $0.id == memo.id }) else { return }
        loadedData[idx].category = category
        do {
            try MemoStore.shared.save(memos: loadedData, type: .memo)
            applyFilters()
        } catch {
            print("❌ [moveMemo] 저장 실패: \(error)")
        }
    }

    func loadCustomCategories() {
        let ud = AppGroup.defaults
        // 카테고리는 기본 제공하지 않음 - 사용자가 직접 만든 목록만 로드.
        customCategories = CategoryBucketRule.usableCategories(
            ud?.stringArray(forKey: DefaultsKey.userDefinedCategoriesV1) ?? [])
        let hidden = ud?.stringArray(forKey: DefaultsKey.hiddenCategoryTabsV1) ?? []
        hiddenCategoryTabs = Set(hidden)
        // 기본 제공 카테고리 - allCases 순서를 유지해 탭 순서가 항상 일정하게.
        let enabledRaw = Set(ud?.stringArray(forKey: DefaultsKey.enabledBuiltInCategoriesV1) ?? [])
        enabledBuiltInCategories = BuiltInCategory.allCases.filter { enabledRaw.contains($0.rawValue) }
        // 관리 화면에서 끈 카테고리가 현재 선택 탭이면 전체로 되돌린다(빈 탭에 머무는 것 방지).
        if !allCategoryTabs.contains(selectedCategoryTab) {
            selectedCategoryTab = .basic
        }
    }

    func saveCustomCategories() {
        AppGroup.defaults?
            .set(customCategories, forKey: DefaultsKey.userDefinedCategoriesV1)
        // 같은 목록을 들고 있는 `CategoryStore` 도 맞춘다 - 안 하면 새 단축어 화면이 낡은 목록을 본다.
        CategoryStore.shared.reload()
        CategorySnapshotStore.notifyChanged()
    }

    // MARK: - Clipboard Capture State

    @Published var keyword: String = ""
    @Published var value: String = ""
    @Published var clipboardDetectedType: ClipboardItemType = .text
    @Published var clipboardConfidence: Double = 0.0
    /// 방금 복사한 글을 최근 7일 안에 몇 번 복사했나(`RepeatCopyLedger`). 2 이상이면 카드가 짚어 준다.
    @Published var clipboardRepeatCopies: Int = 0

    /// 상단 인라인 캡처 카드 노출 여부. onAppear에서 새 클립보드 감지 시 true.
    /// 바뀔 때마다 키보드 탭의 무대에도 알린다(`FreshClipboardOffer`).
    @Published var hasFreshClipboard: Bool = false {
        didSet { FreshClipboardOffer.shared.update(from: self) }
    }

    #if os(iOS)
    /// 기간이 지난 단축어를 지울지 묻는 중이면 그 물음(`offerExpiredCleanup`).
    @Published var expiredPrompt: ExpiredPrompt?

    /// 비활성일 때 미뤄 둔 클립보드 확인. 활성이 되면 한 번 돌고 지운다(`checkFreshClipboard`).
    private var pendingActiveClipboardCheck: NSObjectProtocol?
    #endif

    /// 마지막으로 읽은 클립보드 글과 그때의 복사 번호. + 를 눌렀을 때 다시 읽지 않고 이것을 쓴다
    /// (다시 읽으면 iOS 붙여넣기 허용 창이 한 번 더 뜬다).
    private var lastClipboardRead: (text: String, changeCount: Int)?

    /// 마지막으로 사용자가 "숨기기"한 클립보드 값. 같은 값이 다시 나타나면 재노출하지 않는다.
    private let lastDismissedClipboardKey = "lastDismissedClipboard"

    // MARK: - Sheet Presentation State

    @Published var showTemplateInputSheet: Bool = false
    @Published var showPlaceholderManagementSheet: Bool = false
    @Published var selectedTemplateIdForSheet: UUID?
    @Published var selectedStackIdForSheet: UUID?
    @Published var showAuthAlert: Bool = false

    // MARK: - Template Input

    @Published var templatePlaceholders: [String] = []
    @Published var templateInputs: [String: String] = [:]
    @Published var currentTemplateMemo: Memo?
    /// v4.0.8: attachedTemplate 흐름에서 본 메모 (계좌번호 등). nil이면 일반 템플릿 흐름.
    /// 본 메모 + 입력값 치환된 템플릿을 줄바꿈으로 결합해 출력.
    @Published var attachedTemplateBaseMemo: Memo?

    // MARK: - Toast

    @Published var showToast: Bool = false
    @Published var toastMessage: String = ""

    // MARK: - 첫 붙여넣기 축하

    /// 키보드에서 넣은 횟수를 마지막으로 본 값. 0 에서 처음 오르는 순간에 축하한다.
    private var lastKnownPasteCount: Int = 0

    // MARK: - Private

    private let selectedFilterKey = "selectedTypeFilter"

    // MARK: - onAppear

    func onAppear() {
        print("🎬 [ClipKeyboardListViewModel] onAppear 시작")
        loadSavedFilter()
        loadCustomCategories()
        migrateExistingMemosClassification()

        checkFreshClipboard()
        consumeSharedShortcutNotice()
        lastKnownPasteCount = currentPasteCount
        #if os(iOS)
        // 이미지 단축어에 적힌 날짜(쿠폰 만료 등)를 읽어 알림을 건다. 새로 찾으면 한 줄 알린다.
        ImageDateReminderCenter.shared.onFound = { [weak self] message in self?.showPlainToast(message) }
        ImageDateReminderCenter.shared.start()
        #endif
        offerExpiredCleanup()

        print("✅ [ClipKeyboardListViewModel] onAppear 완료")
    }

    // MARK: - Scene Resume (앱 포그라운드 복귀 시 호출)

    func onSceneResume() {
        reloadIfChangedOutsideApp()
        offerExpiredCleanup()
        consumeSharedShortcutNotice()
        checkFreshClipboard()
        let newCount = currentPasteCount
        if lastKnownPasteCount == 0 && newCount > 0 {
            showCelebrationToast()
            print("🎉 [ViewModel] 첫 붙여넣기 감지, 축하 토스트 표시")
        }
        lastKnownPasteCount = newCount
    }

    private var currentPasteCount: Int {
        AppGroup.defaults?.integer(forKey: DefaultsKey.keyboardPasteCount) ?? 0
    }

    /// 앱 **밖에서**(공유 익스텐션) `memos.data` 가 바뀌었으면 다시 읽는다.
    ///
    /// ⚠️ 이걸 안 하면 밖에서 넣은 단축어가 **조용히 사라진다.** `memos.data` 는 앱이
    ///    통째로 덮어쓰는 파일이라, 낡은 목록을 들고 있다가 아무 편집이나 저장하는 순간
    ///    밖에서 덧붙인 것이 지워진다. 사용자에겐 "공유했는데 없어졌다"로만 보인다.
    ///
    /// 매번 읽지 않고 표식이 바뀐 때만 읽는다 - 앞으로 올 때마다 파일을 훑을 이유는 없다.
    private func reloadIfChangedOutsideApp() {
        let changedAt = AppGroup.defaults?
            .double(forKey: DefaultsKey.memosExternalChangeAt) ?? 0
        guard changedAt > 0 else { return }

        let seenAt = UserDefaults.standard.double(forKey: DefaultsKey.memosExternalChangeSeenAt)
        guard changedAt > seenAt else { return }

        UserDefaults.standard.set(changedAt, forKey: DefaultsKey.memosExternalChangeSeenAt)
        print("🔄 [ViewModel] 앱 밖에서 단축어가 바뀌었다. 다시 읽는다")
        loadMemos()
        loadCustomCategories()
    }

    private func showCelebrationToast() {
        toastMessage = NSLocalizedString("🎉 첫 붙여넣기 완료! 이제 진짜 ClipKeyboard 사용자예요", comment: "First paste celebration toast")
        showToast = true
        #if os(iOS)
        UIAccessibility.post(notification: .announcement, argument: toastMessage)
        #endif
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) { [weak self] in
            self?.showToast = false
        }
    }

    // MARK: - Data Loading

    func loadMemos() {
        do {
            print("📂 [loadMemos] 메모 로드 시작...")
            diagnoseMemoStorage()
            let loadedMemos = try MemoStore.shared.load(type: .memo)
            print("📊 [loadMemos] 로드된 메모 개수: \(loadedMemos.count)")
            let noImageCount = loadedMemos.filter { ($0.imageFileNames.first ?? $0.imageFileName ?? "").isEmpty }.count
            print("🖼️ [loadMemos] 이미지 있는 메모: \(loadedMemos.count - noImageCount)개 / 전체: \(loadedMemos.count)개")
            // "전체" 탭 제거에 따른 정리 - category가 비어 있는(미분류) 메모를 "기본"으로 정규화.
            // 멱등(idempotent)하므로 매 로드마다 수행해도 안전하고, 변경이 있을 때만 저장한다.
            let normalizedMemos = normalizeEmptyCategories(loadedMemos)
            memos = sortMemos(normalizedMemos)
            loadedData = memos
            hasLoadedMemos = true
            print("✅ [loadMemos] 메모 로드 완료")
            applyFilters()
            // 데이터·카테고리가 로드된 뒤 1회 - 마지막 본 탭으로 복원.
            restoreSelectedCategoryTabIfNeeded()
        } catch {
            print("❌ [loadMemos] 메모 로드 실패: \(error.localizedDescription)")
        }
    }

    /// category가 비어 있거나(공백 포함) 없는 메모를 "기본"으로 채운다.
    /// 변경이 발생한 경우에만 디스크에 저장하고, 정규화된 목록을 반환한다.
    private func normalizeEmptyCategories(_ source: [Memo]) -> [Memo] {
        var result = source
        var changedCount = 0
        for i in result.indices
        where result[i].category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            result[i].category = "기본"
            changedCount += 1
        }
        if changedCount > 0 {
            do {
                try MemoStore.shared.save(memos: result, type: .memo)
                print("🔄 [normalizeEmptyCategories] 빈 카테고리 메모 \(changedCount)개를 '기본'으로 정규화")
            } catch {
                print("❌ [normalizeEmptyCategories] 저장 실패: \(error.localizedDescription)")
            }
        }
        return result
    }


    // MARK: - Storage Diagnosis

    /// 저장소 상태를 콘솔에 찍어 보는 **개발용** 점검.
    ///
    /// ⚠️ 릴리즈에서는 통째로 사라진다. 예전에는 조건 없이 살아 있었고
    ///    `loadMemos()` 첫 줄이라 **메모를 저장할 때마다** 메인 스레드에서
    ///    Images 폴더를 전부 열거하고 `memos.data` 를 통째로 읽어 문자열로 바꾼 뒤
    ///    전수 스캔을 두 번 했다. 바로 다음 줄의 `MemoStore.load` 가 같은 파일을
    ///    또 읽으므로 한 번의 로드에 파일을 세 번 읽던 셈이다.
    ///    (측정: Instruments, iPhone15,3 / 5.0.6 / Release)
    private func diagnoseMemoStorage() {
        #if DEBUG
        guard let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: AppGroup.identifier
        ) else {
            print("🔴 [diagnosis] App Group 컨테이너를 찾을 수 없음")
            return
        }

        // 1. Images 폴더에 실제 파일이 있는지 확인
        let imagesDir = containerURL.appendingPathComponent("Images")
        if let files = try? FileManager.default.contentsOfDirectory(atPath: imagesDir.path) {
            print("🖼️ [diagnosis] Images 폴더 파일 수: \(files.count)")
            for f in files.prefix(10) { print("  └ \(f)") }
        } else {
            print("🖼️ [diagnosis] Images 폴더 없음 또는 비어있음")
        }

        // 2. memos.data JSON에 imageFileName 키가 존재하는지 raw 검색
        let memoFile = containerURL.appendingPathComponent(StorageFile.memos)
        if let data = try? Data(contentsOf: memoFile),
           let json = String(data: data, encoding: .utf8) {
            let hasImageField = json.contains("imageFileName")
            let hasImageNamesField = json.contains("imageFileNames")
            print("🖼️ [diagnosis] memos.data 크기: \(data.count) bytes")
            print("🖼️ [diagnosis] JSON에 'imageFileName' 포함: \(hasImageField)")
            print("🖼️ [diagnosis] JSON에 'imageFileNames' 포함: \(hasImageNamesField)")
        } else {
            print("🔴 [diagnosis] memos.data 파일을 읽을 수 없음")
        }
        #endif
    }

    // MARK: - Filter

    func loadSavedFilter() {
        if let savedFilterRawValue = UserDefaults.standard.string(forKey: selectedFilterKey),
           let savedFilter = ClipboardItemType(rawValue: savedFilterRawValue) {
            selectedTypeFilter = savedFilter
            print("📌 [loadSavedFilter] 저장된 필터 로드: \(savedFilter.rawValue)")
        } else {
            selectedTypeFilter = nil
            print("📌 [loadSavedFilter] 저장된 필터 없음 - 전체 표시")
        }
    }

    func saveSelectedFilter() {
        if let filter = selectedTypeFilter {
            UserDefaults.standard.set(filter.rawValue, forKey: selectedFilterKey)
            print("💾 [saveSelectedFilter] 필터 저장: \(filter.rawValue)")
        } else {
            UserDefaults.standard.removeObject(forKey: selectedFilterKey)
            print("💾 [saveSelectedFilter] 필터 초기화 (전체)")
        }
    }

    func applyFilters() {
        print("🔍 [applyFilters] 시작 - loadedData: \(loadedData.count)개")

        var filtered = loadedData

        if !searchQueryString.isEmpty {
            filtered = filtered.filter { $0.title.localizedStandardContains(searchQueryString) }
            print("🔍 [applyFilters] 검색 후: \(filtered.count)개")
        }

        if showFavoritesFilter {
            filtered = filtered.filter { $0.isFavorite }
            print("🔍 [applyFilters] 즐겨찾기 필터 적용 - \(filtered.count)개")
        } else if let typeFilter = selectedTypeFilter {
            let beforeCount = filtered.count
            // resolvedType 기반 필터링: 이미지/자동분류된 타입까지 정확히 반영
            filtered = filtered.filter {
                ClipboardClassificationService.shared.resolvedType(for: $0) == typeFilter
            }
            print("🔍 [applyFilters] 타입 필터 '\(typeFilter.rawValue)' 적용 - \(beforeCount)개 → \(filtered.count)개")

            if filtered.isEmpty && !loadedData.isEmpty && searchQueryString.isEmpty {
                print("⚠️ [applyFilters] 필터 결과 0개 - 필터 자동 해제")
                selectedTypeFilter = nil
                filtered = loadedData
                saveSelectedFilter()
            }
        }

        memos = filtered
        // 마지막 즐겨찾기를 지웠거나 마지막 단축어를 카테고리로 옮겼으면 그 탭이 접힌다.
        // 서 있던 자리가 사라졌는데 그대로 두면 빈 화면만 남는다.
        normalizeSelectedCategoryTabIfNeeded()
        print("✅ [applyFilters] 완료 - memos: \(memos.count)개")
    }

    // MARK: - Memo Actions

    func toggleFavorite(memoId: UUID) {
        guard let index = loadedData.firstIndex(where: { $0.id == memoId }) else { return }

        withAnimation(.easeInOut) {
            loadedData[index].isFavorite.toggle()

            loadedData = sortMemos(loadedData)

            do {
                try MemoStore.shared.save(memos: loadedData, type: .memo)
                applyFilters()
            } catch {
                // 저장 실패로 앱을 크래시시키지 않는다 - 디스크 상태로 되돌려 UI 일관성을 유지하고 사용자에게 알린다.
                print("❌ [ClipKeyboardListViewModel.toggleFavorite] 즐겨찾기 저장 실패: \(error)")
                loadMemos()
                showPlainToast(NSLocalizedString("변경 사항을 저장하지 못했습니다", comment: "Save failed toast"))
            }
        }
    }

    func deleteMemo(at offsets: IndexSet) {
        let deletedIds = offsets.map { memos[$0].id }
        let backup = loadedData
        loadedData.removeAll { memo in deletedIds.contains(memo.id) }

        do {
            try MemoStore.shared.save(memos: loadedData, type: .memo)
            applyFilters()
        } catch {
            // 삭제 저장 실패 시 크래시 대신 메모리 상태를 롤백하고 사용자에게 알린다.
            print("❌ [ClipKeyboardListViewModel.deleteMemo] 메모 삭제 저장 실패: \(error)")
            loadedData = backup
            applyFilters()
            showPlainToast(NSLocalizedString("삭제하지 못했습니다", comment: "Delete failed toast"))
        }
    }

    // MARK: - 기간이 지난 단축어

    /// "기간이 지났어요. 지울까요?" 에 실어 보낼 것.
    struct ExpiredPrompt: Identifiable {
        let id = UUID()
        let memos: [Memo]
    }

    /// 기간이 지난 것 가운데 **아직 묻지 않은 것**을 한 번 묻는다. 앱을 열거나 돌아올 때 부른다.
    /// 남겨 두기로 한 것은 저절로 다시 묻지 않는다. 그 단축어를 누르면 그때 다시 묻는다.
    func offerExpiredCleanup(now: Date = Date()) {
        guard expiredPrompt == nil else { return }
        let asked = Set(UserDefaults.standard.stringArray(forKey: DefaultsKey.expiredAsked) ?? [])
        let fresh = loadedData.filter { $0.isExpired(now: now) && !asked.contains(Self.expiredKey($0)) }
        if !fresh.isEmpty { expiredPrompt = ExpiredPrompt(memos: fresh) }
    }

    /// 만료일을 늘렸다가 또 지나면 다시 물어야 하므로 날짜까지 열쇠에 넣는다.
    private static func expiredKey(_ memo: Memo) -> String {
        "\(memo.id.uuidString)|\(Int(memo.expiresAt?.timeIntervalSince1970 ?? 0))"
    }

    /// 남겨 둔다. 물어봤다고 적는다. 이미 없는 단축어의 기록은 걷는다.
    func keepExpired(_ prompt: ExpiredPrompt) {
        let alive = Set(loadedData.map(Self.expiredKey))
        let asked = Set(UserDefaults.standard.stringArray(forKey: DefaultsKey.expiredAsked) ?? [])
        UserDefaults.standard.set(Array(asked.union(prompt.memos.map(Self.expiredKey)).intersection(alive)),
                                  forKey: DefaultsKey.expiredAsked)
    }

    func deleteExpired(_ prompt: ExpiredPrompt) {
        let ids = Set(prompt.memos.map(\.id))
        let backup = loadedData
        loadedData.removeAll { ids.contains($0.id) }
        do {
            try MemoStore.shared.save(memos: loadedData, type: .memo)
            applyFilters()
            print("✅ [deleteExpired] 기간이 지난 단축어 \(backup.count - loadedData.count)개 삭제")
        } catch {
            print("❌ [deleteExpired] 삭제 저장 실패: \(error)")
            loadedData = backup
            applyFilters()
            showPlainToast(NSLocalizedString("삭제하지 못했습니다", comment: "Delete failed toast"))
        }
    }

    /// 롱프레스에서 보안 설정/해제. ON=평문을 암호화. OFF=평문이 드러나므로 생체 인증 후 복호화.
    func toggleSecure(memoId: UUID) {
        guard let memo = loadedData.first(where: { $0.id == memoId }) else { return }
        if memo.isSecure {
            // 보안 해제 - 평문 노출이므로 인증을 먼저 요구.
            authenticateForSecureChange { [weak self] in
                self?.applySecure(memoId: memoId, makeSecure: false)
            }
        } else {
            applySecure(memoId: memoId, makeSecure: true)
        }
    }

    private func authenticateForSecureChange(onSuccess: @escaping () -> Void) {
        authenticateOwner(reason: NSLocalizedString("보안을 해제하려면 인증이 필요합니다", comment: "Biometric auth reason for unlocking a secure memo"),
                          onSuccess: onSuccess)
    }

    /// 보안 단축어를 여는 인증. Face ID · Touch ID 를 먼저 묻고, 못 쓰거나 실패하면
    /// iOS 가 기기 암호 입력으로 넘겨 준다(`.deviceOwnerAuthentication`).
    /// 생체 인증만 쓰면 얼굴이 안 맞을 때 단축어를 열 길이 없었다(QA 5.1.9).
    private func authenticateOwner(reason: String, onSuccess: @escaping () -> Void) {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            print("❌ [authenticateOwner] 인증 불가: \(error?.localizedDescription ?? "Unknown error")")
            showAuthAlert = true
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { [weak self] success, authError in
            DispatchQueue.main.async {
                if success {
                    onSuccess()
                } else {
                    print("❌ [authenticateOwner] 인증 실패: \(authError?.localizedDescription ?? "Unknown error")")
                    self?.showAuthAlert = true
                }
            }
        }
    }

    /// 보안 상태를 적용해 저장. makeSecure=true면 평문을 암호화, false면 암호문을 복호화.
    /// (암복호화는 idempotent - 어떤 상태의 value가 와도 안전.)
    private func applySecure(memoId: UUID, makeSecure: Bool) {
        guard let idx = loadedData.firstIndex(where: { $0.id == memoId }) else { return }
        let backup = loadedData
        var memo = loadedData[idx]
        if makeSecure {
            let plain = SecureMemoCrypto.isEncrypted(memo.value)
                ? (SecureMemoCrypto.decrypt(memo.value) ?? memo.value)
                : memo.value
            guard let enc = SecureMemoCrypto.encrypt(plain) else {
                showPlainToast(NSLocalizedString("보안 설정에 실패했습니다", comment: "Make-secure failed toast"))
                return
            }
            // 콤보면 단계 값도 함께 암호화 - 하나라도 실패하면 전체 롤백(부분 암호화 방지).
            let encSteps = SecureMemoCrypto.encryptSteps(SecureMemoCrypto.decryptSteps(memo.stackValues))
            guard encSteps.allSatisfy({ SecureMemoCrypto.isEncrypted($0) }) || memo.stackValues.isEmpty else {
                showPlainToast(NSLocalizedString("보안 설정에 실패했습니다", comment: "Make-secure failed toast"))
                return
            }
            memo.value = enc
            memo.setStackValues(encSteps)
            memo.isSecure = true
        } else {
            if SecureMemoCrypto.isEncrypted(memo.value) {
                memo.value = SecureMemoCrypto.decrypt(memo.value) ?? memo.value
            }
            memo.setStackValues(SecureMemoCrypto.decryptSteps(memo.stackValues))
            memo.isSecure = false
        }
        loadedData[idx] = memo
        do {
            try MemoStore.shared.save(memos: loadedData, type: .memo)
            loadedData = sortMemos(loadedData)
            applyFilters()
            // 봉함/개봉 - 잠금이 체크박스가 아니라 만지는 동작으로 느껴지도록.
            if makeSecure { Delight.sealed() } else { Delight.unsealed() }
            showPlainToast(makeSecure
                ? NSLocalizedString("봉인했어요", comment: "Memo locked toast")
                : NSLocalizedString("봉인을 열었어요", comment: "Memo unlocked toast"))
        } catch {
            print("❌ [applySecure] 저장 실패: \(error)")
            loadedData = backup
            applyFilters()
            showPlainToast(NSLocalizedString("변경 사항을 저장하지 못했습니다", comment: "Save failed toast"))
        }
    }

    func copyMemo(memo: Memo) {
        print("📝 [copyMemo] 메모 선택됨: \(memo.title), 템플릿: \(memo.isTemplate), 보안: \(memo.isSecure)")

        // 쓰면 지우기를 다 썼다. 줄 것이 없으니 복사하지 않고, 되살리는 곳을 알려 준다.
        if memo.isUsedUp {
            showPlainToast(NSLocalizedString("다 썼어요. 편집에서 쓴 줄을 되살릴 수 있어요",
                                             comment: "Toast: consume-on-use snippet has no lines left"))
            return
        }

        // 기간이 지났다. 쓰게 하지 않고 지울지 묻는다.
        if memo.isExpired {
            expiredPrompt = ExpiredPrompt(memos: [memo])
            return
        }

        if memo.isSecure {
            print("🔐 [copyMemo] 보안 메모 - Face ID 인증 요청")
            authenticateWithBiometrics(memo: memo)
            return
        }

        processMemoAfterAuth(memo)
    }

    /// 보안 메모면 복호화한 값을 반환. 평문/비보안은 그대로. 복호화 불가(키 미동기화)면 nil.
    private func usableValue(of memo: Memo) -> String? {
        guard SecureMemoCrypto.isEncrypted(memo.value) else { return memo.textToUse() }
        // 쓰면 지우기면 푼 값의 윗줄 하나만(지우는 일은 `finalizeCopy` 가 부르는 incrementClipCount 가 한다).
        return SecureMemoCrypto.decrypt(memo.value).map { memo.textToUse(plain: $0) }
    }

    func confirmTemplateInput() {
        guard let memo = currentTemplateMemo else { return }
        guard let memoValue = usableValue(of: memo) else { showAuthAlert = true; return }
        let processedTemplate = processTemplateWithInputs(in: memoValue, inputs: templateInputs)

        if let base = attachedTemplateBaseMemo {
            guard let baseValue = usableValue(of: base) else { showAuthAlert = true; return }
            // v4.0.8 attachedTemplate 흐름: 본 메모 + \n + 치환된 템플릿
            let combined = TemplateVariableProcessor.compose(
                memoValue: baseValue,
                templateBody: processedTemplate,
                templateInputs: [:] // 이미 substituted
            )
            finalizeCopy(memo: base, processedValue: combined)
            attachedTemplateBaseMemo = nil
        } else {
            finalizeCopy(memo: memo, processedValue: processedTemplate)
        }
        showTemplateInputSheet = false
    }

    func finalizeCopy(memo: Memo, processedValue: String) {
        #if os(iOS)
        // 동영상 단축어: 동영상이 값이다. 앱에는 키보드 같은 메모리 한도가 없어 크기로 막지 않는다.
        // 못 얹었으면(파일 없음 · 읽기 실패) 말하고 끝낸다. 쓴 횟수도 올리지 않는다.
        if memo.isVideo {
            let result = VideoStore.copyToPasteboard(fileName: memo.videoFileName ?? "", limit: .max)
            if let message = VideoStore.message(for: result) {
                print("⚠️ [finalizeCopy] 동영상 복사 못 함(\(result)): \(memo.title)")
                showPlainToast(message)
                return
            }
            print("✅ [finalizeCopy] 동영상을 클립보드에 복사: \(memo.title)")
        } else {
            let imageFileName: String? = (memo.contentType == .image || memo.contentType == .mixed)
                ? (memo.imageFileNames.first ?? memo.imageFileName)
                : nil
            if let imageFileName {
                if let data = ImageStore.data(fileName: imageFileName) {
                    // ⚠️ 사진과 글을 **한 항목에 함께** 얹는다. 예전에는 `.image` 를 넣고 나서
                    //    `.string` 을 넣었는데, 클립보드는 새로 얹을 때마다 앞의 것을 버린다.
                    //    그래서 글+사진 단축어는 **글을 넣는 순간 사진이 사라졌다.**
                    //    한 항목에 두 표현을 담으면 받는 앱이 자기가 받을 수 있는 쪽을 가져간다.
                    var item: [String: Any] = [
                        ImageStore.pasteboardType(fileName: imageFileName): data
                    ]
                    if memo.contentType == .mixed, !processedValue.isEmpty {
                        item[UTType.utf8PlainText.identifier] = processedValue
                    }
                    UIPasteboard.general.items = [item]
                    print("✅ [finalizeCopy] 이미지를 클립보드에 복사: \(imageFileName) (\(data.count) bytes)")
                } else {
                    // 파일이 사라졌거나 아직 안 내려왔다. 예전에는 여기서 **아무 말도 없이**
                    // 아무 일도 안 했다 - 눌렀는데 조용하면 앱이 고장 난 것으로 읽힌다.
                    if !processedValue.isEmpty { UIPasteboard.general.string = processedValue }
                    print("⚠️ [finalizeCopy] 이미지 파일을 읽지 못함: \(imageFileName)")
                    showPlainToast(NSLocalizedString("사진을 찾지 못했어요", comment: "Toast: image file missing"))
                }
            } else {
                UIPasteboard.general.string = processedValue
            }
        }
        #else
        UIPasteboard.general.string = processedValue
        #endif

        do {
            // 채운 글을 넘긴다. 템플릿 원문이 듀오 "방금 복사함" 에 중괄호째 보이지 않게
            try MemoStore.shared.incrementClipCount(
                for: memo.id,
                copiedText: (memo.contentType == .image || memo.isVideo) ? nil : processedValue)

            if memo.contentType != .image, !memo.isVideo {
                try ClipboardHistoryStore.shared.add(content: processedValue)
            }

            let allMemos = try MemoStore.shared.load(type: .memo)
            loadedData = sortMemos(allMemos)
            applyFilters()
        } catch {
            print("❌ [finalizeCopy] 오류: \(error)")
        }

        // Siri 가 "이 단축어를 자주 꺼낸다" 를 배운다. Siri 에 실어도 되는 단축어만 (`ClipMemoEntity.isOffered`).
        if ClipMemoEntity.isOffered(memo) {
            IntentDonationManager.shared.donate(intent: CopyClipMemoIntent(memo: ClipMemoEntity(memo)))
        }


        // 복사됐다는 대답은 셋이 나눠 맡는다. 토스트는 쓰지 않는다.
        //  - 눈: 누른 카드 위의 "복사됨" 도장 (`ClipKeyboardList.stampCopied`, `.memoUsed` 로 온다)
        //  - 손: success 햅틱 (도장을 못 본 사람도 안다)
        //  - 귀: VoiceOver 안내 (도장은 보이지 않는다)
        #if os(iOS)
        HapticManager.shared.success()
        if UIAccessibility.isVoiceOverRunning {
            let msg = String(format: NSLocalizedString("%@ 복사됨", comment: "VoiceOver: copied announcement"), memo.title)
            UIAccessibility.post(notification: .announcement, argument: msg)
        }
        #endif
    }

    // MARK: - Toast

    /// `draggedID` 를 `targetID` 뒤에 묶고 끌어온 카드는 없앤다(`MemoStacking`). 저장에 실패하면 되돌린다.
    /// - Returns: 묶었으면 true.
    @discardableResult
    func stackMemo(_ draggedID: UUID, onto targetID: UUID) -> Bool {
        guard let dragged = loadedData.first(where: { $0.id == draggedID }),
              let targetIndex = loadedData.firstIndex(where: { $0.id == targetID }) else { return false }
        guard let merged = MemoStacking.stacked(loadedData[targetIndex], adding: dragged) else {
            showPlainToast(NSLocalizedString("묶지 못했습니다", comment: "Toast: dragged snippets could not be stacked"))
            return false
        }
        let backup = loadedData
        loadedData[targetIndex] = merged
        loadedData.removeAll { $0.id == draggedID }
        do {
            try MemoStore.shared.save(memos: loadedData, type: .memo)
            applyFilters()
            return true
        } catch {
            print("❌ [ClipKeyboardListViewModel.stackMemo] 저장 실패: \(error)")
            loadedData = backup
            applyFilters()
            showPlainToast(NSLocalizedString("묶지 못했습니다", comment: "Toast: dragged snippets could not be stacked"))
            return false
        }
    }

    /// 포맷 없이 메시지를 그대로 토스트로 표시(예: 이미지 복사 안내).
    func showPlainToast(_ message: String) {
        toastMessage = message
        showToast = true
        // 시각 장애 접근성: VoiceOver 사용 시 토스트를 볼 수 없으므로 announcement로 알림
        #if os(iOS)
        UIAccessibility.post(notification: .announcement, argument: toastMessage)
        #endif
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            self?.showToast = false
        }
    }

    // MARK: - Template Processing

    func processTemplateWithInputs(in text: String, inputs: [String: String]) -> String {
        var result = text
        for (placeholder, value) in inputs {
            result = result.replacingOccurrences(of: placeholder, with: value)
        }
        return processTemplateVariables(in: result)
    }

    // MARK: - Clipboard Capture Card

    /// 앱 진입 시 클립보드 내용을 분류하고, 이전에 "숨기기"한 값과 다르면 상단 카드를 표시한다.
    ///
    /// ⚠️ 클립보드는 **메인 밖에서** 읽는다(`PasteboardReader`). 이 함수는 화면이 뜰 때와
    ///    앱이 앞으로 올 때마다 불리는데, 유니버설 클립보드가 켜져 있으면 값 하나 읽는 데
    ///    옆 기기를 기다리느라 초 단위로 걸린다. 그걸 메인에서 하면 앱이 그 자리에서 굳는다.
    ///    기록: docs/postmortem/HANG_PASTEBOARD_5_0_1.md
    func checkFreshClipboard() {
        #if DEBUG
        // 스토어 스크린샷에는 iOS 붙여넣기 허용 창이 찍히면 안 된다(scripts/take_screenshots.sh).
        // 시뮬레이터는 Mac 클립보드를 따라가서, 촬영 중 Mac 에서 복사하면 그 순간부터 창이 뜬다.
        if UserDefaults.standard.string(forKey: "ScreenshotScene") != nil { return }
        #endif
        #if os(iOS)
        // 처음 사용자(백지)에게는 '방금 복사한 것' 카드가 없다. 보여 줄 데가 없는데 읽으면
        // iOS 붙여넣기 허용 창만 뜬다(새 단축어를 열 때 떴다, 2026-10 실측). '최근' 을 켜면 읽는다.
        if FeatureSet.isBlankStartUser() && !FeatureSet.isOn(.recent) {
            hasFreshClipboard = false
            return
        }
        // 동작 버튼으로 담는 중이면 쉰다. 같이 읽으면 붙여넣기 팝업이 두 번 뜬다.
        if ClipboardCapture.shouldSkipAutoRead() { return }
        // ⚠️ **앱이 앞에 완전히 올라온 뒤에** 읽는다. 앱을 새로 열 때 목록이 그려지는 순간은 아직
        //    비활성이라 iOS 가 클립보드를 내주지 않는다(글이 있어도 nil). 활성이 되는 알림은 첫 실행에서
        //    목록의 구독이 걸리기 전에 지나가 버려서, 앱을 새로 열면 카드가 한 번도 안 떴다(2026-10-18 실측).
        //    비활성이면 활성이 되는 순간 한 번만 다시 부른다.
        guard UIApplication.shared.applicationState == .active else {
            guard pendingActiveClipboardCheck == nil else { return }
            pendingActiveClipboardCheck = NotificationCenter.default.addObserver(
                forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    if let token = self.pendingActiveClipboardCheck {
                        NotificationCenter.default.removeObserver(token)
                    }
                    self.pendingActiveClipboardCheck = nil
                    self.checkFreshClipboard()
                }
            }
            return
        }
        PasteboardReader.stringWithChangeCount { [weak self] clipboardString, changeCount in
            guard let self else { return }
            guard let clipboardString, !clipboardString.isEmpty else {
                self.hasFreshClipboard = false
                return
            }

            // + 를 눌렀을 때 "이 글로 만들까요?" 를 물으려고 기억해 둔다(`clipboardCreateOffer`).
            self.lastClipboardRead = (clipboardString, changeCount)

            // 다른 앱에서 복사해 온 글도 임시함(복사 기록)에 들어간다. 전에는 기록 화면을 열어야만 들어가서
            // "복사했는데 임시함에 없다" 가 됐다(QA 2026-12-13). 이미 읽은 글이라 붙여넣기 창이 더 뜨지 않는다.
            // 맨 위가 같은 글이면 그대로 둔다 - 앱 안에서 복사한 글은 `finalizeCopy` 가 이미 넣었다.
            if (try? ClipboardHistoryStore.shared.load().first?.content) != clipboardString {
                do {
                    try ClipboardHistoryStore.shared.add(content: clipboardString)
                    print("✅ [checkFreshClipboard] 바깥에서 복사한 글을 임시함에 넣음")
                } catch {
                    print("❌ [checkFreshClipboard] 임시함에 넣지 못함: \(error)")
                }
            }

            // 이미 단축어로 저장한 글이면 몇 번을 복사했든 권할 것이 없다.
            let alreadySaved = self.loadedData.contains { $0.value == clipboardString }
            let repeatInfo = RepeatCopyLedger.note(text: clipboardString, changeCount: changeCount)
            self.clipboardRepeatCopies = alreadySaved ? 0 : repeatInfo.copies

            let lastDismissed = UserDefaults.standard.string(forKey: self.lastDismissedClipboardKey) ?? ""
            if clipboardString == lastDismissed {
                // 닫았던 글이라도 **다시 복사했으면 한 번 더** 보여 준다. 저장할 글일수록 자주 복사한다.
                // 그다음에는 정말 끝이다(`RepeatCopyLedger` 머리말).
                guard !alreadySaved, repeatInfo.mayResurface else {
                    self.hasFreshClipboard = false
                    return
                }
                RepeatCopyLedger.markResurfaced(text: clipboardString)
                print("🔁 [checkFreshClipboard] 닫았던 글을 다시 복사함 - 카드를 한 번 더 보여 준다")
            }

            self.value = clipboardString
            let classification = ClipboardClassificationService.shared.classify(content: clipboardString)
            // 확신 없이 "계좌번호" 라 부르지 않는다(`FreshClipboardPresentation` 머리말, 1점 리뷰 "Scam").
            self.clipboardDetectedType = FreshClipboardPresentation.displayedType(classification.type,
                                                                                confidence: classification.confidence)
            self.clipboardConfidence = classification.confidence
            self.hasFreshClipboard = true
            print("📋 [checkFreshClipboard] 새 클립보드 감지: \(classification.type.rawValue)")
        }
        #endif
    }

    /// 동작 버튼 · 제어 센터의 '클립보드 담기'. 방금 복사한 글을 복사 기록에 넣고 토스트로 알린다.
    func captureClipboardFromButton() {
        ClipboardCapture.capture { [weak self] outcome in
            guard let self else { return }
            #if os(iOS)
            if case .captured = outcome {
                HapticManager.shared.success()
                // 담은 글로 "저장할까요?" 카드를 또 띄우지 않는다. 지금은 담는 것이 대답이다.
                self.hasFreshClipboard = false
            } else {
                HapticManager.shared.warning()
            }
            #endif
            self.showPlainToast(ClipboardCapture.message(for: outcome))
        }
    }

    /// 사용자가 "숨기기"한 경우: 같은 값이 다시 나타나지 않도록 저장하고 카드 닫기.
    func dismissClipboardCapture() {
        UserDefaults.standard.set(value, forKey: lastDismissedClipboardKey)
        hasFreshClipboard = false
    }

    /// 저장 플로우로 진입한 경우: 카드만 닫고 dismissed 기록은 남기지 않는다
    /// (저장 이후 사용자가 다시 보고 싶을 수도 있으므로).
    func markClipboardSaved() {
        hasFreshClipboard = false
    }

    /// 방금 복사한 글을 단축어로 쓰기 좋게 다듬은 제안(이름 · 값 · 빈칸). 규칙은 `ShortcutSuggester`.
    var clipboardSuggestion: ShortcutSuggestion { ShortcutSuggester.suggest(for: value) }

    /// 자동 제목(키) 제안.
    var suggestedClipboardTitle: String {
        Self.suggestedTitle(for: clipboardSuggestion, detectedType: clipboardDetectedType)
    }

    /// 제안기와 분류기 가운데 **더 구체적으로 아는 쪽**의 이름 - 순수 함수.
    ///
    /// 제안기는 모양이 뚜렷한 것(이메일 도메인 · 사이트 · 은행 이름)에 강하고, 분류기는 종류를 더 많이 안다
    /// (여권번호 · 통관번호 …). 제안기가 그냥 글이라 했는데 분류기가 종류를 알면 분류기의 이름을 쓴다.
    /// 글만 있을 때(사진에서 고른 글)의 이름.
    static func suggestedTitle(forText text: String) -> String {
        let classification = ClipboardClassificationService.shared.classify(content: text)
        return suggestedTitle(for: ShortcutSuggester.suggest(for: text),
                              detectedType: FreshClipboardPresentation.displayedType(classification.type, confidence: classification.confidence))
    }

    static func suggestedTitle(for suggestion: ShortcutSuggestion, detectedType: ClipboardItemType) -> String {
        let isPlain = suggestion.kind == .text || suggestion.kind == .datedText
        if isPlain && detectedType != .text && detectedType != .image {
            return detectedType.suggestedMemoTitle
        }
        return suggestion.title
    }

    // MARK: - + 를 눌렀을 때 복사한 글로 만들지 묻기

    /// "복사한 글로 만들까요?" 에 실어 보낼 것.
    struct ClipboardCreateOffer: Identifiable, Equatable {
        let id = UUID()
        /// 클립보드에 있던 원문(이미 물어봤다고 적는 데 쓴다).
        let source: String
        let suggestion: ShortcutSuggestion
        let title: String
        /// 질문에 보일 글. 돈 · 신원이 걸린 것은 끝 네 자리만.
        let preview: String

        static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    }

    /// 물어볼 것이 있는가 - **순수 함수.**
    ///
    /// 묻는 때: 마지막으로 읽은 글이 **지금도 클립보드에 있고**(복사 번호가 같다), 아직 단축어로 저장하지
    /// 않았고, 이 글로 **물어본 적이 없을 때.** 같은 글로 두 번 묻지 않는다(사용자: "한 번만 물어봐 주고").
    static func shouldOfferClipboardCreate(text: String?, readChangeCount: Int?, currentChangeCount: Int,
                                           savedValues: [String], askedDigest: String?) -> Bool {
        guard let text, let readChangeCount, readChangeCount == currentChangeCount else { return false }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        guard !savedValues.contains(where: { $0 == text || $0 == trimmed }) else { return false }
        return askedDigest != clipboardDigest(text)
    }

    /// 글의 지문. 클립보드 원문을 설정에 그대로 남기지 않으려고 쓴다.
    static func clipboardDigest(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// + 를 눌렀다. 물어볼 것이 있으면 그것을, 없으면 nil 을 **메인에서** 돌려준다.
    /// 클립보드 글은 다시 읽지 않는다. 복사 번호만 본다(붙여넣기 허용 창이 뜨지 않는다).
    func clipboardCreateOffer(completion: @escaping (ClipboardCreateOffer?) -> Void) {
        #if os(iOS)
        guard let read = lastClipboardRead else { completion(nil); return }
        PasteboardReader.changeCount { [weak self] current in
            guard let self else { completion(nil); return }
            let asked = UserDefaults.standard.string(forKey: DefaultsKey.clipboardCreateAskedDigest)
            guard Self.shouldOfferClipboardCreate(text: read.text, readChangeCount: read.changeCount,
                                                  currentChangeCount: current,
                                                  savedValues: self.loadedData.map(\.value),
                                                  askedDigest: asked) else { completion(nil); return }
            let suggestion = ShortcutSuggester.suggest(for: read.text)
            let classification = ClipboardClassificationService.shared.classify(content: read.text)
            let type = FreshClipboardPresentation.displayedType(classification.type,
                                                                confidence: classification.confidence)
            let masks = suggestion.isSensitive || type.isSensitive
            let shown = masks
                ? FreshClipboardPresentation.preview(read.text, type: .bankAccount)
                : String(read.text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
            completion(ClipboardCreateOffer(source: read.text, suggestion: suggestion,
                                            title: Self.suggestedTitle(for: suggestion, detectedType: type),
                                            preview: shown))
        }
        #else
        completion(nil)
        #endif
    }

    /// 물어봤다고 적는다(만들든 말든). 같은 글로 다시 묻지 않는다.
    func markClipboardCreateAsked(_ offer: ClipboardCreateOffer) {
        UserDefaults.standard.set(Self.clipboardDigest(offer.source), forKey: DefaultsKey.clipboardCreateAskedDigest)
    }

    // MARK: - 공유로 들어온 단축어 알리기

    /// 공유 · 동작 확장이 방금 단축어를 만들었으면 그것이 있는 탭으로 가서 알린다.
    ///
    /// ⚠️ 예전에는 공유로 저장해도 앱에서는 아무 일도 없었다. 맨 앞 '최근' 탭을 보고 있으면 새 단축어는
    ///    다른 탭에 있어서, 공유가 안 된 것처럼 보였다(사용자 신고 2026-12-04).
    func consumeSharedShortcutNotice() {
        guard let title = AppGroup.defaults?.string(forKey: DefaultsKey.sharedShortcutPendingTitle),
              !title.isEmpty else { return }
        AppGroup.defaults?.removeObject(forKey: DefaultsKey.sharedShortcutPendingTitle)
        loadMemos()
        if let memo = loadedData.first(where: { $0.title == title }) {
            selectedCategoryTab = tabShowing(memo)
        }
        showPlainToast(String(format: NSLocalizedString("'%@' 단축어로 저장했어요", comment: "Saved clipboard as memo toast"), title))
        print("📤 [consumeSharedShortcutNotice] 공유로 만든 단축어 '\(title)' 을 보여 준다")
    }

    /// 그 단축어가 보이는 탭. 사용자 카테고리에 들어 있으면 그 탭, 아니면 기본(카테고리를 끄면 전체).
    private func tabShowing(_ memo: Memo) -> CategoryTab {
        let custom = CategoryTab.custom(memo.category)
        if allCategoryTabs.contains(custom) { return custom }
        if allCategoryTabs.contains(.basic) { return .basic }
        return allCategoryTabs.first { $0 != .recent } ?? selectedCategoryTab
    }

    /// 원탭 저장: 방금 복사한 클립보드를 제안된 제목으로 즉시 메모로 저장한다.
    /// 제목 입력 없이 키보드에서 바로 꺼내 쓸 수 있게 - 이 앱의 핵심 마찰을 제거.
    ///
    /// - Parameter category: 들어갈 카테고리. nil 이면 목록에서 보고 있는 칸(+ 와 같은 `newSnippetCategory`).
    ///   키보드 탭은 제 키보드가 보는 칸을 넘긴다. 사용자 카테고리가 아니면 기본으로 간다.
    func saveClipboardAsMemo(into category: String? = nil) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            hasFreshClipboard = false
            return
        }

        let title = suggestedClipboardTitle
        // 다듬은 값으로 저장한다(추적 꼬리표 · `mailto:` 를 뗀 것). 오늘 날짜를 빈칸으로 바꾸는 제안은
        // 편집 화면에서만 쓴다. 한 번 눌러 저장한 글이 말없이 다른 글이 되면 안 된다.
        let suggestion = clipboardSuggestion
        // 여러 값짜리(로그인 · 카드 묶음 · 연락처)는 한 키가 차례로 넣는 스택으로. 새 단축어 화면과 같은 모양이다.
        var memo = Memo(
            title: title,
            value: suggestion.steps.first ?? (suggestion.kind == .datedText ? trimmed : suggestion.value),
            stackValues: suggestion.steps,
            autoDetectedType: suggestion.steps.isEmpty ? clipboardDetectedType : nil
        )
        let target = category ?? newSnippetCategory
        if !target.isEmpty { memo.category = target }

        do {
            var memos = try MemoStore.shared.load(type: .memo)
            memos.insert(memo, at: 0)
            try MemoStore.shared.save(memos: memos, type: .memo)
            loadedData = sortMemos(memos)
            applyFilters()
            hasFreshClipboard = false
            // 같은 값이 다시 카드로 뜨지 않도록 기록 (저장했으니 재노출 불필요).
            UserDefaults.standard.set(value, forKey: lastDismissedClipboardKey)
            // 방금 저장한 글로 + 에서 또 묻지 않는다.
            UserDefaults.standard.set(Self.clipboardDigest(value), forKey: DefaultsKey.clipboardCreateAskedDigest)
            #if os(iOS)
            HapticManager.shared.success()
            #endif
            showPlainToast(String(format: NSLocalizedString("'%@' 단축어로 저장했어요", comment: "Saved clipboard as memo toast"), title))
            print("✅ [saveClipboardAsMemo] '\(title)' 저장 완료")
        } catch {
            print("❌ [saveClipboardAsMemo] 저장 실패: \(error)")
        }
    }

    // MARK: - Sorting

    func sortMemos(_ memos: [Memo]) -> [Memo] {
        // 사용자가 직접 순서를 바꾼 적이 있으면 그 순서를 그대로 따른다(즐겨찾기 고정 해제).
        // 수동 순서에 없는 새 메모는 맨 위(최신순)에 둔다.
        if manualOrderActive {
            let order = manualOrder
            let rank = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
            return memos.sorted { a, b in
                switch (rank[a.id], rank[b.id]) {
                case let (ra?, rb?): return ra < rb
                case (nil, _?):      return true   // 순서 미등록(새 메모)은 위로
                case (_?, nil):      return false
                case (nil, nil):     return a.lastEdited > b.lastEdited
                }
            }
        }
        // 기본: 즐겨찾기 먼저 → 최근 수정순
        return memos.sorted { memo1, memo2 in
            if memo1.isFavorite != memo2.isFavorite {
                return memo1.isFavorite && !memo2.isFavorite
            }
            return memo1.lastEdited > memo2.lastEdited
        }
    }

    // MARK: - Migration

    func migrateExistingMemosClassification() {
        let migrationKey = "autoClassificationMigrationCompleted_v1"
        if UserDefaults.standard.bool(forKey: migrationKey) {
            print("ℹ️ [Migration] 이미 마이그레이션 완료됨")
            return
        }

        print("🔄 [Migration] 기존 메모 자동 분류 시작...")

        do {
            var memos = try MemoStore.shared.load(type: .memo)
            var updated = false

            for index in memos.indices {
                if memos[index].autoDetectedType == nil {
                    let classification = ClipboardClassificationService.shared.classify(content: memos[index].value)
                    memos[index].autoDetectedType = classification.type
                    // ⚠️ category는 절대 자동 변경하지 않는다 - 사용자가 지정한 카테고리는 물론
                    // "기본" 버킷도 그대로 보존. autoDetectedType만 채워 타입 필터/빌트인 탭에 사용.
                    updated = true
                }
            }

            if updated {
                try MemoStore.shared.save(memos: memos, type: .memo)
                loadedData = sortMemos(memos)
                applyFilters()
                print("✅ [Migration] 마이그레이션 완료 및 저장됨")
            } else {
                print("ℹ️ [Migration] 업데이트할 메모 없음")
            }

            UserDefaults.standard.set(true, forKey: migrationKey)
        } catch {
            print("❌ [Migration] 마이그레이션 실패: \(error)")
        }
    }

    // MARK: - Private Helpers

    private func authenticateWithBiometrics(memo: Memo) {
        authenticateOwner(reason: NSLocalizedString("보안 단축어에 접근하려면 인증이 필요합니다", comment: "Biometric auth reason")) { [weak self] in
            self?.processMemoAfterAuth(memo)
        }
    }

    private func processMemoAfterAuth(_ memo: Memo) {
        if memo.isStack {
            // 콤보(여러 값) 탭 → 값 목록 시트를 띄워 원하는 값 하나를 골라 복사하게 한다.
            // (예전엔 전체를 합쳐 자동 복사했지만, 이제 값 선택 UI로 대체.)
            print("🔁 [processMemoAfterAuth] Combo 메모 - 값 선택 시트 표시")
            selectedStackIdForSheet = memo.id
            return
        }

        if memo.isTemplate {
            // 채울 사용자 변수가 없으면(자동 변수 {날짜} 등만) 하프모달 없이 바로 복사.
            let customTokens = TemplateVariableProcessor.extractCustomTokens(in: memo.value)
            if customTokens.isEmpty {
                print("📄 [processMemoAfterAuth] 템플릿(자동 변수만) - 바로 복사")
                finalizeCopy(memo: memo, processedValue: TemplateVariableProcessor.substitute(memo.value, with: [:]))
                return
            }
            print("📄 [processMemoAfterAuth] 템플릿 메모 - 값 입력 하프모달 표시")
            selectedTemplateIdForSheet = memo.id
            return
        }

        print("📋 [processMemoAfterAuth] 일반 메모 - 바로 복사")
        guard let value = usableValue(of: memo) else { showAuthAlert = true; return }
        // 자동 변수({날짜}/{시간}/{연도} 등)는 템플릿 여부와 무관하게 항상 확장한다.
        // ⚠️ 회귀 복구: 4.3.0은 isTemplate을 저장형 불린으로 뒀고 자동 변수만 쓰는
        // 템플릿(예: "오늘 {날짜}")도 isTemplate=true로 동작했다. 4.3.1에서 isTemplate이
        // 계산형(!templateVariables.isEmpty)으로 바뀌며 자동 변수만 있는 메모는
        // templateVariables=[] → isTemplate=false → 이 일반 경로로 떨어져 {날짜}가 raw로
        // 복사됐다. process()는 자동 변수만 치환하고 커스텀 토큰/일반 텍스트는 그대로 둔다.
        finalizeCopy(memo: memo, processedValue: processTemplateVariables(in: value))
    }

    private func processTemplateVariables(in text: String) -> String {
        // {clipboard}가 있을 때만 클립보드를 읽는다.
        // iOS 16+는 읽을 때마다 붙여넣기 허용 프롬프트를 띄우므로, 토큰이 없는 대다수 메모에서
        // 미리 읽어 두면 아무 이유 없이 프롬프트가 뜬다.
        let clipboard = TemplateVariableProcessor.containsClipboardToken(text)
            // pasteboard-ok: {클립보드} 가 든 단축어를 눌렀을 때만 읽는다
            ? UIPasteboard.general.string
            : nil
        // keepCursorToken은 기본값(false) - 여기는 클립보드로 복사하는 경로라
        // 캐럿을 옮길 수 없다. 토큰이 남으면 "{커서}"가 그대로 붙여넣어진다.
        return TemplateVariableProcessor.process(text, clipboard: clipboard)
    }
}
