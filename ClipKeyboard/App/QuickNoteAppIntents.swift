//
//  QuickNoteAppIntents.swift
//  ClipKeyboard
//
//  빠른 메모(Inbox) 캡처를 위한 App Intents - Shortcuts·Siri·액션 버튼·Spotlight 어디서든
//  앱을 켜지 않고 보관함에 던져 넣을 수 있게 한다(애플 "빠른 메모"의 시스템-전역 캡처에 대응).
//

import AppIntents
import Foundation

// MARK: - Add Quick Note (background capture)

/// 텍스트를 받아 보관함에 추가하는 인텐트. 앱을 띄우지 않고 백그라운드에서 실행된다.
struct AddQuickNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Quick Note"
    static var description = IntentDescription("Quickly capture text into your ClipKeyboard inbox to decide later whether to keep it as a keyboard memo.")
    static var openAppWhenRun: Bool = false

    @Parameter(
        title: "Note",
        description: "The text to capture.",
        requestValueDialog: "What do you want to capture?"
    )
    var text: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .result(dialog: "Nothing to save.")
        }
        let saved = QuickNoteStore.shared.add(QuickNote(text: trimmed, source: "shortcut"))
        // 앱을 띄우지 않는 인텐트라 화면 없이 깨어났을 수 있다. 그 런치를 여기서 닫는다
        // (`LaunchGuard.closeIfBackgroundLaunch`). 메인에서 본다.
        await MainActor.run { LaunchGuard.closeIfBackgroundLaunch("add-quick-note-intent") }
        // 담지 못했으면 "저장했어요" 라고 말하지 않는다. 사용자가 믿고 원본을 지운다.
        guard saved else { return .result(dialog: "Couldn't save. Unlock your iPhone and try again.") }
        return .result(dialog: "Saved to your ClipKeyboard inbox.")
    }
}

// MARK: - Open Inbox (foreground)

/// 보관함 화면을 바로 여는 인텐트(Control Center 버튼·액션 버튼에서 "받은편지함 열기"용).
struct OpenQuickNoteInboxIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Inbox"
    static var description = IntentDescription("Open the ClipKeyboard inbox of quick notes.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        // 콜드 런치에선 알림 구독자가 아직 없을 수 있어 보류 플래그도 켠다(리스트가 소비 시 해제).
        AppGroup.defaults?.set(true, forKey: DefaultsKey.pendingOpenQuickNoteInbox)
        NotificationCenter.postOnMain(name: .openQuickNoteInbox, object: nil)
        return .result()
    }
}

// MARK: - App Shortcuts

struct ClipKeyboardAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddQuickNoteIntent(),
            phrases: [
                "Write a quick note in \(.applicationName)",
                "Add a quick note to \(.applicationName)",
                "Save to \(.applicationName) inbox",
                "New quick note in \(.applicationName)"
            ],
            shortTitle: "Add Quick Note",
            systemImageName: "tray.and.arrow.down.fill"
        )
        AppShortcut(
            intent: CaptureClipboardIntent(),
            phrases: [
                "Save my clipboard to \(.applicationName)",
                "Capture clipboard in \(.applicationName)",
                "Save what I copied to \(.applicationName)"
            ],
            shortTitle: "Capture Clipboard",
            systemImageName: "doc.on.clipboard"
        )
        AppShortcut(
            intent: CopyClipMemoIntent(),
            phrases: [
                "Copy one of my snippets from \(.applicationName)",
                "Copy \(\.$memo) from \(.applicationName)",
                "Copy \(\.$memo) with \(.applicationName)",
                "Copy a snippet from \(.applicationName)"
            ],
            shortTitle: "Copy Snippet",
            systemImageName: "doc.on.doc"
        )
        AppShortcut(
            intent: GetClipMemoValueIntent(),
            phrases: [
                "Read me a snippet from \(.applicationName)",
                "What’s my \(\.$memo) in \(.applicationName)",
                "Tell me \(\.$memo) from \(.applicationName)",
                "Get a snippet from \(.applicationName)"
            ],
            shortTitle: "Get Snippet",
            systemImageName: "text.quote"
        )
        AppShortcut(
            intent: OpenQuickNoteInboxIntent(),
            phrases: [
                "Show my inbox in \(.applicationName)",
                "Open \(.applicationName) inbox"
            ],
            shortTitle: "Open Inbox",
            systemImageName: "tray.full"
        )
    }
}
