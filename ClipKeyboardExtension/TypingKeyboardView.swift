//
//  TypingKeyboardView.swift
//  ClipKeyboardExtension
//
//  **자판.** 시스템 키보드 없이 우리 키보드만으로 글을 치게 한다.
//
//  사용자는 쓰던 키보드를 지우고 이 키보드 하나로 친다. 단축어 판과 자판은 맨 아랫줄의 단축어 키로 오간다.
//  배열은 `TypingLayouts`, 글자 넣기는 `TypingEngines`. 여기는 키를 그리고 손가락을 받는 일만 한다.
//
//  ⚠️ 키보드 확장은 제 영역 밖에 그릴 수 없다. 그래서 길게 눌러 나오는 글자, 한자 후보는
//     키 위로 띄우지 않고 **맨 위 띠**에 세운다(맨 윗줄 키 위로는 그릴 자리가 없다).
//     누를 때 솟는 미리보기 풍선만은 키 위에 그린다. 맨 윗줄 풍선은 띠 높이 안에서 끝낸다.
//  ⚠️ 키 크기는 판의 폭과 높이로 계산한다. 키보드 높이 설정 · 언어(3줄 · 4줄)가 달라도 넘치지 않는다.
//

import SwiftUI
import UIKit

// MARK: - 설정 값

/// 자판 설정. 앱(설정 화면)과 키보드가 App Group 으로 같이 본다.
enum TypingPrefs {
    /// 켜 둔 언어들(순서대로, 쉼표로 이은 rawValue).
    static let languagesKey = DefaultsKey.keyboardTypingLanguages
    /// 지금 치는 언어(rawValue).
    static let currentKey = DefaultsKey.keyboardTypingCurrent
    /// 한국어 자판 모양(dubeolsik · cheonjiin).
    static let koreanLayoutKey = DefaultsKey.keyboardKoreanLayout
    /// 일본어 자판 모양(romaji · flick).
    static let japaneseLayoutKey = DefaultsKey.keyboardJapaneseLayout
    /// 키보드를 열면 어느 판이 먼저인가(typing · snippets).
    static let modeKey = DefaultsKey.keyboardInputMode

    /// 저장된 문자열을 언어 목록으로. 비어 있으면 그 사람의 언어 + 영어(`userLanguageCodes`).
    ///
    /// ⚠️ 예전 설정에서 "한국어 입력" 을 켜 둔 사람(`keyboardKoreanEnabled`)은 기기 언어가 무엇이든
    ///    한국어를 넣는다. 켜 둔 것을 업데이트가 빼앗지 않게.
    static func languages(from raw: String, koreanWasEnabled: Bool = AppGroup.defaults?.bool(forKey: DefaultsKey.keyboardKoreanEnabled) ?? false) -> [TypingLanguage] {
        let parsed = raw.split(separator: ",").compactMap { TypingLanguage(rawValue: String($0)) }
        var unique: [TypingLanguage] = []
        for lang in parsed where !unique.contains(lang) { unique.append(lang) }
        guard unique.isEmpty else { return unique }
        var picked = TypingLanguage.defaults(userLanguages: userLanguageCodes())
        if koreanWasEnabled && !picked.contains(.ko) { picked.insert(.ko, at: 0) }
        return picked
    }

    /// 그 사람의 언어 코드, 앞이 먼저다: 앱에서 고른 언어 → 기기 언어 → iOS 에 켜 둔 키보드의 언어.
    ///
    /// ⚠️ 켜 둔 키보드 목록(`AppleKeyboards`)은 앱만 읽을 수 있다. 앱이 `noteEnabledKeyboards()` 로
    ///    App Group 에 적어 둔 것을 본다. 앱을 아직 안 열었으면 그 몫은 빈다.
    static func userLanguageCodes(defaults: UserDefaults? = AppGroup.defaults,
                                  preferred: [String] = Locale.preferredLanguages) -> [String] {
        var codes: [String] = []
        if let app = defaults?.string(forKey: DefaultsKey.appLanguage),
           !app.isEmpty, app != AppLanguage.system.rawValue {
            codes.append(app)
        }
        codes += preferred
        codes += defaults?.stringArray(forKey: DefaultsKey.keyboardUserKeyboardLanguages) ?? []
        return codes
    }

    /// iOS 에 켜 둔 키보드의 언어를 App Group 에 적는다. 앱이 처음 뜰 때 부른다.
    /// 키보드는 이 목록을 스스로 못 읽는다(`AppleKeyboards` 는 앱의 표준 UserDefaults 에만 비친다).
    static func noteEnabledKeyboards(_ keyboards: [String]? = UserDefaults.standard.array(forKey: "AppleKeyboards") as? [String],
                                     defaults: UserDefaults? = AppGroup.defaults) {
        guard let keyboards else { return }
        let codes = TypingLanguage.languageCodes(fromAppleKeyboards: keyboards)
        guard defaults?.stringArray(forKey: DefaultsKey.keyboardUserKeyboardLanguages) != codes else { return }
        defaults?.set(codes, forKey: DefaultsKey.keyboardUserKeyboardLanguages)
    }

    /// 기존 사용자의 처음 목록을 한 번 저장해 둔다. 앱과 키보드가 각자 처음 뜰 때 부른다(한 번만 돈다).
    ///
    /// 왜: 처음 목록이 "기기 언어 + 영어" 에서 "앱 언어 · 기기 언어 · 켜 둔 키보드의 언어 + 영어" 로 바뀌었다.
    /// 목록은 설정에서 손대기 전까지 저장되지 않고 뜰 때마다 계산되므로, 그냥 바꾸면 이미 쓰던 사람의
    /// 언어 키가 업데이트한 날 말없이 다른 순서로 돈다. 그래서 **키보드를 이미 띄운 적이 있는 사람**은
    /// 예전 목록을 저장해 그대로 둔다.
    ///
    /// ⚠️ 키보드에서는 `keyboardExtensionDidLoad` 를 적기 **전에** 불러야 한다. 그 값이 "예전에 띄운 적 있음" 의 증거다.
    static func keepLegacyDefaultIfNeeded(defaults: UserDefaults? = AppGroup.defaults,
                                          preferred: [String] = Locale.preferredLanguages) {
        guard let defaults, !defaults.bool(forKey: DefaultsKey.keyboardTypingDefaultsSettled) else { return }
        defaults.set(true, forKey: DefaultsKey.keyboardTypingDefaultsSettled)
        let stored = defaults.string(forKey: languagesKey) ?? ""
        guard stored.isEmpty, defaults.bool(forKey: DefaultsKey.keyboardExtensionDidLoad) else { return }
        var legacy = TypingLanguage.deviceLanguages(preferred: preferred)
        if defaults.bool(forKey: DefaultsKey.keyboardKoreanEnabled) && !legacy.contains(.ko) { legacy.insert(.ko, at: 0) }
        defaults.set(raw(from: legacy), forKey: languagesKey)
        print("🔄 [TypingPrefs.keepLegacyDefaultIfNeeded] 기존 사용자의 입력 언어를 그대로 둔다: \(raw(from: legacy))")
    }

    /// 설정 언어(앱에서 고른 언어, 없으면 기기 언어)가 바뀌면 자판이 그 언어로 열린다.
    ///
    /// 왜: 입력 언어 목록은 한 번 저장되면 그대로라, 언어를 바꿔도 키보드만 옛 언어로 남았다
    /// (사용자 피드백 2026-11: "키보드는 설정 언어기준으로 나와야해").
    ///
    /// ⚠️ **바뀔 때만** 따라간다. 뜰 때마다 맞추면 언어 키로 고른 언어와 설정에서 뺀 언어가 매번 되돌아온다.
    /// ⚠️ 처음 한 번은 기준만 적는다. 기기 언어를 일부러 뺀 사람의 목록을 업데이트가 건드리지 않게.
    ///    다만 앱에서 직접 고른 언어가 목록에 없으면 그때 맞춘다. 고른 언어를 일부러 빼는 일은 드물다.
    static func followSettingLanguage(defaults: UserDefaults? = AppGroup.defaults,
                                      preferred: [String] = Locale.preferredLanguages) {
        guard let defaults else { return }
        let app = defaults.string(forKey: DefaultsKey.appLanguage).flatMap(TypingLanguage.match)
        guard let setting = app ?? preferred.first.flatMap(TypingLanguage.match) else { return }

        let previous = defaults.string(forKey: DefaultsKey.keyboardFollowedLanguage)
        guard previous != setting.rawValue else { return }
        defaults.set(setting.rawValue, forKey: DefaultsKey.keyboardFollowedLanguage)

        let stored = defaults.string(forKey: languagesKey) ?? ""
        let list = languages(from: stored, koreanWasEnabled: defaults.bool(forKey: DefaultsKey.keyboardKoreanEnabled))
        if previous == nil && (app == nil || list.contains(setting)) { return }

        // 비어 있는 목록은 뜰 때마다 계산되어 이미 이 언어를 담는다. 저장하면 앞으로 따라가지 못한다.
        if !stored.isEmpty && !list.contains(setting) {
            defaults.set(raw(from: [setting] + list), forKey: languagesKey)
            // 검색칸 자판의 한/EN 키가 보는 값(`TypingLanguagesSettings.save`).
            if setting == .ko { defaults.set(true, forKey: KeyboardPrefs.koreanEnabled.key) }
        }
        defaults.set(setting.rawValue, forKey: currentKey)
        print("🔄 [TypingPrefs.followSettingLanguage] 자판을 설정 언어로: \(setting.rawValue)")
    }

    /// 지금 치는 언어. 저장된 값이 켜 둔 목록에 없으면 목록의 첫 언어다.
    static func currentLanguage(currentRaw: String? = AppGroup.defaults?.string(forKey: currentKey),
                                languagesRaw: String? = AppGroup.defaults?.string(forKey: languagesKey)) -> TypingLanguage {
        let languages = Self.languages(from: languagesRaw ?? "")
        if let currentRaw, let current = TypingLanguage(rawValue: currentRaw), languages.contains(current) { return current }
        return languages.first ?? .en
    }

    static func raw(from languages: [TypingLanguage]) -> String {
        languages.map(\.rawValue).joined(separator: ",")
    }
}

/// 키보드가 지금 보여 주는 판.
enum KeyboardInputMode: String {
    /// 글자를 치는 자판.
    case typing
    /// 단축어 키 판(예전부터 있던 것).
    case snippets
}

// MARK: - 비어 있는 띠 접기

/// 자판 맨 위 띠가 비어 있으면 키보드를 그만큼 낮춘다. 칩 · 후보가 서면 다시 높인다.
///
/// 사용자(2026-11): "상단에 빈칸 왜 있어? 뭔가 넣을 게 생기면 키보드가 늘어나게 해 줘."
/// 띠는 기본 키보드의 예측 막대 자리인데, 단축어 키가 맨 아랫줄로 내려간 뒤로는 대개 비어 있다.
///
/// ⚠️ 키보드 높이는 컨트롤러만 바꿀 수 있다. 자판은 접을 만큼을 말하고(`request`),
///    컨트롤러는 판 전체 높이(`fullHeight`)를 알려 준다. 자판은 키 줄을 늘 전체 높이로 재고
///    남는 자리만 띠로 쓴다. 그래야 높이가 바뀌는 동안 키 크기가 출렁이지 않는다.
/// ⚠️ 앱 안 키보드 탭은 무대가 높이를 바꾼다(`InAppKeyboardStage`). 설정 미리보기는 주인이 없어 `inert` 를 쓴다.
final class KeyboardStripFold: ObservableObject {
    /// 접기 전 판 높이. nil 이면 주어진 자리 그대로 쓴다.
    @Published var fullHeight: CGFloat?
    /// 자판이 접어 달라고 한 높이. 0 이면 띠를 다 편다.
    private(set) var requested: CGFloat = 0
    /// 바뀌면 컨트롤러가 높이를 다시 건다.
    var onChange: (() -> Void)?

    static let inert = KeyboardStripFold()

    func request(_ amount: CGFloat) {
        let value = max(0, amount.rounded())
        guard value != requested else { return }
        requested = value
        onChange?()
    }
}

// MARK: - 자판 판


