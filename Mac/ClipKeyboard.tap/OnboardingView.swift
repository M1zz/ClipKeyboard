//
//  OnboardingView.swift
//  ClipKeyboard.tap
//
//  Created by Claude on 2025-12-14.
//
//  처음 켠 사람에게 세 단계로 핵심을 한 번 해 보게 한다.
//   ① 자주 쓰는 말을 하나 저장한다 (진짜 단축어로 남는다).
//   ② 아래 칸에서 ⌃⇧V → 방금 저장한 것을 고르고 → ⌘V. 실제 빠른 붙여넣기 패널을 그대로 쓴다.
//   ③ 메뉴 막대에 산다는 것만 알리고 끝낸다 (단축어 목록 열기 · 나중에).
//
//  권한은 묻지 않는다. 단축키(Carbon 핫키)도 붙여넣기(사람이 누르는 ⌘V)도 손쉬운 사용 권한이 필요 없다
//  (직접 ⌘V 를 눌러 주는 길은 심사 거절로 없앴다: MacPasteFlow 주석).
//  첫 실행 판단은 `MacOnboarding.showIfFirstRun()`, 도움말 메뉴로 다시 보는 것은 통계에 세지 않는다.
//

import SwiftUI
import AppKit

@MainActor
enum MacOnboarding {
    /// 새로 깐 사람에게만 띄운다. 이미 쓰던 사람(단축어가 있거나 예시를 심은 적 있음)은 본 것으로 적는다.
    /// iCloud 자동 복원 뒤, 예시 심기 **앞에** 부른다 - 심고 나면 새 사람인지 알 수 없다.
    static func showIfFirstRun() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: DefaultsKey.hasCompletedOnboarding) else { return }
        // 시험 실행 중에는 띄우지 않는다 (촬영 모드는 AppDelegate 가 이보다 먼저 빠진다).
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }

        let hasMemos = !((try? MemoStore.shared.load(type: .memo)) ?? []).isEmpty
        if hasMemos || defaults.bool(forKey: MacSampleSeeder.seededKey) {
            defaults.set(true, forKey: DefaultsKey.hasCompletedOnboarding)
            return
        }
        WindowManager.shared.openOnboardingWindow(firstRun: true)
    }
}

struct OnboardingView: View {
    /// 첫 실행에 저절로 뜬 것인가. 도움말 메뉴로 다시 본 것은 이벤트를 보내지 않는다.
    let isFirstRun: Bool
    let onClose: () -> Void

    private enum Step: Int, CaseIterable { case save, paste, start }

    @State private var step: Step = .save
    @State private var text = ""
    /// ①에서 저장한 값 - ②에서 붙여넣었는지 알아보는 데 쓴다.
    @State private var savedValue = ""
    @State private var practice = ""
    @State private var finished = false
    @FocusState private var fieldFocused: Bool

