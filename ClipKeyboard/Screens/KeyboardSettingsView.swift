//
//  KeyboardSettingsView.swift
//  ClipKeyboard
//
//  설정 > 키보드
//

import SwiftUI
import LeeoKit

/// 키보드 - 키보드로 입력할 때 일어나는 일을 전부 여기로 모은다.
/// 붙여넣기 알림은 예전에 "데이터 & 보안"에 있었지만 보안이 아니라 입력 동작이다.
struct KeyboardSettingsView: View {

    @Environment(\.appTheme) private var theme
    @State private var showKeyboardGuide = false
    @State private var showFullAccessGuide = false
    /// 전체 접근. 키보드가 다른 프로세스에서 적으므로 `@AppStorage` 로는 바뀐 것을 모른다(`FullAccessStatus`).
    @ObservedObject private var fullAccess = FullAccessStatus.shared
    /// 키보드에서 빈칸을 채울 때 한 칸만 펼칠지. App Group - 키보드도 같은 값을 읽는다.
    @AppStorage(DefaultsKey.keyboardCompactPlaceholders, store: AppGroup.defaults)
    private var compactPlaceholders: Bool = true
    /// 단축어를 넣은 뒤 쓰던 키보드로 돌아갈지. App Group - 키보드가 같은 값을 읽는다.
    @AppStorage(KeyboardPrefs.returnAfterSnippet.key, store: AppGroup.defaults)
    private var returnAfterSnippet: Bool = KeyboardPrefs.returnAfterSnippet.fallback
    /// 키보드에서 진동을 울릴지. App Group - 키보드가 같은 값을 읽는다.
    @AppStorage(KeyboardPrefs.vibrates.key, store: AppGroup.defaults)
    private var vibrates: Bool = KeyboardPrefs.vibrates.fallback
    /// 텍스트 대치를 스페이스에서 바꿀지. App Group - 키보드가 같은 값을 읽는다.
    @AppStorage(KeyboardPrefs.autoTextReplacement.key, store: AppGroup.defaults)
    private var autoTextReplacement: Bool = KeyboardPrefs.autoTextReplacement.fallback
    /// 자주 넣는 단축어를 배워 띠에 꺼낼지. App Group - 키보드가 같은 값을 읽는다.
    @AppStorage(KeyboardPrefs.learnsPicks.key, store: AppGroup.defaults)
    private var learnsPicks: Bool = KeyboardPrefs.learnsPicks.fallback
    @AppStorage(KeyboardPrefs.learnsTypedPhrases.key, store: AppGroup.defaults)
    private var learnsTypedPhrases: Bool = KeyboardPrefs.learnsTypedPhrases.fallback
    @AppStorage(KeyboardPrefs.showsTypingKey.key, store: AppGroup.defaults)
    private var showsTypingKey: Bool = KeyboardPrefs.showsTypingKey.fallback

    var body: some View {
        List {
            setupSection
            typingSection
            helpSection
        }
        .settingsCategoryChrome(title: NSLocalizedString("키보드", comment: "Settings section: keyboard"))
        .sheet(isPresented: $showKeyboardGuide) {
            KeyboardSetupOnboardingView { showKeyboardGuide = false }
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showFullAccessGuide) {
            FullAccessGuideView()
        }
        // 설정에서 켜고 돌아와 키보드를 한 번 띄우면 그 자리에서 바뀌게 보이는 동안 다시 읽는다.
        .task { await fullAccess.watch() }
    }

    // MARK: - 섹션

    /// 키보드의 말과 모양. 가장 자주 찾는 것이라 맨 위다.
    ///
    /// ⚠️ 예전에는 이 줄들이 설정 가이드 · 전체 접근 같은 안내와 한 묶음이었고, 머리말이
    ///    "iOS 설정 > 일반 > 키보드에서 추가할 수 있어요" 였다. 그래서 입력 언어를 iOS 설정에서
    ///    더하는 줄로 읽혔다(사용자 의견, 2026-11). 고치는 것과 안내를 나눈다.
    private var setupSection: some View {
        Section {
            FoldLink(destination: TypingLanguagesSettings()) {
                Label(NSLocalizedString("입력 언어", comment: "Settings: typing languages screen title"),
                      systemImage: AppSymbol.globe)
            }
            FoldLink(destination: KeyboardLayoutSettings()) {
                Label(NSLocalizedString("키보드 레이아웃", comment: "Keyboard layout"),
                      systemImage: AppSymbol.rectangle3Group)
            }
            // 치다가 위 띠에 뜰 낱말을 직접 넣는다(`SuggestionWords`, 사용자 요청 2026-12).
            FoldLink(destination: SuggestionWordsSettingsView()) {
                Label(NSLocalizedString("추천 낱말", comment: "Settings: screen title for custom words suggested while typing"),
                      systemImage: AppSymbol.textCursor)
            }
        }
    }