/// 글자를 치는 자판.
///
/// ⚠️ **모양은 iOS 기본 키보드를 잰 값으로 그린다**(`NativeKeyMetrics` · `NativeKeyStyle`).
///    사용자는 하루 수천 번 기본 키보드를 친다. 키 간격 · 모서리 · 색 · 글자 크기가 조금만 달라도
///    "뭔가 어색한 키보드" 로 느끼고 쓰던 키보드로 돌아간다. 값을 바꾸려면 시뮬레이터에서
///    기본 키보드와 나란히 찍어 보고 바꾼다.
/// ⚠️ 키가 받는 자리는 **보이는 키보다 넓다.** 키 사이 틈까지 반씩 나눠 받는다(기본 키보드와 같다).
///    예전에는 보이는 키만 받아서 틈을 누르면 아무 일도 없었다.
struct TypingKeyboardPanel: View {

    let proxy: TypingInputProxy
    let theme: AppTheme
    /// 호스트가 말한 리턴 키 이름. 보이스오버가 읽는다.
    let returnKeyName: String?
    /// 호스트가 고른 리턴 키 종류. 기본 키보드처럼 그림으로 그린다.
    let returnKeyType: UIReturnKeyType
    /// 빈 칸에서 리턴을 잠그는가.
    let returnLocked: Bool
    /// 커서가 문장 첫머리인가(`KeyboardDocumentState.startsSentence`). 바뀌면 Shift 를 다시 정한다.
    let startsSentence: Bool
    /// 캐럿을 옮겨 짓던 낱말이 확정됐다(`KeyboardDocumentState.composingInterrupted`). 바뀌면 조합을 비운다.
    var composingInterrupted: Int = 0
    /// 시스템 지구본(다음 키보드)을 받는 투명 단추. iOS 가 요구하는 기기에서만 받는다.
    /// 키 모양은 여기서 그리고, 손가락은 이 단추가 받는다(`handleInputModeList`).
    let globeOverlay: AnyView?
    /// 단축어 판으로.
    let onShowSnippets: () -> Void
    /// 친 낱말에 맞는 단축어들(`TypedShortcut.picks`). 띠의 단축어 키 오른쪽에 선다.
    var shortcutPicks: (String) -> [TypedShortcut.Pick] = { _ in [] }
    /// 칩을 눌렀다. 친 낱말은 여기서 지웠고, 넣는 일만 남았다.
    var onPickShortcut: (TypedShortcut.Pick) -> Void = { _ in }
    /// 치는 낱말이 없을 때 세울 단축어들: 띄어 쓴 뒤의 낱말에 배운 것(`ShortcutLearning`)과
    /// 이 자리에 내밀 것(`ContextSuggest`). 앞 낱말이 없으면 빈 글이 온다. 칩은 지울 낱말이 없다.
    var learnedPicks: (String) -> [TypedShortcut.Pick] = { _ in [] }
    /// 스페이스를 누를 때 커서 앞 낱말을 바꿀 문구(아이폰 텍스트 대치). 바꾸지 않으면 nil.
    var textReplacement: (String) -> String? = { _ in nil }
    /// 방금 복사한 글 붙여넣기 칩(`CopiedPasteOffer`). 친 낱말에 맞는 단축어가 없을 때 띠에 선다.
    var copiedOffer: CopiedPasteChip? = nil
    /// 칩을 눌렀다. 짓던 글자는 여기서 확정했다.
    var onPasteCopied: () -> Void = {}
    /// 칩을 길게 눌렀다. 필요한 부분만 고른다.
    var onPickCopiedPart: () -> Void = {}
    /// 칩의 X 를 눌렀다.
    var onCloseCopied: () -> Void = {}
    /// 칩의 + 를 눌렀다. 복사한 글을 단축어로 저장한다.
    var onSaveCopied: () -> Void = {}
    /// 입력칸에서 골라 둔 글. 있으면 띠에 "단축어로 저장" 칩이 선다(`SaveSelectionChipView`).
    var selectedText: String? = nil
    var onSaveSelection: (String) -> Void = { _ in }
    /// 방금 통째로 넣은 것이 있다. 띠 맨 앞에 되돌리기가 선다.
    var showsUndo = false
    var onUndo: () -> Void = {}
    /// 띠가 비면 키보드를 낮춘다(`KeyboardStripFold`).
    @ObservedObject var stripFold: KeyboardStripFold = .inert

    @Environment(\.colorScheme) private var colorScheme

    @AppStorage(TypingPrefs.languagesKey, store: AppGroup.defaults) private var languagesRaw: String = ""
    @AppStorage(TypingPrefs.currentKey, store: AppGroup.defaults) private var currentRaw: String = ""
    @AppStorage(TypingPrefs.koreanLayoutKey, store: AppGroup.defaults)
    private var koreanLayoutRaw: String = KoreanTypingLayout.dubeolsik.rawValue
    @AppStorage(TypingPrefs.japaneseLayoutKey, store: AppGroup.defaults)
    private var japaneseLayoutRaw: String = JapaneseTypingLayout.romaji.rawValue

    @StateObject private var session = TypingSession()
    @State private var layer: Layer = .letters
    @State private var shift: ShiftState = .off
    /// 바로 전에 Shift 를 누른 때. 두 번 빨리 누르면 대문자 고정(기본 키보드와 같다).
    @State private var lastShiftTap: Date?
    /// 길게 눌러 고르는 중인 키와 그 후보, 지금 손가락이 가리키는 칸.
    @State private var alternates: AlternatePick?
    /// 판 폭. 길게 누른 키가 왼쪽 반인지 오른쪽 반인지 가를 때 쓴다.
    @State private var panelWidth: CGFloat = 0
    /// 천지인 문장부호 키(.,?!)를 이어 누르는 중인가. 같은 키를 빨리 누르면 다음 부호로 바뀐다.
    @State private var punctuationCycle: (index: Int, at: Date)?
    /// 플릭 자판에서 지금 누르고 있는 키. 그 키의 십자가가 옆 키 위에 그려지게 맨 앞으로 올린다.
    @State private var pressedKanaKey: String?
    /// 띠에 친 낱말의 단축어 칩이 서 있는가(`TypedShortcutRow` 가 알려 준다).
    @State private var showsShortcutChips = false
    /// 바로 전 스페이스에서 텍스트 대치로 바꾼 것. 곧바로 지우기를 누르면 친 낱말로 되돌린다(기본 키보드와 같다).
    @State private var lastReplacement: (typed: String, phrase: String)?
    /// 방금 지우기로 되돌린 낱말. 다음 스페이스는 이 낱말을 다시 바꾸지 않는다(기본 키보드와 같다).
    @State private var declinedWord: String?

    enum Layer { case letters, numbers, symbols }
    enum ShiftState { case off, once, locked }

    private var style: NativeKeyStyle { NativeKeyStyle(isDark: colorScheme == .dark) }

    private var languages: [TypingLanguage] { TypingPrefs.languages(from: languagesRaw) }

    private var language: TypingLanguage {
        TypingPrefs.currentLanguage(currentRaw: currentRaw, languagesRaw: languagesRaw)
    }

    private var koreanLayout: KoreanTypingLayout {
        KoreanTypingLayout(rawValue: koreanLayoutRaw) ?? .dubeolsik
    }

    private var usesCheonjiin: Bool { language == .ko && koreanLayout == .cheonjiin && layer == .letters }

    private var usesKanaFlick: Bool {
        language == .ja && japaneseLayoutRaw == JapaneseTypingLayout.flick.rawValue && layer == .letters
    }

    /// 5칸 4줄 판(천지인 · 일본어 플릭)인가. 키 치수를 그 칸 수로 잡는다.
    private var usesPad: Bool { usesCheonjiin || usesKanaFlick }

    /// 한 줄에 놓는 칸 수. 보통 10칸, 11 · 12칸 언어(독일어 · 태국어 …)는 그만큼 좁힌다.
    private var columns: Int {
        let rows = letterRows
        return max(10, rows.prefix(max(rows.count - 1, 1)).map(\.count).max() ?? 10)
    }

    var body: some View {
        GeometryReader { geo in
            let rowCount = usesPad ? 4 : letterRows.count + 1
            // 키 줄은 접기 전 높이로 잰다. 접으면 띠만 줄어든다.
            let metrics = NativeKeyMetrics(size: CGSize(width: geo.size.width,
                                                        height: stripFold.fullHeight ?? geo.size.height),
                                           rowCount: rowCount,
                                           columns: usesPad ? 5 : columns)
                .shown(in: geo.size.height)
            let fold = stripIsEmpty ? max(0, metrics.stripHeight - NativeKeyMetrics.foldedStripHeight) : 0
            VStack(spacing: 0) {
                topStrip(metrics: metrics)
                    .frame(height: metrics.visibleStripHeight)
                    .clipped()
                    .padding(.horizontal, NativeKeyMetrics.sideInset + metrics.gapX / 2)
                if usesCheonjiin {
                    cheonjiinGrid(metrics: metrics)
                } else if usesKanaFlick {
                    kanaFlickGrid(metrics: metrics)
                } else {
                    keyRows(metrics: metrics)
                }
            }
            .padding(.horizontal, NativeKeyMetrics.sideInset)
            .padding(.bottom, NativeKeyMetrics.bottomInset)
            .onAppear { panelWidth = geo.size.width }
            .onChange(of: geo.size.width) { _, width in panelWidth = width }
            .onChange(of: fold, initial: true) { _, amount in stripFold.request(amount) }
        }
        .coordinateSpace(name: TypingLetterKeySpace.name)
        // 키 배열은 나라마다 정해진 자리라 아랍어 화면에서도 뒤집지 않는다(iOS 기본 자판과 같다).
        // 판 전체에 건다. 길게 누른 키의 좌우 판정(`TypingLetterKeySpace`)도 같은 좌표를 써야 한다.
        .environment(\.layoutDirection, .leftToRight)
        // 단축어 판으로 넘어가면 그 판은 제 높이를 다 쓴다.
        .onDisappear {
            stripFold.request(0)
            session.saveTouch()
            session.forgetConversion()
        }
        .onAppear {
            session.prepare(language: language, proxy: proxy, koreanLayout: koreanLayout)
            updateAutoShift()
        }
        .onChange(of: currentRaw) { _, _ in languageDidChange() }
        .onChange(of: languagesRaw) { _, _ in languageDidChange() }
        .onChange(of: koreanLayoutRaw) { _, _ in languageDidChange() }
        .onChange(of: startsSentence) { _, _ in updateAutoShift() }
        .onChange(of: composingInterrupted) { _, _ in
            session.engine?.reset()
            session.refresh()
        }
    }

    // MARK: - 맨 위 띠

    /// 띠에 세울 것이 없는가. 없으면 키보드를 그만큼 낮춘다(`KeyboardStripFold`).
    /// ⚠️ 플릭 자판은 위로 튕긴 글자가 띠 자리에 뜬다. 접으면 잘려서 접지 않는다.
    /// ⚠️ 한자를 고르는 언어(중국어)는 한 번 치기 시작하면 자판이 내려갈 때까지 접지 않는다. 후보가 낱말마다
    ///    섰다 사라져서, 접으면 치는 내내 키보드가 오르내린다. 치기 전에는 다른 언어처럼 접혀 있다.
    ///    사전이 없을 때의 안내 글(일본어)도 이 자리에 선다.
    private var stripIsEmpty: Bool {
        !usesKanaFlick
            && alternates == nil
            && session.candidates.isEmpty
            && !showsShortcutChips
            && !showsUndo
            && copiedOffer == nil
            && selectedText == nil
            && !(language.needsConversionDictionary && (session.dictionaryMissing || session.conversionStarted))
    }

