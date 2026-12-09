//
//  ShortcutCandidatesView.swift
//  ClipKeyboard
//
//  앱 아래 탭 '임시'. **아직 단축어가 아닌데 단축어가 될 만한 것**을 한곳에 모은다.
//
//  왜 필요한가: 후보는 이미 앱 여기저기에 있었다. 만들다 만 단축어는 목록 카드 사이에,
//  빠른 메모는 설정 안 보관함에, 복사한 글은 목록의 '최근' 카테고리에. 셋 다 "나중에 정리하자"
//  하고 둔 것인데, 정리하러 갈 한 자리가 없어서 정리되지 않았다(2026-11 사용자 요청).
//
//  맨 위 칸은 '가져온 단축어'(`ImportInbox`): 일괄 가져오기로 만든 것이 내 단축어에 들기 전에 기다린다.
//  누르면 하나, 칸 머리의 '모두 추가' 로 전부 넣는다. 이미 다 만들어진 것이라 손이 가장 덜 간다.
//
//  그 아래 칸은 다섯이다. 위에서부터 손이 가장 덜 가는 순서다.
//  1. 자주 넣은 글: 키보드 '최근' 에서 두 번 넘게 넣은 것(`FrequentClips`). 사라지면 아쉬울 글이다.
//  2. 자주 친 말: 우리 자판으로 세 번 넘게 친 말(`TypedPhrases`). 이 기기 안에서만 센다는 것을 칸 아래에 밝힌다.
//  3. 만들다 만 단축어(`SavedDraft`): 누르면 이어 쓴다.
//  4. 빠른 메모(`QuickNote`): 누르면 고치고 단축어로 옮긴다.
//  5. 복사한 글: 나머지 '최근'. 30일 뒤 사라진다.
//
//  ⚠️ 이미 단축어인 글은 어느 칸에도 세우지 않는다. 후보가 아니다.
//  ⚠️ 탭은 후보가 하나라도 있을 때만 선다(`ShortcutCandidates.showsTab`). 첫날 사람은 지금처럼 두 칸만 본다.
//

import SwiftUI
import LeeoKit

// MARK: - 후보를 읽는 곳

/// 복사 기록과 넣은 횟수를 읽어 둔다. 임시 저장 · 빠른 메모는 제 저장소(`DraftStore` · `QuickNoteStore`)가 이미 들고 있다.
final class ShortcutCandidates: ObservableObject {
    static let shared = ShortcutCandidates()

    /// 키보드 '최근' 과 같은 것(보관 기간 안, 최근 순).
    @Published private(set) var clips: [SmartClipboardHistory] = []
    @Published private(set) var ledger = FrequentClips.Ledger()
    /// 자판으로 친 말을 센 것(`TypedPhrases`). 이 기기 App Group 에만 있다.
    @Published private(set) var typedLedger = TypedPhrases.Ledger()

    private var observers: [NSObjectProtocol] = []