    /// 키보드를 켜고 다루는 법. 고치는 줄이 아니라 읽는 안내다.
    private var helpSection: some View {
        Section {
            // 시트 버튼 - Label 텍스트에 .primary를 명시해 파란색 tint 방지
            Button {
                HapticManager.shared.light()
                showKeyboardGuide = true
            } label: {
                HStack {
                    Label {
                        Text(NSLocalizedString("키보드 설정 가이드", comment: "Keyboard setup guide"))
                            .foregroundStyle(Color.primary)
                    } icon: {
                        Image(systemName: AppSymbol.keyboardBadgeEye)
                    }
                    Spacer()
                    // 시스템 디스클로저 인디케이터와 동일한 톤·크기로 맞춤
                    // (형제 NavigationLink 행들의 기본 chevron과 일치시키기 위함)
                    Image(systemName: AppSymbol.chevronForward)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(uiColor: .tertiaryLabel))
                        .accessibilityHidden(true)
                }
            }
            .accessibilityHint(NSLocalizedString("단계별 키보드 설정 가이드를 엽니다", comment: "Open keyboard setup guide hint"))

            // 전체 접근 - 꺼져 있으면 진동·복사한 글 꺼내기가 말없이 안 된다. 상태를 오른쪽에 말한다.
            Button {
                HapticManager.shared.light()
                showFullAccessGuide = true
            } label: {
                HStack {
                    Label {
                        Text(NSLocalizedString("전체 접근 허용", comment: "Settings row: keyboard Full Access"))
                            .foregroundStyle(Color.primary)
                    } icon: {
                        Image(systemName: AppSymbol.lockShieldFill)
                    }
                    Spacer()
                    // 꺼짐만 주황이다. 꺼져 있으면 기능이 말없이 안 되므로 계속 눈에 띄게 둔다.
                    Text(fullAccess.label)
                        .foregroundStyle(fullAccess.state == .off ? Color.orange : Color.secondary)
                    Image(systemName: AppSymbol.chevronForward)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(uiColor: .tertiaryLabel))
                        .accessibilityHidden(true)
                }
            }
            .accessibilityHint(NSLocalizedString("전체 접근 허용이 무엇이고 어떻게 켜는지 봅니다", comment: "Full Access settings row hint"))