    /// 맨 위 띠: 길게 누르는 중이면 그 글자들, 후보가 있으면 후보, 아니면 친 낱말에 맞는 단축어 · 복사한 글.
    /// 단축어 판으로 가는 키는 띠가 아니라 맨 아랫줄의 키 하나다(`snippetsKey`).
    /// 기본 키보드의 예측 막대 자리다. 맨 윗줄 키의 미리보기 풍선도 이 자리로 올라온다.
    @ViewBuilder
    private func topStrip(metrics: NativeKeyMetrics) -> some View {
        if let pick = alternates {
            alternateStrip(pick, metrics: metrics)
        } else if !session.candidates.isEmpty {
            candidateStrip
        } else {
            HStack(spacing: 8) {
                if showsUndo {
                    UndoInsertionChip(label: style.label, fill: style.fill(.letter, pressed: false),
                                      height: min(32, metrics.stripHeight - 10)) {
                        guard !StrayTap.isLikely() else { return }
                        session.engine?.commit()
                        onUndo()
                        session.refresh()
                    }
                }
                TypedShortcutRow(word: session.typedWord, picks: shortcutPicks, learned: learnedPicks,
                                 onShowingChips: { showsShortcutChips = $0 }) { picks in
                    shortcutChips(picks, metrics: metrics)
                } fallback: {
                    if let offer = copiedOffer {
                        CopiedPasteChipView(chip: offer,
                                            fill: style.fill(.letter, pressed: false),
                                            label: style.label,
                                            muted: theme.textMuted,
                                            height: min(32, metrics.stripHeight - 10),
                                            action: {
                                                guard !StrayTap.isLikely() else { return }
                                                session.engine?.commit()
                                                onPasteCopied()
                                                session.refresh()
                                            },
                                            onPickPart: {
                                                session.engine?.commit()
                                                onPickCopiedPart()
                                                session.refresh()
                                            },
                                            onSave: onSaveCopied,
                                            onClose: onCloseCopied)
                    } else if let selectedText {
                        SaveSelectionChipView(text: selectedText,
                                              fill: style.fill(.letter, pressed: false),
                                              label: style.label,
                                              muted: theme.textMuted,
                                              height: min(32, metrics.stripHeight - 10),
                                              action: { onSaveSelection(selectedText) })
                    }
                    Spacer(minLength: 0)
                    if language.needsConversionDictionary && session.dictionaryMissing {
                        Text(NSLocalizedString("한자 변환은 준비 중이에요", comment: "Typing keyboard, Japanese only: kana to kanji conversion is not available yet"))
                            .font(.system(size: 11))
                            .foregroundColor(theme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
            }
        }
    }

    /// 친 낱말을 지우고 단축어를 넣는 칩들. 넘치면 옆으로 민다.
    ///
    /// ⚠️ **복사한 글 칩과 다르게 생겼다.** 저쪽은 클립보드에서 온 것이라 클립보드 심볼을 앞에 달고
    ///    키와 같은 바탕에 선다(`CopiedPasteChipView`). 이쪽은 내가 저장해 둔 단축어라, 단축어 판으로 가는
    ///    키와 같은 강조색으로 옅게 물들이고 테두리를 두른다. 같은 띠에 서도 어디서 온 것인지 한눈에 갈린다
    ///    (사용자 2026-11).
    private func shortcutChips(_ picks: [TypedShortcut.Pick], metrics: NativeKeyMetrics) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Array(picks.enumerated()), id: \.offset) { _, pick in
                    Button {
                        guard !StrayTap.isLikely() else { return }
                        KeyboardHaptics.tap()
                        session.engine?.commit()
                        for _ in 0..<pick.typed.count { proxy.deleteBackward() }
                        onPickShortcut(pick)
                        session.refresh()
                    } label: {
                        HStack(spacing: 6) {
                            Text(pick.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(style.label)
                            if pick.text != pick.title {
                                Text(pick.text.replacingOccurrences(of: "\n", with: " "))
                                    .font(.system(size: 13))
                                    .foregroundColor(theme.textMuted)
                            }
                        }
                        .lineLimit(1)
                        .frame(maxWidth: 200)
                        .padding(.horizontal, 12)
                        .frame(height: min(32, metrics.stripHeight - 10))
                        .background(theme.accent.opacity(0.16))
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(theme.accent.opacity(0.55), lineWidth: 1))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.squish)
                    .accessibilityLabel(pick.title)
                    .accessibilityHint(NSLocalizedString("친 글자를 이 단축어로 바꿉니다", comment: "Typing keyboard: hint of a suggested shortcut chip above the keys"))
                }
            }
        }
        .scrollEdgeEffectHidden(true, for: .all)
        .transition(.opacity)
    }

    private var candidateStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Array(session.candidates.enumerated()), id: \.offset) { index, word in
                    Button {
                        KeyboardHaptics.tap()
                        session.engine?.selectCandidate(at: index)
                        session.refresh()
                    } label: {
                        Text(word)
                            .font(.system(size: 18))
                            .foregroundColor(style.label)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollEdgeEffectHidden(true, for: .all)
    }

    private func alternateStrip(_ pick: AlternatePick, metrics: NativeKeyMetrics) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(pick.options.enumerated()), id: \.offset) { index, option in
                Text(option)
                    .font(.system(size: metrics.letterFontSize))
                    .foregroundColor(index == pick.highlighted ? .white : style.label)
                    .frame(width: metrics.keyWidth, height: min(metrics.keyHeight, metrics.stripHeight - 6))
                    .background(
                        RoundedRectangle(cornerRadius: style.cornerRadius, style: .continuous)
                            .fill(index == pick.highlighted ? style.accent : style.fill(.letter, pressed: false))
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: pick.alignLeading ? .leading : .trailing)
        .accessibilityHidden(true)
    }

    // MARK: - 키 줄

    private var letterRows: [[String]] {
        switch layer {
        case .letters:
            return language.layout.rows(shifted: shift != .off, locale: language.locale,
                                        hasCase: language.hasCase || language.shiftTypesLatinCapitals)
        case .numbers:
            return TypingLayoutBook.numberRows(currency: language.currencySymbol,
                                               arabicPunctuation: language == .ar)
        case .symbols:
            return TypingLayoutBook.symbolRows
        }
    }

    /// 이 언어에 Shift 가 쓸모 있는가(대소문자 · 두벌식 쌍자음 · 태국어 윗줄 · 병음과 로마자의 영문 대문자).
    private var hasShiftKey: Bool {
        layer == .letters && (language.hasCase || language.layout.shiftedRows != nil || language.shiftTypesLatinCapitals)
    }

    private func keyRows(metrics: NativeKeyMetrics) -> some View {
        let rows = letterRows
        let lastIndex = rows.count - 1
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                if index == lastIndex {
                    lastLetterRow(row, rowIndex: index, metrics: metrics)
                } else {
                    centeredRow(row, rowIndex: index, metrics: metrics)
                }
            }
            bottomRow(metrics: metrics)
        }
    }

    /// 윗줄들. 칸이 모자라는 줄(QWERTY 둘째 줄)은 가운데로 모으고, 양 끝 키가 남는 자리까지 받는다.
    private func centeredRow(_ row: [String], rowIndex: Int, metrics: NativeKeyMetrics) -> some View {
        let pitch = metrics.pitch
        let side = max(0, (metrics.usableWidth - pitch * CGFloat(row.count)) / 2)
        return HStack(spacing: 0) {
            ForEach(Array(row.enumerated()), id: \.offset) { i, key in
                letterKey(key, in: row, at: i, metrics: metrics, rowIndex: rowIndex, width: pitch,
                          leadExtra: i == 0 ? side : 0,
                          trailExtra: i == row.count - 1 ? side : 0)
            }
        }
        .frame(width: metrics.usableWidth, height: metrics.rowPitch)
    }

    /// 마지막 글자 줄: 왼쪽 끝 Shift(또는 #+= · 123), 오른쪽 끝 지우기, 글자는 그 사이 가운데.
    ///
    /// ⚠️ Shift 가 없는 판(주음)은 왼쪽 자리를 비워 두지 않는다. 비워 두면 줄이 오른쪽으로 쏠려
    ///    판이 찌그러져 보인다(2026-11 사용자 의견 "这键盘布局有点畸形呀"). 글자가 그 자리까지 받는다.
    private func lastLetterRow(_ row: [String], rowIndex: Int, metrics: NativeKeyMetrics) -> some View {
        let edge = metrics.edgeKeyWidth
        let hasLeadingKey = layer != .letters || hasShiftKey
        let between = metrics.usableWidth - edge * (hasLeadingKey ? 2 : 1)
        let preferred = row.count <= 5 ? metrics.pitch * 1.4 : metrics.pitch
        let pitch = min(preferred, between / CGFloat(max(row.count, 1)))
        let side = max(0, (between - pitch * CGFloat(row.count)) / 2)
        return HStack(spacing: 0) {
            Group {
                if layer == .letters {
                    if hasShiftKey {
                        shiftKey(metrics: metrics, width: edge)
                    }
                } else {
                    symbolsToggleKey(metrics: metrics, width: edge)
                }
            }
            ForEach(Array(row.enumerated()), id: \.offset) { i, key in
                letterKey(key, in: row, at: i, metrics: metrics, rowIndex: rowIndex, width: pitch,
                          leadExtra: i == 0 ? side : 0,
                          trailExtra: i == row.count - 1 ? side : 0)
            }
            backspaceKey(metrics: metrics, width: edge)
        }
        .frame(width: metrics.usableWidth, height: metrics.rowPitch)
    }

    /// 맨 아랫줄: 123 · (지구본) · (언어) · 단축어 · 스페이스 · 리턴. 기본 키보드는 2.5 : 5 : 2.5 칸이다.
    private func bottomRow(metrics: NativeKeyMetrics) -> some View {
        let unit = metrics.usableWidth / 10
        let sideKeys = (globeOverlay != nil ? 1 : 0) + (languages.count > 1 ? 1 : 0) + 1
        let layerWidth = unit * 1.25
        // 옆 키가 셋(지구본 · 언어 · 단축어)이면 스페이스가 너무 좁아지지 않게 리턴을 조금 줄인다.
        let returnWidth = sideKeys >= 3 ? unit * 1.875 : unit * 2.5
        let spaceWidth = metrics.usableWidth - layerWidth - unit * 1.25 * CGFloat(sideKeys) - returnWidth
        return HStack(spacing: 0) {
            layerKey(metrics: metrics, width: layerWidth)
            if let globeOverlay { globeKey(globeOverlay, metrics: metrics, width: unit * 1.25, height: metrics.rowPitch) }
            if languages.count > 1 { languageKey(metrics: metrics, width: unit * 1.25, height: metrics.rowPitch) }
            snippetsKey(metrics: metrics, width: unit * 1.25, height: metrics.rowPitch)
            spaceKey(metrics: metrics, width: spaceWidth, label: nil)
            returnKey(metrics: metrics, width: returnWidth, height: metrics.rowPitch)
        }
        .frame(width: metrics.usableWidth, height: metrics.rowPitch)
    }

    // MARK: - 키 모양

    /// 키 한 칸. `width` · `height` 는 손가락이 받는 자리, 보이는 키는 틈만큼 안으로 들인다.
    private func cell<Face: View>(width: CGFloat, height: CGFloat, metrics: NativeKeyMetrics,
                                  leadExtra: CGFloat = 0, trailExtra: CGFloat = 0,
                                  @ViewBuilder face: () -> Face) -> some View {
        face()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, metrics.gapX / 2)
            .padding(.vertical, metrics.gapY / 2)
            .padding(.leading, leadExtra)
            .padding(.trailing, trailExtra)
            .frame(width: width + leadExtra + trailExtra, height: height)
            .contentShape(Rectangle())
    }

    /// 보이는 키: 둥근 판 위에 글자나 그림.
    private func keyFace<Label: View>(_ label: Label, kind: NativeKeyStyle.Kind, pressed: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: style.cornerRadius, style: .continuous)
                .fill(style.fill(kind, pressed: pressed))
                .shadow(color: style.shadow, radius: 0, x: 0, y: 1)
            label
        }
    }

    /// 우리 키보드에만 있는 키(언어 · 단축어 판). 회색 기능키 사이에서 묻히지 않게 앱 강조색으로 칠한다.
    private func accentKeyFace<Label: View>(_ label: Label, pressed: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: style.cornerRadius, style: .continuous)
                .fill(theme.accent.opacity(pressed ? 0.7 : 1))
                .shadow(color: style.shadow, radius: 0, x: 0, y: 1)
            label
        }
    }

    private func textLabel(_ text: String, size: CGFloat, color: Color? = nil, tracking: CGFloat = 0) -> some View {
        Text(text)
            .font(.system(size: size))
            .tracking(tracking)
            .foregroundColor(color ?? style.label)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private func symbolLabel(_ name: String, size: CGFloat, color: Color? = nil) -> some View {
        Image(systemName: name)
            .font(.system(size: size, weight: .regular))
            .foregroundColor(color ?? style.label)
    }

    // MARK: - 키

    private func letterKey(_ key: String, in row: [String], at column: Int,
                           metrics: NativeKeyMetrics, rowIndex: Int, width: CGFloat,
                           leadExtra: CGFloat = 0, trailExtra: CGFloat = 0) -> some View {
        // 손자리 배우기는 글자 층에서만. 숫자 · 기호는 닿은 키 그대로다.
        let learns = layer == .letters
        var neighbors: [Int: String] = [:]
        if learns {
            if column > 0 { neighbors[-1] = row[column - 1] }
            if column < row.count - 1 { neighbors[1] = row[column + 1] }
        }
        return TypingLetterKey(
            key: key,
            alternates: layer == .letters ? language.alternates(for: key) : [],
            cellWidth: width,
            leadExtra: leadExtra,
            trailExtra: trailExtra,
            metrics: metrics,
            style: style,
            // 맨 윗줄 풍선은 띠 안에서 끝나야 한다(키보드 확장은 제 영역 밖에 못 그린다).
            maxRise: rowIndex == 0 ? metrics.visibleStripHeight + metrics.gapY / 2 - 2 : metrics.rowPitch * 1.4,
            panelWidth: panelWidth,
            neighbors: neighbors,
            resolve: { shift in
                session.touch.resolve(row: rowIndex, column: column, shift: shift, columns: row.count) - column
            },
            onTap: { delta, shift in
                let target = column + delta
                type(row.indices.contains(target) ? row[target] : key)
                if learns, session.touch.typed(row: rowIndex, column: target, position: Double(column) + shift) {
                    session.saveTouch()
                }
            },
            onAlternatesBegan: { options, alignLeading in
                alternates = AlternatePick(options: options, highlighted: 0, alignLeading: alignLeading)
            },
            onAlternatesMoved: { index in alternates?.highlighted = index },
            onAlternatesEnded: { index in
                if let options = alternates?.options, options.indices.contains(index) { type(options[index]) }
                alternates = nil
                session.touch.interrupted()
            }
        )
        .accessibilityLabel(key)
    }

    private func shiftKey(metrics: NativeKeyMetrics, width: CGFloat) -> some View {
        // ⚠️ 기본 키보드처럼 **누르는 순간** 바뀐다. 한 번은 다음 글자만, 빨리 두 번은 고정.
        PressableKey(firesOnTouchDown: true, feel: .modifier, action: {
            let now = Date()
            let quickSecond = lastShiftTap.map { now.timeIntervalSince($0) < 0.35 } ?? false
            switch shift {
            case .off: shift = .once
            case .once: shift = quickSecond ? .locked : .off
            case .locked: shift = .off
            }
            lastShiftTap = now
        }) { pressed in
            cell(width: width, height: metrics.rowPitch, metrics: metrics) {
                keyFace(symbolLabel(shift == .locked ? "capslock.fill" : (shift == .once ? "shift.fill" : "shift"),
                                    size: metrics.symbolFontSize),
                        kind: .control, pressed: pressed)
            }
        }
        .accessibilityLabel(NSLocalizedString("Shift", comment: "Typing keyboard: shift key"))
        .accessibilityAddTraits(shift != .off ? .isSelected : [])
    }

    private func backspaceKey(metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat? = nil) -> some View {
        PressableKey(firesOnTouchDown: true, repeats: true, action: {
            // 글자 바로 뒤의 지우기는 "방금 것은 오타" 라는 신호다(`KeyTouchModel`).
            session.touch.backspaced()
            if undoReplacement() { return }
            session.engine?.backspace()
            session.refresh()
            updateAutoShift()
        }) { pressed in
            cell(width: width, height: height ?? metrics.rowPitch, metrics: metrics) {
                keyFace(symbolLabel(AppSymbol.deleteLeft, size: metrics.symbolFontSize), kind: .control, pressed: pressed)
            }
        }
        .accessibilityLabel(NSLocalizedString("지우기", comment: "Backspace key"))
    }

    private func symbolsToggleKey(metrics: NativeKeyMetrics, width: CGFloat) -> some View {
        PressableKey(feel: .modifier, action: {
            layer = layer == .numbers ? .symbols : .numbers
        }) { pressed in
            cell(width: width, height: metrics.rowPitch, metrics: metrics) {
                keyFace(textLabel(layer == .numbers ? "#+=" : "123", size: metrics.smallControlFontSize),
                        kind: .control, pressed: pressed)
            }
        }
        .accessibilityLabel(layer == .numbers
                            ? NSLocalizedString("기호", comment: "Typing keyboard: switch to symbols")
                            : NSLocalizedString("숫자", comment: "Typing keyboard: switch to numbers"))
        // 음성 명령: 이름과 키에 적힌 글자 어느 쪽으로 불러도 눌린다.
        .accessibilityInputLabels([
            Text(layer == .numbers
                 ? NSLocalizedString("기호", comment: "Typing keyboard: switch to symbols")
                 : NSLocalizedString("숫자", comment: "Typing keyboard: switch to numbers")),
            Text(verbatim: layer == .numbers ? "#+=" : "123")
        ])
    }

    private func layerKey(metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat? = nil, label: String? = nil) -> some View {
        PressableKey(feel: .modifier, action: {
            session.engine?.commit()
            session.refresh()
            layer = layer == .letters ? .numbers : .letters
            shift = .off
            updateAutoShift()
        }) { pressed in
            cell(width: width, height: height ?? metrics.rowPitch, metrics: metrics) {
                keyFace(textLabel(label ?? (layer == .letters ? "123" : lettersLabel), size: metrics.controlFontSize),
                        kind: .control, pressed: pressed)
            }
        }
        .accessibilityLabel(layer == .letters
                            ? NSLocalizedString("숫자", comment: "Typing keyboard: switch to numbers")
                            : NSLocalizedString("글자", comment: "Typing keyboard: switch to letters"))
        .accessibilityInputLabels([
            Text(layer == .letters
                 ? NSLocalizedString("숫자", comment: "Typing keyboard: switch to numbers")
                 : NSLocalizedString("글자", comment: "Typing keyboard: switch to letters")),
            Text(verbatim: label ?? (layer == .letters ? "123" : lettersLabel))
        ])
    }

    /// 숫자 층에서 글자로 돌아가는 키의 이름(그 언어 글자로). 기본 키보드와 같은 낱말이다.
    private var lettersLabel: String {
        switch language {
        case .ko: return "한글"
        case .ja: return "あいう"
        case .zhHans: return "拼音"
        case .zhHant: return "注音"
        case .ru: return "АБВ"
        case .el: return "ΑΒΓ"
        case .th: return "กขค"
        case .ar: return "أبجد"
        default: return "ABC"
        }
    }

    /// 다음 언어로. 이름은 **갈 곳**을 적는다(누르면 그 언어가 된다).
    private func languageKey(metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat) -> some View {
        let next = nextLanguage
        return PressableKey(feel: .modifier, action: {
            currentRaw = next.rawValue
        }) { pressed in
            cell(width: width, height: height, metrics: metrics) {
                accentKeyFace(textLabel(next == .en ? "ABC" : next.shortLabel, size: metrics.controlFontSize,
                                        color: .white),
                              pressed: pressed)
            }
        }
        .accessibilityLabel(next.nativeName)
        .accessibilityHint(NSLocalizedString("입력 언어를 바꿉니다", comment: "Typing keyboard: language key hint"))
        .accessibilityInputLabels([
            Text(verbatim: next.nativeName),
            Text(verbatim: next == .en ? "ABC" : next.shortLabel),
            Text(NSLocalizedString("언어", comment: "Language"))
        ])
    }

    /// 지구본. 모양은 우리가 그리고 손가락은 위에 얹은 시스템 단추가 받는다.
    private func globeKey(_ overlay: AnyView, metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat) -> some View {
        cell(width: width, height: height, metrics: metrics) {
            keyFace(symbolLabel(AppSymbol.globe, size: metrics.symbolFontSize), kind: .control, pressed: false)
        }
        .overlay(overlay)
    }

    private var nextLanguage: TypingLanguage {
        guard let index = languages.firstIndex(of: language) else { return languages.first ?? .en }
        return languages[(index + 1) % languages.count]
    }

    /// 스페이스. 기본 키보드(iOS 26)는 이름을 적지 않는다. 천지인 판만 "스페이스" 라고 적는다.
    /// 누른 채 옆으로 밀면 커서가 따라간다(`CursorSlide`).
    private func spaceKey(metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat? = nil, label: String?) -> some View {
        PressableKey(onSlide: { steps in
            // 짓던 글자는 그 자리에 두고 옮긴다. 안 그러면 다음 키가 옮긴 자리에 낱말을 다시 쓴다.
            session.touch.interrupted()
            if let engine = session.engine, engine.isComposing {
                engine.commit()
                session.refresh()
            }
            proxy.moveCursor(by: steps)
        }, action: {
            session.touch.interrupted()
            if let engine = session.engine, engine.isComposing {
                engine.commit()
                // 가나 · 병음은 스페이스가 조합만 끝낸다(일본 · 중국 입력기와 같다).
                if !language.needsConversionDictionary { replaceTypedWord(); proxy.insertText(" ") }
            } else {
                replaceTypedWord()
                proxy.insertText(" ")
            }
            session.refresh()
            if shift == .once { shift = .off }
            updateAutoShift()
        }) { pressed in
            cell(width: width, height: height ?? metrics.rowPitch, metrics: metrics) {
                keyFace(textLabel(label ?? "", size: metrics.smallControlFontSize), kind: .letter, pressed: pressed)
            }
        }
        .accessibilityLabel(NSLocalizedString("스페이스", comment: "Spacebar (ko)"))
    }

    /// 리턴. 기본 키보드처럼 종류마다 그림으로 그린다(줄바꿈 · 다음 · 완료 · 이동 · 검색 · 보내기).
    private func returnKey(metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat) -> some View {
        let glyph = NativeReturnGlyph(returnKeyType)
        return PressableKey(action: {
            session.touch.interrupted()
            session.engine?.commit()
            session.refresh()
            proxy.insertNewline()
            updateAutoShift()
        }) { pressed in
            cell(width: width, height: height, metrics: metrics) {
                keyFace(symbolLabel(glyph.symbol, size: metrics.symbolFontSize,
                                    color: glyph.isAccent ? .white : nil),
                        kind: glyph.isAccent ? .accent : .control, pressed: pressed)
            }
        }
        .opacity(returnLocked ? 0.4 : 1)
        .disabled(returnLocked)
        .accessibilityLabel(returnKeyName ?? NSLocalizedString("리턴 키", comment: "Return key accessibility label"))
    }

    // MARK: - 일본어 플릭

    /// 일본어 플릭 판. 기본 키보드의 가나 10키처럼 5칸 4줄이고, 양옆 조작 키는 천지인 판과 같은 자리다.
    ///
    ///     #123 | あ    | か | さ   | 지우기
    ///     ABC  | た    | な | は   | 리턴(두 줄)
    ///     지구본| ま    | や | ら   |
    ///     (두 줄)| 小゛゜ | わ | 、。?! | 스페이스
    ///
    /// ⚠️ 가나 키 열둘은 한 겹(ZStack)에 놓는다. 누른 키의 십자가는 옆 키 위에 그려져야 하는데,
    ///    줄이나 칸으로 묶으면 뒤에 오는 묶음이 십자가를 덮는다.
    private func kanaFlickGrid(metrics: NativeKeyMetrics) -> some View {
        let w = metrics.usableWidth / 5
        let h = metrics.rowPitch
        return HStack(spacing: 0) {
            VStack(spacing: 0) {
                layerKey(metrics: metrics, width: w, height: h, label: "#123")
                cheonjiinLanguageKey(metrics: metrics, width: w, height: h)
                cheonjiinTallKey(metrics: metrics, width: w, height: h * 2)
            }
            ZStack(alignment: .topLeading) {
                ForEach(Array(KanaFlickInput.rows.enumerated()), id: \.offset) { row, keys in
                    ForEach(Array(keys.enumerated()), id: \.element) { column, key in
                        kanaKey(key, metrics: metrics, width: w)
                            .offset(x: CGFloat(column) * w, y: CGFloat(row) * h)
                            .zIndex(pressedKanaKey == key ? 1 : 0)
                    }
                }
            }
            .frame(width: w * 3, height: h * 4, alignment: .topLeading)
            .zIndex(1)
            VStack(spacing: 0) {
                backspaceKey(metrics: metrics, width: w)
                returnKey(metrics: metrics, width: w, height: h * 2)
                spaceKey(metrics: metrics, width: w, label: "空白")
            }
        }
        .frame(width: metrics.usableWidth, height: h * 4)
    }

    /// 가나 키. 누르면 그 행의 첫 글자, 누른 채 밀면 그쪽 글자가 들어간다. 꾹 누르면 십자가로 다 보인다.
    @ViewBuilder
    private func kanaKey(_ key: String, metrics: NativeKeyMetrics, width: CGFloat) -> some View {
        if key == KanaFlickInput.modifierKey {
            PressableKey(action: { type(key) }) { pressed in
                cell(width: width, height: metrics.rowPitch, metrics: metrics) {
                    keyFace(textLabel(key, size: metrics.controlFontSize), kind: .letter, pressed: pressed)
                }
            }
            .accessibilityLabel(NSLocalizedString("탁점과 작은 글자", comment: "Japanese flick keyboard: key that cycles the last kana through voiced, semi-voiced and small forms"))
        } else {
            CheonjiinFlickKey(flicks: KanaFlickInput.flicks(for: key),
                              digit: key,
                              popupCell: CGSize(width: width, height: metrics.rowPitch),
                              keySize: CGSize(width: width - metrics.gapX, height: metrics.keyHeight),
                              fontSize: metrics.letterFontSize,
                              style: style,
                              onTap: { type(key) },
                              onFlick: { type($0) },
                              onDigit: { type($0) },
                              onPressChange: { down in
                                  // 두 엄지로 겹쳐 치면 앞 키의 끝이 뒤 키의 시작보다 늦게 올 수 있다. 제 것만 내린다.
                                  if down { pressedKanaKey = key } else if pressedKanaKey == key { pressedKanaKey = nil }
                              }) { pressed in
                cell(width: width, height: metrics.rowPitch, metrics: metrics) {
                    keyFace(textLabel(key, size: metrics.letterFontSize), kind: .letter, pressed: pressed)
                }
            }
            .accessibilityLabel(key)
        }
    }

    // MARK: - 천지인

    /// 천지인 판. iOS 한국어 10키와 같은 5칸 4줄이다.
    ///
    ///     #123 | ㅣ  | ㆍ  | ㅡ   | 지우기
    ///     ABC  | ㄱㅋ | ㄴㄹ | ㄷㅌ  | 리턴(두 줄)
    ///     지구본| ㅂㅍ | ㅅㅎ | ㅈㅊ  |
    ///     (두 줄)| →  | ㅇㅁ | .,?! | 스페이스
    ///
    /// ⚠️ 왼쪽 아래 긴 키는 기본 키보드에서 다음 키보드로 가는 자리다. 지구본이 필요 없는 기기에서는
    ///    그 자리에 단축어 판으로 가는 키를 세운다(우리 키보드의 '다음 판' 이다). 지구본이 있으면 반씩 나눈다.
    private func cheonjiinGrid(metrics: NativeKeyMetrics) -> some View {
        let w = metrics.usableWidth / 5
        let h = metrics.rowPitch
        return HStack(spacing: 0) {
            VStack(spacing: 0) {
                layerKey(metrics: metrics, width: w, height: h, label: "#123")
                cheonjiinLanguageKey(metrics: metrics, width: w, height: h)
                cheonjiinTallKey(metrics: metrics, width: w, height: h * 2)
            }
            // 밀어 넣기 십자가 옆 칸을 덮도록 ㅣ · ㅡ 의 줄을 위에 둔다.
            VStack(spacing: 0) {
                cheonjiinKey("ㅣ", metrics: metrics, width: w)
                cheonjiinKey("ㄱㅋ", metrics: metrics, width: w)
                cheonjiinKey("ㅂㅍ", metrics: metrics, width: w)
                cheonjiinAdvanceKey(metrics: metrics, width: w)
            }
            .zIndex(1)
            VStack(spacing: 0) {
                cheonjiinKey("ㆍ", metrics: metrics, width: w)
                cheonjiinKey("ㄴㄹ", metrics: metrics, width: w)
                cheonjiinKey("ㅅㅎ", metrics: metrics, width: w)
                cheonjiinKey("ㅇㅁ", metrics: metrics, width: w)
            }
            VStack(spacing: 0) {
                cheonjiinKey("ㅡ", metrics: metrics, width: w)
                cheonjiinKey("ㄷㅌ", metrics: metrics, width: w)
                cheonjiinKey("ㅈㅊ", metrics: metrics, width: w)
                cheonjiinPunctuationKey(metrics: metrics, width: w)
            }
            .zIndex(1)
            VStack(spacing: 0) {
                backspaceKey(metrics: metrics, width: w)
                returnKey(metrics: metrics, width: w, height: h * 2)
                spaceKey(metrics: metrics, width: w, label: NSLocalizedString("스페이스", comment: "Spacebar (ko)"))
            }
        }
        .frame(width: metrics.usableWidth, height: h * 4)
    }

    /// 천지인의 "ABC": 다음 언어로. 언어가 하나뿐이면 기호 층(#+=)으로 가는 키가 된다.
    @ViewBuilder
    private func cheonjiinLanguageKey(metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat) -> some View {
        if languages.count > 1 {
            languageKey(metrics: metrics, width: width, height: height)
        } else {
            PressableKey(feel: .modifier, action: {
                session.engine?.commit()
                session.refresh()
                layer = .symbols
            }) { pressed in
                cell(width: width, height: height, metrics: metrics) {
                    keyFace(textLabel("#+=", size: metrics.controlFontSize), kind: .control, pressed: pressed)
                }
            }
            .accessibilityLabel(NSLocalizedString("기호", comment: "Typing keyboard: switch to symbols"))
            .accessibilityInputLabels([
                Text(NSLocalizedString("기호", comment: "Typing keyboard: switch to symbols")),
                Text(verbatim: "#+=")
            ])
        }
    }

    /// 왼쪽 아래 긴 키: 지구본이 필요한 기기면 지구본과 단축어 판 키를 반씩, 아니면 단축어 판 키 하나.
    @ViewBuilder
    private func cheonjiinTallKey(metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat) -> some View {
        if let globeOverlay {
            VStack(spacing: 0) {
                globeKey(globeOverlay, metrics: metrics, width: width, height: height / 2)
                snippetsKey(metrics: metrics, width: width, height: height / 2)
            }
        } else {
            snippetsKey(metrics: metrics, width: width, height: height)
        }
    }

    private func snippetsKey(metrics: NativeKeyMetrics, width: CGFloat, height: CGFloat) -> some View {
        PressableKey(feel: .modifier, action: {
            session.engine?.commit()
            onShowSnippets()
        }) { pressed in
            cell(width: width, height: height, metrics: metrics) {
                accentKeyFace(symbolLabel(AppSymbol.squareGrid2x2, size: metrics.symbolFontSize, color: .white),
                              pressed: pressed)
            }
        }
        .accessibilityLabel(NSLocalizedString("단축어", comment: "Typing keyboard: switch to the snippet keys"))
        .accessibilityHint(NSLocalizedString("단축어 키 판으로 바꿉니다", comment: "Typing keyboard: snippets button hint"))
    }

    /// 자모 키. 기본 10키처럼 두 자모 사이를 띄워 적고, 누르면 풍선 대신 키 색이 바뀐다.
    /// 밀어서 넣는 모음이 있는 키(ㅣ · ㅡ)는 누른 채 밀면 그 모음이 들어간다(`CheonjiinFlickKey`).
    @ViewBuilder
    private func cheonjiinKey(_ key: String, metrics: NativeKeyMetrics, width: CGFloat) -> some View {
        let flicks = CheonjiinInput.flicks(for: key)
        if flicks.isEmpty {
            PressableKey(onLongPress: CheonjiinInput.digit(for: key).map { digit in { typeDigit(digit) } },
                         action: { type(key) }) { pressed in
                cheonjiinFace(key, metrics: metrics, width: width, pressed: pressed)
            }
            .accessibilityLabel(key)
        } else {
            CheonjiinFlickKey(flicks: flicks,
                              digit: CheonjiinInput.digit(for: key),
                              popupCell: CGSize(width: width, height: metrics.rowPitch),
                              keySize: CGSize(width: width - metrics.gapX, height: metrics.keyHeight),
                              fontSize: metrics.letterFontSize,
                              style: style,
                              onTap: { type(key) },
                              onFlick: { type($0) },
                              onDigit: { typeDigit($0) }) { pressed in
                cheonjiinFace(key, metrics: metrics, width: width, pressed: pressed)
            }
            .zIndex(1)
            .accessibilityLabel(key)
        }
    }

    private func cheonjiinFace(_ key: String, metrics: NativeKeyMetrics, width: CGFloat, pressed: Bool) -> some View {
        cell(width: width, height: metrics.rowPitch, metrics: metrics) {
            // ⚠️ 글꼴의 ㅡ 는 글자 칸 아래쪽에 앉아 키 가운데보다 4pt 쯤 낮게 보인다.
            //    기본 10키는 획을 키 한가운데에 둔다.
            keyFace(textLabel(key.map(String.init).joined(separator: " "), size: metrics.letterFontSize)
                        .offset(y: key == "ㅡ" ? -metrics.keyHeight * 0.1 : 0),
                    kind: .letter, pressed: pressed)
        }
    }

    /// → 키: 같은 자음 키를 이어서 칠 때 앞 글자를 끊는다(ㄱ → ㄱ 이 ㅋ 이 되지 않게).
    /// 조합 중이 아니면 커서를 한 칸 옮긴다(기본 10키와 같다).
    private func cheonjiinAdvanceKey(metrics: NativeKeyMetrics, width: CGFloat) -> some View {
        PressableKey(action: {
            // 문장 부호를 돌리던 중이면 → 는 그 부호를 확정만 한다. 다음 . 은 새 부호다(". → ." 로 ".." 을 친다).
            if punctuationCycle != nil {
                punctuationCycle = nil
                return
            }
            session.engine?.input(CheonjiinInput.advanceKey)
            session.refresh()
        }) { pressed in
            cell(width: width, height: metrics.rowPitch, metrics: metrics) {
                keyFace(symbolLabel("arrow.right", size: metrics.symbolFontSize), kind: .letter, pressed: pressed)
            }
        }
        .accessibilityLabel(NSLocalizedString("다음 글자", comment: "Cheonjiin keyboard: finish the current consonant so the same key starts a new one"))
    }

    /// .,?! 키: 빨리 이어 누르면 . → , → ? → ! 로 바뀐다(기본 10키와 같다).
    private func cheonjiinPunctuationKey(metrics: NativeKeyMetrics, width: CGFloat) -> some View {
        PressableKey(action: {
            let marks = [".", ",", "?", "!"]
            let now = Date()
            if let cycle = punctuationCycle, now.timeIntervalSince(cycle.at) < 0.8 {
                let next = (cycle.index + 1) % marks.count
                proxy.deleteBackward()
                proxy.insertText(marks[next])
                punctuationCycle = (next, now)
            } else {
                session.engine?.commit()
                proxy.insertText(marks[0])
                punctuationCycle = (0, now)
            }
            session.refresh()
        }) { pressed in
            cell(width: width, height: metrics.rowPitch, metrics: metrics) {
                keyFace(textLabel(".,?!", size: metrics.smallControlFontSize, tracking: 2), kind: .letter, pressed: pressed)
            }
        }
        .accessibilityLabel(NSLocalizedString("문장 부호", comment: "Cheonjiin keyboard: punctuation key"))
    }

    // MARK: - 넣기

    /// 천지인 키를 꾹 눌렀다. 짓던 글자를 마치고 그 키의 숫자를 넣는다.
    /// 소리 · 진동은 손이 닿을 때 키가 이미 냈다(`KeyTouchSurface`). 여기서 또 울리지 않는다.
    private func typeDigit(_ digit: String) {
        if punctuationCycle != nil { punctuationCycle = nil }
        session.engine?.commit()
        proxy.insertText(digit)
        session.refresh()
    }

    // MARK: - 텍스트 대치

    /// 커서 앞 낱말이 텍스트 대치의 단축이면 문구로 바꾼다. 스페이스를 넣기 **전에** 부른다.
    private func replaceTypedWord() {
        lastReplacement = nil
        let word = TypedShortcut.lastWord(in: proxy.typingContextBefore)
        let declined = declinedWord
        declinedWord = nil
        guard word != declined, let phrase = textReplacement(word) else { return }
        for _ in 0..<word.count { proxy.deleteBackward() }
        proxy.insertText(phrase)
        lastReplacement = (word, phrase)
    }

    /// 바꾼 바로 뒤의 지우기는 바꾼 것을 무른다. 문구와 스페이스를 지우고 친 낱말을 돌려놓는다.
    /// - Returns: 물렀으면 true(이번 지우기는 그걸로 끝).
    private func undoReplacement() -> Bool {
        guard let last = lastReplacement else { return false }
        lastReplacement = nil
        // 그 사이 캐럿을 옮겼거나 다른 글이 붙었으면 무르지 않는다.
        guard proxy.typingContextBefore?.hasSuffix(last.phrase + " ") == true else { return false }
        for _ in 0..<(last.phrase.count + 1) { proxy.deleteBackward() }
        proxy.insertText(last.typed)
        declinedWord = last.typed
        session.refresh()
        return true
    }

    /// 소리 · 진동은 손이 닿을 때 키가 이미 냈다(`KeyTouchSurface`). 여기서 또 울리지 않는다.
    private func type(_ key: String) {
        lastReplacement = nil
        // 바뀔 때만 적는다. 글자마다 판 전체를 다시 그리지 않게.
        if punctuationCycle != nil { punctuationCycle = nil }
        session.engine?.input(key)
        session.refresh()
        if shift == .once { shift = .off }
        updateAutoShift()
    }

    /// 기본 키보드처럼 문장 첫 글자(빈 칸 · 마침표 뒤 · 줄 바뀐 뒤)에서 Shift 를 저절로 켠다.
    ///
    /// ⚠️ 대소문자가 있는 언어의 글자 층에서만. 고정(caps lock)은 건드리지 않는다.
    ///    입력칸이 대문자를 원하지 않으면(이메일 · 주소 칸) 켜지 않는다.
    private func updateAutoShift() {
        guard layer == .letters, language.hasCase, shift != .locked else { return }
        let wants = Self.wantsCapital(before: proxy.typingContextBefore,
                                      rule: proxy.typingAutocapitalization)
        shift = wants ? .once : .off
    }

    /// - Parameter before: 커서 앞 글. 빈 입력칸에서 iOS 는 nil 을 주므로 nil 은 빈 글로 본다.
    static func wantsCapital(before: String?, rule: UITextAutocapitalizationType) -> Bool {
        let before = before ?? ""
        switch rule {
        case .none: return false
        case .allCharacters: return true
        case .words:
            guard let last = before.last else { return true }
            return last.isWhitespace
        case .sentences:
            if before.isEmpty || before.last == "\n" { return true }
            guard before.last?.isWhitespace == true else { return false }
            let trimmed = before.trimmingCharacters(in: .whitespaces)
            guard let end = trimmed.last else { return true }
            return ".!?\n".contains(end)
        @unknown default: return false
        }
    }

    private func languageDidChange() {
        session.engine?.commit()
        layer = .letters
        shift = .off
        alternates = nil
        punctuationCycle = nil
        session.prepare(language: language, proxy: proxy, koreanLayout: koreanLayout)
        updateAutoShift()
    }
}