    private var didPaste: Bool {
        !savedValue.isEmpty && practice.contains(savedValue)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: MacSpacing.lg) {
                    stepDots
                    content
                        .id(step)
                        .transition(MacMotion.isReduced ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                }
                .padding(MacSpacing.xl)
                .frame(maxWidth: .infinity)
            }
            Divider()
            footer
                .padding(MacSpacing.lg)
        }
        .frame(minWidth: 460, minHeight: 440)
        .onAppear { focusField() }
        // 창의 닫기 단추로 닫으면 건너뛴 것으로 센다.
        .onDisappear { finish(completed: false) }
    }

    // MARK: 단계

    @ViewBuilder
    private var content: some View {
        switch step {
        case .save:
            header(icon: "square.and.pencil",
                   title: NSLocalizedString("Save something you type often", comment: "Onboarding step 1 title"),
                   body: NSLocalizedString("An email address, your home address, a reply you send every day. Type it once and reuse it anywhere.", comment: "Onboarding step 1 body"))
            TextField(NSLocalizedString("e.g. hello@example.com", comment: "Onboarding step 1 field placeholder"), text: $text)
                .textFieldStyle(.roundedBorder)
                .font(MacFont.body)
                .focused($fieldFocused)
                .onSubmit(save)
                .accessibilityLabel(NSLocalizedString("Save something you type often", comment: "Onboarding step 1 title"))

        case .paste:
            header(icon: "keyboard",
                   title: NSLocalizedString("Now paste it with ⌃⇧V", comment: "Onboarding step 2 title"),
                   body: NSLocalizedString("Click the box below and press ⌃⇧V. Choose what you just saved, then press ⌘V.", comment: "Onboarding step 2 body"))
            TextField(NSLocalizedString("Paste here", comment: "Onboarding step 2 practice field placeholder"), text: $practice)
                .textFieldStyle(.roundedBorder)
                .font(MacFont.body)
                .focused($fieldFocused)
                .onSubmit(next)
            if didPaste {
                Label(NSLocalizedString("That's it. It works the same in any app.", comment: "Onboarding step 2: shown after pasting"),
                      systemImage: "checkmark.circle.fill")
                    .font(MacFont.rowTitle)
                    .macSuccessText()
                    .transition(MacMotion.pop)
                    .onAppear {
                        MacA11y.announce(NSLocalizedString("That's it. It works the same in any app.", comment: "Onboarding step 2: shown after pasting"))
                    }
            } else {
                Text(NSLocalizedString("You can also open it from the ClipKeyboard icon in the menu bar.", comment: "Onboarding step 2 hint"))
                    .font(MacFont.secondary)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

        case .start:
            header(icon: "menubar.arrow.up.rectangle",
                   title: NSLocalizedString("You're all set", comment: "Onboarding step 3 title"),
                   body: NSLocalizedString("ClipKeyboard lives in the menu bar. Press ⌃⇧V in any app to paste, or ⌃⇧N to save something new.", comment: "Onboarding step 3 body"))
        }
    }

    private func header(icon: String, title: String, body: String) -> some View {
        VStack(spacing: MacSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: MacIcon.hero))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text(title)
                .font(MacFont.screenTitle)
                .accessibilityAddTraits(.isHeader)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(body)
                .font(MacFont.secondary)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var stepDots: some View {
        HStack(spacing: MacSpacing.sm) {
            ForEach(Step.allCases, id: \.self) { item in
                Circle()
                    .fill(item == step ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.secondary.opacity(0.3)))
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(format: NSLocalizedString("Step %d of %d", comment: "Onboarding: VoiceOver step position"),
                                   step.rawValue + 1, Step.allCases.count))
    }

    // MARK: 단추 (Return 다음 · Esc 건너뛰기)

    private var footer: some View {
        HStack {
            if step == .start {
                Button(NSLocalizedString("나중에", comment: "Onboarding: finish without opening anything")) {
                    finish(completed: true)
                    onClose()
                }
                .keyboardShortcut(.cancelAction)
            } else {
                Button(NSLocalizedString("Skip", comment: "Onboarding: skip button")) {
                    finish(completed: false)
                    onClose()
                }
                .keyboardShortcut(.cancelAction)
            }
            Spacer()
            primaryButton
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
        }
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch step {
        case .save:
            Button(NSLocalizedString("저장", comment: "Onboarding step 1: save button"), action: save)
                .disabled(trimmed.isEmpty)
        case .paste:
            Button(NSLocalizedString("Next", comment: "Onboarding: next button"), action: next)
        case .start:
            Button(NSLocalizedString("Open My Snippets", comment: "Onboarding step 3: open the snippet list")) {
                finish(completed: true)
                onClose()
                WindowManager.shared.openMemoListWindow()
            }
        }
    }

    // MARK: 동작

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// 진짜 단축어로 저장한다 - 단축어 추가 창(MemoAddView)과 같은 길.
    private func save() {
        let value = trimmed
        guard !value.isEmpty else { return }
        do {
            var memos = try MemoStore.shared.load(type: .memo)
            let tokens = value.extractTemplatePlaceholders()
            let kind: MacItemKind = tokens.isEmpty ? .snippet : .template
            guard MacPlan.shared.requireRoom(for: kind, among: memos) else { return }
            let firstLine = value.split(separator: "\n").first.map(String.init) ?? value
            memos.append(Memo(title: String(firstLine.prefix(40)), value: value,
                              isTemplate: !tokens.isEmpty, templateVariables: tokens))
            try MemoStore.shared.save(memos: memos, type: .memo)
            MacUsageReporting.record(event: "memo_create")
            savedValue = value
            next()
        } catch {
            print("❌ [Onboarding] 저장 실패: \(error)")
        }
    }

    private func next() {
        guard let following = Step(rawValue: step.rawValue + 1) else { return }
        macWithAnimation(.easeInOut(duration: 0.25)) { step = following }
        focusField()
    }

    private func focusField() {
        fieldFocused = false
        DispatchQueue.main.async { fieldFocused = step != .start }
    }

    /// 본 것으로 적고, 첫 실행이었으면 끝냈는지 건너뛰었는지 한 번만 보낸다.
    private func finish(completed: Bool) {
        guard !finished else { return }
        finished = true
        UserDefaults.standard.set(true, forKey: DefaultsKey.hasCompletedOnboarding)
        guard isFirstRun else { return }
        MacUsageReporting.record(event: completed ? "onboarding_completed" : "onboarding_skipped",
                                 countsAsEngagement: false)
    }
}

// MARK: - Preview
#Preview {
    OnboardingView(isFirstRun: false) {}
}