            FoldLink(destination: OnlyThisKeyboardGuideView()) {
                Label(NSLocalizedString("클립키보드 하나로 쓰기", comment: "Only-this-keyboard guide title"),
                      systemImage: AppSymbol.keyboard)
            }
            FoldLink(destination: CopyPasteView()) {
                Label(NSLocalizedString("붙여넣기 알림 허용 끄기", comment: "Paste notification settings title"),
                      systemImage: AppSymbol.docOnClipboard)
            }
            // 복사하고 동작 버튼(또는 제어 센터)을 누르면 키보드 '최근'에 담긴다.
            FoldLink(destination: ActionButtonGuideView()) {
                Label(NSLocalizedString("버튼 한 번으로 담기", comment: "Action Button capture guide title"),
                      systemImage: AppSymbol.buttonProgrammable)
            }
        } header: {
            Text(NSLocalizedString("도움말", comment: "Help"))
        }
    }

    /// 키보드로 입력하는 동안 일어나는 일.
    private var typingSection: some View {
        Section {
            // 사용자 의견에서 왔다(2026-12): "넣은 키보드가 불편하다, 빼고 클립보드로만 쓰게 해 달라."
            // 끄면 키보드가 늘 단축어 판으로 열리도록 마지막 판도 단축어로 돌려 둔다.
            Toggle(isOn: $showsTypingKey) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("자판 버튼 보이기", comment: "Toggle: show the button that switches the keyboard to its own letter keys"))
                        Text(NSLocalizedString("끄면 키보드에서 자판 버튼을 감추고 단축어와 복사한 글만 보여요. 글은 쓰던 키보드로 치면 돼요.",
                                               comment: "Footer for the show typing key toggle: when off, the keyboard shows only snippets and copied text"))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } icon: {
                    Image(systemName: AppSymbol.keyboard)
                }
            }
            .onChange(of: showsTypingKey) { _, on in
                if !on { AppGroup.defaults?.set(KeyboardInputMode.snippets.rawValue, forKey: TypingPrefs.modeKey) }
            }
            // 사용자 요청에서 왔다: "입력 시 진동없도록 설정했으면 좋겠어서."
            Toggle(isOn: $vibrates) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("키보드 진동", comment: "Toggle: vibrate when using the keyboard"))
                        Text(NSLocalizedString("끄면 키를 눌러도 진동이 울리지 않아요. 키 소리는 iOS 설정을 따라요.", comment: "Footer for the keyboard vibration toggle. Key click sound follows the iOS system setting."))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } icon: {
                    Image(systemName: AppSymbol.iphoneRadiowaves)
                }
            }
            // 사용자 요청에서 왔다: "단축어 입력하면 쓰던 키보드로 돌아오게 해줘. 누구는 다시 안 돌아가고 싶을 수 있으니까."
            // ⚠️ iOS 는 '앞 키보드' 로 가는 길을 주지 않는다. 목록의 다음 키보드로 간다는 것을 그대로 적는다.
            Toggle(isOn: $returnAfterSnippet) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("단축어 넣고 쓰던 키보드로", comment: "Toggle: switch back to the previous keyboard after inserting a snippet"))
                        Text(NSLocalizedString("단축어를 넣으면 키보드 목록의 다음 키보드로 넘어가요. 보통 쓰던 키보드예요. 이 키보드로 글을 친 뒤에는 넘어가지 않아요.", comment: "Footer for the switch-back-after-snippet toggle. iOS can only go to the next keyboard in the user's list, not the previous one."))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } icon: {
                    Image(systemName: AppSymbol.arrowUturnBackward)
                }
            }
            // 사용자 요청에서 왔다: "키보드 익스텐션에 애플의 텍스트 대치도 구현해 줄 수 있어?"
            Toggle(isOn: $autoTextReplacement) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("텍스트 대치", comment: "Toggle: apply the iPhone's Text Replacement while typing on this keyboard"))
                        Text(NSLocalizedString("설정 > 일반 > 키보드 > 텍스트 대치에 넣어 둔 단축을 치고 스페이스를 누르면 문구로 바꿔요. 바로 지우기를 누르면 되돌려요. 한 단축에 문구가 여럿이면 위 칩에서 골라요.", comment: "Footer for the text replacement toggle. The chips are the suggestion buttons shown above the keys."))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } icon: {
                    Image(systemName: AppSymbol.textCursor)
                }
            }
            // 사용자 요청에서 왔다: "자주 쓰는 키값을 키보드에서 학습해서 적절하게 단축어를 꺼내 주고 싶다."
            // 끄면 배운 것도 지운다. 끈 사람의 기기에 남겨 둘 까닭이 없다.
            Toggle(isOn: $learnsPicks) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("자주 넣는 단축어 꺼내 주기", comment: "Toggle: the keyboard learns which snippet you insert after a word and suggests it"))
                        Text(NSLocalizedString("어떤 말 뒤에, 무엇 다음에, 어떤 칸에서 어떤 단축어를 넣는지 기기 안에서만 세어 먼저 띄워요. 친 글과 넣은 내용은 남기지 않아요. 끄면 배운 것도 지워요.", comment: "Footer for the learned snippet suggestions toggle: the keyboard counts, on this device only, which snippet is inserted after which word, after which other snippet, and in which kind of text field, then offers it first. Typed text and snippet contents are never recorded"))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } icon: {
                    Image(systemName: AppSymbol.sparkles)
                }
            }
            .onChange(of: learnsPicks) { _, on in if !on { ShortcutLearning.forgetAll() } }
            // 사용자 요청에서 왔다: "자판으로 직접 친 표현도 세서 임시함에 올려 단축어로 권하자.
            // 대신 앱에서 강조해 줘. 우리는 서버가 없다." 끄면 센 것도 지운다(`TypedPhrases`).
            Toggle(isOn: $learnsTypedPhrases) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("자주 친 말 단축어로 권하기", comment: "Toggle: count phrases typed on the keyboard and suggest saving frequent ones as snippets"))
                        Text(NSLocalizedString("같은 말을 자판으로 세 번 넘게 치면 임시함에 올려 단축어로 만들자고 권해요. 이 아이폰 안에서만 세고, 클립키보드는 따로 쓰는 서버가 없어 어디로도 보내지 않아요. 한 번만 친 말은 글로 남기지 않고, 숫자·이메일·링크가 든 말과 비밀번호·번호 칸은 세지 않아요. 끄면 센 것도 지워요.",
                                               comment: "Footer for the typed phrase suggestions toggle: on-device only, no server, what is never counted"))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } icon: {
                    Image(systemName: AppSymbol.lockShieldFill)
                }
            }
            .onChange(of: learnsTypedPhrases) { _, on in
                if !on {
                    TypedPhrases.forgetAll()
                    ShortcutCandidates.shared.reload()
                }
            }
            // 빈칸이 여럿인 단축어를 키보드에서 채울 때의 모양.
            // 사용자 요청에서 왔다: "빈칸이 여러 개일 때 스크롤이 번거로워서요."
            Toggle(isOn: $compactPlaceholders) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("빈칸 한 칸씩 채우기", comment: "Compact placeholder filling toggle"))
                        Text(NSLocalizedString("채우는 칸만 펼치고 나머지는 한 줄로 접어요. 빈칸이 여럿이어도 굴리지 않고 다 보입니다. 끄면 전부 펼쳐요.", comment: "Compact placeholder filling footer"))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } icon: {
                    Image(systemName: AppSymbol.rectangleCompressVertical)
                }
            }
            // 온디바이스 AI(iOS 26+). 설명은 행 안에 둔다 - 예전에는 이 행 하나만을 위한
            // 섹션이 따로 있었고, 섹션 머리말이 내용보다 길었다.
            FoldLink(destination: AISettingsView()) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("Apple Intelligence", comment: "AI settings status row title"))
                        Text(NSLocalizedString("클립보드 AI 분류·붙여넣기 앱 제안·번역. 모든 처리는 기기 안에서만 이루어져요.", comment: "AI settings entry footer"))
                            .font(.caption)
                            .foregroundColor(theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } icon: {
                    Image(systemName: AppSymbol.sparkles)
                }
            }
        }
    }
}