// MARK: - 리턴 키 그림

/// 리턴 키 종류 → 기본 키보드(iOS 26)가 그리는 그림.
/// 줄바꿈 · 다음은 다른 조작 키와 같은 색, 끝내는 동작(이동 · 검색 · 보내기 · 완료)은 파란 키다.
struct NativeReturnGlyph {
    let symbol: String
    let isAccent: Bool

    init(_ type: UIReturnKeyType) {
        switch type {
        case .next, .continue: symbol = "chevron.right"; isAccent = false
        case .done: symbol = "checkmark"; isAccent = true
        case .go, .join, .route: symbol = "arrow.right"; isAccent = true
        case .search, .google, .yahoo: symbol = "magnifyingglass"; isAccent = true
        case .send: symbol = "arrow.up"; isAccent = true
        default: symbol = AppSymbol.returnLeft; isAccent = false
        }
    }
}
// MARK: - 치다가 띠를 스친 손가락

/// 글자를 치던 손이 맨 윗줄 키를 노리다 바로 위의 칩을 누른 것인가(2026-12 사용자 의견).
///
/// 칩은 치는 도중에 갑자기 선다. 보고 고른 손은 마지막 키에서 한 박자 쉬지만, 치던 손은 쉬지 않는다.
/// 그 사이에 들어온 누르기는 받지 않는다. 긴 글이 잘못 들어가는 것이 한 번 더 누르는 것보다 훨씬 번거롭다.
/// ⚠️ 한자 후보 줄에는 쓰지 않는다. 거기서는 치자마자 고르는 것이 보통이다.
enum StrayTap {
    static let window: TimeInterval = 0.4
    /// 마지막으로 키에 손이 닿은 때(`UITouch.timestamp`, 켜진 뒤로 흐른 시간).
    static var lastKeyTouch: TimeInterval = -.infinity