    private init() {
        reload()
        // 키보드가 담거나 넣은 것은 앱으로 돌아올 때, 앱 안에서 바뀐 것은 데이터 변경 알림으로 다시 읽는다.
        observers = [Notification.Name.memoDataChanged, UIApplication.didBecomeActiveNotification].map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.reload()
            }
        }
    }

    func reload() {
        let next = SmartClipboardHistory.keyboardRecents((try? ClipboardHistoryStore.shared.load()) ?? [])
        if next.map(\.id) != clips.map(\.id) || next.map(\.content) != clips.map(\.content) { clips = next }
        let nextLedger = FrequentClips.load(from: AppGroup.defaults)
        if nextLedger != ledger { ledger = nextLedger }
        let nextTyped = TypedPhrases.load()
        if nextTyped != typedLedger { typedLedger = nextTyped }
    }

    /// 이미 단축어인 글. 후보에서 뺀다.
    static func savedValues(_ memos: [Memo]) -> Set<String> {
        Set(memos.map { $0.value.trimmingCharacters(in: .whitespacesAndNewlines) })
    }

    /// 자주 넣은 글(많이 넣은 순).
    func frequent(saved: Set<String>) -> [(clip: SmartClipboardHistory, count: Int)] {
        FrequentClips.ranked(among: clips, ledger: ledger, savedValues: saved)
    }

    /// 자판으로 자주 친 말(많이 친 순).
    func typed(saved: Set<String>) -> [(text: String, count: Int)] {
        TypedPhrases.ranked(ledger: typedLedger, savedValues: saved, now: Date())
    }

    /// 자주 친 말을 지운다. 그 말은 다시 세지 않는다.
    func dismissTyped(_ text: String) {
        TypedPhrases.save(TypedPhrases.settling(text, in: typedLedger))
        reload()
    }

    /// 나머지 복사한 글. 자주 넣은 글 칸에 선 것과 이미 단축어인 것은 뺀다.
    func otherClips(saved: Set<String>, excluding: Set<UUID>) -> [SmartClipboardHistory] {
        clips.filter {
            $0.contentType == .text && !excluding.contains($0.id)
                && !saved.contains($0.content.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    /// 복사 기록에서 지운다.
    func delete(_ clip: SmartClipboardHistory) {
        do {
            try ClipboardHistoryStore.shared.delete(id: clip.id)
        } catch {
            AppLog.error(.store, "❌ [ShortcutCandidates.delete] 복사 기록을 지우지 못했다: \(error.localizedDescription)")
        }
        reload()
    }

    /// 단축어로 저장했다. 키보드도 그 글로는 다시 묻지 않는다.
    func noteSaved(_ clip: SmartClipboardHistory) {
        FrequentClips.save(FrequentClips.settling(clip.content, in: ledger), to: AppGroup.defaults)
        TypedPhrases.save(TypedPhrases.settling(clip.content, in: typedLedger))
        reload()
    }

    // MARK: - 탭

    /// 탭을 세울까. 후보가 하나라도 있으면 선다(이미 단축어인 복사 글은 후보가 아니다).
    static func showsTab(drafts: [SavedDraft], quickNotes: [QuickNote],
                         clips: [SmartClipboardHistory], typed: Int = 0, imported: Int = 0, saved: Set<String>) -> Bool {
        !drafts.isEmpty || !quickNotes.isEmpty || typed > 0 || imported > 0
            || clips.contains { $0.contentType == .text && !saved.contains($0.content.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }

    /// 탭 배지. 손을 대야 할 것만 센다(자주 넣은 글 · 자주 친 말 · 만들다 만 것 · 빠른 메모).
    /// 복사한 글은 저절로 쌓이는 것이라 세지 않는다. 세면 배지가 늘 떠서 아무 뜻이 없어진다.
    static func badge(drafts: Int, quickNotes: Int, frequent: Int, typed: Int = 0, imported: Int = 0) -> Int {
        drafts + quickNotes + frequent + typed + imported
    }
}

// MARK: - 화면

struct ShortcutCandidatesView: View {
    @ObservedObject private var candidates = ShortcutCandidates.shared
    @ObservedObject private var drafts = DraftStore.shared
    @ObservedObject private var quickNotes = QuickNoteStore.shared
    @ObservedObject private var memos = MemoStore.shared
    @ObservedObject private var imports = ImportInbox.shared
    @Environment(\.appTheme) private var theme
    @State private var showImportError = false

    @State private var clipToSave: SmartClipboardHistory?
    @State private var draftToResume: SavedDraft?
    @State private var noteToEdit: QuickNote?
    /// '자주 친 말' 은 기본 꺼짐이다. 켜는 줄을 설정 깊은 곳만이 아니라 그 말이 올라올 이 자리에도 둔다.
    @AppStorage(KeyboardPrefs.learnsTypedPhrases.key, store: AppGroup.defaults)
    private var learnsTypedPhrases: Bool = KeyboardPrefs.learnsTypedPhrases.fallback

    private var saved: Set<String> { ShortcutCandidates.savedValues(memos.memos) }

    var body: some View {
        let frequent = candidates.frequent(saved: saved)
        let typed = candidates.typed(saved: saved)
        let others = candidates.otherClips(saved: saved, excluding: Set(frequent.map(\.clip.id)))
        Group {
            if learnsTypedPhrases && imports.items.isEmpty && frequent.isEmpty && typed.isEmpty && drafts.drafts.isEmpty && quickNotes.quickNotes.isEmpty && others.isEmpty {
                emptyState
            } else {
                List {
                    if !imports.items.isEmpty {
                        importedSection
                    }
                    if !frequent.isEmpty {
                        Section {
                            ForEach(frequent, id: \.clip.id) { item in
                                clipRow(item.clip, count: item.count)
                            }
                        } header: {
                            header(NSLocalizedString("자주 넣은 글", comment: "Candidates tab: section of copied texts the user inserted from the keyboard several times"))
                        }
                    }
                    if !typed.isEmpty || !learnsTypedPhrases {
                        Section {
                            if learnsTypedPhrases {
                                ForEach(typed, id: \.text) { item in typedRow(item.text, count: item.count) }
                            } else {
                                typedToggle
                            }
                        } header: {
                            header(NSLocalizedString("자주 친 말", comment: "Candidates tab: section of phrases the user typed several times on the keyboard"))
                        } footer: {
                            Label(NSLocalizedString("친 말은 이 아이폰 안에서만 세요. 클립키보드는 따로 쓰는 서버가 없고, 친 말은 어디로도 보내지 않아요.",
                                                    comment: "Candidates tab footer: typed phrases are counted only on this device, there is no server, nothing is sent"),
                                  systemImage: AppSymbol.lockShieldFill)
                        }
                    }
                    if !drafts.drafts.isEmpty {
                        Section {
                            ForEach(drafts.drafts) { draft in draftRow(draft) }
                        } header: {
                            header(NSLocalizedString("만들다 만 단축어", comment: "Candidates tab: section of unfinished snippets (drafts)"))
                        }
                    }
                    if !quickNotes.quickNotes.isEmpty {
                        Section {
                            ForEach(quickNotes.quickNotes) { note in noteRow(note) }
                        } header: {
                            header(NSLocalizedString("빠른 메모", comment: "Candidates tab: section of quick notes captured from Control Center, Siri or the share sheet"))
                        }
                    }
                    if !others.isEmpty {
                        Section {
                            ForEach(others) { clip in clipRow(clip, count: nil) }
                        } header: {
                            header(NSLocalizedString("복사한 글", comment: "Candidates tab: section of recently copied texts"))
                        } footer: {
                            Text(String(format: NSLocalizedString("복사한 글이 %d일 동안 남아요",
                                                                  comment: "What's new 5.1.8 retention title. %d is the number of days"),
                                        SmartClipboardHistory.retentionDays))
                        }
                    }
                }
            }
        }
        .navigationTitle(NSLocalizedString("임시함", comment: "Tab bar: candidates tab collecting things that could become snippets (drafts, quick notes, copied texts)"))
        // 목록 탭과 같은 자리에 제목을 둔다(바 안 왼쪽 큰 제목). 기본(.large)이면 바 아래로 내려가 탭을 오갈 때 제목이 뛴다.
        .toolbarTitleDisplayMode(.inlineLarge)
        .onAppear { candidates.reload() }
        .alert(NSLocalizedString("가져오기 실패", comment: "Bulk import failed alert title"), isPresented: $showImportError) {
            Button(NSLocalizedString("확인", comment: "Confirm")) {}
        } message: {
            Text(NSLocalizedString("단축어를 가져오지 못했습니다. 잠시 후 다시 시도해주세요.", comment: "Bulk import failed alert message"))
        }
        .sheet(item: $clipToSave) { clip in
            SaveToMemoSheet(item: clip) { didSave in
                clipToSave = nil
                if didSave { candidates.noteSaved(clip) }
            }
        }
        .sheet(item: $draftToResume) { draft in
            NavigationStack {
                MemoAdd(insertedKeyword: draft.keyword,
                        insertedValue: draft.value,
                        insertedCategory: draft.category,
                        insertedIsSecure: draft.isSecure,
                        insertedHint: draft.hint,
                        insertedIsFavorite: draft.isFavorite,
                        resumeDraftId: draft.id)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(NSLocalizedString("취소", comment: "Cancel")) { draftToResume = nil }
                        }
                    }
            }
        }
        .sheet(item: $noteToEdit) { note in
            QuickNoteEditSheet(note: note) { updated in
                quickNotes.update(updated)
            } onPromote: { promoted in
                quickNotes.update(promoted)
                quickNotes.promoteToMemo(promoted)
            }
        }
    }

    // MARK: - 가져온 단축어

    /// 일괄 가져오기로 만든 것. 누르면 하나, 머리의 '모두 추가' 로 전부 내 단축어에 넣는다.
    private var importedSection: some View {
        Section {
            ForEach(imports.items) { memo in importedRow(memo) }
        } header: {
            HStack {
                header(String(format: NSLocalizedString("가져온 단축어 %d개", comment: "Candidates tab: section of snippets made by bulk import, waiting for review. %d is the count"), imports.items.count))
                Spacer()
                Button(NSLocalizedString("모두 추가", comment: "Candidates tab: add every imported snippet to my snippets")) {
                    acceptImports { try imports.acceptAll() }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundColor(theme.accent)
                .textCase(nil)
            }
        } footer: {
            Text(NSLocalizedString("필요 없는 것은 밀어서 지우고, 남은 것을 내 단축어에 추가하세요", comment: "Candidates tab footer: swipe to delete imported snippets you do not need, then add the rest"))
        }
    }

    /// 가져온 단축어 한 줄. 보안 단축어는 본문을 보이지 않는다.
    private func importedRow(_ memo: Memo) -> some View {
        Button {
            HapticManager.shared.light()
            acceptImports { try imports.accept([memo.id]) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: memo.isSecure ? AppSymbol.lockFill : AppSymbol.trayFull)
                    .foregroundColor(theme.textMuted)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(memo.title)
                        .foregroundColor(theme.text)
                        .lineLimit(1)
                    if !memo.isSecure, !memo.value.isEmpty {
                        Text(memo.value)
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: AppSymbol.plus)
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.accent)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(NSLocalizedString("내 단축어에 추가", comment: "Candidates tab: accessibility hint, adds this imported snippet to my snippets"))
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                do { try imports.discard(memo.id) } catch { showImportError = true }
            } label: {
                Label(NSLocalizedString("Delete", comment: "Delete"), systemImage: AppSymbol.trash)
            }
        }
    }

    private func acceptImports(_ work: () throws -> Int) {
        do {
            if try work() > 0 { HapticManager.shared.success() }
        } catch {
            AppLog.error(.store, "❌ [ShortcutCandidatesView] 가져온 단축어를 넣지 못했다(임시함에 남김): \(error.localizedDescription)")
            showImportError = true
        }
    }

    // MARK: - 줄

    private func header(_ title: String) -> some View {
        Text(title).textCase(nil)
    }

    /// 복사한 글 한 줄. 누르면 단축어로 저장 시트. 카드번호 같은 것은 끝 네 자리만 보인다.
    private func clipRow(_ clip: SmartClipboardHistory, count: Int?) -> some View {
        let row = KeyboardShelfRow(clip: clip)
        return Button {
            HapticManager.shared.light()
            clipToSave = clip
        } label: {
            HStack(spacing: 12) {
                Image(systemName: row.icon)
                    .foregroundColor(theme.textMuted)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.preview)
                        .foregroundColor(theme.text)
                        .lineLimit(2)
                    if let count {
                        Text(String(format: NSLocalizedString("키보드에서 %d번 넣었어요", comment: "Candidates tab: how many times this copied text was inserted from the keyboard. %d is the count"), count))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: AppSymbol.plus)
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.accent)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(NSLocalizedString("단축어로 저장", comment: "Save to memo sheet title"))
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) { candidates.delete(clip) } label: {
                Label(NSLocalizedString("Delete", comment: "Delete"), systemImage: AppSymbol.trash)
            }
        }
    }

    /// 자주 친 말 한 줄. 누르면 단축어로 저장 시트. 밀어서 지우면 그 말은 다시 세지 않는다.
    private func typedRow(_ text: String, count: Int) -> some View {
        Button {
            HapticManager.shared.light()
            clipToSave = SmartClipboardHistory(content: text)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: AppSymbol.keyboard)
                    .foregroundColor(theme.textMuted)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(text)
                        .foregroundColor(theme.text)
                        .lineLimit(2)
                    Text(String(format: NSLocalizedString("자판으로 %d번 쳤어요", comment: "Candidates tab: how many times this phrase was typed on the keyboard. %d is the count"), count))
                        .font(.caption)
                        .foregroundColor(theme.textMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: AppSymbol.plus)
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.accent)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(NSLocalizedString("단축어로 저장", comment: "Save to memo sheet title"))
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) { candidates.dismissTyped(text) } label: {
                Label(NSLocalizedString("Delete", comment: "Delete"), systemImage: AppSymbol.trash)
            }
        }
    }

    /// 만들다 만 단축어 한 줄. 누르면 이어 쓴다. 잠근 단축어로 만들던 것은 본문을 보이지 않는다.
    private func draftRow(_ draft: SavedDraft) -> some View {
        Button {
            HapticManager.shared.light()
            draftToResume = draft
        } label: {
            HStack(spacing: 12) {
                Image(systemName: draft.isSecure ? AppSymbol.lockFill : AppSymbol.squareAndPencil)
                    .foregroundColor(theme.textMuted)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(draft.displayTitle)
                        .foregroundColor(theme.text)
                        .lineLimit(1)
                    if !draft.isSecure, !draft.keyword.isEmpty, !draft.previewLine.isEmpty {
                        Text(draft.previewLine)
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: AppSymbol.pencil)
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.accent)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(NSLocalizedString("이어서 쓰기", comment: "Keyboard drafts tab: row button that opens the app to finish this unfinished shortcut"))
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) { drafts.remove(draft.id) } label: {
                Label(NSLocalizedString("Delete", comment: "Delete"), systemImage: AppSymbol.trash)
            }
        }
    }

    /// 빠른 메모 한 줄. 누르면 고치고, 거기서 단축어로 옮긴다(보관함과 같은 시트).
    private func noteRow(_ note: QuickNote) -> some View {
        Button {
            HapticManager.shared.light()
            noteToEdit = note
        } label: {
            HStack(spacing: 12) {
                Image(systemName: note.hasImages ? AppSymbol.photo : AppSymbol.trayFull)
                    .foregroundColor(theme.textMuted)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                Text(note.displayTitle)
                    .foregroundColor(theme.text)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: AppSymbol.plus)
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.accent)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) { quickNotes.remove(note.id, deleteImages: true) } label: {
                Label(NSLocalizedString("Delete", comment: "Delete"), systemImage: AppSymbol.trash)
            }
        }
    }

    // MARK: - 자주 친 말 켜기

    /// 꺼져 있을 때만 '자주 친 말' 칸에 선다. 켜면 친 말이 여기 오르기 시작하고, 끄기는 설정 ▸ 키보드에서 한다.
    private var typedToggle: some View {
        Toggle(isOn: $learnsTypedPhrases) {
            Text(NSLocalizedString("자주 친 말 단축어로 권하기", comment: "Toggle: count phrases typed on the keyboard and suggest saving frequent ones as snippets"))
                .foregroundColor(theme.text)
        }
    }

    // MARK: - 빈 화면

    /// 탭은 후보가 있을 때만 서지만, 보는 중에 마지막 것을 지우면 여기에 닿는다.
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: AppSymbol.trayFull)
                .font(.system(size: 46, weight: .light))
                .foregroundColor(theme.textFaint)
                .accessibilityHidden(true)
            Text(NSLocalizedString("정리할 것이 없어요", comment: "Candidates tab: empty state title"))
                .font(.headline)
                .foregroundColor(theme.text)
            Text(NSLocalizedString("복사한 글, 만들다 만 단축어, 빠른 메모가 여기 모여요. 단축어로 만들 것을 골라 보세요.", comment: "Candidates tab: empty state description"))
                .font(.subheadline)
                .foregroundColor(theme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