    static func isLikely(now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Bool {
        now - lastKeyTouch < window
    }
}

// MARK: - 되돌리기 칩

/// 방금 넣은 글을 걷는 칩. 자판의 띠와 단축어 판이 같은 것을 쓴다.
struct UndoInsertionChip: View {
    let label: Color
    let fill: Color
    let height: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: AppSymbol.arrowUturnBackward)
                    .accessibilityHidden(true)
                Text(NSLocalizedString("실행 취소", comment: "Keyboard chip shown for a few seconds after a snippet is inserted: Undo, removes the inserted text"))
                    .lineLimit(1)
            }
            .font(.body.weight(.semibold))
            .foregroundColor(label)
            .padding(.horizontal, 12)
            .frame(height: height)
            .background(fill)
            .clipShape(Capsule())
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.squish)
        .fixedSize()
    }
}

// MARK: - 치면 떠오르는 단축어

/// 커서 앞 낱말. 이것만 지켜보는 띠 한 칸이 다시 그려진다.
final class TypedWord: ObservableObject {
    @Published private(set) var value = ""
    /// 치는 낱말이 없을 때, 띄어 쓰기 전 낱말(`ShortcutLearning.key`). 배운 단축어를 꺼내는 열쇠다.
    @Published private(set) var previous = ""
    func update(_ next: String) { if next != value { value = next } }
    func update(context: String?) {
        update(TypedShortcut.lastWord(in: context))
        let prev = value.isEmpty ? (ShortcutLearning.key(before: context) ?? "") : ""
        if prev != previous { previous = prev }
    }
}

/// 띠의 단축어 키 오른쪽 칸. 맞는 단축어가 있으면 칩, 없으면 `fallback`.
private struct TypedShortcutRow<Chips: View, Fallback: View>: View {
    @ObservedObject var word: TypedWord
    let picks: (String) -> [TypedShortcut.Pick]
    /// 띄어 쓴 뒤 칸이 비었을 때 배운 단축어(지울 낱말이 없다).
    let learned: (String) -> [TypedShortcut.Pick]
    /// 칩이 서고 내릴 때만 알린다(글자마다 자판을 다시 그리지 않게).
    let onShowingChips: (Bool) -> Void
    @ViewBuilder let chips: ([TypedShortcut.Pick]) -> Chips
    @ViewBuilder let fallback: () -> Fallback

    var body: some View {
        // 치는 낱말이 없으면 배운 것과 이 자리에 내밀 것을 묻는다(앞 낱말이 없어도 묻는다: 빈 칸에 막 들어왔을 때).
        let found = !word.value.isEmpty ? picks(word.value) : learned(word.previous)
        Group {
            if found.isEmpty { fallback() } else { chips(found) }
        }
        .onChange(of: found.isEmpty, initial: true) { _, empty in onShowingChips(!empty) }
    }
}

// MARK: - 엔진을 들고 있는 것

/// 엔진은 언어가 바뀔 때만 새로 만든다. 그리기마다 만들면 조합 중이던 글자가 끊긴다.
final class TypingSession: ObservableObject {
    private(set) var engine: TypingEngine?
    private var key: String = ""
    private weak var proxy: TypingInputProxy?
    @Published private(set) var candidates: [String] = []
    /// 커서 바로 앞의 낱말. 치면 떠오르는 단축어(`TypedShortcut`)를 찾는 열쇠다.
    /// ⚠️ 따로 떼어 둔 관찰 대상이다. 여기 `@Published` 로 두면 글자마다 자판 전체를 다시 그린다.
    let typedWord = TypedWord()
    @Published private(set) var dictionaryMissing = false
    /// 자판이 뜬 뒤로 한자 후보가 선 적이 있는가. 있으면 맨 위 띠를 접지 않는다(`stripIsEmpty`).
    @Published private(set) var conversionStarted = false
    /// 키마다 배운 손자리. 옆 키가 눌리는 일을 줄인다(`KeyTouchModel`).
    /// ⚠️ `@Published` 가 아니다. 글자마다 바뀌는 값이라 자판을 다시 그리게 두면 안 된다.
    var touch = KeyTouchModel()
    private var savedTouch: [String: Double] = [:]

    /// 배운 손자리를 적는다. 고쳐 친 것을 배웠을 때와 자판이 내려갈 때.
    func saveTouch() {
        guard !key.isEmpty, touch.shifts != savedTouch else { return }
        savedTouch = touch.shifts
        AppGroup.defaults?.set(savedTouch, forKey: DefaultsKey.typingTouchOffsets(key))
    }

    func prepare(language: TypingLanguage, proxy: TypingInputProxy, koreanLayout: KoreanTypingLayout) {
        let next = "\(language.rawValue)|\(koreanLayout.rawValue)"
        self.proxy = proxy
        guard next != key || engine == nil else { return }
        saveTouch()
        key = next
        savedTouch = (AppGroup.defaults?.dictionary(forKey: DefaultsKey.typingTouchOffsets(next)) as? [String: Double]) ?? [:]
        touch = KeyTouchModel(shifts: savedTouch)
        let dictionary = ConversionDictionaryStore.dictionary(for: language)
        dictionaryMissing = language.needsConversionDictionary && dictionary == nil
        conversionStarted = false
        engine = TypingEngineFactory.make(for: language, proxy: proxy, koreanLayout: koreanLayout, dictionary: dictionary)
        refresh()
    }

    /// 후보가 바뀌었을 수 있다(키를 누른 뒤마다).
    func refresh() {
        let next = engine?.candidates ?? []
        if next != candidates { candidates = next }
        if !next.isEmpty, !conversionStarted { conversionStarted = true }
        typedWord.update(context: proxy?.typingContextBefore)
    }

    /// 자판이 화면에서 내려갔다. 다음에 뜰 때는 띠가 다시 접혀 있게 한다.
    func forgetConversion() {
        if conversionStarted { conversionStarted = false }
    }
}

/// 변환 사전을 찾는 곳. 중국어 사전은 키보드 확장 번들에 들어 있다(`docs/engineering/TYPING_KEYBOARD.md` 4단계).
enum ConversionDictionaryStore {
    private static var opened: [TypingLanguage: MappedConversionDictionary] = [:]

    static func dictionary(for language: TypingLanguage) -> ConversionDictionary? {
        if let ready = opened[language] { return ready }
        guard language.engine == .pinyin || language.engine == .zhuyin,
              let url = fileURL(for: language) else { return nil }
        let learned = LearnedConversions(defaults: AppGroup.defaults,
                                         key: DefaultsKey.typingLearnedConversions(language.rawValue))
        guard let dictionary = MappedConversionDictionary(url: url, learned: learned) else {
            print("❌ [ConversionDictionaryStore.dictionary] 사전을 열지 못함: \(url.lastPathComponent)")
            return nil
        }
        opened[language] = dictionary
        return dictionary
    }

    /// 키보드에서는 제 번들, 앱(키보드 탭의 무대)에서는 안에 든 키보드 확장의 번들.
    /// 파일을 한 벌만 싣기 위해서다.
    static func fileURL(for language: TypingLanguage) -> URL? {
        let name = language.rawValue
        if let own = Bundle.main.url(forResource: name, withExtension: "ckdict") { return own }
        guard let plugins = Bundle.main.builtInPlugInsURL,
              let bundles = try? FileManager.default.contentsOfDirectory(at: plugins, includingPropertiesForKeys: nil) else { return nil }
        for bundle in bundles where bundle.pathExtension == "appex" {
            let url = bundle.appendingPathComponent("\(name).ckdict")
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        return nil
    }
}


// MARK: - 치수

/// 기본 키보드를 잰 치수(iPhone 17 Pro · iOS 27 시뮬레이터, 2026-10).
///
///     폭 402pt: 바깥 여백 3.67 + 10칸(칸 39.5) , 보이는 키 33.3 · 틈 6
///     줄 간격 54pt: 보이는 키 42.3 · 틈 11.7, 모서리 8.5(연속 곡선)
///     맨 아랫줄 123 : 스페이스 : 리턴 = 2.5 : 5 : 2.5 칸, 셋째 줄 Shift · 지우기 = 1.31 칸
///
/// ⚠️ 판 높이는 단축어 판과 같이 쓴다(`KeyboardHeightBook`). 그래서 줄 간격을 그대로 박지 않고
///    남는 높이로 나눈다. 아이폰 세로의 판은 바닥(화면의 43% · 46%)이 있어 기본 키보드보다 높다
///    (높이를 '시스템과 같게' 로 고른 사람만 그 바닥 없이 기본 키보드와 같다).
///    남는 높이는 키가 먼저 받고, 띠는 맨 윗줄 풍선이 들어갈 만큼만 받는다.
///    (예전에는 줄 간격 상한이 58pt 라 남는 높이가 전부 띠로 가서, Pro Max 에서 띠가 123pt 가 됐다)
struct NativeKeyMetrics {
    static let sideInset: CGFloat = 3.67
    static let bottomInset: CGFloat = 0
    /// 줄 간격의 상한. 아이폰 세로 바닥에서는 닿지 않고, 높이를 크게 고른 사람의 키가 끝없이 커지는 것만 막는다.
    static let maxRowPitch: CGFloat = 80
    /// 맨 위 띠의 최소 높이. 단축어 키(32pt)가 들어가는 높이다.
    static let minStripHeight: CGFloat = 38
    /// 줄을 이보다 낮게는 그리지 않는다. 판 높이의 바닥(`KeyboardHeightBook.minimumTypingHeight`)이 이 값으로 선다.
    static let minRowPitch: CGFloat = 34
    /// 띠가 줄 하나보다 이만큼 낮아도 맨 윗줄 풍선(키 높이 + 3pt)이 판 안에 들어간다.
    /// 풍선이 솟을 수 있는 높이는 띠 + 줄 틈의 절반 - 2 다(`maxRise`).
    static let stripShortfall: CGFloat = 12.5

    /// 띠가 비어 접혔을 때 남기는 높이. 기본 키보드에서 예측 막대를 껐을 때의 윗 여백과 비슷하다.
    static let foldedStripHeight: CGFloat = 6

    let size: CGSize
    let rowCount: Int
    let columns: Int
    /// 지금 실제로 보이는 띠 높이. 비어서 접혔으면 `stripHeight` 보다 낮다.
    var shownStripHeight: CGFloat?

    var visibleStripHeight: CGFloat { shownStripHeight ?? stripHeight }

    /// 실제로 받은 높이가 `height` 일 때. 키 줄은 그대로 두고 남는 자리만 띠가 된다.
    func shown(in height: CGFloat) -> NativeKeyMetrics {
        var copy = self
        copy.shownStripHeight = max(0, height - Self.bottomInset - rowPitch * CGFloat(rowCount))
        return copy
    }

    var usableWidth: CGFloat { max(0, size.width - Self.sideInset * 2) }

    /// 한 칸(손가락이 받는 폭).
    var pitch: CGFloat { usableWidth / CGFloat(max(columns, 1)) }

    /// 키 사이 가로 틈. 칸이 좁은 언어(12칸)는 틈도 줄인다.
    var gapX: CGFloat { min(6, pitch * 0.152) }

    /// 보이는 글자 키 폭.
    var keyWidth: CGFloat { pitch - gapX }

    /// Shift · 지우기 · #+= 칸 폭.
    var edgeKeyWidth: CGFloat { (usableWidth / 10) * 1.31 }

    /// 줄 하나의 높이(손가락이 받는 높이).
    var rowPitch: CGFloat {
        let rows = CGFloat(max(rowCount, 1))
        let height = size.height - Self.bottomInset
        // 띠를 가장 얇게 했을 때의 줄 높이.
        let tightest = (height - Self.minStripHeight) / rows
        // 띠까지 줄 하나처럼 나눈 줄 높이. 풍선이 들어갈 자리를 띠에 남긴다.
        let balanced = (height + Self.stripShortfall) / (rows + 1)
        return max(Self.minRowPitch, min(tightest, balanced, Self.maxRowPitch))
    }

    /// 줄이 가져가고 남은 높이가 맨 위 띠다.
    var stripHeight: CGFloat {
        max(Self.minStripHeight, size.height - Self.bottomInset - rowPitch * CGFloat(rowCount))
    }

    /// 줄 사이 세로 틈.
    var gapY: CGFloat { min(11.67, rowPitch * 0.216) }

    var keyHeight: CGFloat { rowPitch - gapY }

    /// 키 글자 크기를 줄이기 시작하는 키 높이. 이보다 높으면 기본 키보드와 같은 크기로 그린다.
    ///
    /// ⚠️ 예전에는 크기를 "키 높이 × 비율" 로 정하고 비율을 기본 키보드의 키(42.3pt)에 맞췄다.
    ///    우리 키는 판이 낮아 40.5pt 쯤이라 글자가 21pt 로 그려졌고, 기본 키보드(22pt)보다
    ///    획이 가늘고 연해 보였다(사용자: "볼드같이 진하게 그려진 것도 똑같아?").
    ///    시뮬레이터에서 같은 글자를 굵기 · 크기별로 그려 기본 키보드 스크린샷과 맞춰 보니
    ///    굵기는 같은 regular 이고 크기만 1pt 작았다. 키가 이보다 낮을 때(가로 화면)만 줄인다.
    static let fullSizeKeyHeight: CGFloat = 38

    private var fontScale: CGFloat { min(1, keyHeight / Self.fullSizeKeyHeight) }

    /// 글자 키(라틴 대문자 높이 15.3pt = 22pt, regular).
    var letterFontSize: CGFloat { 22 * fontScale }
    /// 123 · ABC 같은 글자 조작 키.
    var controlFontSize: CGFloat { 18 * fontScale }
    /// #+= · 스페이스 같은 작은 이름.
    var smallControlFontSize: CGFloat { 16 * fontScale }
    /// Shift · 지우기 · 리턴 그림.
    var symbolFontSize: CGFloat { 20 * fontScale }
}

/// 기본 키보드의 키 색. iOS 26 부터는 조작 키도 글자 키와 같은 색이고 그림자가 없다.
/// 그 전 iOS 는 조작 키가 어둡고 아래에 1pt 그림자가 있었다(그 기기에서는 그쪽이 '기본' 이다).
struct NativeKeyStyle {
    enum Kind { case letter, control, accent }

    let isDark: Bool

    private var isModern: Bool {
        if #available(iOS 26.0, *) { return true }
        return false
    }

    var cornerRadius: CGFloat { isModern ? 8.5 : 5 }

    var label: Color { isDark ? .white : .black }

    var accent: Color { Color(uiColor: .systemBlue) }

    var shadow: Color {
        isModern ? .clear : .black.opacity(isDark ? 0.5 : 0.3)
    }

    func fill(_ kind: Kind, pressed: Bool) -> Color {
        if kind == .accent {
            return pressed ? accent.opacity(0.7) : accent
        }
        if isModern {
            // 잰 값: 라이트 흰색 · 다크 (70, 70, 70). 눌린 글자 키는 라이트 (229, 229, 229).
            if isDark { return Color(white: pressed ? 0.43 : 0.275) }
            return pressed ? Color(white: 0.898) : .white
        }
        switch (kind, isDark) {
        case (.letter, false): return pressed ? Color(red: 0.67, green: 0.69, blue: 0.73) : .white
        case (.letter, true): return Color(white: pressed ? 0.27 : 0.42)
        default:
            if isDark { return Color(white: pressed ? 0.42 : 0.27) }
            return pressed ? .white : Color(red: 0.67, green: 0.69, blue: 0.73)
        }
    }
}

// MARK: - 누르는 키

/// 조작 키 · 천지인 키. 누르고 있는 동안 키 색이 바뀐다(기본 키보드는 줄어들지 않는다).
///
/// ⚠️ 손가락은 `KeyTouchSurface` 로 받으므로 보이스오버에는 따로 동작을 단다.
private struct PressableKey<Face: View>: View {
    /// 누르는 순간 일한다(Shift · 지우기). 아니면 뗄 때(기본 키보드의 나머지 키).
    var firesOnTouchDown = false
    /// 누르고 있으면 되풀이한다(지우기).
    var repeats = false
    /// 꾹 누르면 이것을 하고, 뗄 때의 `action` 은 하지 않는다(천지인 숫자).
    var onLongPress: (() -> Void)? = nil
    /// 누른 채 옆으로 밀면 민 만큼 이것을 부르고, 뗄 때의 `action` 은 하지 않는다(스페이스의 커서 옮기기).
    var onSlide: ((_ steps: Int) -> Void)? = nil
    /// 손이 닿는 순간의 느낌. 조작 키는 `.modifier`.
    var feel: KeyboardHaptics.Feel = .key
    let action: () -> Void
    @ViewBuilder let face: (_ pressed: Bool) -> Face

    @State private var pressed = false
    @State private var repeater = KeyRepeater()
    @State private var longPressWork: DispatchWorkItem?
    @State private var longPressFired = false
    @State private var slide = CursorSlide()

    var body: some View {
        face(pressed)
            .contentShape(Rectangle())
            .overlay(KeyTouchSurface(feel: feel, onBegan: began, onMoved: moved,
                                     onEnded: { ended(fire: true) },
                                     onCancelled: { ended(fire: false) }))
            .onDisappear { repeater.stop(); longPressWork?.cancel() }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }

    private func began() {
        pressed = true
        slide = CursorSlide()
        if firesOnTouchDown { action() }
        // 되풀이할 때마다 한 번씩 또 울린다(기본 키보드의 지우기와 같다). 첫 번은 닿을 때 울렸다.
        if repeats { repeater.start { [feel] in KeyboardHaptics.press(feel); action() } }
        if let onLongPress {
            longPressFired = false
            let work = DispatchWorkItem { [feel] in
                longPressFired = true
                KeyboardHaptics.press(feel)
                onLongPress()
            }
            longPressWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: work)
        }
    }

    private func moved(_ translation: CGSize) {
        guard let onSlide else { return }
        let steps = slide.steps(to: translation.width)
        if steps != 0 { onSlide(steps) }
    }

    private func ended(fire: Bool) {
        pressed = false
        repeater.stop()
        longPressWork?.cancel()
        longPressWork = nil
        if longPressFired { longPressFired = false; return }
        if slide.isActive { slide = CursorSlide(); return }
        if fire && !firesOnTouchDown { action() }
    }
}

// MARK: - 밀어서 넣기

/// 천지인 ㅣ · ㅡ 키. 누른 채 밀면 그쪽 모음이, 꾹 누르고 그대로 떼면 숫자가 들어간다(기본 10키와 같다).
/// 밀거나 꾹 누르는 동안 키 둘레에 십자가로 고를 글자를 띄운다.
/// 일본어 플릭 판의 가나 키도 이 키다. 그때 `digit` 은 십자가 가운데에 서는 그 행의 첫 글자다.
private struct CheonjiinFlickKey<Face: View>: View {
    let flicks: [CheonjiinInput.Flick: String]
    let digit: String?
    /// 십자가 한 칸 크기(키 한 칸)와 그 안에 보이는 판 크기.
    let popupCell: CGSize
    let keySize: CGSize
    let fontSize: CGFloat
    let style: NativeKeyStyle
    let onTap: () -> Void
    let onFlick: (String) -> Void
    let onDigit: (String) -> Void
    /// 누르기 시작하고 끝날 때. 부르는 쪽이 이 키를 옆 키보다 앞에 그릴 때 쓴다.
    var onPressChange: (Bool) -> Void = { _ in }
    @ViewBuilder let face: (_ pressed: Bool) -> Face

    @State private var pressed = false
    @State private var direction: CheonjiinInput.Flick?
    @State private var showsPopup = false
    @State private var holdWork: DispatchWorkItem?

    var body: some View {
        face(pressed && !showsPopup)
            .contentShape(Rectangle())
            .overlay(KeyTouchSurface(feel: .key, onBegan: began, onMoved: moved,
                                     onEnded: { ended(fire: true) },
                                     onCancelled: { ended(fire: false) }))
            .overlay { if showsPopup { popup.allowsHitTesting(false) } }
            .onDisappear { holdWork?.cancel() }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onTap() }
    }

    private var popup: some View {
        ZStack {
            popupKey(digit ?? "", highlighted: direction == nil)
            ForEach(CheonjiinInput.Flick.allCases, id: \.self) { flick in
                if let vowel = flicks[flick] {
                    popupKey(vowel, highlighted: direction == flick).offset(Self.offset(flick, in: popupCell))
                }
            }
        }
    }

    private func popupKey(_ text: String, highlighted: Bool) -> some View {
        Text(text)
            .font(.system(size: fontSize * 1.2))
            .foregroundColor(highlighted ? .white : style.label)
            .frame(width: keySize.width, height: keySize.height)
            .background(RoundedRectangle(cornerRadius: style.cornerRadius, style: .continuous)
                .fill(highlighted ? Color.accentColor : style.fill(.letter, pressed: false))
                .shadow(color: .black.opacity(0.25), radius: 4, x: 0, y: 1))
    }

    private static func offset(_ flick: CheonjiinInput.Flick, in cell: CGSize) -> CGSize {
        switch flick {
        case .up: return CGSize(width: 0, height: -cell.height)
        case .down: return CGSize(width: 0, height: cell.height)
        case .left: return CGSize(width: -cell.width, height: 0)
        case .right: return CGSize(width: cell.width, height: 0)
        }
    }

    private func began() {
        pressed = true
        onPressChange(true)
        direction = nil
        showsPopup = false
        let work = DispatchWorkItem { showsPopup = true }
        holdWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    private func moved(_ translation: CGSize) {
        direction = CheonjiinInput.flick(for: translation, in: flicks)
        if direction != nil { showsPopup = true }
    }

    private func ended(fire: Bool) {
        holdWork?.cancel()
        holdWork = nil
        defer { pressed = false; direction = nil; showsPopup = false; onPressChange(false) }
        guard fire else { return }
        if let direction, let vowel = flicks[direction] {
            onFlick(vowel)
        } else if showsPopup {
            if let digit { onDigit(digit) }
        } else {
            onTap()
        }
    }
}

// MARK: - 손가락 받기

/// 키 하나가 손가락을 받는 자리. SwiftUI 제스처 대신 UIKit 터치를 바로 받는다.
///
/// ⚠️ 왜 UIKit 인가: SwiftUI `DragGesture` 는 키 하나에 손가락 하나만 받는다. 같은 키를 두 엄지로
///    번갈아 빨리 누르면(천지인의 ㆍ ㆍ, ㄱ ㄱ) 앞 손가락을 떼기 전에 닿은 뒤 손가락이 통째로
///    버려졌다(2026-10 "연타하면 입력이 안 된다" 사용자 신고). 제스처를 가리는 단계가 없어 더 빨리 닿기도 한다.
/// ⚠️ **새 손가락이 닿으면 앞 손가락의 누름을 그 자리에서 끝낸다**(기본 키보드와 같다).
///    다른 키를 누르던 손가락도 마찬가지라, 겹쳐 쳐도 누른 순서대로 들어간다.
struct KeyTouchSurface: UIViewRepresentable {
    /// 손가락이 닿는 순간의 소리 · 진동(`KeyboardHaptics.press`). 키의 일보다 먼저 울린다.
    var feel: KeyboardHaptics.Feel
    /// 손가락이 닿은 자리(이 키 안의 좌표). `onBegan` 보다 먼저 온다. 손자리로 옆 키를 가릴 때 쓴다.
    var onTouchDown: (CGPoint) -> Void = { _ in }
    var onBegan: () -> Void
    /// 누른 자리에서 손가락이 얼마나 갔는가(길게 눌러 고르는 글자).
    var onMoved: (CGSize) -> Void = { _ in }
    var onEnded: () -> Void
    /// 시스템이 손가락을 가져갔다(가장자리 몸짓 등). 글자는 넣지 않는다.
    var onCancelled: () -> Void

    func makeUIView(context: Context) -> KeyTouchView {
        let view = KeyTouchView()
        view.surface = self
        return view
    }

    func updateUIView(_ view: KeyTouchView, context: Context) {
        view.surface = self
    }
}

final class KeyTouchView: UIView {
    var surface: KeyTouchSurface?
    /// 지금 누름이 살아 있는 키. 새 손가락이 어디든 닿으면 이 키의 누름부터 끝낸다.
    private static weak var live: KeyTouchView?
    private var touch: UITouch?
    private var start: CGPoint = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = true
        isAccessibilityElement = false
        accessibilityElementsHidden = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for next in touches {
            StrayTap.lastKeyTouch = next.timestamp
            Self.live?.finish()
            touch = next
            start = next.location(in: self)
            Self.live = self
            if let surface { KeyboardHaptics.press(surface.feel) }
            surface?.onTouchDown(start)
            surface?.onBegan()
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch, touches.contains(touch) else { return }
        let point = touch.location(in: self)
        surface?.onMoved(CGSize(width: point.x - start.x, height: point.y - start.y))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch, touches.contains(touch) else { return }
        finish()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch, touches.contains(touch) else { return }
        release()
        surface?.onCancelled()
    }

    /// 누름을 끝내고 그 키의 일을 한다.
    fileprivate func finish() {
        guard touch != nil else { return }
        release()
        surface?.onEnded()
    }

    private func release() {
        touch = nil
        if Self.live === self { Self.live = nil }
    }
}

// MARK: - 길게 누르기

/// 자판 판의 좌표 공간 이름.
private enum TypingLetterKeySpace {
    static let name = "typingPanel"
}

struct AlternatePick: Equatable {
    var options: [String]
    var highlighted: Int
    /// 왼쪽 반의 키면 띠 왼쪽에, 오른쪽 반이면 오른쪽에 세운다(손가락 가까이).
    var alignLeading: Bool
}

/// 글자 키. 누르면 키 위로 미리보기 풍선이 뜨고(기본 키보드와 같다) 뗄 때 글자가 들어간다.
/// 길게 누르면 맨 위 띠에 다른 글자를 띄우고 옆으로 밀어 고른다.
private struct TypingLetterKey: View {
    let key: String
    let alternates: [String]
    /// 손가락이 받는 폭. 양 끝 키는 `leadExtra` · `trailExtra` 만큼 더 받는다.
    let cellWidth: CGFloat
    let leadExtra: CGFloat
    let trailExtra: CGFloat
    let metrics: NativeKeyMetrics
    let style: NativeKeyStyle
    /// 풍선이 키 위로 솟을 수 있는 높이. 맨 윗줄은 띠 안에서 끝나야 한다.
    let maxRise: CGFloat
    let panelWidth: CGFloat
    /// 같은 줄의 양옆 키 글자(-1 · +1). 손자리가 옆 키의 것이면 그 글자를 띄우고 넣는다.
    var neighbors: [Int: String] = [:]
    /// 손이 키 가운데에서 이만큼(키 폭 단위) 벗어난 곳에 닿았다. 몇 칸 옆 키로 볼까(`KeyTouchModel.resolve`).
    var resolve: (Double) -> Int = { _ in 0 }
    /// - Parameters: 몇 칸 옆 키로 넣는가(-1 · 0 · +1), 손이 닿은 자리.
    let onTap: (_ delta: Int, _ shift: Double) -> Void
    let onAlternatesBegan: (_ options: [String], _ alignLeading: Bool) -> Void
    let onAlternatesMoved: (Int) -> Void
    let onAlternatesEnded: (Int) -> Void

    @State private var pressStarted: Date?
    /// 이번 누름을 몇 칸 옆 키로 보는가, 손이 닿은 자리.
    @State private var delta = 0
    @State private var touchShift = 0.0
    @State private var showingAlternates = false
    @State private var highlighted = 0
    @State private var longPressWork: DispatchWorkItem?
    /// 이 키의 보이는 판이 판 전체에서 어디에 있는가. 풍선이 가장자리 밖으로 나가지 않게 쓴다.
    @State private var keyFrame: CGRect = .zero

    private static var longPressDelay: TimeInterval { 0.4 }

    private var showsPopup: Bool { pressStarted != nil && !showingAlternates }

    var body: some View {
        let visualWidth = cellWidth - metrics.gapX
        ZStack {
            RoundedRectangle(cornerRadius: style.cornerRadius, style: .continuous)
                .fill(style.fill(.letter, pressed: pressStarted != nil && delta == 0))
                .shadow(color: style.shadow, radius: 0, x: 0, y: 1)
            Text(key)
                .font(.system(size: metrics.letterFontSize))
                .foregroundColor(style.label)
        }
        .frame(width: visualWidth, height: metrics.keyHeight)
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { keyFrame = geo.frame(in: .named(TypingLetterKeySpace.name)) }
                    .onChange(of: geo.frame(in: .named(TypingLetterKeySpace.name))) { _, frame in keyFrame = frame }
            }
        )
        .overlay(alignment: .bottom) {
            if showsPopup { popup(visualWidth: visualWidth) }
        }
        .padding(.leading, metrics.gapX / 2 + leadExtra)
        .padding(.trailing, metrics.gapX / 2 + trailExtra)
        .frame(width: cellWidth + leadExtra + trailExtra, height: metrics.rowPitch)
        .contentShape(Rectangle())
        .zIndex(showsPopup ? 1 : 0)
        .overlay(KeyTouchSurface(feel: .key,
                                 onTouchDown: { point in
                                     guard pressStarted == nil else { return }
                                     touchShift = Double((point.x - leadExtra) / max(cellWidth, 1)) - 0.5
                                     let wanted = resolve(touchShift)
                                     delta = neighbors[wanted] == nil ? 0 : wanted
                                 },
                                 onBegan: { if pressStarted == nil { began(alignLeading: isLeadingHalf) } },
                                 onMoved: moved,
                                 onEnded: ended,
                                 onCancelled: cancelled))
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isKeyboardKey)
        .accessibilityAction { onTap(0, 0) }
    }

    /// 미리보기 풍선. iOS 26 기본 키보드처럼 키에서 떨어진 둥근 판이 키 위에 뜨고, 키는 눌린 색이 된다.
    ///
    /// 잰 값: 풍선 폭 = 키 폭 x 1.72, 높이 = 키 높이 x 1.53, 키 윗변과 3pt 띄움, 글자 약 38pt.
    /// ⚠️ 맨 윗줄은 위로 띠 높이만큼만 솟을 수 있어 그만큼 낮게 그린다(확장은 제 영역 밖에 못 그린다).
    private func popup(visualWidth: CGFloat) -> some View {
        let lift: CGFloat = 3
        let width = visualWidth * 1.72
        let height = max(metrics.keyHeight, min(metrics.keyHeight * 1.53, maxRise - lift))
        // 가장자리 키는 풍선을 안쪽으로 민다.
        // 손자리가 옆 키의 것이면 풍선도 그 키 위에 그 글자로 뜬다.
        var dx = CGFloat(delta) * cellWidth
        if panelWidth > 0 {
            let half = width / 2
            let leftOver = (keyFrame.midX + dx - half) - 1
            let rightOver = panelWidth - 1 - (keyFrame.midX + dx + half)
            if leftOver < 0 { dx -= leftOver } else if rightOver < 0 { dx += rightOver }
        }
        return Text(neighbors[delta] ?? key)
            .font(.system(size: min(metrics.letterFontSize * 1.75, height * 0.62)))
            .foregroundColor(style.label)
            .frame(width: width, height: height)
            .background(
                RoundedRectangle(cornerRadius: style.cornerRadius * 1.4, style: .continuous)
                    .fill(style.fill(.letter, pressed: false))
                    .shadow(color: .black.opacity(style.isDark ? 0.45 : 0.18), radius: 3, x: 0, y: 1)
            )
            // 띠가 접혀 위가 모자라면 그만큼 키 쪽으로 내린다(판 밖은 잘린다).
            .offset(x: dx, y: -(metrics.keyHeight + lift) + max(0, lift + height - maxRise))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var isLeadingHalf: Bool { keyFrame.midX < panelWidth / 2 }

    private var options: [String] { [key] + alternates }

    private func began(alignLeading: Bool) {
        pressStarted = Date()
        highlighted = 0
        guard !alternates.isEmpty else { return }
        let work = DispatchWorkItem {
            // 길게 눌러 고르는 글자는 손이 닿은 이 키의 것이다.
            delta = 0
            showingAlternates = true
            KeyboardHaptics.softTap()
            onAlternatesBegan(options, alignLeading)
        }
        longPressWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.longPressDelay, execute: work)
    }

    private func moved(_ translation: CGSize) {
        guard showingAlternates else { return }
        let step = metrics.keyWidth + 4
        let raw = Int((translation.width / step).rounded())
        let index = min(max(raw, 0), options.count - 1)
        if index != highlighted {
            highlighted = index
            onAlternatesMoved(index)
        }
    }

    private func cancelled() {
        longPressWork?.cancel()
        longPressWork = nil
        if showingAlternates { onAlternatesEnded(-1) }
        showingAlternates = false
        pressStarted = nil
    }

    private func ended() {
        longPressWork?.cancel()
        longPressWork = nil
        if showingAlternates {
            onAlternatesEnded(highlighted)
        } else if pressStarted != nil {
            onTap(delta, touchShift)
        }
        showingAlternates = false
        pressStarted = nil
    }
}
