//
//  KeyboardView.swift
//  TokenKeyboard
//
//  Created by hyunho lee on 2023/10/03.
//

import SwiftUI
import UIKit
import CryptoKit
import UniformTypeIdentifiers
import LeeoCore

/// 지구본 키의 **손잡이**. 그림은 SwiftUI 가 그리고, 손가락은 이 투명 버튼이 받는다.
///
/// ## 왜 SwiftUI Button 으로는 안 되나
///
/// 예전 지구본은 SwiftUI Button 에서 `advanceToNextInputMode()` 를 불렀다.
/// 그런데 그 API 는 **글자 키보드만** 순서대로 돈다. 이모지 키보드는 그 회전에
/// 끼지 않아서, 타사 키보드를 함께 쓰는 사람은 지구본을 몇 번을 눌러도 이모지에
/// 닿지 못했다(사용자 제보: "타사 키보드와 함께 사용 시 이모지로 변경이 되질 않네요").
/// 키보드가 하나뿐인 사람에게는 멀쩡해 보여서 더 늦게 드러난 종류의 버그다.
///
/// 시스템 지구본과 **같은 물건**은 `handleInputModeList(from:with:)` 하나뿐이다.
/// 탭이면 다음 키보드로 넘기고, 길게 누르면 이모지가 들어 있는 키보드 목록을 띄운다.
/// 이건 UIControl 의 터치 이벤트를 통째로(`.allTouchEvents`) 받아야 동작하므로
/// SwiftUI 제스처로는 흉내 낼 수 없다. 그래서 UIKit 버튼을 얹는다.
///
/// 배경은 투명하다 - 키캡 모양·색·코너는 아래 SwiftUI 뷰가 그대로 그린다.
private struct InputModeSwitchOverlay: UIViewRepresentable {
    let proxy: TypingInputProxy

    func makeUIView(context: Context) -> UIButton {
        let button = UIButton(type: .custom)
        button.backgroundColor = .clear
        button.isAccessibilityElement = true
        button.accessibilityLabel = NSLocalizedString("다음 키보드", comment: "Next keyboard button")
        button.accessibilityHint = NSLocalizedString(
            "길게 누르면 이모지를 포함한 키보드 목록이 열립니다",
            comment: "Hint for the globe key: long press opens the keyboard list including emoji")
        // 음성 명령: 보이는 것은 지구본 그림이라 그 이름으로도 부른다.
        button.accessibilityUserInputLabels = [
            NSLocalizedString("다음 키보드", comment: "Next keyboard button"),
            NSLocalizedString("지구본", comment: "Voice Control name for the globe (next keyboard) key")
        ]
        proxy.attachInputModeSwitch(to: button)
        // 햅틱은 우리 몫이다. 시스템은 전환만 하고 손맛은 주지 않는다.
        // 다른 키캡과 같은 순간(누르는 순간)에 울려야 줄이 따로 놀지 않는다.
        button.addTarget(context.coordinator,
                         action: #selector(Coordinator.pressed),
                         for: .touchDown)
        return button
    }

    func updateUIView(_ uiView: UIButton, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        @objc func pressed() { KeyboardHaptics.tap() }
    }
}

var showOnlyTemplates: Bool = false
var showOnlyFavorites: Bool = false
var selectedTheme: String?  // 선택된 테마 필터

// 미리 정의된 값들 저장소 - 새로운 구조 사용
class PredefinedValuesStore {
    static let shared = PredefinedValuesStore()

    // ⚠️ 값의 자리와 형식은 앱과 같은 `PlaceholderValueBook` 이 정한다. 여기서 따로 정의하지 않는다.

    // UserDefaults에서 불러오기 (새로운 구조)
    func getValues(for placeholder: String) -> [String] {
        // ⚠️ 여기서 값을 로그로 찍지 않는다. 빈칸 값은 사용자가 적은 내용(주소 · 계좌)이고,
        //    릴리즈에서 print 가 없어져도 넘긴 글자는 만들어진다.
        let values = PlaceholderValueBook.values(placeholder)
        if !values.isEmpty { return values.map(\.value) }

        // 이전 형식 호환성 (마이그레이션)
        let oldKey = "predefined_\(placeholder)"
        return AppGroup.defaults?.stringArray(forKey: oldKey) ?? []
    }

    /// 값을 하나 **적어 넣는다.** 앱 쪽 `MemoStore.addPlaceholderValue` 와 같은 장부(`PlaceholderValueBook`)다.
    /// 같은 값이 이미 있으면 맨 앞으로 끌어올린다. 풀지 못한 값 위에는 쓰지 않는다.
    @discardableResult
    func addValue(_ value: String,
                  for placeholder: String,
                  sourceMemoId: UUID?,
                  sourceMemoTitle: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return PlaceholderValueBook.add(trimmed, for: placeholder,
                                        sourceMemoId: sourceMemoId ?? UUID(), sourceMemoTitle: sourceMemoTitle)
    }

    // 특정 템플릿에서 쓸 값
    //
    // ⚠️ **공용 저장소(`placeholder_values_{이름}`)를 먼저 본다.** 값은 이름으로 묶이고,
    //    앱의 빈칸 관리·입력 화면이 손대는 곳도 거기다. 예전에는 단축어에 붙은 사본
    //    (`Memo.placeholderValues`)을 먼저 봤는데, 그래서 **앱에서 지운 값이 키보드에는
    //    그대로 남았다.** 지운 것이 다시 나오는 것만큼 못 미더운 일이 없다.
    //
    //    단축어에 붙은 사본은 **옛 데이터를 위한 폴백**으로만 남긴다. 공용 저장소가 비어 있을
    //    때만 쓴다(4.4 이전에 만든 템플릿, 그리고 맥이 쓴 데이터가 여기 해당한다).
    func getValuesForTemplate(placeholder: String, templateId: UUID?) -> [String] {

        let shared = getValuesFromUserDefaults(placeholder: placeholder, templateId: templateId)
        if !shared.isEmpty {
            return shared
        }
        if let legacy = getValuesFromMemos(placeholder: placeholder, templateId: templateId) {
            return legacy
        }
        return []
    }


    /// Memo 객체에서 플레이스홀더 값 조회
    private func getValuesFromMemos(placeholder: String, templateId: UUID?) -> [String]? {
        guard let templateId else {
            return nil
        }
        guard let memo = clipMemos.first(where: { $0.id == templateId }) else {
            return nil
        }
        if let values = memo.placeholderValues[placeholder], !values.isEmpty {
            return values
        }
        return nil
    }

    /// UserDefaults에서 플레이스홀더 값 조회
    private func getValuesFromUserDefaults(placeholder: String, templateId: UUID?) -> [String] {
        let placeholderValues = PlaceholderValueBook.values(placeholder)
        if let templateId {
            let filtered = placeholderValues.filter { $0.sourceMemoId == templateId }
            if !filtered.isEmpty { return filtered.map { $0.value } }
        }
        let allValues = placeholderValues.map { $0.value }
        return allValues
    }

}

// 템플릿 입력 상태 관리
class TemplateInputState: ObservableObject {
    @Published var isShowing: Bool = false
    @Published var placeholders: [String] = []
    @Published var inputs: [String: String] = [:]
    @Published var originalText: String = ""
    @Published var currentFocusedPlaceholder: String?
    @Published var allPlaceholdersFilled: Bool = false
    @Published var templateId: UUID?  // 현재 편집 중인 템플릿 ID
    /// v4.0.8: attachedTemplate 흐름에서 본 메모(계좌번호 등)의 ID. nil이면 일반 템플릿 흐름.
    @Published var baseMemoId: UUID?
    /// v4.0.8: 본 메모 본문 - preview 표시용으로 매번 MemoStore 조회 안 하도록 캐싱.
    @Published var baseMemoValue: String = ""

    func updateAllPlaceholdersFilled() {
        allPlaceholdersFilled = !inputs.values.contains(where: { $0.isEmpty })
    }

    /// **다음에 채울 칸.** 한 칸만 펼쳐 보여줄 때 어디를 펼칠지 정한다.
    ///
    /// 규칙은 하나다: 아직 안 채운 칸 중 `after` 다음 것. 뒤에 없으면 앞으로 돌아가 찾고,
    /// 다 채웠으면 nil (그때는 아무것도 펼치지 않고 입력하기만 남는다).
    ///
    /// ⚠️ 순서대로만 가지 않는다. 사람이 셋째 칸을 먼저 눌러 채울 수 있고, 그 다음은
    ///    넷째가 아니라 **아직 빈 첫째** 여야 한다. 순서대로만 가면 건너뛴 칸이
    ///    영영 안 펼쳐지고, 사용자는 왜 입력하기가 안 눌리는지 모른 채 남는다.
    static func nextUnfilled(in placeholders: [String],
                             inputs: [String: String],
                             after current: String?) -> String? {
        guard !placeholders.isEmpty else { return nil }
        let isEmpty: (String) -> Bool = { (inputs[$0] ?? "").isEmpty }
        guard let start = current.flatMap({ placeholders.firstIndex(of: $0) }) else {
            return placeholders.first(where: isEmpty)
        }
        let after = placeholders[(start + 1)...]
        let before = placeholders[..<start]
        return after.first(where: isEmpty) ?? before.first(where: isEmpty)
    }

    /// 현재 입력값 기준 결합 미리보기. baseMemoValue가 있으면 결합 형태, 없으면 치환 결과.
    var previewText: String {
        let resolvedTemplate = TemplateVariableProcessor.substitute(originalText, with: inputs)
        if baseMemoValue.isEmpty {
            return resolvedTemplate
        }
        return baseMemoValue + "\n" + resolvedTemplate
    }
}

struct KeyboardView: View {

    @AppStorage(KeyboardPrefs.columnCount.key, store: AppGroup.defaults) private var keyboardColumnCount: Int = KeyboardPrefs.columnCount.fallback
    /// 지금 보이는 판(자판 · 단축어). 마지막에 보던 판으로 다시 연다.
    @AppStorage(TypingPrefs.modeKey, store: AppGroup.defaults) private var inputModeRaw: String = KeyboardInputMode.snippets.rawValue
    /// 자판 버튼을 세울지(`KeyboardPrefs.showsTypingKey`). 끄면 자판으로 가지 않는다.
    @AppStorage(KeyboardPrefs.showsTypingKey.key, store: AppGroup.defaults) private var showsTypingKey: Bool = KeyboardPrefs.showsTypingKey.fallback
    /// 자판에 켜 둔 언어 · 지금 언어. 단축어 판의 자판 키 이름을 여기서 고른다.
    @AppStorage(TypingPrefs.languagesKey, store: AppGroup.defaults) private var typingLanguagesRaw: String = ""
    @AppStorage(TypingPrefs.currentKey, store: AppGroup.defaults) private var typingCurrentRaw: String = ""
    /// 조작 키 한 칸의 높이. **단축어 키와 다른 값이다** - 저쪽은 문구가 적힌 키,
    /// 이쪽은 맨 윗줄의 기능 키(지우기 · 보내기 · 클립보드 · 지구본 · 갈래 · 전체삭제).
    @AppStorage(KeyboardPrefs.controlKeySize.key, store: AppGroup.defaults)
    private var controlKeySizeRaw: Double = KeyboardPrefs.controlKeySize.fallback

    @AppStorage(KeyboardPrefs.buttonHeight.key, store: AppGroup.defaults) private var buttonHeight: Double = KeyboardPrefs.buttonHeight.fallback
    @AppStorage(KeyboardPrefs.buttonFontSize.key, store: AppGroup.defaults) private var buttonFontSize: Double = KeyboardPrefs.buttonFontSize.fallback

    // 색상 커스터마이즈 - 기본은 false (Paper 테마 사용), true면 hex 오버라이드
    @AppStorage(KeyboardPrefs.useCustomColors.key, store: AppGroup.defaults) private var useCustomColors: Bool = KeyboardPrefs.useCustomColors.fallback
    @AppStorage(KeyboardPrefs.customBgHex.key, store: AppGroup.defaults) private var customBgHex: String = KeyboardPrefs.customBgHex.fallback
    @AppStorage(KeyboardPrefs.customKeyHex.key, store: AppGroup.defaults) private var customKeyHex: String = KeyboardPrefs.customKeyHex.fallback
    /// 키캡 물성 프리셋 - 색이 아니라 두께·빛·모서리·눌림만 정한다.
    @AppStorage(DefaultsKey.keyboardSkin, store: AppGroup.defaults)
    private var keyboardSkinRaw: String = KeyboardSkin.classic.rawValue
    /// 단축어 줄을 악어 입속처럼 - 켜면 키가 송곳니가 되고 그 위에 잇몸이 얹힌다.
    /// 콤보 키캡의 눌림 표현에 쓴다(개별 키는 KeycapButtonStyle이 각자 읽는다).
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // 옵션 토글 - 기본 OFF로 화면 공간 확보
    @AppStorage(KeyboardPrefs.showSearch.key, store: AppGroup.defaults) private var showSearchBar: Bool = KeyboardPrefs.showSearch.fallback

    /// '최근 사용' 줄 토글의 **날값**. 이걸 직접 보고 판단하지 않는다.
    ///
    /// `@AppStorage` 는 값이 없을 때와 false 를 구분하지 못한다(둘 다 false 로 온다).
    /// 그런데 이 옵션은 그 둘이 다른 뜻이라(안 정했다 / 꺼 달라고 했다) 판정은
    /// `KeyboardDisplayDefaults` 에 맡기고, 이 프로퍼티는 **값이 바뀌면 다시 그리게**
    /// 하는 용도로만 둔다. 없으면 설정에서 켜도 키보드가 그대로 있다.
    @AppStorage(DefaultsKey.keyboardShowRecent, store: AppGroup.defaults) private var showRecentRaw: Bool = false
    /// 칸이 무엇을 받는지 말해 주면 맞는 단축어를 빠른 줄 맨 앞에 세운다(`FieldFit`).
    @AppStorage(KeyboardPrefs.suggestForField.key, store: AppGroup.defaults)
    private var suggestForField: Bool = KeyboardPrefs.suggestForField.fallback

    /// '최근 사용' 줄을 세울지. 사람이 정했으면 그대로, 아직 안 정했으면 단축어 수가 정한다.
    private var showRecentSection: Bool {
        _ = showRecentRaw  // 값이 바뀌면 다시 그리라고 읽어 둔다
        return KeyboardDisplayDefaults.showRecentSection(memoCount: allMemos.count)
    }
    /// 위줄에 리턴(보내기) 키를 세울지. 잘못 눌러 보내는 것이 무서운 사람은 끌 수 있다.
    /// 기본은 켬 - 없어서 못 보내던 것이 신고로 들어온 쪽이라, 꺼 둔 채로 두면 고친 것이 아니다.
    /// 위줄에 숫자 판으로 건너가는 키를 세울지. 값이 없으면 켜짐(아래 `showsNumberPadKey`).
    @AppStorage(KeyboardPrefs.showNumberPad.key, store: AppGroup.defaults)
    private var showNumberPadKeyRaw: Bool = KeyboardPrefs.showNumberPad.fallback
    @AppStorage(KeyboardPrefs.showReturnKey.key, store: AppGroup.defaults) private var showReturnKey: Bool = KeyboardPrefs.showReturnKey.fallback
    /// 보내기 키를 서랍 밖에 늘 세울지. 기본 끔(이유는 `DefaultsKey.keyboardPinReturnKey`).
    @AppStorage(KeyboardPrefs.pinReturnKey.key, store: AppGroup.defaults) private var pinReturnKey: Bool = KeyboardPrefs.pinReturnKey.fallback
    /// 위줄에 붙여넣기 키를 세울지. 값이 없으면 꺼짐.
    ///
    /// ⚠️ 위줄의 키 설정은 **전부 `@AppStorage` 로** 읽는다. 이것만 그릴 때 한 번 읽는
    ///    계산 속성이었는데, 진짜 키보드는 뜰 때마다 새로 읽어 괜찮았지만 키보드 탭은
    ///    떠 있는 채라 설정에서 켜도 다시 만들어질 때까지 옛 모양이었다. 둘이 어긋났다.
    @AppStorage(KeyboardPrefs.showClipboardKey.key, store: AppGroup.defaults)
    private var showClipboardKeyRaw: Bool = KeyboardPrefs.showClipboardKey.fallback
    // 한국어 입력 사용 여부(기본 OFF). 꺼져 있으면 한/EN 토글과 한글 자판이 아예 노출되지 않아
    // 영어 전용 사용자는 한글을 볼 일이 없다. 한국어 사용자가 설정에서 직접 켠다.
    @AppStorage(KeyboardPrefs.koreanEnabled.key, store: AppGroup.defaults) private var koreanInputEnabled: Bool = KeyboardPrefs.koreanEnabled.fallback
    @AppStorage(KeyboardPrefs.typingLang.key, store: AppGroup.defaults) private var defaultTypingLang: String = KeyboardPrefs.typingLang.fallback
    /// 메모 구분 표시 마스터 토글(메인 앱과 공유). 기본 OFF = 키도 심플(타입 테두리·카테고리 틴트 숨김).
    @AppStorage(KeyboardPrefs.showVisualCues.key, store: AppGroup.defaults) private var showVisualCues: Bool = KeyboardPrefs.showVisualCues.fallback
    /// 메모 내용 힌트(메인 앱과 공유, 기본 ON) - 키보드에서는 셀이 2초 머물면
    /// 제목이 잠시 내용으로 바뀌었다가 돌아온다(공간이 좁아 제목 자리를 빌리는 방식).
    /// ⚠️ 기본값은 앱과 **같아야** 한다(꺼짐). 같은 App Group 키인데 기본값이 다르면
    ///    토글을 만진 적 없는 사람에게 앱에서는 안 보이고 키보드에서만 보인다.
    @AppStorage(KeyboardPrefs.contentHintEnabled.key, store: AppGroup.defaults) private var contentHintEnabled: Bool = KeyboardPrefs.contentHintEnabled.fallback
    /// 칸 안에 내용 보이기(항상 · 보였다 사라지기 · 안 보이기). 비어 있으면 위 옛 값을 따른다.
    @AppStorage(KeyboardPrefs.contentPreviewMode.key, store: AppGroup.defaults) private var contentPreviewRaw: String = KeyboardPrefs.contentPreviewMode.fallback
    private var contentPreview: ContentPreviewMode {
        .resolve(raw: contentPreviewRaw, legacyHintEnabled: contentHintEnabled)
    }

    /// 메모 구분 장치 노출 여부 - 오직 설정 "메모 구분 표시" 토글만 따른다
    /// (iOS "색상 없이 구별"과 무관, 앱과 동일 정책).
    private var visualCuesVisible: Bool { showVisualCues }

    /// KeyboardViewController가 init으로 주입.
    ///
    /// ⚠️ weak 다. 컨트롤러가 이 뷰를 들고 있으므로 강하게 잡으면 서로 붙잡아
    ///    키보드를 열 때마다 컨트롤러가 한 벌씩 남는다(메모리 한도로 키보드가 죽는다).
    ///    주인(컨트롤러 · 앱 안의 @StateObject host)은 따로 살아 있다.
    weak var typingProxy: TypingInputProxy?

    /// 호스트 텍스트 필드 상태 - clearAll(X) 버튼은 hasText일 때만 노출.
    /// nil이면 (preview 등) 항상 표시.
    @ObservedObject var documentState: KeyboardDocumentState
    /// 자판 띠가 비면 키보드를 낮춘다. 진짜 키보드만 컨트롤러가 높이를 바꾼다(`KeyboardStripFold`).
    let stripFold: KeyboardStripFold

    /// 누가 이 키보드를 띄우고 있는가 - 앱 안이면 키마다 복사 버튼이 하나 더 붙는다.
    let hostKind: KeyboardHostKind

    /// 지금 **눌러 보라고 가리키는** 키. 튜토리얼에서 방금 만든 문구다.
    /// nil이면 아무것도 가리키지 않는다(평소).
    let highlightedMemoId: UUID?

    /// 가리키는 키가 콤보라면 **그 키의 어느 쪽**을 가리키는가.
    ///
    /// ⚠️ nil 이면 키캡 전체가 인다(콤보가 아닌 보통 키의 평소 모습). 콤보 키는 좌·우가
    ///    하는 일이 달라서, 통째로 빛나면 "어디를 누르라는 거지"가 된다 - 실제로 콤보
    ///    튜토리얼에서 사람들이 오른쪽 → 를 못 찾았다.
    let highlightedStackPart: StackKeyPart?

    /// 콤보 키의 두 쪽. 왼쪽은 값을 넣고, 오른쪽은 다음 값으로 넘긴다.
    enum StackKeyPart: String, Equatable {
        /// 왼쪽 2/3 - 지금 값을 입력창에 넣는다.
        case value
        /// 오른쪽 1/3 - 다음 값으로 넘긴다(글은 안 들어간다).
        case next
    }

    init(typingProxy: TypingInputProxy? = nil,
         documentState: KeyboardDocumentState = KeyboardDocumentState(),
         stripFold: KeyboardStripFold = .inert,
         hostKind: KeyboardHostKind = .keyboardExtension,
         highlightedMemoId: UUID? = nil,
         highlightedStackPart: StackKeyPart? = nil) {
        self.typingProxy = typingProxy
        self.documentState = documentState
        self.stripFold = stripFold
        self.hostKind = hostKind
        // 설정 미리보기는 서랍을 열어 둔 채 시작한다(`startsWithControlKeysExpanded`).
        _controlKeysExpanded = State(initialValue: hostKind.startsWithControlKeysExpanded)
        self.highlightedMemoId = highlightedMemoId
        self.highlightedStackPart = highlightedStackPart
        // ⚠️ 키는 **만들어질 때부터** 채워 둔다. 예전에는 빈 채로 시작해 onAppear 에서 채웠는데,
        //    앱의 무대가 아래에서 올라오는 도중에 빈 화면이 격자로 갈리면서 키만 제자리에
        //    먼저 나타났다. 머리말·입력창은 아직 올라오는 중이라 둘이 따로 움직였다(실측).
        //    onAppear 의 다시 읽기는 그대로 둔다 - 그 사이 바뀐 것이 있으면 거기서 따라온다.
        _allMemos = State(initialValue: ProFeatureManager.memosWithinLimit(clipMemos))
    }

    // 동적 그리드 레이아웃 (열 개수에 따라 변경)
    private var gridItemLayout: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10), count: max(1, min(5, keyboardColumnCount)))
    }

    /// 튜토리얼 물결이 키 밖으로 번져 나가는 거리이자, 그리드가 위아래로 비워 두는 여백.
    /// **한 값을 둘이 같이 본다** - 어긋나면 그 차이만큼 물결이 잘린다.
    /// 가로 여백(12pt)보다 크지 않게 둔다. 가로는 늘릴 수 없다(키가 좁아진다).
    private static let gridRippleReach: CGFloat = 12

    /// 격자 **위쪽** 여백. 바로 위 버튼 줄과 키 첫 줄 사이가 이만큼만 빈다.
    ///
    /// ⚠️ 예전에는 위아래 모두 `gridRippleReach`(12pt)였다. 버튼 줄 아래 빈자리와 합쳐져
    ///    키 첫 줄이 20pt 가까이 떨어져 떠 보였다. 위만 줄이고, 첫 줄 물결이 넘칠 만큼은
    ///    자르는 선을 위로 올려 준다(`TopBleedClip`).
    private static let gridTopInset: CGFloat = 4

    // 데이터 상태
    @State private var allMemos: [Memo] = []
    /// 사람이 앱에서 넣어 둔 추천 낱말(`SuggestionWords`). 키보드는 뜰 때마다 새로 만들어지므로 그때 한 번 읽는다.
    @State private var suggestionWords: [String] = SuggestionWords.load()
    /// "한도까지 n개 남음" 띠를 세워도 되는가. 키보드가 뜰 때 한 번 본다(`PromptLedger`).
    ///
    /// ⚠️ 그릴 때마다 원장을 읽지 않는다. 키보드는 자주 다시 그려진다.
    @State private var limitNudgeAllowed = false
    /// 단축어 목록 · 갈래 설정이 바뀔 때마다 하나씩 오른다. 그릴 때마다 다시 계산하던 것들
    /// (탭 줄 · 검색 결과 · 빠른 줄 · 키 색과 미리보기)은 이 값이 같으면 `renderCache` 의 것을 쓴다.
    @State private var memosVersion = 0
    @State private var renderCache = KeyboardRenderCache()
    /// 지금 쓸 차례인 단축어(`UsageRhythm`). 목록을 읽을 때 한 번만 잰다.
    /// ⚠️ 그리는 자리에서 기록을 읽지 않는다 - 몇 번 그릴지는 SwiftUI 가 정한다.
    @State private var rhythmDueIDs: [UUID] = []
    /// 판이 붙박아 둔 단축어(`QuickRowAnchors`). 앱이 적어 둔 것을 목록을 읽을 때 한 번 읽는다.
    @State private var anchorIDs: [UUID] = []
    /// 요즘 키보드를 열었다가 아무것도 못 넣고 닫는가(`KeyboardSessionLedger`).
    @State private var searchStruggling = false
    @State private var templateObserverToken: NSObjectProtocol?
    @State private var showImageCopiedToast = false
    /// 동영상 단축어를 누른 결과 한 줄(복사됨 · 없음 · 너무 큼). nil 이면 안 보인다.
    @State private var videoNotice: String?
    @State private var showPinNotSetToast = false
    /// 전체 접근이 꺼진 상태에서 클립보드 동작을 시도했을 때의 안내.
    @State private var showFullAccessToast = false
    /// 전체 접근 안내 줄을 닫았는가. 뜰 때 한 번 읽는다(`fullAccessNoticeSnoozed`).
    @State private var fullAccessNoticeClosed = KeyboardView.fullAccessNoticeSnoozed
    /// 배운 캐럿 자리를 처음 적용했을 때 한 번만 뜨는 줄. 단축어당 한 번뿐이다.
    @State private var showCursorMemoryToast = false
    /// 매번 같은 자리를 고치는 것을 알아챘을 때 뜨는 제안. 단축어당 한 번뿐이다.
    @State private var editSuggestion: (memoId: UUID, kind: EditPattern.Suggestion)?
    /// 제안을 받아들여 단축어를 바꾼 직후 잠깐 뜨는 줄.
    @State private var showEditAppliedToast = false
    /// 앱 안에서 길게 눌러 복사했다는 확인. (익스텐션에서는 뜰 일이 없다)
    @State private var showCopiedToast = false
    /// "단축어로 저장" 을 눌러 임시 저장에 담은 직후. 진동만으로는 글자를 치는 중에 담겼는지 알기 어렵다.
    /// 방금 임시 저장에 담았다고 알리는 한 줄. nil 이면 안 보인다.
    @State private var draftSavedToast: String?
    /// 길게 눌러 판을 연 시각. 바로 뒤에 따라오는 탭 한 번을 삼키는 데 쓴다.
    ///
    /// ⚠️ 참·거짓 깃발로 두지 않는다. 길게 누른 뒤 탭이 **안 올 수도 있어서**(SwiftUI 가
    ///    이미 삼킨 경우) 깃발이 켜진 채로 남고, 그러면 다음에 제대로 누른 한 번이 사라진다.
    ///    시각으로 두면 스스로 풀린다.
    @State private var clipboardLongPressAt: Date?
    @State private var showEmptyClipboardToast = false
    /// 복사한 것에서 조각을 고르는 판. nil 이면 안 떠 있다.
    /// (사용자 요청: "웹페이지에서 내용을 복사한 후 일부만 붙여넣고 싶을 때")
    /// 숫자 판을 펼쳐 두었는가. **기억하지 않는다** - 키보드가 뜰 때마다 단축어 판부터다.
    /// 숫자는 잠깐 쓰고 마는 것이라, 다음에 열었을 때도 숫자 판이면 단축어를 찾다 당황한다.
    @State private var showsNumberPad = false
    /// 위줄 오른쪽 조작 키를 펼쳐 두었는가. **기억하지 않는다** - 키보드가 뜰 때마다 … 하나로 접혀 있다.
    /// (사용자 요청: "카테고리 오른쪽 버튼들은 기본적으로 X 만 보여주고 눌렀을 때 늘어나게")
    @State private var controlKeysExpanded = false
    @State private var clipboardPickerText: String?
    /// 길게 눌러 복사한 직후의 키 - 이어서 들어오는 탭을 한 번 무시한다.
    /// (길게 눌렀는데 글까지 입력되면 "복사만 하려 했는데"가 된다)
    @State private var suppressTapAfterLongPress: UUID?

    // 검색 상태
    @State private var searchQuery: String = ""
    @State private var isSearching: Bool = false
    @State private var searchKeyboardLang: SearchLang = .english
    /// 검색창 한글 조합기 - 자모 버튼 입력을 음절로 결합해 searchQuery에 반영(그대로 append 시 "ㅇㅣㄴㅅㅏ" 깨짐 방지).
    @State private var hangul = HangulSearchController()

    // v4.1.0: 카테고리 swipe 현재 페이지 인덱스 (즐겨찾기 별 토글은 제거됨)
    //
    // v5.1.0: `@State` 에서 App Group 저장으로 옮겼다. 익스텐션은 앱을 옮길 때마다
    // 새로 만들어지고 iOS 가 먼저 죽이므로, @State 는 사실상 매번 0(★basic)으로
    // 돌아갔다. 업무용 갈래가 네 번째에 있는 사람은 카톡에서 한 번, 메일에서 한 번,
    // 하루에도 수십 번 같은 갈래를 다시 찾아 들어가야 했다.
    //
    // 갈래가 지워져 번호가 넘치는 경우는 `selectedCategoryFilter` 가 잘라 내므로
    // 여기서 미리 손보지 않는다.
    @AppStorage(DefaultsKey.keyboardLastCategoryPage, store: AppGroup.defaults)
    private var currentCategoryPage: Int = 0

    /// 맨 앞의 '최근'(복사해 담아 둔 것) 탭을 보고 있는가. 갈래 번호와 따로 기억한다
    /// (이유: `DefaultsKey.keyboardShowsRecentClips`).
    @AppStorage(DefaultsKey.keyboardShowsRecentClips, store: AppGroup.defaults)
    private var showsRecentClips: Bool = false
    /// '최근' 탭을 세울지(설정 > 키보드 > 표시 옵션). 끄면 탭 줄은 예전 그대로다.
    @AppStorage(KeyboardPrefs.showRecentClipsTab.key, store: AppGroup.defaults)
    private var showsRecentClipsTab: Bool = KeyboardPrefs.showRecentClipsTab.fallback

    /// 지금 '최근' 탭을 보고 있는가. 탭을 껐으면 마지막에 보던 자리가 '최근' 이어도 아니다.
    /// ⚠️ 화면을 가르는 곳은 전부 이 값을 본다. `showsRecentClips` 는 기억해 둔 자리일 뿐이다.
    private var isOnRecentClips: Bool { showsRecentClipsTab && showsRecentClips }
    /// 최근 목록이 지금 화면에 서 있는가: '최근' 탭이거나, 가로로 편 듀오의 왼쪽 판(`foldAwareContent`).
    private var isRecentsListOnScreen: Bool {
        isOnRecentClips || (foldState.split != nil && !hostKind.runsInsideApp)
    }

    /// '임시 저장'(만들다 만 단축어) 탭을 보고 있었는가. '최근' 과 같은 이유로 갈래 번호와 따로 둔다.
    @AppStorage(DefaultsKey.keyboardShowsDrafts, store: AppGroup.defaults)
    private var showsDrafts: Bool = false
    /// '임시 저장' 탭에 세울 것. 잠근 단축어로 만들던 것과 본문이 빈 것은 뺀다(`reloadDrafts`).
    @State private var drafts: [SavedDraft] = []
    /// 만들다 만 단축어가 있을 때만 탭이 선다. 없는 그릇을 늘 세워 두면 탭 줄만 길어진다.
    private var showsDraftsTab: Bool { !drafts.isEmpty }
    /// 지금 '임시 저장' 탭을 보고 있는가. `isOnRecentClips` 와 같은 규칙이다.
    private var isOnDrafts: Bool { showsDraftsTab && showsDrafts && !isOnRecentClips }
    /// '최근' 에서 같은 글을 몇 번 넣었는가(`FrequentClips`). '최근' 을 읽을 때 같이 읽는다.
    @State private var frequentLedger = FrequentClips.Ledger()
    /// '최근' 탭에 세울 것. 단축어와 같은 자리(`loadAllMemos`)에서 읽는다.
    @State private var recentClips: [SmartClipboardHistory] = []
    /// 방금 복사한 글 붙여넣기 칩(`CopiedPasteOffer`). 없으면 띠에 아무것도 안 선다.
    @State private var copiedOffer: CopiedPasteChip?
    /// 붙여넣기 칩이 마지막으로 본 복사 번호. 번호가 그대로면 글을 다시 끌어오지 않는다.
    @State private var pasteOfferSeenCount: Int?
    /// '최근' 의 한 줄을 옆으로 밀고 있는가. 그동안은 탭을 넘기지 않는다(`pageSwipeGesture`).
    @State private var isSwipingRecentRow = false

    // 보안 메모 PIN 인증
    @State private var showPINEntry = false
    @State private var pendingSecureMemo: Memo?
    /// 인증을 통과하면 넣을 콤보 단계. nil 이면 콤보가 아니라 본체 값을 넣는다.
    /// (잠긴 콤보도 값을 고를 수 있어야 한다는 요청 - 고른 자리를 인증 너머까지 들고 간다.)
    @State private var pendingSecureStackIndex: Int?
    @State private var enteredPIN = ""
    @State private var pinEntryWrong = false

    @StateObject private var templateInputState = TemplateInputState()
    @State private var pendingBypassTemplate: Bool = false

    @Environment(\.colorScheme) var colorScheme

    /// 설정 > 손쉬운 사용 > 디스플레이 > 대비 증가.
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    enum SearchLang { case english, korean }

    /// iOS 앱과 동일한 Paper 테마 - light/dark는 시스템 모드 따름.
    /// ⚠️ 익스텐션은 앱의 `AppThemedContainer` 를 거치지 않으므로 대비 증가를 **직접 본다.**
    private var theme: AppTheme {
        AppTheme.resolve(kind: .paper, isDark: colorScheme == .dark,
                         increasedContrast: contrast == .increased)
    }

    // MARK: - Computed Properties

    /// v4.1.0: 카테고리 기능 활성 시 선택된 카테고리 + 검색 적용, 비활성 시 검색만.
    /// 별 토글은 v4.1.0에서 제거됨 - 즐겨찾기는 카테고리 swipe(★favorites 페이지)로 접근.
    /// ⚠️ 그릴 때마다 두 번씩 불린다(비었는지 · 격자). 검색어 · 페이지 · 목록이 그대로면
    ///    지난 결과를 쓴다. 예전에는 한 글자 칠 때마다 단축어 전부의 본문을 지역화 비교로 두 번 훑었다.
    private var filteredMemos: [Memo] {
        refreshRenderCacheIfNeeded()
        let key = "\(selectedCategoryFilter ?? "")\u{1F}\(searchQuery)"
        if renderCache.filteredKey == key { return renderCache.filtered }
        let result = computeFilteredMemos()
        renderCache.filteredKey = key
        renderCache.filtered = result
        return result
    }

    private func computeFilteredMemos() -> [Memo] {
        var result = memos(onPage: selectedCategoryFilter)

        if !searchQuery.isEmpty {
            let q = searchQuery
            result = result.filter {
                $0.title.localizedStandardContains(q) ||
                $0.value.localizedStandardContains(q) ||
                $0.category.localizedStandardContains(q)
            }
        }
        return result
    }

    /// **한 페이지**에 서는 단축어들. 검색은 얹지 않는다.
    ///
    /// ⚠️ 페이지를 인자로 받는다. `filteredMemos` 가 지금 페이지만 알던 동안에는
    ///    "가리키는 키가 어느 페이지에 있는가"를 물을 방법이 없었다(`pageIndex(containing:)`).
    private func memos(onPage page: String?) -> [Memo] {
        var result = allMemos

        if isCategoryFeatureEnabled, let category = page {
            switch category {
            case "★basic":
                // 기본 = **갈 수 있는** 어떤 카테고리 페이지에도 속하지 않은 메모.
                // ⚠️ 판정은 앱과 **같은 함수**(`CategoryBucketRule`)로 한다. 두 벌로 적어 두었던
                //    동안 양쪽 다 숨긴 카테고리를 빠뜨려, 그 안의 단축어가 어느 페이지에도
                //    나타나지 않았다(검색은 고른 페이지 위에서 도므로 검색으로도 못 찾는다).
                // ⚠️ 즐겨찾기는 빼지 않는다 - 별표는 자리를 옮기는 것이 아니라 겹쳐 보는 것이다.
                let visible = CategoryBucketRule.visibleCategories(all: sharedUserCategories,
                                                                   hidden: sharedHiddenCategoryTabs)
                result = result.filter {
                    CategoryBucketRule.belongsToBasicBucket(category: $0.category,
                                                            visibleCustomCategories: visible)
                }
            case "★favorites":
                result = result.filter { $0.isFavorite }
            case "★all":
                break   // (레거시 안전장치 - 현재 페이지 목록엔 없음) 전체 표시
            case let c where c.hasPrefix(Self.builtInPrefix):
                let raw = String(c.dropFirst(Self.builtInPrefix.count))
                result = result.filter { builtInMatches(raw, $0) }
            default:
                result = result.filter { $0.category == category }
            }
        }
        return result
    }

    /// 그 단축어가 서 있는 페이지의 번호. 어느 페이지에도 없으면 nil.
    private func pageIndex(containing id: UUID) -> Int? {
        categoryPages.firstIndex { page in
            memos(onPage: page).contains { $0.id == id }
        }
    }

    /// 튜토리얼이 가리키는 키가 **다른 페이지에 있으면** 그 페이지로 옮긴다.
    ///
    /// ⚠️ 이게 없으면 처음 온 사람의 첫 걸음이 그대로 끊긴다. 심어 둔 샘플은 즐겨찾기와
    ///    사용자 카테고리로 들어가는데, 키보드는 늘 첫 페이지(★basic)에서 열린다.
    ///    그 페이지는 **비어 있다** - "이걸 눌러보세요 ↓" 아래에 아무것도 없는 화면이 된다.
    private func revealHighlightedPageIfNeeded() {
        // 가리키는 단축어는 '최근' 탭에 없다. 그 탭에 서 있으면 단축어 쪽으로 돌려 둔다.
        if highlightedMemoId != nil, isOnRecentClips || isOnDrafts {
            showsRecentClips = false
            showsDrafts = false
        }
        guard let id = highlightedMemoId, isCategoryFeatureEnabled else { return }
        // 이미 보이면 건드리지 않는다 - 사용자가 넘긴 페이지를 도로 끌고 오지 않기 위해서다.
        guard !filteredMemos.contains(where: { $0.id == id }) else { return }
        guard let index = pageIndex(containing: id), index != currentCategoryPage else { return }
        currentCategoryPage = index
    }

    /// 키보드 익스텐션은 메인 앱 타겟의 CategoryStore에 직접 접근할 수 없으므로
    /// App Group UserDefaults에서 같은 flag/배열을 읽어 동일 동작 보장.
    private var isCategoryFeatureEnabled: Bool {
        // ⚠️ 세 자리 모두 이 값 하나를 본다. 예전에는 앱 안 무대만 늘 켠 것으로 봐서
        //    키보드 탭과 진짜 키보드의 카테고리 줄이 달랐다. 탭 노출과 거르기도 같은 값을
        //    봐야 한다 - 페이지만 보이고 거르지 않으면 골라도 반응이 없는 죽은 탭이 된다.
        return AppGroup.defaults?
            .bool(forKey: DefaultsKey.categoryFeatureEnabledV1) ?? false
    }

    /// iOS 앱 ClipKeyboardListViewModel과 같은 키 - 완전 동기화
    private var sharedUserCategories: [String] {
        // 앱과 같은 기준으로 탭 이름과 겹치는 것을 거른다 - 앱이 아직 목록을 정리하기 전이어도
        // 키보드 탭 바에 같은 이름이 둘 서지 않게.
        CategoryBucketRule.usableCategories(
            AppGroup.defaults?.stringArray(forKey: DefaultsKey.userDefinedCategoriesV1) ?? [])
    }

    /// iOS 앱에서 숨긴 탭 목록 - "__favorites__" 또는 카테고리 이름
    private var sharedHiddenCategoryTabs: Set<String> {
        let arr = AppGroup.defaults?
            .stringArray(forKey: DefaultsKey.hiddenCategoryTabsV1) ?? []
        return Set(arr)
    }

    /// iOS 앱에서 켠 기본 제공 카테고리 rawValue 목록(allCases 순서 유지) - 앱 BuiltInCategory와 동일.
    /// (타깃 분리로 enum을 공유하지 못해 rawValue 문자열로 인라인 처리.)
    private static let builtInOrder = ["templates", "textMemos", "images", "combos"]
    private var sharedEnabledBuiltIns: [String] {
        let enabled = Set(AppGroup.defaults?
            .stringArray(forKey: DefaultsKey.enabledBuiltInCategoriesV1) ?? [])
        return Self.builtInOrder.filter { enabled.contains($0) }
    }

    /// 기본 제공 카테고리 페이지 키 prefix(커스텀 카테고리 이름과 충돌 방지).
    private static let builtInPrefix = "★builtin:"

    /// 앱 BuiltInCategory.matches와 동일한 타입 판정.
    private func builtInMatches(_ raw: String, _ memo: Memo) -> Bool {
        switch raw {
        case "templates": return memo.isTemplate
        case "textMemos": return !memo.isStack && !memo.isVideo && memo.contentType != .image && memo.contentType != .mixed
        // 동영상도 여기에 둔다. 글이 아니라 복사해서 붙여넣는 것이라 이미지와 같은 자리다.
        case "images":    return memo.isVideo || memo.contentType == .image || memo.contentType == .mixed
        case "combos":    return memo.isStack
        default:          return false
        }
    }

    /// 앱 BuiltInCategory.displayName과 동일(다국어 키 공유).
    private func builtInDisplayName(_ raw: String) -> String {
        switch raw {
        case "templates": return NSLocalizedString("템플릿", comment: "Built-in category: templates only")
        case "textMemos": return NSLocalizedString("단축어+템플릿", comment: "Built-in category: text memos and templates")
        case "images":    return NSLocalizedString("이미지 단축어", comment: "Built-in category: image memos only")
        case "combos":    return NSLocalizedString("스택", comment: "Built-in category: combos only")
        default:          return raw
        }
    }

    /// 앱 BuiltInCategory.tint와 동일.
    private func builtInTint(_ raw: String) -> Color {
        switch raw {
        case "templates": return .purple
        case "textMemos": return .indigo
        case "images":    return .green
        case "combos":    return .orange
        default:          return .blue
        }
    }

    /// v4.1.0: 키보드 페이지 인디케이터로 선택된 카테고리. "★all"=전체, "★favorites"=즐겨찾기,
    /// 그 외=실제 카테고리 이름. 기본 nil → 전체.
    private var selectedCategoryFilter: String? {
        guard !categoryPages.isEmpty else { return nil }
        let index = max(0, min(currentCategoryPage, categoryPages.count - 1))
        return categoryPages[index]
    }

    /// 카테고리 페이지 목록 - iOS 앱 ClipKeyboardListViewModel.allCategoryTabs와 같은 규칙.
    /// 순서: 기본(★basic) → 즐겨찾기 → 기본 제공(켠 것) → 사용자 카테고리(메모 있는 것).
    /// "전체(★all)" 탭은 앱에서 제거됐으므로 키보드에서도 노출하지 않는다.
    ///
    /// ⚠️ **빈 페이지는 만들지 않는다.** 키보드는 옆으로 넘겨서 옮겨 다니는 판이라,
    ///    아무것도 없는 페이지가 한 장 끼면 넘기다 말고 되돌아와야 한다.
    ///    판정은 앱과 같은 함수(`CategoryBucketRule`)로 한다.
    private var categoryPages: [String] {
        refreshRenderCacheIfNeeded()
        return renderCache.categoryPages
    }

    /// 단축어 목록 · 갈래 설정이 바뀌었으면 캐시를 새로 채운다.
    ///
    /// ⚠️ 탭 줄은 한 번 그릴 때 탭 수의 두 배 넘게 불렸고(고른 탭 · 탭마다 색 · 거르기), 그때마다
    ///    App Group 설정을 일곱 번 읽고 단축어 전부를 갈래 수만큼 훑었다. 이 값들은 단축어나
    ///    설정이 바뀔 때만 바뀐다. 설정은 앱이 바꾸고, 키보드는 다시 뜰 때(`loadAllMemos`) 다시 읽는다.
    private func refreshRenderCacheIfNeeded() {
        guard renderCache.version != memosVersion else { return }
        renderCache.version = memosVersion
        renderCache.userCategories = sharedUserCategories
        renderCache.customColors = customCategoryColors
        renderCache.categoryPages = computeCategoryPages()
        renderCache.filteredKey = nil
        renderCache.quickRowKey = nil
        renderCache.hints.removeAll(keepingCapacity: true)
        renderCache.fieldTypes.removeAll(keepingCapacity: true)
        renderCache.textTypes.removeAll(keepingCapacity: true)
    }

    private func computeCategoryPages() -> [String] {
        guard isCategoryFeatureEnabled else { return [] }
        let hidden = sharedHiddenCategoryTabs
        var pages: [String] = []

        // 즐겨찾기: 별이 하나라도 달렸을 때만.
        let favoriteCount = allMemos.reduce(0) { $0 + ($1.isFavorite ? 1 : 0) }
        if CategoryBucketRule.showsFavoritesTab(favoriteCount: favoriteCount, hidden: hidden) {
            pages.append("★favorites")
        }
        // 기본 제공 카테고리 - 사용자가 켠 것만(타입 기준이라 메모 유무 무관).
        for b in sharedEnabledBuiltIns {
            pages.append(Self.builtInPrefix + b)
        }
        // 사용자 카테고리: 숨김 아니고 해당 카테고리 메모 1개 이상일 때만.
        // ⚠️ 예외: 앱이 깔아 준 카테고리는 비어도 선다 - 앱 목록과 같은 규칙이다
        //    (`ClipKeyboardListViewModel.allCategoryTabs`). 한쪽만 세우면 앱에는 업무 · 개인이
        //    있는데 키보드에는 탭 줄째로 없어진다(신고: 키보드에 카테고리가 제대로 안 나와).
        let defaults = Set(AppGroup.defaults?.stringArray(forKey: DefaultsKey.defaultCategoriesV1) ?? [])
        let usedCategories = sharedUserCategories
            .filter { name in
                !hidden.contains(name) &&
                (defaults.contains(name) || allMemos.contains { $0.category == name })
            }
        pages.append(contentsOf: usedCategories)

        // 기본은 맨 앞이되, 받은 것이 없으면 쉰다. 다른 페이지가 없으면 비어도 선다.
        let visible = CategoryBucketRule.visibleCategories(all: sharedUserCategories, hidden: hidden)
        let basicCount = allMemos.reduce(0) {
            $0 + (CategoryBucketRule.belongsToBasicBucket(category: $1.category,
                                                          visibleCustomCategories: visible) ? 1 : 0)
        }
        if CategoryBucketRule.showsBasicTab(basicCount: basicCount, otherTabCount: pages.count) {
            pages.insert("★basic", at: 0)
        }
        return pages
    }

    /// 그리드 표시 항목 - 메모 하나당 셀 하나.
    private var displayItems: [DisplayItem] {
        filteredMemos.map { DisplayItem(memo: $0, useTemplate: false) }
    }

    /// 빠른 줄에 설 단축어들 - 지금 쓸 차례 → (찾다 포기하면) 많이 쓴 것 → 최근 1주.
    /// 순서 규칙은 `QuickRowPlanner` 한 곳에 있다.
    /// ⚠️ 그릴 때마다 두 번 불린다. 목록 · 신호가 그대로면(분 단위) 지난 결과를 쓴다.
    private var quickRowItems: [(memo: Memo, reason: QuickRowPlanner.Reason)] {
        refreshRenderCacheIfNeeded()
        let now = Date()
        // 내밀 것은 칸 · 방금 넣은 것이 바뀔 때만 다시 고른다(배운 표를 그릴 때마다 읽지 않게).
        let place = suggestForField ? "\(documentState.fieldKind?.rawValue ?? "")\(documentState.fieldSignature ?? "")\(lastInserted?.token ?? "")" : "off"
        let key = "\(rhythmDueIDs)\(anchorIDs)\(searchStruggling)\(place)\(Int(now.timeIntervalSince1970 / 60))"
        if renderCache.quickRowKey == key { return renderCache.quickRow }
        let context = contextPicks
        renderCache.contextSteps = Dictionary(context.compactMap { pick in pick.step.map { (pick.memoID, $0) } },
                                              uniquingKeysWith: { first, _ in first })
        let plan = QuickRowPlanner.plan(memos: allMemos,
                                        dueIDs: rhythmDueIDs,
                                        anchorIDs: anchorIDs,
                                        fitIDs: context.map(\.memoID),
                                        struggling: searchStruggling,
                                        now: now)
        let byID = Dictionary(allMemos.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let items = plan.compactMap { item in byID[item.memoID].map { ($0, item.reason) } }
        renderCache.quickRowKey = key
        renderCache.quickRow = items
        return items
    }

    /// 지금 이 자리에 내밀 것(`ContextSuggest`): 방금 넣은 스택의 다음 단계 → 넣던 순서 → 넣던 자리 → 칸 종류.
    /// 빠른 줄 맨 앞과 자판 위 칩이 같은 것을 본다. 설정 ▸ 표시 옵션의 "칸에 맞는 단축어" 를 끄면 서지 않는다.
    private var contextPicks: [ContextSuggest.Pick] {
        guard suggestForField else { return [] }
        let learns = ProFeatureManager.isContextLearningAvailable && KeyboardPrefs.learnsPicks.value()
        return ContextSuggest.plan(memos: allMemos,
                                   last: lastInserted,
                                   signature: learns ? documentState.fieldSignature : nil,
                                   follows: learns ? ContextSuggest.follows : [:],
                                   places: learns ? ContextSuggest.places : [:],
                                   fits: documentState.fieldKind.map(fieldFitPicks) ?? [],
                                   now: Date())
    }

    /// 이 칸에 맞는 것. 종류가 비어 있는 옛 단축어와 스택 단계의 글은 여기서 한 번 분류하고 기억한다
    /// (목록이 바뀌면 `refreshRenderCacheIfNeeded` 가 비운다). 잠근 단축어는 본문을 분류하지 않는다.
    private func fieldFitPicks(_ kind: FieldFit.Kind) -> [ContextSuggest.Pick] {
        FieldFit.picks(memos: allMemos, kind: kind, typeOf: { memo in
            if let type = memo.autoDetectedType { return type }
            guard !memo.isSecure else { return nil }
            if let known = renderCache.fieldTypes[memo.id] { return known }
            let type = ClipboardClassificationService.shared.classify(content: memo.value).type
            renderCache.fieldTypes[memo.id] = type
            return type
        }, typeOfText: { text in
            if let known = renderCache.textTypes[text] { return known }
            let type = ClipboardClassificationService.shared.classify(content: text).type
            renderCache.textTypes[text] = type
            return type
        })
    }

    /// 넣은 것을 기억하고(다음 단계 · 넣던 순서의 출발점) 켜 둔 사람에게는 배운다. 잠근 단축어는 배우지 않는다.
    private func noteInserted(_ memo: Memo, step: Int?) {
        let token = ContextSuggest.token(memoID: memo.id, step: step)
        let now = Date()
        if !memo.isSecure, ProFeatureManager.isContextLearningAvailable {
            ContextSuggest.note(token: token, last: lastInserted, signature: documentState.fieldSignature, now: now)
        }
        lastInserted = ContextSuggest.Last(token: token, at: now)
        renderCache.quickRowKey = nil
    }

    /// 스택의 한 단계만 넣는다(내민 칩에서). 판의 스택 키도 그 단계를 가리키게 맞춘다.
    private func insertStackStep(_ memo: Memo, step: Int) {
        guard memo.stackValues.indices.contains(step) else { return }
        stackValueIndex[memo.id] = step
        if memo.isSecure {
            authenticateAndInsert(memo: memo, stackIndex: step)
        } else {
            insertStackValue(memo: memo, value: memo.stackValues[step], step: step)
        }
    }

    /// 빠른 줄 노출 조건 - 검색 비활성일 때만
    private var shouldShowRecentSection: Bool {
        searchQuery.isEmpty && !quickRowItems.isEmpty
    }

    /// 빠른 줄을 세울지. 사람이 정한 값이 우선이다.
    ///
    /// ⚠️ 아직 안 정한 사람에게는 단축어가 적어도(`recentSectionThreshold` 미만) **지금 쓸 차례**가
    ///    있으면 세운다. 한 달에 한 번 오는 순간을 단축어 수가 적다는 이유로 놓치지 않게.
    ///    꺼 달라고 한 사람에게는 세우지 않는다.
    private var showsQuickRow: Bool {
        if showRecentSection { return true }
        // 칸에 맞는 단축어는 최근 줄을 끈 사람에게도 선다. 그 칸에서만, 따로 끌 수 있다(설정 ▸ 표시 옵션).
        if quickRowItems.contains(where: { $0.reason == .fits }) { return true }
        return !KeyboardDisplayDefaults.hasChosenRecentSection && !rhythmDueIDs.isEmpty
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            // 판 바탕은 **시스템 키보드 바탕** 하나다. 진짜 키보드는 컨트롤러가 이미 깔아 두었고
            // (`KeyboardViewController.setupSystemBackdrop`), 앱 안(키보드 탭 · 설정 미리보기)에서는
            // 같은 뷰를 여기서 깐다. 색을 흉내 내면 라이트·다크·iOS 버전마다 어긋난다.
            if hostKind.runsInsideApp {
                SystemKeyboardBackdrop().ignoresSafeArea()
            }
            backgroundColor.ignoresSafeArea()

            VStack(spacing: 0) {
                foldAwareContent
            }
            // 지금 보는 페이지가 어느 카테고리인지 남긴다 - 앱의 키보드 탭이 + 를 누르면
            // 이 카테고리에 만든다(예전에는 늘 기본에 들어갔다).
            .onChange(of: selectedCategoryFilter, initial: true) { _, key in
                AppGroup.defaults?.set(key ?? "", forKey: DefaultsKey.keyboardCurrentCategoryKey)
            }

            if showPINEntry {
                pinEntryOverlay
            }

            // 길게 눌러 값을 크게 보는 판 - 시스템 컨텍스트 메뉴는 키보드 창에 갇혀
            // 150pt 남짓으로 잘린다. 이 자리는 우리 것이라 꽉 채워 쓸 수 있다.
            // 복사한 것에서 필요한 데까지만 고르는 판.
            if let text = clipboardPickerText {
                KeyboardClipboardPicker(
                    text: text,
                    theme: theme,
                    onInsert: { picked in
                        insertWhole(picked)
                        clipboardPickerText = nil
                    },
                    onClose: { clipboardPickerText = nil }
                )
                .transition(.opacity)
            }

            if let memo = peekMemo {
                KeyboardMemoPeek(
                    memo: memo,
                    theme: theme,
                    onCopy: {
                        guard !memo.isUsedUp, !refuseIfExpired(memo) else { KeyboardHaptics.notify(.warning); return }
                        let text = memo.stackValues.first ?? memo.textToUse()
                        copyTextToClipboard(text)
                        MemoStore.shared.consumeIfNeeded(memo, copiedText: text)
                        peekMemo = nil
                    },
                    // 하나뿐이면 바꿀 순서가 없다 - 버튼도 두지 않는다.
                    onReorder: allMemos.count > 1 ? { enterReorderMode() } : nil,
                    onClose: { peekMemo = nil }
                )
                .transition(.opacity)
            }
        }
    }

    /// 한 글자 지우기. 붙잡고 있으면 이어서 지운다.
    ///
    /// 왜 X(전체 삭제) 만으로는 모자란가: 오타는 한 글자다. 전체를 지우면 다시 다 써야 하고,
    /// 그래서 사람들은 지구본을 눌러 다른 키보드로 건너갔다가 돌아왔다.
    /// 넣어 주는 키보드인데 고치러는 나가야 했다.
    private func backspaceDocumentKey(proxy: TypingInputProxy) -> some View {
        RepeatingKey {
            KeyboardHaptics.tap()
            proxy.deleteBackward()
        } label: {
            Image(systemName: AppSymbol.deleteLeftFill)
                .font(.system(size: controlKeyIconSize, weight: .semibold))
                .foregroundColor(theme.text)
                .frame(width: controlKeyWidth(36), height: controlKeyHeight)
                .background(theme.divider)
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
        }
        .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
        .accessibilityLabel(NSLocalizedString("지우기", comment: "Backspace key"))
        .accessibilityHint(NSLocalizedString("한 글자씩 지웁니다. 누르고 있으면 이어서 지웁니다", comment: "Backspace key hint"))
    }

    /// 호스트가 시키는 대로 이름이 바뀌는 리턴 키.
    ///
    /// 왜 필요한가: 문구는 키보드에서 넣는데 **보내기가 시스템 키보드에만 있었다.** 넣자마자
    /// 지구본을 눌러 건너가야 했으니, 넣어 준 시간을 나가는 데 다 썼다(사용자 요청:
    /// "빨리 문구는 넣었는데 보내기 버튼을 못 찾겠다"). 지우기 키가 생긴 이유와 같은 뿌리다.
    ///
    /// ⚠️ **우리가 할 수 있는 것은 `"\n"` 을 넣는 것뿐이다.** 리턴 키를 눌렀다고 호스트에게
    ///    알리는 API 는 없다. 대부분의 채팅 앱은 이 줄바꿈을 받아 보내기로 처리하지만,
    ///    그렇게 안 만든 앱에서는 줄만 바뀐다.
    /// ⚠️ 그래서 **이름을 우리가 짓지 않는다.** 호스트가 말한 `returnKeyType` 을 그대로 적는다.
    ///    우리가 "보내기" 라고 지어 부르면, 안 보내지는 앱에서 그 글자가 거짓말이 된다.
    private func returnDocumentKey(proxy: TypingInputProxy) -> some View {
        let name = returnKeyName
        return Button {
            KeyboardHaptics.tap()
            proxy.insertNewline()
        } label: {
            Group {
                if let name {
                    Text(name)
                        .font(.system(.body, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 9)
                        .foregroundColor(theme.accentFg)
                } else {
                    // 호스트가 이름을 안 줬다(메모장 같은 곳). 그럴 때 줄바꿈은 '행동'이 아니라
                    // 그냥 줄바꿈이라, 강조색으로 세우지 않는다.
                    Image(systemName: AppSymbol.returnLeft)
                        .font(.system(size: controlKeyIconSize, weight: .semibold))
                        .frame(width: controlKeyWidth(36))
                        .foregroundColor(theme.text)
                }
            }
            .frame(height: controlKeyHeight)
            .background(name == nil ? theme.divider : theme.accent)
            .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
        }
        .buttonStyle(.squish)
        .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
        .contentShape(Rectangle())
        // 마찬가지로 "줄바꿈" 도 이미 다른 뜻(글의 줄바꿈 설정)으로 쓰여 "Line breaks" 다.
        .accessibilityLabel(name ?? NSLocalizedString("리턴 키", comment: "Return key accessibility label"))
        .accessibilityHint(NSLocalizedString("입력창에 줄바꿈을 넣습니다. 앱에 따라 보내기로 동작합니다", comment: "Return key hint"))
    }

    /// 호스트가 말한 리턴 키의 이름. 모르는 종류면 nil 이고, 그때는 줄바꿈 화살표로 그린다.
    /// **없는 이름을 지어내지 않는다** - 틀린 이름은 없는 것보다 나쁘다.
    private var returnKeyName: String? {
        switch documentState.returnKeyType {
        case .send:   return NSLocalizedString("보내기", comment: "Return key label: send")
        case .search: return NSLocalizedString("검색", comment: "Return key label: search")
        // ⚠️ "이동" 은 못 쓴다. 이미 목록에서 **자리를 옮긴다**는 뜻으로 쓰고 있어서
        //    영어가 "Move" 로 번역돼 있다. 사파리 주소창 키에 "Move" 가 서면 거짓말이다.
        //    String Catalog 는 한 낱말에 뜻을 둘 담지 못하므로 문구를 달리한다.
        case .go:     return NSLocalizedString("이동하기", comment: "Return key label: go")
        case .done:   return NSLocalizedString("완료", comment: "Return key label: done")
        case .next:   return NSLocalizedString("다음", comment: "Return key label: next")
        default:      return nil
        }
    }

    /// 복사한 것을 넣는 키.
    ///
    /// **짧게 누르면 통째로, 길게 누르면 조각을 골라서.**
    /// 이 저장소가 이미 쓰는 손짓이다(키 하나가 두 가지 일을 한다 - `InAppLongPressCopy`).
    private func clipboardKey(proxy: TypingInputProxy) -> some View {
        Button {
            if let at = clipboardLongPressAt, Date().timeIntervalSince(at) < 0.8 { return }
            guard let text = clipboardTextForInsert() else { return }
            KeyboardHaptics.tap()
            insertWhole(text)
        } label: {
            Image(systemName: AppSymbol.docOnClipboard)
                .font(.system(size: controlKeyIconSize, weight: .semibold))
                .foregroundColor(theme.keycapLabel)
                .frame(width: controlKeyWidth(32), height: controlKeyHeight)
                .background(theme.keycap)
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
        }
        .buttonStyle(.squish)
        .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
        .onLongPressGesture(minimumDuration: 0.4) {
            clipboardLongPressAt = Date()
            openClipboardPicker()
        }
        .accessibilityLabel(NSLocalizedString("붙여넣기", comment: "Paste clipboard key"))
        .accessibilityHint(NSLocalizedString("복사한 것을 넣습니다. 길게 누르면 필요한 부분만 고를 수 있습니다", comment: "Paste key hint"))
        // 길게 누르기를 모르는 사람도, 손이 불편한 사람도 쓸 수 있게.
        .accessibilityAction(named: Text(NSLocalizedString("부분만 고르기", comment: "Accessibility action: pick part of clipboard"))) {
            openClipboardPicker()
        }
    }

    /// 숫자 판을 펼치고 접는 키.
    ///
    /// ⚠️ 펼친 동안에는 **켜져 있다는 것이 보여야 한다.** 판이 바뀐 것은 아래를 보면
    ///    알지만, 되돌릴 키가 어느 것인지는 그 키가 스스로 말해야 한다.
    private func numberPadKey(proxy: TypingInputProxy) -> some View {
        Button {
            KeyboardHaptics.tap()
            withAnimation(.easeOut(duration: 0.18)) { showsNumberPad.toggle() }
        } label: {
            Image(systemName: showsNumberPad ? AppSymbol.keyboard : AppSymbol.number)
                .font(.system(size: controlKeyIconSize, weight: .semibold))
                .foregroundColor(showsNumberPad ? Color.accentForeground : theme.keycapLabel)
                .frame(width: controlKeyWidth(32), height: controlKeyHeight)
                .background(showsNumberPad ? theme.accent : theme.keycap)
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
        }
        .buttonStyle(.squish)
        .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
        .accessibilityLabel(showsNumberPad
                            ? NSLocalizedString("단축어로 돌아가기", comment: "Number pad key: back to snippets")
                            : NSLocalizedString("숫자 판", comment: "Number pad key"))
        .accessibilityAddTraits(showsNumberPad ? [.isSelected] : [])
    }

    /// 그 키를 세울지. 값이 없으면 켜진 것으로 본다 - 있는 줄 몰라서 못 쓰는 일을 막는다.
    private var showsNumberPadKey: Bool { showNumberPadKeyRaw }

    /// 붙여넣기 키를 세울지. 값이 없으면 **꺼진 것**으로 본다(위 `keyboardShowClipboardKey`).
    private var showsClipboardKey: Bool { showClipboardKeyRaw }

    private func openClipboardPicker() {
        guard let text = clipboardTextForInsert() else { return }
        KeyboardHaptics.mediumTap()
        withAnimation { clipboardPickerText = text }
    }

    /// 클립보드의 글. 없거나 못 읽으면 안내를 띄우고 nil.
    ///
    /// ⚠️ 읽는 때는 **사용자가 키를 누른 순간뿐이다.** 저절로 읽지 않는다
    ///    (`docs/postmortem/HANG_PASTEBOARD_5_0_1.md` - 유니버설 클립보드가 켜져 있으면
    ///     읽기가 옆 기기를 기다린다). 누른 사람에게는 그 기다림이 곧 대답이다.
    private func clipboardTextForInsert() -> String? {
        if hostKind.requiresFullAccessForPaste, !requireFullAccess() { return nil }
        // pasteboard-ok: 사용자가 붙여넣기 키를 직접 눌렀다
        let text = UIPasteboard.general.string ?? ""
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            KeyboardHaptics.softTap()
            withAnimation { showEmptyClipboardToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                withAnimation { showEmptyClipboardToast = false }
            }
            return nil
        }
        return text
    }

    private func clearAllButton(proxy: TypingInputProxy) -> some View {
        Button {
            KeyboardHaptics.mediumTap()
            proxy.clearAll()
        } label: {
            // 한 번에 다 지우는 키라 빨강이다. 한 글자씩 지우는 키와 같은 색이면 둘이 같은 무게로 읽힌다.
            Image(systemName: AppSymbol.xmarkCircle)
                .font(.system(size: controlKeyIconSize, weight: .semibold))
                .foregroundColor(Color(UIColor.systemRed))
                .frame(width: controlKeyWidth(36), height: controlKeyHeight)
                .background(theme.keycap)
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
        }
        .buttonStyle(.squish)
        .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
        .contentShape(Rectangle())
        .accessibilityLabel(NSLocalizedString("전체 삭제", comment: "Clear all text"))
        .accessibilityHint(NSLocalizedString("현재 입력된 텍스트를 모두 지웁니다", comment: "Clear all button hint"))
    }

    /// 위줄 - 카테고리 탭 위에 조작 키 서랍이 **겹쳐** 나온다.
    ///
    /// 조작 키(숫자 판 · 붙여넣기 · 보내기 · 지우기 · X)는 **… 하나로 접혀 뜬다.** 누르면 서랍이
    /// 열리고, 맨 앞의 > 로 다시 접는다. 보내기도 서랍 안에 있다(아래 주석).
    /// 간격은 서랍 안 한 곳에서 정한다(`controlKeySpacing`). 키들은 저마다 44pt 손가락 자리를
    /// 갖고 있어서, 사이는 그 자리들이 맞닿는 만큼으로 고르게 벌어진다.
    ///
    /// ⚠️ 펼친 조작 키는 카테고리 줄 **위의 층**이다. 같은 `HStack` 에 나란히 두면 펼칠 때
    ///    카테고리 칸이 좁아지며 밀려나, 한 줄이 제자리에서 다시 짜이는 것으로 보였다.
    ///    서랍은 카테고리 줄을 그대로 둔 채 오른쪽에서 미끄러져 덮고, 맨 앞의 > 가
    ///    그 서랍의 손잡이다. 겹친 것이 읽히도록 서랍에만 바탕·그림자를 준다.
    ///    접혀 있을 때의 … 는 층이 아니라 줄의 한 칸이다(탭이 그 앞까지만 쓴다).
    private var controlKeyDrawerRow: some View {
        HStack(spacing: 0) {
            ZStack(alignment: .trailing) {
                HStack(spacing: 0) {
                    // '최근' 탭이 켜져 있으면 늘 맨 앞에 있으므로 탭 줄도 늘 선다.
                    if tabKeys.count > 1 {
                        categoryTabRow
                    } else {
                        Spacer()
                    }
                    expandControlKeysButton
                        .padding(.trailing, 6)
                        .opacity(controlKeysExpanded ? 0 : 1)
                        .allowsHitTesting(!controlKeysExpanded)
                        .accessibilityHidden(controlKeysExpanded)
                    // ⚠️ 지우기를 접힌 줄 맨 오른쪽에 따로 세운 적이 있다(2026-10, 사용자 의견 "删除按钮").
                    //    서랍 안에 같은 지우기가 있어서 한 줄에 같은 키가 두 번 있는 셈이 됐고,
                    //    보내기 때(`12bfce3`)처럼 키 하나만 밖에 튀어나와 보였다. 서랍 안으로 되돌렸다
                    //    (개발자 판단, 2026-10-20). 다시 꺼내자는 의견이 또 오면 이 두 갈래를 함께 본다.
                }

                if controlKeysExpanded {
                    expandedControlKeyCluster
                        .background(
                            // 줄 위에 떠 있는 판이라 네 귀를 다 둥글린다.
                            // 투명도 줄이기를 켠 사람에게는 뒤 키가 비치지 않는 단색 판으로.
                            RoundedRectangle(cornerRadius: theme.radiusSm)
                                .fill(reduceTransparency ? AnyShapeStyle(theme.surface) : AnyShapeStyle(.regularMaterial))
                                .shadow(color: .black.opacity(0.18), radius: 6, x: -3, y: 0)
                        )
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                        .zIndex(1)
                }
            }
            // ⚠️ 보내기를 서랍 밖 맨 오른쪽에 따로 세운 적이 있다(2026-09-27, `12bfce3`).
            //    … 를 한 번 더 누르지 않게 하려던 것인데, 접힌 줄에 키 하나만 홀로 튀어나와
            //    "왜 이것만 밖에 있지" 로 읽혔다. 서랍 안으로 되돌렸다(사용자 요청, 같은 날).
            //    그래서 기본은 서랍 안이고, 매번 … 를 누르기 싫은 사람만 설정에서 꺼낸다
            //    (`KeyboardPrefs.pinReturnKey`). 꺼내면 서랍 안의 것은 걷는다 - 한 줄에 두 번 서지 않게.
            //    서랍 바깥이라 서랍을 펼쳐도 가려지지 않고, 펼친 줄의 맨 오른쪽 끝이 된다.
            if returnKeyPinned {
                sendKey
                    .padding(.trailing, 6)
            }
        }
    }

    /// 보내기 키가 서랍 밖에 서 있는가. 키 자체가 꺼져 있으면 꺼낼 것도 없다.
    private var returnKeyPinned: Bool {
        pinReturnKey && showReturnKey && typingProxy != nil
    }

    /// 넣고 나서 보내는 키. 설정에서 끌 수 있다(`KeyboardPrefs.showReturnKey`).
    @ViewBuilder
    private var sendKey: some View {
        if let proxy = typingProxy, showReturnKey {
            returnDocumentKey(proxy: proxy)
                .opacity(documentState.returnKeyIsLocked ? 0.4 : 1)
                .disabled(documentState.returnKeyIsLocked)
        }
    }

    /// 한 글자 지우기(서랍 안). 이게 없어서 오타 하나를 고치려고 **다른 키보드로
    /// 건너갔다가 돌아와야 했다**(사용자 요청).
    @ViewBuilder
    private var controlBackspaceKey: some View {
        if let proxy = typingProxy {
            backspaceDocumentKey(proxy: proxy)
        }
    }

    /// X(전체 삭제). 빈 칸에서는 눌러도 지울 게 없다 - 있지만 흐리게.
    @ViewBuilder
    private var clearAllKey: some View {
        if let proxy = typingProxy {
            clearAllButton(proxy: proxy)
                .transition(.opacity.combined(with: .scale(scale: 0.85)))
                .opacity(documentState.hasText ? 1 : 0.4)
                .disabled(!documentState.hasText)
        }
    }

    /// 접혀 있을 때 홀로 서는 '더 보기'(…). 누르면 조작 키를 펼친다.
    ///
    /// ⚠️ 예전에는 여기에 X 를 세웠다. X 는 누구에게나 '닫기·지우기' 로 읽히는데
    ///    눌러 보면 키가 **더 나왔다.** 말과 하는 일이 반대였다. 숨은 것이 더 있다는
    ///    뜻은 … 이 가장 흔하게 통한다. 펼친 뒤의 X 는 예전처럼 전체 삭제다.
    private var expandControlKeysButton: some View {
        Button {
            KeyboardHaptics.tap()
            withAnimation(.easeOut(duration: 0.18)) { controlKeysExpanded = true }
        } label: {
            Image(systemName: AppSymbol.ellipsis)
                .font(.system(size: controlKeyIconSize, weight: .semibold))
                .foregroundColor(theme.keycapLabel)
                .frame(width: controlKeyWidth(36), height: controlKeyHeight)
                .background(theme.keycap)
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
        }
        .buttonStyle(.squish)
        .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
        .contentShape(Rectangle())
        .accessibilityLabel(NSLocalizedString("조작 키 펼치기", comment: "Keyboard: expand control keys"))
        // 음성 명령: 보이는 것은 … 하나라 짧은 이름으로도 부른다.
        .accessibilityInputLabels([
            Text(NSLocalizedString("더 보기", comment: "Show more")),
            Text(NSLocalizedString("조작 키 펼치기", comment: "Keyboard: expand control keys"))
        ])
        .accessibilityHint(returnKeyPinned
            ? NSLocalizedString("숫자 판, 지우기, 전체 삭제 키를 펼칩니다", comment: "Keyboard: expand control keys hint")
            : NSLocalizedString("숫자 판, 보내기, 지우기, 전체 삭제 키를 펼칩니다", comment: "Keyboard: expand control keys hint"))
    }

    /// 펼친 묶음의 맨 앞에서 다시 접는 키.
    private var collapseControlKeysButton: some View {
        Button {
            KeyboardHaptics.tap()
            withAnimation(.easeOut(duration: 0.18)) {
                controlKeysExpanded = false
                // 숫자 판을 펼친 채 접으면 되돌아올 키가 사라진다 - 같이 닫는다.
                showsNumberPad = false
            }
        } label: {
            Image(systemName: AppSymbol.chevronForward)
                .font(.system(size: controlKeyIconSize, weight: .semibold))
                .foregroundColor(theme.textMuted)
                .frame(width: controlKeyWidth(28), height: controlKeyHeight)
        }
        .buttonStyle(.squish)
        .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
        .contentShape(Rectangle())
        .accessibilityLabel(NSLocalizedString("조작 키 접기", comment: "Keyboard: collapse control keys"))
        .accessibilityInputLabels([
            Text(NSLocalizedString("접기", comment: "Collapse")),
            Text(NSLocalizedString("조작 키 접기", comment: "Keyboard: collapse control keys"))
        ])
    }

    private var expandedControlKeyCluster: some View {
        HStack(spacing: controlKeySpacing) {
            collapseControlKeysButton
            // 숫자 판으로 건너가는 키. **붙여넣기 바로 옆**에 둔다 - 둘 다
            // "지금 넣을 것을 가져오는" 키라, 손이 같은 자리를 찾는다.
            if let proxy = typingProxy, showsNumberPadKey {
                numberPadKey(proxy: proxy)
            }
            // 복사한 것을 넣는 키. **기본으로는 세우지 않는다** - 위줄이 붐비고,
            // 붙여넣기는 시스템 키보드에도 있다. 쓰던 사람은 설정에서 도로 켠다.
            if let proxy = typingProxy, showsClipboardKey {
                clipboardKey(proxy: proxy)
            }
            // ⚠️ 아래 셋(보내기 · 지우기 · X)은 **글이 있든 없든 늘 서 있다.**
            //
            //    예전에는 익스텐션에서만 `documentState.hasText` 를 따져 숨겼고, 앱 안에서는
            //    늘 세웠다. 그래서 같은 뷰인데 두 곳의 위줄이 서로 달라 보였다. 설정에서
            //    본 키보드와 실제로 올라온 키보드가 다르면, 고른 사람은 무엇을 고른 것인지
            //    알 수 없다.
            //
            //    맞추는 방향은 **늘 세우는 쪽**이다. 글이 생길 때 키가 나타나면 그 순간 줄이
            //    흔들리고, 무엇보다 "지울 수 있다 · 보낼 수 있다"를 미리 알 수 없다.
            //    시스템 키보드도 빈 칸에서 지우기와 리턴을 감추지 않는다.
            //    (숨기는 쪽으로 맞추면 설정 미리보기에서 정작 지금 만지는 키가 하나도
            //     안 보인다. `KeyboardLayoutSettings` 가 `.inApp` 을 쓰는 이유가 그것이다)
            //
            //    빈 칸에서 눌러도 해로운 것은 없다. 지우기는 지울 것이 없고, X 는 아래에서
            //    흐리게 잠근다.

            // 넣고 나서 보내는 키. **X 옆에 두지 않는다** - 하나는 보내 버리고 하나는
            // 다 지우는 키라, 붙여 놓으면 잘못 누른 값이 양쪽 다 크다. 사이에 지우기를 끼운다.
            //
            // ⚠️ 호스트가 시키면 빈 칸에서 **잠근다**(`returnNeedsText`). 검색창·보내기창이
            //    그것을 켜고, 시스템 키보드도 같은 값을 보고 같이 잠근다. 잠그지 않으면
            //    빈 검색창에 강조색 `검색` 이 눌리게 서 있는데, 눌러 봐야 줄바꿈 하나가
            //    들어갈 뿐이라 아무 일도 안 일어난다. 이름이 있는 키는 그 이름의 일을
            //    할 것처럼 보이므로, 못 할 때는 못 한다고 보여야 한다.
            //    숨기지는 않는다. 자리가 비면 줄이 흔들리고, 무엇을 누르면 되는지도 감춰진다.
            //
            if !returnKeyPinned {
                sendKey
            }
            controlBackspaceKey
            clearAllKey
        }
        .padding(.trailing, 6)
    }

    /// 조작 키 사이. 키마다 44pt 손가락 자리가 있어 눈에 보이는 사이는 이보다 넓다.
    private var controlKeySpacing: CGFloat { 0 }

    @ViewBuilder
    private var memoModeContent: some View {
        VStack(spacing: 0) {
            // 전체 접근이 꺼져 있으면 그 말이 먼저다. 띠를 둘 겹치면 단축어 자리가 너무 준다.
            if showsFullAccessBanner {
                fullAccessBanner
            } else if isFreeUser && !isReorderMode && hiddenMemoCount > 0 {
                // 무료 유저: 숨겨진 메모가 있으면 늘 선다. 권하는 말이 아니라 지금 상태다.
                freeUpgradeBanner
            } else if isFreeUser && !isReorderMode && isMemoLimitNear && limitNudgeAllowed {
                // 한도 임박(2개 이내)은 **권하는 말**이다. 앱의 프로 넛지 · 반값 제안과 같은 예산을 쓴다.
                // 앱이 오늘 돈 이야기를 했거나, 돌아온 사람 · 쌓아 두는 사람 · 학생이면 서지 않는다.
                freeUpgradeBanner
                    .onAppear {
                        // 돈 예산은 쓴 날을 세지 않는다(활동일은 소식 예산에만 쓴다).
                        PromptLedger.noteSpoke(.money, id: Self.limitNudgeID, activeDays: 0)
                    }
            }

            // 순서를 바꾸는 동안에는 위 줄을 이 안내가 대신 쓴다.
            // 카테고리 탭은 이때 뜻이 없다 - 페이지와 무관하게 전체를 한 줄로 늘어놓고 옮긴다.
            if isReorderMode {
                reorderBanner
            }

            // 상단 헤더 - 카테고리 탭 + clear 버튼
            if !isReorderMode {
                HStack(spacing: 0) {
                    // 지구본이 이 줄의 첫 자리다. 카테고리 탭 **안**이 아니라 밖이라는 게
                    // 중요하다 - 안에 있던 시절에는 카테고리가 하나뿐이면 아래 else 로 빠져
                    // 지구본까지 같이 사라졌다.
                    if KeyboardCapability.needsInputModeSwitchKey, let proxy = typingProxy {
                        globeKey(proxy: proxy)
                            .padding(.leading, 8)
                    }
                    // 자판으로. 입력칸이 있는 자리(진짜 키보드 · 키보드 탭)에만 선다.
                    if showsTypingKey, typingProxy != nil, hostKind != .settingsPreview {
                        typingModeKey()
                            .padding(.leading, KeyboardCapability.needsInputModeSwitchKey ? 0 : 6)
                    }
                    // 카테고리 탭 + 조작 키. **세 자리(진짜 키보드 · 키보드 탭 · 설정 미리보기) 모두
                    // 같은 줄**이다. 펼친 조작 키는 카테고리 줄 위에 겹쳐 나온다(서랍).
                    // 자세한 이유: `controlKeyDrawerRow`
                    controlKeyDrawerRow
                }
                .animation(.easeOut(duration: 0.18), value: documentState.hasText)
            }

            // 검색 바 - 사용자 토글 ON일 때만
            if showSearchBar && !isReorderMode {
                searchBar
            }

            // 방금 복사한 글 붙여넣기 칩. 빠른 줄보다 위다 - 지금 막 가져온 것이라 가장 쓸 법하다.
            // 최근 목록이 서 있으면 세우지 않는다. 같은 글이 그 목록 첫 줄에 이미 있다.
            if let offer = copiedOffer, !isReorderMode, !isSearching, !isRecentsListOnScreen {
                copiedOfferRow(offer)
            } else if let selected = documentState.selectedText, !isReorderMode, !isSearching, !isRecentsListOnScreen {
                saveSelectionRow(selected)
            }

            // '최근' 에서 같은 글을 여러 번 넣었으면 단축어로 옮길지 한 번 묻는다(`FrequentClips`).
            if let clip = frequentClipSuggestion, !isReorderMode {
                frequentClipRow(clip)
            }

            // 최근 사용 섹션 - 사용자 토글 ON + 검색 비활성일 때만
            if showsQuickRow && !isReorderMode && !isSearching && shouldShowRecentSection && !isOnRecentClips && !isOnDrafts {
                recentSection
            }

            // 메모 그리드
            ZStack {
                backgroundColor

                if isReorderMode {
                    reorderGrid
                } else if showsNumberPad {
                    // ⚠️ 위줄은 그대로 둔 채 **격자 자리만** 바꾼다. 숫자를 넣다가 고치는
                    //    일은 여기서도 똑같이 일어나고, 지우기·보내기는 저 위에 있다.
                    NumberPadPanel(insert: { text in
                                       typingProxy?.insertText(text)
                                   },
                                   keyHeight: buttonHeight,
                                   theme: theme,
                                   keycapShape: keycapShape)
                } else if isOnDrafts {
                    KeyboardRecentClipsPanel(
                        rows: filteredDrafts.map(KeyboardShelfRow.init(draft:)),
                        kind: .drafts,
                        theme: theme,
                        skin: skin,
                        keyColor: keyColor,
                        keyHeight: CGFloat(buttonHeight),
                        fontSize: CGFloat(buttonFontSize),
                        isFiltering: !searchQuery.isEmpty,
                        needsFullAccess: false,
                        onInsert: { row in insertWhole(row.text) },
                        onCopy: { row in copyClipToClipboard(row.text) },
                        onDelete: deleteDraft,
                        onSave: { row in resumeDraftInApp(row.id) },
                        isSwipingRow: $isSwipingRecentRow
                    )
                    .simultaneousGesture(pageSwipeGesture)
                } else if isOnRecentClips {
                    KeyboardRecentClipsPanel(
                        rows: filteredRecentClips.map(KeyboardShelfRow.init(clip:)),
                        theme: theme,
                        skin: skin,
                        keyColor: keyColor,
                        keyHeight: CGFloat(buttonHeight),
                        fontSize: CGFloat(buttonFontSize),
                        isFiltering: !searchQuery.isEmpty,
                        needsFullAccess: hostKind.requiresFullAccessForPaste && !KeyboardCapability.hasFullAccess,
                        onInsert: insertRecentClip,
                        onCopy: { row in copyClipToClipboard(row.text) },
                        onDelete: deleteRecentClip,
                        onSave: { row in saveTextAsSnippet(row.text) },
                        isSwipingRow: $isSwipingRecentRow
                    )
                    .simultaneousGesture(pageSwipeGesture)
                    // 보고 있는 동안에는 복사 번호를 가끔 묻는다. 키보드를 띄운 채로 그 앱에서
                    // 글을 골라 복사할 수 있어서, 처음 한 번만 읽으면 새로 복사한 글이 안 담긴다.
                    // 번호가 그대로면 글은 끌어오지 않는다(`collectCopiedTextIntoRecents`).
                    .task {
                        while !Task.isCancelled {
                            collectCopiedTextIntoRecents()
                            try? await Task.sleep(for: .seconds(1.5))
                        }
                    }
                } else if filteredMemos.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        LazyVGrid(columns: gridItemLayout, spacing: 10) {
                            ForEach(displayItems) { item in
                                memoButton(for: item.memo, useTemplate: item.useTemplate)
                                    // 앱 안에서는 키 하나가 두 가지 일을 한다
                                    // **짧게 누르면 입력창에, 길게 누르면 클립보드에.**
                                    //
                                    // ⚠️ 예전에는 키마다 작은 복사 버튼을 얹었는데, 좁은 키에
                                    //    누를 곳이 둘이라 잘못 누르기 쉬웠고 제목도 가렸다.
                                    //    길게 누르기는 자리를 차지하지 않는다.
                                    //    (익스텐션에서는 같은 길게 누르기가 값을 크게 펼친다
                                    //     `MemoPeekOnLongPress` - 한 손짓에 주인은 하나여야 한다)
                                    .modifier(InAppLongPressCopy(
                                        enabled: hostKind.longPressCopies,
                                        onCopy: { copyMemoInApp(item.memo) },
                                        suppressed: $suppressTapAfterLongPress,
                                        memoId: item.memo.id
                                    ))
                                    // 튜토리얼이 가리키는 키 - **말이 아니라 파형으로** 알린다.
                                    // 글로 설명하면 아무도 안 읽는다.
                                    //
                                    // ⚠️ 콤보 키의 **한쪽만** 가리키는 중이면 여기서는 안 그린다.
                                    //    좌·우가 각자 자기 물결을 그린다(`comboSplitButton`).
                                    //    둘 다 그리면 키 전체가 빛나는 위에 반쪽이 또 빛나서
                                    //    가리키는 곳이 오히려 흐려진다.
                                    .overlay {
                                        if item.memo.id == highlightedMemoId,
                                           highlightedStackPart == nil {
                                            KeyRipple(shape: keycapShape, color: theme.accent,
                                                      reach: Self.gridRippleReach)
                                        }
                                    }
                            }
                        }
                        .padding(.horizontal, 12)
                        // ⚠️ 세로 여백은 물결이 번져 나갈 자리이기도 하다. `ScrollView` 는
                        //    넘치는 것을 잘라내므로, 여기가 물결보다 좁으면 첫 줄·끝 줄 키의
                        //    물결이 위아래로 싹둑 잘린다(예전 6pt, 물결 14pt).
                        //    가로 12pt 는 그대로 둔다 - 늘리면 키가 그만큼 좁아진다.
                        .padding(.top, Self.gridTopInset)
                        .padding(.bottom, Self.gridRippleReach)
                    }
                    // 위 여백을 줄인 만큼 첫 줄 물결이 스크롤뷰 위로 넘친다. 잘리지 않게 자르는 선만
                    // 그만큼 위로 올린다. 넘치는 자리는 버튼 줄 아래의 빈 곳이라 버튼을 덮지 않는다.
                    .scrollClipDisabled()
                    .clipShape(TopBleedClip(bleed: Self.gridRippleReach - Self.gridTopInset))
                    // ⚠️ 시스템이 스크롤 위아래 가장자리에 까는 흐림을 끈다. 키보드는 높이가 낮아
                    //    그 흐림이 카테고리 줄 바로 아래 첫 줄 키를 뿌옇게 덮었다
                    //    (신고: 키보드 상단이 이상하게 흐릿해졌어). 카테고리 줄과 같은 처리다.
                    .scrollEdgeEffectHidden(true, for: .all)
                    // v4.1.0: 좌우 swipe로 카테고리 페이지 전환
                    .simultaneousGesture(pageSwipeGesture)
                }
            }
            // 인디케이터 점 제거 - 상단 categoryTabRow에서 심볼 버튼으로 이동

            // 미니 검색 키보드 - 검색 중일 때만
            if isSearching && !isReorderMode {
                miniSearchKeyboard
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.22), value: isSearching)
        .overlay(
            Group {
                if templateInputState.isShowing {
                    // 가리키는 키가 있다는 것은 지금 튜토리얼이 돌고 있다는 뜻이다.
                    // 그 키를 눌러 여기까지 왔으므로, 다음에 누를 곳도 이어서 알려 준다.
                    TemplateInputOverlay(state: templateInputState,
                                         hostKind: hostKind,
                                         guidesUser: highlightedMemoId != nil)
                }
            }
        )
        .overlay(alignment: .bottom) {
            if let videoNotice {
                Text(videoNotice)
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if showImageCopiedToast {
                Text(NSLocalizedString("이미지 복사됨 · 붙여넣기 하세요", comment: "Image copied toast"))
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if showEmptyClipboardToast {
                Text(NSLocalizedString("복사해 둔 것이 없어요", comment: "Toast: clipboard is empty"))
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if let draftSavedToast {
                Text(draftSavedToast)
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if showCopiedToast {
                Text(NSLocalizedString("복사됨 · 다른 앱에 붙여넣기 하세요", comment: "Copied to clipboard toast (in-app keyboard)"))
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if showSecureCopyBlockedToast {
                Text(NSLocalizedString("잠긴 단축어라 복사되지 않아요. 눌러서 인증하면 입력돼요.",
                                       comment: "Toast: secure memo cannot be copied by long press"))
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if showPinNotSetToast {
                Text(NSLocalizedString("앱에서 보안 PIN을 먼저 설정하세요", comment: "Set PIN in app first"))
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.9))
                    .clipShape(Capsule())
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if let suggestion = editSuggestion {
                // ⚠️ 말만 하지 않는다. 누르면 그 자리에서 바꿔 준다.
                //    "이런 기능이 있어요"는 알림이고, "바꿔 드릴까요"는 도움이다.
                editSuggestionBar(suggestion)
            }
            if showEditAppliedToast {
                Text(NSLocalizedString("바꿨어요. 앱에서 다시 손볼 수 있어요.",
                                       comment: "Toast after applying an edit-pattern suggestion"))
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if showCursorMemoryToast {
                // 조용히 해 주는 게 목적이라 매번 말하지 않는다. 다만 한 번도 안 알리면
                // 사용자는 자기 키보드가 왜 이러는지 모른다. 그래서 단축어당 딱 한 번.
                Text(NSLocalizedString("여기서 이어 쓰시길래 커서를 여기 세워 뒀어요. 단축어 편집에서 끌 수 있어요.",
                                       comment: "Toast shown once when a learned caret position is first applied"))
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if showFullAccessToast {
                // 무엇을 켜야 하는지·어디서 켜는지를 한 줄에 담는다.
                // 이 토스트가 없으면 클립보드 동작이 조용히 실패해 앱이 고장 난 것처럼 보인다.
                Text(NSLocalizedString("설정 > 키보드에서 '전체 접근 허용'을 켜주세요", comment: "Full Access required toast"))
                    .font(.body.weight(.medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.9))
                    .clipShape(Capsule())
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        // {clipboard} 치환이 전체 접근 때문에 막혔을 때 KeyboardViewController가 알려 준다.
        .onReceive(NotificationCenter.default.publisher(for: .needsFullAccess)) { _ in
            showFullAccessNotice()
        }
        // 매번 같은 자리를 고치는 것을 알아챘다 - KeyboardViewController 가 알려 준다.
        .onReceive(NotificationCenter.default.publisher(for: .editPatternSuggestion)) { note in
            guard let memoId = note.userInfo?["memoId"] as? UUID,
                  let raw = note.userInfo?["suggestion"] as? String,
                  let kind = EditPattern.Suggestion(rawValue: raw) else { return }
            withAnimation { editSuggestion = (memoId, kind) }
        }
        // 배운 캐럿 자리를 처음 써먹었다 - KeyboardViewController 가 알려 준다.
        .onReceive(NotificationCenter.default.publisher(for: .cursorMemoryApplied)) { _ in
            withAnimation { showCursorMemoryToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                withAnimation { showCursorMemoryToast = false }
            }
        }
        // 장이 넘어가면 가리키는 키가 바뀐다 - 뷰는 그대로라 onAppear 가 다시 돌지 않는다.
        .onChange(of: highlightedMemoId) { _, _ in revealHighlightedPageIfNeeded() }
        #if DEBUG
        // 스토어 촬영(`-ScreenshotScene recent` · `demo`): 손 대신 탭을 옮긴다.
        .onReceive(NotificationCenter.default.publisher(for: .demoKeyboardTab)) { note in
            guard let recent = note.object as? Bool, showsRecentClipsTab else { return }
            withAnimation { selectTab(at: recent ? 0 : categoryTabOffset) }
        }
        #endif
        .onAppear {
            loadAllMemos()
            revealHighlightedPageIfNeeded()
            limitNudgeAllowed = PromptLedger.keyboardMayShowMoney(id: Self.limitNudgeID)

            guard templateObserverToken == nil else { return }
            // 템플릿 입력 알림 구독
            templateObserverToken = NotificationCenter.default.addObserver(forName: Notification.Name.showTemplateInput, object: nil, queue: .main) { notification in
                if let userInfo = notification.userInfo,
                   let text = userInfo["text"] as? String,
                   let placeholders = userInfo["placeholders"] as? [String],
                   let memoId = userInfo["memoId"] as? UUID {

                    print("🔍 템플릿 입력 요청 받음")
                    print("   메모 ID: \(memoId)")
                    print("   플레이스홀더: \(placeholders)")

                    templateInputState.originalText = text
                    templateInputState.placeholders = placeholders
                    templateInputState.templateId = memoId
                    // v4.0.8: attached 흐름이면 baseMemoId + baseMemoValue 캐시. 없으면 비움.
                    let baseMemoId = userInfo["baseMemoId"] as? UUID
                    templateInputState.baseMemoId = baseMemoId
                    if let baseId = baseMemoId,
                       let baseMemo = (try? MemoStore.shared.load(type: .memo))?.first(where: { $0.id == baseId }) {
                        templateInputState.baseMemoValue = baseMemo.value
                    } else {
                        templateInputState.baseMemoValue = ""
                    }

                    var initialInputs: [String: String] = [:]

                    for placeholder in placeholders {
                        print("   🔍 [KeyboardView] 플레이스홀더 값 로드 시도: \(placeholder)")
                        let values = PredefinedValuesStore.shared.getValuesForTemplate(placeholder: placeholder, templateId: memoId)
                        print("   📊 [KeyboardView] \(placeholder): \(values.count)개 - \(values)")

                        // ⚠️ 금액·수량처럼 숫자를 치는 칸은 **비워 둔다.** 저장된 첫 값을 미리 넣으면
                        //    매번 다른 금액을 치는 사람은 그 값을 먼저 지워야 했다(5000 이 늘 들어가 있었다).
                        //    고르는 칸은 저장된 값 중에서 고르는 일이 대부분이라 그대로 둔다.
                        if TemplateVariableProcessor.isNumericToken(placeholder) {
                            initialInputs[placeholder] = ""
                        } else if let firstValue = values.first, !firstValue.isEmpty {
                            initialInputs[placeholder] = firstValue
                            print("   ✅ [KeyboardView] \(placeholder) 기본값 설정: \(firstValue)")
                        } else {
                            initialInputs[placeholder] = ""
                            print("   ⚠️ [KeyboardView] \(placeholder) 값 없음 - 빈 문자열 설정")
                        }
                    }

                    templateInputState.inputs = initialInputs
                    templateInputState.updateAllPlaceholdersFilled()

                    print("   초기 입력값: \(initialInputs)")

                    print("🎨 템플릿 값 선택 UI 표시")
                    withAnimation {
                        templateInputState.isShowing = true
                    }
                }
            }
        }
        .onDisappear {
            if let token = templateObserverToken {
                NotificationCenter.default.removeObserver(token)
                templateObserverToken = nil
            }
        }
    }

    // MARK: - Full Access Banner

    /// 이 띠를 지금 세우는가.
    private var showsFullAccessBanner: Bool {
        hostKind.showsFullAccessNotice && !fullAccessNoticeClosed && !isReorderMode
    }

    /// 닫은 뒤 다시 세우기까지. 키보드 익스텐션이 낯선 사람이 많아 아주 끄지는 않는다.
    private static let fullAccessNoticeSnoozeDays: Double = 7

    /// 닫은 지 아직 쉬는 기간인가.
    ///
    /// ⚠️ 익스텐션의 **표준** UserDefaults 를 쓴다. 이 띠가 서는 때는 전체 접근이 꺼진 때이고,
    ///    그때는 App Group 쓰기가 막힐 수 있다(`DefaultsKey.keyboardFullAccessNoticeDismissedAt`).
    static var fullAccessNoticeSnoozed: Bool {
        let at = UserDefaults.standard.double(forKey: DefaultsKey.keyboardFullAccessNoticeDismissedAt)
        guard at > 0 else { return false }
        return Date().timeIntervalSince1970 - at < fullAccessNoticeSnoozeDays * 86_400
    }

    /// 전체 접근이 꺼져 있다는 한 줄. 누르면 앱의 켜는 법(`FullAccessGuideView`)으로 간다.
    ///
    /// ⚠️ 꺼져 있으면 진동·복사한 글 꺼내기·클립보드 복사가 **아무 말 없이** 안 된다.
    ///    예전에는 클립보드 단추를 눌렀다 막힐 때 3초 토스트만 떴고, 진동은 그것조차 없었다.
    ///    키보드 익스텐션이 낯선 사람은 고장인 줄 알고 지운다.
    /// ⚠️ 단축어 넣기는 꺼져 있어도 된다. 그래서 막지 않고 **알리기만** 한다. 닫을 수 있다.
    private var fullAccessBanner: some View {
        HStack(spacing: 6) {
            Button {
                KeyboardHaptics.tap()
                NotificationCenter.postOnMain(name: .openFullAccessGuide, object: nil)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: AppSymbol.lockFill)
                        .font(.caption2)
                    // 글자가 본문 크기라 좁은 화면에서는 한 줄에 다 서지 않는다. 그때는 "켜는 법" 을 빼고(화살표가 대신 말한다) 안내를 두 줄까지 둔다.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) {
                            fullAccessBannerText
                            Spacer(minLength: 4)
                            Text(NSLocalizedString("켜는 법", comment: "Keyboard banner: how to turn on Full Access"))
                                .font(.body.weight(.semibold))
                                .lineLimit(1)
                        }
                        HStack(spacing: 6) {
                            fullAccessBannerText
                            Spacer(minLength: 4)
                        }
                    }
                    Image(systemName: AppSymbol.chevronForward)
                        .font(.caption2)
                }
            }
            .buttonStyle(.squish)
            .accessibilityHint(NSLocalizedString("앱을 열어 전체 접근 허용을 켜는 법을 봅니다", comment: "Keyboard banner a11y hint"))

            Button {
                KeyboardHaptics.softTap()
                UserDefaults.standard.set(Date().timeIntervalSince1970,
                                          forKey: DefaultsKey.keyboardFullAccessNoticeDismissedAt)
                withAnimation(.easeOut(duration: 0.2)) { fullAccessNoticeClosed = true }
            } label: {
                Image(systemName: AppSymbol.xmark)
                    .font(.caption2.weight(.bold))
                    .padding(.leading, 4)
            }
            .buttonStyle(.squish)
            .accessibilityLabel(NSLocalizedString("닫기", comment: "Close / dismiss"))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(Color.accentColor.opacity(0.9))
    }

    private var fullAccessBannerText: some View {
        Text(NSLocalizedString("진동과 복사한 글 꺼내기가 꺼져 있어요", comment: "Keyboard banner: Full Access is off"))
            .font(.body.weight(.medium))
            .lineLimit(2)
            .multilineTextAlignment(.leading)
    }

    // MARK: - Free Upgrade Banner

    private var freeUpgradeBanner: some View {
        Button {
            // KeyboardViewController가 이 알림을 받아 URL scheme으로 메인 앱 열기
            NotificationCenter.postOnMain(name: Notification.Name.openMainAppPaywall, object: nil)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: AppSymbol.lockFill)
                    .font(.caption2)
                Text(upgradeBannerText)
                    .font(.body.weight(.medium))
                Spacer()
                Image(systemName: AppSymbol.chevronForward)
                    .font(.caption2)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Color.orange.opacity(0.85))
        }
        .buttonStyle(.squish)
    }

    /// 배너 문구: hidden 메모가 있으면 그 개수, 없으면 한도까지 남은 개수
    private var upgradeBannerText: String {
        if hiddenMemoCount > 0 {
            return String(format: NSLocalizedString("%d개 단축어 더 보기 → Pro 업그레이드", comment: "Hidden memos upgrade banner"), hiddenMemoCount)
        }
        let remaining = max(0, ProFeatureManager.memoLimit - ownMemoCount)
        return String(format: NSLocalizedString("단축어 한도까지 %d개 남음 → Pro 업그레이드", comment: "Memo limit near banner"), remaining)
    }

    /// 원장에 적는 이름. 한 번 정하면 바꾸지 않는다.
    private static let limitNudgeID = "keyboardLimitNudge"

    /// 한도 도달 임박 (남은 슬롯 2개 이하)
    private var isMemoLimitNear: Bool {
        guard isFreeUser else { return false }
        let remaining = ProFeatureManager.memoLimit - ownMemoCount
        return remaining > 0 && remaining <= 2
    }

    // MARK: - Search Bar

    /// 키보드 상단 검색 바 - 탭하면 미니 QWERTY 펼침.
    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: AppSymbol.magnifyingglass)
                .font(.footnote)
                .foregroundColor(.secondary)
                .accessibilityHidden(true)

            if isSearching {
                Text(searchQuery.isEmpty
                     ? NSLocalizedString("Type to filter…", comment: "Search bar placeholder when active")
                     : searchQuery)
                    .font(.body)
                    .foregroundColor(searchQuery.isEmpty ? .secondary : .primary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button {
                    KeyboardHaptics.softTap()
                    hangul.reset()
                    searchQuery = ""
                    isSearching = false
                } label: {
                    Image(systemName: AppSymbol.xmarkCircleFill)
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
                .accessibilityLabel(NSLocalizedString("검색어 지우기", comment: "Clear search"))
            } else {
                Text(NSLocalizedString("Search snippets", comment: "Search bar idle"))
                    .font(.body)
                    .foregroundColor(.secondary)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(theme.surfaceAlt)
        .clipShape(RoundedRectangle(cornerRadius: theme.radiusSm))
        .padding(.horizontal, 8)
        .padding(.top, 4)
        .padding(.bottom, 2)
        .contentShape(Rectangle())
        .onTapGesture {
            guard !isSearching else { return }
            KeyboardHaptics.softTap()
            isSearching = true
        }
        .accessibilityLabel(isSearching
            ? (searchQuery.isEmpty ? NSLocalizedString("검색 중", comment: "Search bar active empty") : searchQuery)
            : NSLocalizedString("단축어 검색", comment: "Search field accessibility label"))
        .accessibilityHint(isSearching
            ? NSLocalizedString("x 버튼을 탭하면 검색을 닫습니다", comment: "Search bar active hint")
            : NSLocalizedString("탭하면 단축어를 검색합니다", comment: "Search bar hint"))
        .accessibilityAddTraits(isSearching ? [] : .isButton)
    }

    // MARK: - Empty State

    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Image(systemName: emptyStateIcon)
                .font(.title)
                .foregroundColor(theme.textFaint)

            VStack(spacing: 3) {
                Text(emptyStateTitle)
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.text)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 16)

                Text(emptyStateSubtitle)
                    .font(.body)
                    .foregroundColor(theme.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }

            // 빠져나갈 액션 - 검색·필터·콤보 탭에서 항상 명시적 escape 제공
            if let escapeAction = emptyStateEscape {
                Button {
                    KeyboardHaptics.softTap()
                    escapeAction.handler()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: AppSymbol.xmarkCircleFill)
                            .font(.caption)
                        Text(escapeAction.label)
                            .font(.body.weight(.semibold))
                    }
                    .foregroundColor(theme.accentFg)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(theme.accent)
                    .clipShape(Capsule())
                }
                .buttonStyle(.squish)
                .padding(.top, 4)
            }
        }
    }

    /// empty state에서 노출되는 escape 버튼 (있으면).
    private var emptyStateEscape: (label: String, handler: () -> Void)? {
        if !searchQuery.isEmpty {
            return (NSLocalizedString("Clear search", comment: "Empty escape: clear search"), {
                hangul.reset()
                searchQuery = ""
                isSearching = false
            })
        }
        if selectedCategoryFilter == "★favorites" {
            return (NSLocalizedString("Show all", comment: "Empty escape: show all memos"), {
                currentCategoryPage = 0
            })
        }
        return nil
    }

    private var emptyStateIcon: String {
        if !searchQuery.isEmpty { return "magnifyingglass" }
        if selectedCategoryFilter == "★favorites" { return "heart.slash" }
        return "sparkles"
    }

    private var emptyStateTitle: String {
        if !searchQuery.isEmpty {
            return String(format: NSLocalizedString("No matches for \"%@\"", comment: "Empty search result"), searchQuery)
        }
        if selectedCategoryFilter == "★favorites" {
            return NSLocalizedString("No favorites yet", comment: "Empty: no favorites")
        }
        return NSLocalizedString("Save it once. Paste it forever.", comment: "Empty: zero memos")
    }

    private var emptyStateSubtitle: String {
        if !searchQuery.isEmpty {
            return NSLocalizedString("Try a shorter keyword or clear the filter.", comment: "Empty hint: search")
        }
        if selectedCategoryFilter == "★favorites" {
            return NSLocalizedString("Mark snippets as favorite in the main app to see them here.", comment: "Empty hint: favorites")
        }
        return NSLocalizedString("Add snippets in the main app, they'll appear here in seconds.", comment: "Empty hint: zero memos")
    }

    // MARK: - Mini Search Keyboard

    /// 검색 전용 미니 QWERTY (높이 ~120pt). TextField 사용 X - 자체 버튼이 searchQuery 문자열에 append.
    private var miniSearchKeyboard: some View {
        VStack(spacing: 4) {
            ForEach(Array(currentRows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 3) {
                    ForEach(row, id: \.self) { letter in
                        searchKey(letter: letter)
                    }
                }
            }
            HStack(spacing: 3) {
                if searchHasKorean { langToggleKey }   // 한국어 미사용 시 토글 숨김
                spaceKey
                backspaceKey
                closeSearchKey
            }
        }
        .padding(.horizontal, 3)
        .onAppear {
            // 한국어 미사용이면 항상 영어 자판. 사용 중이면 기본 언어 설정을 시작값으로.
            searchKeyboardLang = searchStartsKorean ? .korean : .english
        }
        .padding(.vertical, 4)
        .background(theme.surfaceAlt)
    }

    private func searchKey(letter: String) -> some View {
        Button {
            KeyboardHaptics.tap()
            // 자모/영문 모두 조합기로 라우팅 - 한글은 음절로 결합, 영문은 현재 음절 확정 후 삽입.
            if let ch = letter.first { hangul.input(ch) }
            searchQuery = hangul.buffer
        } label: {
            Text(letter)
                .font(.body.weight(.medium))
                .foregroundColor(theme.text)
                .frame(maxWidth: .infinity, minHeight: 28)
                .background(theme.keycap)
                .cornerRadius(theme.radiusXs)
        }
    }

    private var spaceKey: some View {
        Button {
            KeyboardHaptics.tap()
            hangul.input(" ")   // 현재 조합 중인 음절을 확정하고 공백 삽입.
            searchQuery = hangul.buffer
        } label: {
            HStack {
                Spacer()
                Image(systemName: AppSymbol.space)
                    .font(.caption2)
                    .foregroundColor(theme.keycapLabel)
                Spacer()
            }
            .frame(height: 28)
            .background(theme.keycap)
            .cornerRadius(theme.radiusXs)
        }
        .accessibilityLabel(NSLocalizedString("스페이스", comment: "Space key"))
    }

    private var backspaceKey: some View {
        Button {
            KeyboardHaptics.tap()
            hangul.backspace()   // 조합 중이면 한 단계 되돌리고, 아니면 마지막 글자 삭제.
            searchQuery = hangul.buffer
        } label: {
            Image(systemName: AppSymbol.deleteLeftFill)
                .font(.footnote.weight(.semibold))
                .foregroundColor(theme.text)
                .frame(width: 56, height: 28)
                .background(theme.divider)
                .cornerRadius(theme.radiusXs)
        }
        .accessibilityLabel(NSLocalizedString("지우기", comment: "Backspace key"))
    }

    /// 검색 자판에 한글을 둘지. 자판(`TypingPrefs`)에 한국어를 켜 둔 사람도 포함한다.
    ///
    /// ⚠️ 예전에는 옛 설정 "한국어 입력"(`koreanEnabled`) 만 봤다. 자판에서 한국어로 치던 사람이
    ///    검색을 누르면 영어 자판에 "한" 키도 없이 갇혔다(2026-10 사용자 신고).
    private var searchHasKorean: Bool {
        koreanInputEnabled || TypingPrefs.languages(from: typingLanguagesRaw).contains(.ko)
    }

    /// 검색 자판의 처음 언어. 자판에서 치던 언어가 한국어면 한글로 연다.
    private var searchStartsKorean: Bool {
        guard searchHasKorean else { return false }
        if let current = TypingLanguage(rawValue: typingCurrentRaw) { return current == .ko }
        return defaultTypingLang == "korean"
    }

    /// 검색을 닫는 키. 검색 칸 끝의 작은 X 만으로는 나가는 길이 안 보였다.
    private var closeSearchKey: some View {
        Button {
            KeyboardHaptics.softTap()
            hangul.reset()
            searchQuery = ""
            isSearching = false
        } label: {
            Image(systemName: AppSymbol.keyboardChevronCompactDown)
                .font(.footnote.weight(.semibold))
                .foregroundColor(theme.text)
                .frame(width: 44, height: 28)
                .background(theme.divider)
                .cornerRadius(theme.radiusXs)
        }
        .accessibilityLabel(NSLocalizedString("검색 닫기", comment: "Keyboard: close the snippet search keyboard"))
    }

    private var langToggleKey: some View {
        Button {
            KeyboardHaptics.softTap()
            hangul.commitComposition()   // 전환 전 진행 중이던 음절을 확정(반쪽 음절이 다른 언어와 이어지지 않게).
            searchKeyboardLang = (searchKeyboardLang == .english) ? .korean : .english
        } label: {
            Text(searchKeyboardLang == .english ? "한" : "EN")
                .font(.body.weight(.semibold))
                .foregroundColor(theme.text)
                .frame(width: 40, height: 28)
                .background(theme.divider)
                .cornerRadius(theme.radiusXs)
        }
        .accessibilityLabel(NSLocalizedString("입력 언어 전환", comment: "Toggle input language key"))
        // 음성 명령: 키에 적힌 '한' · 'EN' 으로도 부를 수 있게.
        .accessibilityInputLabels([
            Text(NSLocalizedString("언어", comment: "Language")),
            Text(verbatim: searchKeyboardLang == .english ? "한" : "EN")
        ])
    }

    private var currentRows: [[String]] {
        // 한국어 미사용이면 무조건 영어 자판 (한글 노출 방지 방어)
        switch searchHasKorean ? searchKeyboardLang : .english {
        case .english:
            return [
                ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
                ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
                ["z", "x", "c", "v", "b", "n", "m"]
            ]
        case .korean:
            return [
                ["ㅂ", "ㅈ", "ㄷ", "ㄱ", "ㅅ", "ㅛ", "ㅕ", "ㅑ", "ㅐ", "ㅔ"],
                ["ㅁ", "ㄴ", "ㅇ", "ㄹ", "ㅎ", "ㅗ", "ㅓ", "ㅏ", "ㅣ"],
                ["ㅋ", "ㅌ", "ㅊ", "ㅍ", "ㅠ", "ㅜ", "ㅡ"]
            ]
        }
    }

    // MARK: - '최근' 탭 (복사해 담아 둔 것)

    /// 탭 줄 맨 앞의 '최근' 탭 열쇠. 사용자 카테고리 이름과 겹치지 않게 ★ 로 시작한다.
    private static let recentClipsKey = "★recentClips"
    /// '최근' 바로 뒤의 '임시 저장' 탭 열쇠.
    private static let draftsKey = "★drafts"

    /// 안 눌린 카테고리 칩에 까는 제 색의 진하기. 글자(키캡 글자색)가 또렷하게 읽히는 선까지만.
    private static let idleCategoryTint: Double = 0.18

    /// 탭 줄에 서는 탭들. **'최근' 이 켜져 있으면 늘 맨 앞이다**(기본 탭보다도 앞).
    ///
    /// 카테고리 기능을 끈 사람은 갈래 페이지가 없다. 그때는 단축어 전체를 '전체' 한 장으로 세운다
    /// (`memos(onPage:)` 는 기능이 꺼져 있으면 어느 열쇠든 전부를 돌려준다).
    /// '최근' 도 끄고 갈래도 없으면 '전체' 한 장뿐이라 탭 줄을 세우지 않는다(예전 그대로).
    private var tabKeys: [String] {
        (showsRecentClipsTab ? [Self.recentClipsKey] : [])
            + (showsDraftsTab ? [Self.draftsKey] : [])
            + (categoryPages.isEmpty ? ["★all"] : categoryPages)
    }

    /// 갈래 탭이 탭 줄에서 몇 칸 밀려 있는가('최근' · '임시 저장' 이 앞에 선 만큼).
    private var categoryTabOffset: Int { (showsRecentClipsTab ? 1 : 0) + (showsDraftsTab ? 1 : 0) }

    /// 단축어 쪽에서 지금 보는 갈래의 번호. 저장된 번호가 넘치면 잘라 낸다.
    private var effectiveCategoryPage: Int {
        guard !categoryPages.isEmpty else { return 0 }
        return max(0, min(currentCategoryPage, categoryPages.count - 1))
    }

    /// 탭 줄에서 골라져 있는 칸. '최근' 이 켜져 있으면 0 이 '최근' 이고, 갈래는 한 칸씩 밀린다.
    private var selectedTabIndex: Int {
        if isOnRecentClips { return 0 }
        if isOnDrafts { return showsRecentClipsTab ? 1 : 0 }
        return effectiveCategoryPage + categoryTabOffset
    }

    private func selectTab(at index: Int) {
        guard tabKeys.indices.contains(index) else { return }
        switch tabKeys[index] {
        case Self.recentClipsKey:
            showsRecentClips = true
            showsDrafts = false
            reloadRecentClips()
        case Self.draftsKey:
            showsRecentClips = false
            showsDrafts = true
            reloadDrafts()
        default:
            showsRecentClips = false
            showsDrafts = false
            if !categoryPages.isEmpty { currentCategoryPage = index - categoryTabOffset }
        }
    }

    /// 좌우로 밀어 탭을 옮긴다. 단축어 격자와 '최근' 판이 같은 손짓을 쓴다.
    private var pageSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 40)
            .onEnded { value in
                let h = value.translation.width
                let v = value.translation.height
                guard abs(h) > abs(v) * 1.5, abs(h) > 60 else { return }
                // '최근' 의 한 줄을 밀어 지우는 손짓이면 탭을 넘기지 않는다.
                guard !isSwipingRecentRow else { return }
                let target = selectedTabIndex + (h < 0 ? 1 : -1)
                guard target >= 0, target < tabKeys.count else { return }
                KeyboardHaptics.tap()
                selectTab(at: target)
            }
    }

    // MARK: - 아이폰 듀오: 가로로 편 화면

    /// 가로로 편 듀오에서는 키보드가 화면 폭 전체(약 951pt)에 깔려 접힌 선 위에 키가 선다.
    /// 시스템이 접힌 선 띠를 알려 주면(`KeyboardFoldState`) 키보드를 선 양쪽으로 나눈다.
    /// 왼 엄지 쪽에는 최근 복사한 것, 오른 엄지 쪽에는 지금의 단축어 키보드. 선 위는 비운다.
    ///
    /// ⚠️ 앱 안(키보드 탭 · 설정 미리보기)에서는 나누지 않는다. 앱이 이미 판 하나에 담아 둔다.
    @ObservedObject private var foldState = KeyboardFoldState.shared

    private var foldAwareContent: some View {
        if let split = foldState.split, !hostKind.runsInsideApp {
            return AnyView(
                HStack(spacing: 0) {
                    KeyboardRecentClipsPanel(
                        rows: filteredRecentClips.map(KeyboardShelfRow.init(clip:)),
                        theme: theme,
                        skin: skin,
                        keyColor: keyColor,
                        keyHeight: CGFloat(buttonHeight),
                        fontSize: CGFloat(buttonFontSize),
                        isFiltering: !searchQuery.isEmpty,
                        needsFullAccess: hostKind.requiresFullAccessForPaste && !KeyboardCapability.hasFullAccess,
                        onInsert: insertRecentClip,
                        onCopy: { row in copyClipToClipboard(row.text) },
                        onDelete: deleteRecentClip,
                        onSave: { row in saveTextAsSnippet(row.text) },
                        isSwipingRow: $isSwipingRecentRow
                    )
                    .frame(width: split.leadWidth)
                    .onAppear { reloadRecentClips() }
                    // 최근 탭과 같다: 키보드를 띄운 채 새로 복사한 글도 왼쪽 판에 담긴다.
                    .task {
                        while !Task.isCancelled {
                            collectCopiedTextIntoRecents()
                            try? await Task.sleep(for: .seconds(1.5))
                        }
                    }

                    Color.clear
                        .frame(width: split.band)
                        .accessibilityHidden(true)

                    primaryContent
                        .frame(maxWidth: .infinity)
                }
            )
        }
        // 방금 복사한 글은 두 판 모두 맨 위 띠에 칩으로 세운다. 판이 내려가면 지켜보기도 멈춘다.
        return AnyView(primaryContent.task { await watchCopiedText() })
    }

    // MARK: - 자판 ↔ 단축어 판

    /// 자판으로 치고 있는가. 입력칸이 없는 자리(설정 미리보기)에서는 늘 단축어 판이다.
    private var isTyping: Bool {
        showsTypingKey && inputModeRaw == KeyboardInputMode.typing.rawValue && typingProxy != nil && hostKind != .settingsPreview
    }

    /// 판 자리에 서는 것. 자판이면 자판, 아니면 예전부터 있던 단축어 판.
    @ViewBuilder
    private var primaryContent: some View {
        if isTyping, let proxy = typingProxy {
            TypingKeyboardPanel(
                proxy: proxy,
                theme: theme,
                returnKeyName: returnKeyName,
                returnKeyType: documentState.returnKeyType,
                returnLocked: documentState.returnKeyIsLocked,
                startsSentence: documentState.startsSentence,
                composingInterrupted: documentState.composingInterrupted,
                globeOverlay: KeyboardCapability.needsInputModeSwitchKey ? AnyView(InputModeSwitchOverlay(proxy: proxy)) : nil,
                onShowSnippets: { setInputMode(.snippets) },
                shortcutPicks: { word in
                    // 한 글자로는 배운 것도 세우지 않는다(`TypedShortcut.wordMinimum`).
                    guard word.count >= TypedShortcut.wordMinimum else { return [] }
                    let learned = TypedShortcut.learnedPicks(ids: ShortcutLearning.memoIDs(for: word.lowercased()),
                                                             typed: word, memos: allMemos)
                    let named = TypedShortcut.picks(for: word, memos: allMemos, replacements: documentState.textReplacements,
                                                    words: suggestionWords)
                    // 배운 것이 먼저. 같은 글은 한 번만.
                    var seen = Set<String>()
                    return (learned + named).filter { seen.insert($0.text).inserted }.prefix(3).map { $0 }
                },
                onPickShortcut: pickTypedShortcut,
                learnedPicks: { previous in
                    // 낱말 뒤에 배운 것이 먼저. 칸이 비어 있을 때는 이 자리에 내밀 것도 선다(`ContextSuggest`).
                    // 글을 쓰는 중에는 세우지 않는다. 띄어 쓸 때마다 칩이 서면 방해만 된다.
                    let learned = previous.isEmpty ? []
                        : TypedShortcut.learnedPicks(ids: ShortcutLearning.memoIDs(for: previous), typed: "", memos: allMemos)
                    let offered = documentState.hasText ? [] : ContextSuggest.typedPicks(contextPicks, memos: allMemos)
                    var seen = Set<String>()
                    return (learned + offered).filter { seen.insert($0.text).inserted }.prefix(3).map { $0 }
                },
                textReplacement: { word in
                    guard KeyboardPrefs.autoTextReplacement.value() else { return nil }
                    return TypedShortcut.replacement(for: word, in: documentState.textReplacements)?.phrase
                },
                copiedOffer: copiedOffer,
                onPasteCopied: pasteCopiedText,
                onPickCopiedPart: { if let offer = copiedOffer { pickPartOfCopied(offer) } },
                onCloseCopied: closeCopiedOffer,
                onSaveCopied: saveCopiedOffer,
                selectedText: documentState.selectedText,
                onSaveSelection: saveTextAsSnippet,
                showsUndo: documentState.undo != nil,
                onUndo: undoLastInsertion,
                stripFold: stripFold
            )
        } else {
            // 단축어 판에서는 줄을 끼워 넣지 않고 아래 구석에 겹친다. 줄이 밀리면 다음 키를 또 잘못 누른다.
            memoModeContent
                .overlay(alignment: .bottomTrailing) {
                    if documentState.undo != nil, !isReorderMode, !templateInputState.isShowing {
                        UndoInsertionChip(label: theme.accentFg, fill: theme.accent, height: 36, action: undoLastInsertion)
                            .padding(.trailing, 12)
                            .padding(.bottom, 4)
                            .transition(.opacity)
                    }
                }
                .animation(.easeOut(duration: 0.18), value: documentState.undo)
        }
    }

    /// 자판 위 칩을 눌렀다(친 낱말은 자판이 지웠다). 단축어는 늘 넣던 길로 넣어 횟수를 센다.
    private func pickTypedShortcut(_ pick: TypedShortcut.Pick) {
        if let id = pick.memoID, let memo = allMemos.first(where: { $0.id == id }) {
            // 친 낱말은 이미 지웠다. 그 낱말로 배운다(지운 뒤의 앞 글로 배우지 않게).
            if let step = pick.step { insertStackStep(memo, step: step); return }
            if !pick.typed.isEmpty { ShortcutLearning.note(pick.typed.lowercased(), memoID: memo.id) }
            // 되돌리면 친 낱말도 돌아와야 한다. 넣기가 막혔으면(기간 지남 등) 남기지 않는다.
            documentState.replacedWord = pick.typed
            insertMemo(memo, learns: pick.typed.isEmpty)
            documentState.replacedWord = ""
        } else {
            insertWhole(pick.text, replacing: pick.typed)
        }
    }

    /// 단축어가 아닌 글을 한 번에 넣는다. 단축어처럼 되돌릴 수 있다.
    private func insertWhole(_ text: String, replacing word: String = "") {
        guard let proxy = typingProxy else { return }
        proxy.insertText(text)
        documentState.replacedWord = word
        documentState.noteInserted(text)
    }

    /// 되돌리기를 눌렀다. 넣은 글을 걷고, 그 단축어를 썼다고 센 것도 무른다.
    private func undoLastInsertion() {
        guard let undo = documentState.undo, typingProxy?.undoInsertion(undo) == true else {
            KeyboardHaptics.notify(.warning)
            return
        }
        KeyboardHaptics.tap()
        guard let memoID = undo.memoID else { return }
        ShortcutLearning.undoLast(memoID: memoID)
        ContextSuggest.undoLast(memoID: memoID)
        lastInserted = nil
        renderCache.quickRowKey = nil
        do { try MemoStore.shared.undoLastUse(of: memoID) }
        catch { print("⚠️ [KeyboardView.undoLastInsertion] 쓴 기록을 되돌리지 못함: \(error)") }
    }

    private func setInputMode(_ mode: KeyboardInputMode) {
        withAnimation(.easeOut(duration: 0.15)) { inputModeRaw = mode.rawValue }
    }

    /// 단축어 판에서 자판으로 가는 키. 이름은 지금 자판 언어로 적는다(가 · A · あ …).
    private func typingModeKey() -> some View {
        let languages = TypingPrefs.languages(from: typingLanguagesRaw)
        let current = TypingLanguage(rawValue: typingCurrentRaw).flatMap { languages.contains($0) ? $0 : nil }
            ?? languages.first ?? .en
        return Button {
            KeyboardHaptics.softTap()
            setInputMode(.typing)
        } label: {
            Image(systemName: AppSymbol.keyboard)
                .font(.system(size: controlKeyIconSize, weight: .semibold))
                .foregroundColor(theme.keycapLabel)
                .frame(width: controlKeyWidth(32), height: controlKeyHeight)
                .background(theme.keycap)
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
                .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.squish)
        .accessibilityLabel(NSLocalizedString("자판", comment: "Snippet keyboard: switch to the typing keyboard"))
        .accessibilityValue(current.nativeName)
        .accessibilityHint(NSLocalizedString("글자를 치는 자판으로 바꿉니다", comment: "Snippet keyboard: typing key hint"))
    }

    /// 검색어가 있으면 그 글이 든 것만.
    private var filteredRecentClips: [SmartClipboardHistory] {
        guard !searchQuery.isEmpty else { return recentClips }
        return recentClips.filter { $0.content.localizedStandardContains(searchQuery) }
    }

    /// '최근' 탭에 세울 것을 다시 읽는다. 앱이 모은 것과 키보드에서 담은 것이 같은 파일에 있다.
    private func reloadRecentClips() {
        let history = (try? ClipboardHistoryStore.shared.load()) ?? []
        recentClips = SmartClipboardHistory.keyboardRecents(history)
        frequentLedger = FrequentClips.load(from: AppGroup.defaults)
    }

    // MARK: - '최근' 에서 자주 넣는 글

    /// '최근' 의 한 줄을 넣었다. 같은 글을 몇 번 넣었는지 센다(`FrequentClips`).
    private func insertRecentClip(_ row: KeyboardShelfRow) {
        insertWhole(row.text)
        frequentLedger = FrequentClips.recordingUse(of: row.text, in: frequentLedger)
        FrequentClips.save(frequentLedger, to: AppGroup.defaults)
    }

    /// 지금 물을 글. 판 위에 "단축어로 저장할까요?" 를 세운다.
    private var frequentClipSuggestion: SmartClipboardHistory? {
        guard isOnRecentClips, searchQuery.isEmpty else { return nil }
        return FrequentClips.suggestion(among: recentClips, ledger: frequentLedger,
                                        savedValues: Set(allMemos.map(\.value)))
    }

    /// 물은 글에 답했다(저장했든 닫았든). 그 글로는 다시 묻지 않는다.
    private func settleFrequentClip(_ clip: SmartClipboardHistory, save: Bool) {
        KeyboardHaptics.tap()
        withAnimation(.easeOut(duration: 0.18)) {
            frequentLedger = FrequentClips.settling(clip.content, in: frequentLedger)
        }
        FrequentClips.save(frequentLedger, to: AppGroup.defaults)
        if save { saveTextAsSnippet(clip.content) }
    }

    /// '최근' 판 위의 한 줄: 자주 넣은 글을 단축어로 옮길지 묻는다. 모양은 방금 복사한 글 칩과 같은 띠다.
    private func frequentClipRow(_ clip: SmartClipboardHistory) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(NSLocalizedString("자주 넣는 글이에요. 단축어로 저장할까요?", comment: "Keyboard recent tab: banner offering to save a clip the user inserted several times as a permanent shortcut"))
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.text)
                Text(KeyboardShelfRow(clip: clip).preview.replacingOccurrences(of: "\n", with: " "))
                    .font(.body)
                    .foregroundColor(theme.textMuted)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { settleFrequentClip(clip, save: true) } label: {
                Text(NSLocalizedString("저장", comment: "Save button"))
                    .font(.body.weight(.semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .background(Capsule().fill(theme.accent))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.squish)
            Button { settleFrequentClip(clip, save: false) } label: {
                Image(systemName: AppSymbol.xmark)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(theme.textMuted)
                    .frame(width: 32, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(NSLocalizedString("닫기", comment: ""))
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .background(RoundedRectangle(cornerRadius: theme.radiusMd, style: .continuous).fill(theme.accentSoft))
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
        .transition(.opacity)
    }

    // MARK: - '임시 저장' 탭 (만들다 만 단축어)

    /// 만들다 만 단축어를 다시 읽는다. 잠근 단축어로 만들던 것은 키보드에 내보이지 않는다
    /// (키보드는 남 앞에서도 열린다. 잠근 단축어는 PIN 을 거쳐야 한다).
    private func reloadDrafts() {
        let next = SavedDraft.keyboardShelf(DraftStore.loadFromDisk())
        if next != drafts { drafts = next }
    }

    private var filteredDrafts: [SavedDraft] {
        guard !searchQuery.isEmpty else { return drafts }
        return drafts.filter {
            $0.value.localizedStandardContains(searchQuery) || $0.keyword.localizedStandardContains(searchQuery)
        }
    }

    /// '임시 저장' 의 한 줄을 지운다(왼쪽으로 밀어서). 마지막 것을 지우면 탭도 내려간다.
    private func deleteDraft(_ row: KeyboardShelfRow) {
        DraftStore.shared.remove(row.id)
        KeyboardHaptics.mediumTap()
        withAnimation(.easeOut(duration: 0.2)) {
            drafts.removeAll { $0.id == row.id }
            if drafts.isEmpty { showsDrafts = false }
        }
    }

    /// '임시 저장' 줄의 연필: 앱을 열어 그 단축어를 이어서 쓴다.
    /// 앱 안 미리보기면 앱 목록이 이 알림을 바로 받고, 진짜 키보드면 키보드가 앱을 연다
    /// (`KeyboardViewController` · `clipkeyboard://draft?id=`).
    private func resumeDraftInApp(_ id: UUID) {
        NotificationCenter.postOnMain(name: .resumeDraft, object: id.uuidString)
    }

    /// 지금 복사돼 있는 글을 '최근' 탭에 **알아서** 담는다. 저장 버튼을 누르지 않아도
    /// 복사한 것이 그대로 목록에 선다.
    ///
    /// ⚠️ **메인에서 읽지 않는다.** 저절로 도는 읽기라 `PasteboardReader` 를 지난다
    ///    (`docs/postmortem/HANG_PASTEBOARD_5_0_1.md` - 유니버설 클립보드가 켜져 있으면 옆 기기를 기다린다).
    /// ⚠️ **글자만** 읽는다(`textOnly`). 키보드는 메모리가 빠듯해서 큰 그림을 풀면 죽는다.
    /// ⚠️ 읽어도 되는 자리인지는 `KeyboardHostKind.autoCollectsClipboard` 가 정한다
    ///    (진짜 키보드는 전체 접근, 키보드 탭은 앱의 붙여넣기 관문).
    /// ⚠️ 복사 번호가 그대로면 글을 끌어오지 않는다. 번호는 App Group 에 남겨 둔다. 키보드는
    ///    뜰 때마다 새로 만들어져서, 기억이 없으면 밀어서 지운 글이 다시 뜰 때 도로 담긴다.
    private func collectCopiedTextIntoRecents() {
        guard hostKind.autoCollectsClipboard else { return }
        let lastCount = AppGroup.defaults?.object(forKey: DefaultsKey.keyboardRecentsCollectedChangeCount) as? Int
        PasteboardReader.changeCount { count in
            guard count != lastCount else { return }
            PasteboardReader.textOnly { text, readCount in
                AppGroup.defaults?.set(readCount, forKey: DefaultsKey.keyboardRecentsCollectedChangeCount)
                guard let text else { return }
                do {
                    let history = try ClipboardHistoryStore.shared.load()
                    // 이미 맨 위에 있으면 다시 쓰지 않는다(복사한 시각만 바뀌는 것을 막는다).
                    guard history.first?.content != text else { return }
                    try ClipboardHistoryStore.shared.add(content: text)
                    print("✅ [KeyboardView.collectCopiedTextIntoRecents] 복사한 글을 최근에 담음")
                } catch {
                    print("❌ [KeyboardView.collectCopiedTextIntoRecents] 담기 실패: \(error)")
                    return
                }
                reloadRecentClips()
            }
        }
    }

    // MARK: - 방금 복사한 글 칩

    /// 칩을 세울 수 있는 자리인가. 읽어도 되는 자리(`autoCollectsClipboard`)여야 하고, 넣을 입력칸이 있어야 한다.
    private var offersCopiedText: Bool {
        hostKind.autoCollectsClipboard && typingProxy != nil && KeyboardPrefs.pasteOffer.value()
    }

    /// 키보드가 떠 있는 동안 복사 번호를 가끔 본다. 키보드를 띄운 채 그 앱에서 글을 복사할 수 있다.
    private func watchCopiedText() async {
        while !Task.isCancelled {
            checkCopiedText()
            try? await Task.sleep(for: .seconds(1.5))
        }
    }

    /// 새로 복사했으면 글을 읽어 칩을 세운다. 번호가 그대로면 글은 끌어오지 않는다(`PasteboardReader.changeCount`).
    private func checkCopiedText() {
        guard offersCopiedText else {
            if copiedOffer != nil { copiedOffer = nil }
            return
        }
        PasteboardReader.changeCount { count in
            guard count != pasteOfferSeenCount else { return }
            pasteOfferSeenCount = count
            guard count != CopiedPasteOffer.consumedCount else {
                copiedOffer = nil
                return
            }
            PasteboardReader.textOnly { text, readCount in
                guard CopiedPasteOffer.shouldOffer(changeCount: readCount, text: text,
                                                   consumedCount: CopiedPasteOffer.consumedCount),
                      let text,
                      // 이미 단축어인 글은 그 키가 바로 아래에 있다(키보드 · 앱에서 단축어를 복사했을 때).
                      !allMemos.contains(where: { $0.value == text }) else {
                    copiedOffer = nil
                    return
                }
                // 분류는 앞부분만 본다. 긴 글 전체에 정규식을 돌릴 까닭이 없다.
                let sensitive = ClipboardClassificationService.shared
                    .classify(content: String(text.prefix(200))).type.isSensitive
                withAnimation(.easeOut(duration: 0.18)) {
                    copiedOffer = CopiedPasteChip(text: text,
                                                  preview: CopiedPasteOffer.preview(String(text.prefix(200)), isSensitive: sensitive),
                                                  changeCount: readCount)
                }
            }
        }
    }

    /// 칩을 눌렀다. 그대로 넣고, 이 복사 번호는 다시 세우지 않는다.
    private func pasteCopiedText() {
        guard let offer = copiedOffer else { return }
        KeyboardHaptics.tap()
        insertWhole(offer.text)
        CopiedPasteOffer.markConsumed(offer.changeCount)
        withAnimation(.easeOut(duration: 0.18)) { copiedOffer = nil }
    }

    /// X 를 눌렀다. 이 복사는 다시 세우지 않는다(새로 복사하면 다시 선다).
    private func closeCopiedOffer() {
        guard let offer = copiedOffer else { return }
        CopiedPasteOffer.markConsumed(offer.changeCount)
        withAnimation(.easeOut(duration: 0.18)) { copiedOffer = nil }
    }

    /// 칩을 길게 눌렀다. 필요한 부분만 고르는 판을 연다. 고르러 갔으니 이 복사는 다시 세우지 않는다.
    private func pickPartOfCopied(_ offer: CopiedPasteChip) {
        CopiedPasteOffer.markConsumed(offer.changeCount)
        withAnimation {
            copiedOffer = nil
            clipboardPickerText = offer.text
        }
    }

    /// 키보드가 스스로 클립보드에 썼다. 제가 복사한 글을 붙여넣으라고 다시 내밀지 않는다.
    private func noteKeyboardWroteClipboard() {
        PasteboardReader.changeCount { count in
            CopiedPasteOffer.markConsumed(count)
            pasteOfferSeenCount = count
            copiedOffer = nil
        }
    }

    private func copiedOfferRow(_ offer: CopiedPasteChip) -> some View {
        HStack {
            CopiedPasteChipView(chip: offer, fill: theme.keycap, label: theme.text,
                                muted: theme.textMuted, height: 32, action: pasteCopiedText,
                                onPickPart: { pickPartOfCopied(offer) },
                                onSave: saveCopiedOffer,
                                onClose: closeCopiedOffer)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
    }

    /// 입력칸에서 골라 둔 글을 단축어로 저장하는 칩(단축어 판). 자판의 띠에 서는 것과 같다.
    private func saveSelectionRow(_ text: String) -> some View {
        HStack {
            SaveSelectionChipView(text: text, fill: theme.keycap, label: theme.text,
                                  muted: theme.textMuted, height: 32,
                                  action: { saveTextAsSnippet(text) })
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
    }

    /// 칩의 + 를 눌렀다. 복사한 글을 넣지 않고 단축어로 저장한다. 이 복사는 다시 세우지 않는다.
    private func saveCopiedOffer() {
        guard let offer = copiedOffer else { return }
        saveTextAsSnippet(offer.text)
        CopiedPasteOffer.markConsumed(offer.changeCount)
        withAnimation(.easeOut(duration: 0.18)) { copiedOffer = nil }
    }

    /// 이 글을 단축어로 남긴다. 키보드에서는 **한 번 누르는 것이 전부다**: 임시 저장에 담고 끝낸다.
    ///
    /// 앱으로 건너가지 않는다(하던 결제 · 가입이 끊긴다). 담은 것은 '임시 저장' 탭에서 바로 넣어 쓸 수 있고,
    /// 다음에 앱을 열면 그것을 이어 만드는 화면이 선다(`pendingDraftResume`). 이름 · 카드 칸 · 잠금은 거기서 한다.
    /// 카드번호처럼 새면 곤란한 값은 암호문으로 담기고 탭에는 서지 않는다(`SavedDraft.isLocked`).
    private func saveTextAsSnippet(_ text: String) {
        guard requireFullAccess() else { return }
        guard let draft = SavedDraft.fromKeyboard(text, existing: DraftStore.loadFromDisk()) else { return }
        DraftStore.shared.save(draft)
        AppGroup.defaults?.set(draft.id.uuidString, forKey: DefaultsKey.pendingDraftResume)
        KeyboardHaptics.notify(.success)
        withAnimation(.easeOut(duration: 0.2)) {
            drafts.removeAll { $0.id == draft.id }
            // 잠근 것은 키보드 탭에 세우지 않는다(`SavedDraft.keyboardShelf`). 그래서 말도 다르게 한다.
            if !draft.isLocked { drafts.insert(draft, at: 0) }
            draftSavedToast = draft.isLocked
                ? NSLocalizedString("잠가서 담았어요. 앱에서 이어 만들 수 있어요.",
                                    comment: "Keyboard toast after tapping Save as snippet on a sensitive value such as a card number: it was stored encrypted in Drafts and is not shown on the keyboard; the user can finish making the snippet in the app")
                : NSLocalizedString("임시 저장에 담았어요. 앱에서 이어 만들 수 있어요.",
                                    comment: "Keyboard toast after tapping Save as snippet: the text was put into Drafts, and the user can finish making the snippet in the app later")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { draftSavedToast = nil }
        }
    }

    /// '최근' 의 한 줄을 지운다(왼쪽으로 밀어서).
    private func deleteRecentClip(_ clip: KeyboardShelfRow) {
        do {
            try ClipboardHistoryStore.shared.delete(id: clip.id)
        } catch {
            print("❌ [KeyboardView.deleteRecentClip] 삭제 실패: \(error)")
            KeyboardHaptics.softTap()
            return
        }
        KeyboardHaptics.mediumTap()
        withAnimation(.easeOut(duration: 0.2)) {
            recentClips.removeAll { $0.id == clip.id }
        }
    }

    /// '최근' 의 한 줄을 길게 눌러 클립보드로.
    private func copyClipToClipboard(_ text: String) {
        guard requireFullAccess() else { return }
        UIPasteboard.general.string = text
        noteKeyboardWroteClipboard()
        KeyboardHaptics.mediumTap()
        withAnimation { showCopiedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { showCopiedToast = false }
        }
    }

    // MARK: - Category Tab Row

    private var categoryTabRow: some View {
        HStack(spacing: 6) {
            categoryTabScroller
        }
        // 칩의 손가락 자리(44pt)가 위아래 여백을 이미 품고 있다. 여백을 또 더하면 줄이
        // 그만큼 두꺼워져 키보드 판 전체가 아래로 밀린다 - 넓어진 만큼 여백을 덜어 낸다.
        .padding(.vertical, max(0, 5 - (controlKeyTapTarget - controlKeyHeight) / 2))
    }

    // MARK: - 조작 키 치수

    /// 조작 키 한 칸의 높이.
    private var controlKeyHeight: CGFloat {
        KeyboardHeightBook.resolvedControlKeySize(controlKeySizeRaw)
    }

    /// 기본(28pt) 대비 몇 배인가. 폭과 글자도 같은 비율로 따라간다.
    ///
    /// ⚠️ 높이만 키우면 아이콘은 그대로라 **가운데 작은 그림에 빈 판**이 된다.
    ///    한 배율로 묶어야 키가 커진 것으로 보인다.
    private var controlKeyScale: CGFloat {
        controlKeyHeight / KeyboardHeightBook.defaultControlKeySize
    }

    /// 기본 폭을 지금 배율로 옮긴 값.
    private func controlKeyWidth(_ base: CGFloat) -> CGFloat {
        base * controlKeyScale
    }

    /// 조작 키 안의 기호 크기.
    private var controlKeyIconSize: CGFloat { 13 * controlKeyScale }

    /// 손가락이 닿는 자리. 키가 커지면 같이 커지되 44pt 아래로는 안 내려간다.
    private var controlKeyTapTarget: CGFloat { max(44, controlKeyHeight + 16) }

    // MARK: - 지구본(다음 키보드)

    /// 지구본. **카테고리 탭 밖, 늘 같은 자리에 선다.**
    ///
    /// 예전에는 `categoryTabRow` 안에 있어서 카테고리가 하나뿐인 사람에게는 줄째로
    /// 사라졌다. 다른 키보드로 건너갈 유일한 문이라(심사 요건이기도 하다) 카테고리
    /// 개수와 무관하게 세운다.
    ///
    /// 보이는 것은 SwiftUI 가 그리고, 누르는 것은 위에 덮은 투명 UIButton 이 받는다.
    /// 이유는 `InputModeSwitchOverlay` 주석 참고.
    private func globeKey(proxy: TypingInputProxy) -> some View {
        Image(systemName: AppSymbol.globe)
            .font(.system(size: controlKeyIconSize, weight: .semibold))
            .foregroundColor(theme.keycapLabel)
            .frame(width: controlKeyWidth(32), height: controlKeyHeight)
            .background(theme.keycap)
            .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
            .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
            .overlay(InputModeSwitchOverlay(proxy: proxy))
    }

    private var categoryTabScroller: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Array(tabKeys.enumerated()), id: \.offset) { index, key in
                    let isSelected = selectedTabIndex == index
                    let accent = colorForCategoryKey(key)
                    Button {
                        KeyboardHaptics.tap()
                        selectTab(at: index)
                    } label: {
                        // ⚠️ **이름만 적는다.** 처음에는 그림만 세웠는데, 사용자가 만든
                        //    카테고리는 따로 고른 그림이 없으면 전부 같은 폴더 모양이라
                        //    '업무' 와 '개인' 이 눈으로 구별되지 않았다. 그래서 이름을 붙였고,
                        //    붙여 놓고 보니 **그림은 하는 일이 없었다.** 좁은 판에서 한 칸이
                        //    넓어지는 편이 낫다. 어느 칸인지 말하는 것은 이름 하나로 족하다.
                        // ⚠️ 긴 이름은 한 줄로 자른다. 줄이 바뀌면 키보드 판 높이가 들썩인다.
                        // 이름은 본문 크기(17pt) 아래로 내려가지 않는다. 칩 높이(28pt)는 그대로다.
                        Text(labelForCategoryKey(key))
                            .font(.system(size: max(17, controlKeyIconSize), weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .foregroundColor(isSelected ? .white : theme.keycapLabel)
                            .padding(.horizontal, 10 * controlKeyScale)
                            .frame(height: controlKeyHeight)
                            .frame(maxWidth: controlKeyWidth(120))
                            // 안 눌린 칩도 제 색을 옅게 띤다. 흰 키캡이면 줄 전체가 같은 흰색이라
                            // 어느 칩이 어느 카테고리인지 색으로 이어지지 않았다. 키캡 위에 덮어
                            // 어두운 키보드에서도 같은 비율로 옅어진다.
                            .background(
                                ZStack {
                                    if isSelected {
                                        accent
                                    } else {
                                        theme.keycap
                                        accent.opacity(Self.idleCategoryTint)
                                    }
                                }
                            )
                            .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
                            // 보이는 칩은 28pt 지만 손가락 자리는 44pt 이상(HIG). 같은 줄의 지구본 ·
                            // "…" 키와 같은 규칙이다. 예전에는 칩만 빠져서 눌리는 곳이 28pt 였다.
                            .frame(minWidth: controlKeyTapTarget, minHeight: controlKeyTapTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.squish)
                    .accessibilityLabel(labelForCategoryKey(key))
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                }
            }
            .padding(.horizontal, 8)
        }
        // ⚠️ iOS 26 은 가로 스크롤 가장자리에 흐림(scroll edge effect)을 깐다. 이 줄은
        //    높이가 28pt 남짓이라 그 흐림이 **줄 전체를 덮어** 탭 글자가 뭉개져 보였다.
        .scrollEdgeEffectHidden(true, for: .all)
    }

    /// 카테고리 페이지 키에 표시할 짧은 라벨.
    private func labelForCategoryKey(_ key: String) -> String {
        if key == Self.recentClipsKey { return NSLocalizedString("최근", comment: "Recent") }
        if key == Self.draftsKey { return NSLocalizedString("임시 저장", comment: "Drafts screen title") }
        if key == "★basic" { return NSLocalizedString("기본", comment: "Category tab: default/basic") }
        if key == "★all" { return NSLocalizedString("전체", comment: "Category tab: all") }
        if key == "★favorites" { return NSLocalizedString("즐겨찾기", comment: "Category tab: favorites") }
        if key.hasPrefix(Self.builtInPrefix) {
            return builtInDisplayName(String(key.dropFirst(Self.builtInPrefix.count)))
        }
        return key
    }

    // MARK: - Recent Section

    /// 최근 1주 사용한 메모 5개 - 헤더 없이 가로 스크롤 미니 카드만 (공간 절약)
    private var recentSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 5) {
                Image(systemName: AppSymbol.clockArrowCirclepath)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(theme.textFaint)
                    .accessibilityHidden(true)
                ForEach(quickRowItems, id: \.memo.id) { item in
                    recentChip(item.memo, reason: item.reason)
                }
            }
            .padding(.horizontal, 12)
        }
        // 카테고리 탭 줄과 같은 이유(가장자리 흐림이 낮은 줄을 통째로 덮는다).
        .scrollEdgeEffectHidden(true, for: .all)
        .padding(.vertical, 2)
    }

    private func recentChip(_ memo: Memo, reason: QuickRowPlanner.Reason = .recent) -> some View {
        Button {
            // 이 칸에 맞는 것이 스택의 한 단계면 그 단계만 넣는다(통째로 누르면 모든 단계가 한 칸에 들어간다).
            if reason == .fits, let step = renderCache.contextSteps[memo.id] {
                insertStackStep(memo, step: step)
            } else {
                memoButtonAction(for: memo)
            }
        } label: {
            HStack(spacing: 5) {
                // 지금 쓸 차례·많이 쓴 것은 **왜 여기 섰는지**를 아이콘이 말한다.
                // 최근 것은 예전처럼 카테고리 아이콘 그대로.
                switch reason {
                case .fits:
                    Image(systemName: AppSymbol.textCursor)
                        .font(.caption2)
                        .foregroundColor(theme.accent)
                case .due:
                    Image(systemName: AppSymbol.calendarBadgeClock)
                        .font(.caption2)
                        .foregroundColor(theme.accent)
                case .anchor:
                    Image(systemName: AppSymbol.pinFill)
                        .font(.caption2)
                        .foregroundColor(theme.accent)
                case .frequent:
                    Image(systemName: AppSymbol.starCircleFill)
                        .font(.caption2)
                        .foregroundColor(theme.accent)
                case .recent:
                    Image(systemName: categoryIconFor(memo))
                        .font(.caption2)
                        .foregroundColor(categoryColorFor(memo) ?? theme.textMuted)
                }
                Text(memo.title.templateAwareAttributed(accent: theme.accent,
                                                        accentSoft: theme.accentSoft,
                                                        font: .body.weight(.medium)))
                    .font(.body.weight(.medium))
                    .foregroundColor(theme.text)
                    .lineLimit(1)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(theme.keycap)
            .clipShape(Capsule())
            .overlay(
                // 카테고리색 테두리 - 구분 표시 ON일 때만 (기본은 테두리 없이).
                Capsule()
                    .stroke(((visualCuesVisible ? categoryColorFor(memo) : nil) ?? .clear).opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.squish)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityLabel(quickRowAccessibilityLabel(memo, reason: reason))
        .accessibilityHint(memoAccessibilityHint(for: memo))
    }

    private func quickRowAccessibilityLabel(_ memo: Memo, reason: QuickRowPlanner.Reason) -> String {
        switch reason {
        case .fits:
            return String(format: NSLocalizedString("이 칸에 맞음: %@", comment: "Keyboard quick row chip label: shortcut whose kind matches what the text field asks for (card number, email, address)"), memo.title)
        case .due:
            return String(format: NSLocalizedString("지금 쓸 차례: %@", comment: "Keyboard quick row chip label: shortcut usually used around this time"), memo.title)
        case .anchor:
            return String(format: NSLocalizedString("늘 이 자리: %@", comment: "Keyboard quick row chip label: shortcut pinned to the quick row because it is asked for without warning (bank account, student ID)"), memo.title)
        case .frequent:
            return String(format: NSLocalizedString("자주 씀: %@", comment: "Keyboard quick row chip label: frequently used shortcut"), memo.title)
        case .recent:
            return String(format: NSLocalizedString("최근: %@", comment: "Recent memo chip label"), memo.title)
        }
    }

    // MARK: - Memo Button

    /// 기간이 지난 것은 흐리게. 자리는 그대로 둔다(말없이 사라지면 잃어버린 줄 안다).
    private func memoButton(for memo: Memo, useTemplate: Bool = false) -> some View {
        memoButtonFace(for: memo, useTemplate: useTemplate)
            .opacity(memo.isExpired ? 0.4 : 1)
    }

    @ViewBuilder
    private func memoButtonFace(for memo: Memo, useTemplate: Bool) -> some View {
        // 카테고리 색 틴트는 카테고리 정체성이라 구분 표시 토글과 무관하다. 다만 키 색을 직접 골랐으면 입히지 않는다(`keyTint`).
        let catColor = keyTint(for: memo)
        let isImageMemo = (memo.contentType == .image || memo.contentType == .mixed)
        let imageFileName = memo.imageFileNames.first ?? memo.imageFileName ?? ""
        let bypass = false

        if isImageMemo && !imageFileName.isEmpty && !memo.isStack {
            // 이미지 메모(콤보 아님): 전체 배경으로 이미지 표시.
            // 이미지+여러 값(콤보)이면 아래 분할 버튼으로 값을 넣게 하고, 이미지는 롱프레스로 복사.
            Button {
                memoButtonAction(for: memo)
            } label: {
                ImageMemoButton(
                    title: memo.title,
                    fileName: imageFileName,
                    buttonHeight: buttonHeight,
                    buttonFontSize: buttonFontSize
                )
            }
            .buttonStyle(KeycapButtonStyle(skin: skin, cornerRadius: keycapRadius, skirtColor: keycapSkirtColor))
            .modifier(MemoPeekOnLongPress(memo: memo, enabled: !hostKind.longPressCopies, onPeek: showPeek))
            .accessibilityLabel(memoAccessibilityLabel(for: memo))
            .accessibilityHint(memoAccessibilityHint(for: memo))
        } else if memo.isStack {
            // 여러 값(콤보) - 2/3 분할: 왼쪽 현재 값 삽입, 오른쪽 → 다음 값.
            //
            // ⚠️ **잠긴 콤보도 여기로 온다.** 예전에는 `&& !memo.isSecure` 로 빼 두었는데,
            //    그러면 잠긴 콤보는 아래 통짜 키로 떨어져 **1번 값만** 나가고 2번부터는
            //    키보드에서 꺼낼 길이 아예 없었다(사용자 요청: "잠금 푼 뒤에 고를 수가 없다").
            //    고르는 일에는 값이 필요 없다 - 값이 나가는 왼쪽만 인증을 받으면 된다.
            // 이름은 좌·우 단추가 따로 단다(`stackSplitButton`). 바깥에 달면 두 단추가 같은 이름이 된다.
            stackSplitButton(for: memo, catColor: catColor)
                .modifier(MemoPeekOnLongPress(memo: memo, enabled: !hostKind.longPressCopies, onPeek: showPeek))
        } else {
            Button {
                memoButtonAction(for: memo, bypassTemplate: bypass)
            } label: {
                memoButtonLabel(for: memo, catColor: catColor, useTemplate: useTemplate)
            }
            .buttonStyle(KeycapButtonStyle(skin: skin, cornerRadius: keycapRadius, skirtColor: keycapSkirtColor))
            .modifier(MemoPeekOnLongPress(memo: memo, enabled: !hostKind.longPressCopies, onPeek: showPeek))
            .accessibilityLabel(memoAccessibilityLabel(for: memo))
            .accessibilityHint(memoAccessibilityHint(for: memo))
        }
    }

    // MARK: - Combo Split Button (여러 값: 왼쪽 현재 값 삽입 / 오른쪽 → 다음 값)

    /// 지금 껍데기가 깨지고 있는 키. nil 이면 아무 데서도 안 벌어진다.
    ///
    /// ⚠️ 앱 안(`hostKind.runsInsideApp`)에서만 값이 들어간다. 익스텐션에서는 이 값이
    ///    영원히 nil 이라 연출이 그려지지 않는다.

    /// 지금 크게 들여다보고 있는 단축어(길게 누르기). nil 이면 판이 닫혀 있다.
    @State private var peekMemo: Memo?
    /// 보안 단축어를 길게 눌러 복사하려 했을 때의 안내.
    @State private var showSecureCopyBlockedToast = false

    /// 길게 눌렀다 - 값을 크게 펼친다.
    ///
    /// ⚠️ 뒤이어 들어올 탭을 막아 둔다. 값을 보려고 눌렀는데 글까지 입력되면
    ///    지우는 일이 하나 더 생긴다(`memoButtonAction` 이 이 표식을 본다).
    private func showPeek(_ memo: Memo) {
        suppressTapAfterLongPress = memo.id
        KeyboardHaptics.mediumTap()
        withAnimation(.easeOut(duration: 0.16)) { peekMemo = memo }
    }

    /// 콤보(여러 값) 메모의 현재 선택 값 인덱스 - 메모별로 기억.
    @State private var stackValueIndex: [UUID: Int] = [:]
    /// 방금 넣은 것. 다음 단계 · 넣던 순서를 여기서 잇는다(`ContextSuggest`).
    @State private var lastInserted: ContextSuggest.Last?
    /// → 누를 때마다 증가 - 값을 잠깐 보여줬다 사라지는 디졸브를 트리거한다.
    @State private var stackFlash: [UUID: Int] = [:]
    /// 지금 눌려 있는 콤보 키. 좌·우 어느 쪽을 눌러도 **키캡 하나**가 통째로 내려앉는다.
    /// (동시에 두 키를 누를 수는 없으므로 단일 값으로 충분)
    @State private var pressedStackId: UUID?

    private func stackSplitButton(for memo: Memo, catColor: Color?) -> some View {
        let values = memo.stackValues.isEmpty ? [memo.value] : memo.stackValues
        let idx = min(max(stackValueIndex[memo.id] ?? 0, 0), values.count - 1)
        let current = values[idx]
        // → 를 눌렀을 때 스쳐 보일 글.
        //
        // **이름을 지은 칸은 이름을 보여 준다.** 값이 스쳐 지나가는 것만으로는 지금 몇 번째
        // 무엇인지 알 수 없었다(튜토리얼이 "서로 다른 값 두 개가 들어갔죠?" 를 굳이 짚어
        // 주던 이유다). 이름이 있으면 그 한 줄이 그 설명을 대신한다.
        //
        // ⚠️ 이름을 **안 지은** 칸은 예전 그대로 값을 보여 준다. 옛 콤보를 쓰던 사람의
        //    키보드가 업데이트만으로 "1단계" 같은 낯선 말로 바뀌면 안 된다.
        let namedKey = memo.stackItems.indices.contains(idx)
            ? memo.stackItems[idx].key.trimmingCharacters(in: .whitespacesAndNewlines)
            : ""
        let flashText = namedKey.isEmpty ? current : namedKey
        // 좌·우 어느 쪽을 눌러도 **키캡 하나**가 통째로 내려앉는다.
        let pressedBinding = Binding<Bool>(
            get: { pressedStackId == memo.id },
            set: { pressedStackId = $0 ? memo.id : nil }
        )
        // 튜토리얼이 이 키의 어느 쪽을 가리키고 있는가(가리키는 키일 때만).
        let guided: StackKeyPart? = memo.id == highlightedMemoId ? highlightedStackPart : nil

        return HStack(spacing: 0) {
            // 왼쪽 2/3 - 평소엔 키(제목), → 누르면 현재 값이 디졸브로 잠깐 보였다 사라진다(iOS와 동일).
            Button {
                if memo.isSecure {
                    // 값이 나가는 쪽만 인증을 받는다. 고른 자리(idx)를 인증 너머로 들고 간다.
                    authenticateAndInsert(memo: memo, stackIndex: idx)
                } else {
                    insertStackValue(memo: memo, value: current)
                }
            } label: {
                StackKeyValueLabel(
                    title: memo.title,
                    // ⚠️ 잠긴 스택에서는 아무것도 넘기지 않는다. 이 라벨은 → 를 누를 때마다
                    //    잠깐 비추는데(디졸브), 잠가 둔 것이 화면에 비치면 잠근 뜻이 사라진다.
                    //    (게다가 잠긴 값은 암호문이라 비쳐도 읽을 것이 없다.)
                    //    이름만 비추는 길도 있지만, 잠근 것을 무엇까지 보여 줄지는 따로
                    //    정할 일이라 여기서는 예전 그대로 아무것도 안 비춘다.
                    value: memo.isSecure ? "" : flashText,
                    masked: memo.isSecure,
                    fontSize: buttonFontSize,
                    titleColor: theme.text,
                    valueColor: theme.textMuted,
                    accent: theme.accent,
                    accentSoft: theme.accentSoft,
                    flashToken: stackFlash[memo.id] ?? 0
                )
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 8)
                .frame(height: buttonHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(KeycapPressReporter(pressed: pressedBinding))
            .accessibilityLabel(memoAccessibilityLabel(for: memo))
            .accessibilityHint(memo.isSecure
                ? NSLocalizedString("오른쪽 화살표로 값을 고르고, 왼쪽을 누르면 PIN 인증 후 넣어요", comment: "Secure combo split button hint")
                : NSLocalizedString("왼쪽을 누르면 현재 값을, 오른쪽 화살표로 다음 값을 넣어요", comment: "Combo split button hint"))

            // 두 키 사이의 '틈'이 아니라 하나의 캡에 파인 '홈'으로 읽히도록 옅게.
            Rectangle()
                .fill(theme.divider.opacity(0.6))
                .frame(width: 1, height: buttonHeight * 0.42)

            // 오른쪽 1/3 - 다음 값으로 전환(값이 잠깐 보였다 사라짐).
            Button {
                advanceStackValue(memo: memo, count: values.count)
            } label: {
                VStack(spacing: 1) {
                    Image(systemName: "arrow.forward")
                        .font(.system(size: buttonFontSize * 0.9, weight: .semibold))
                    Text("\(idx + 1)/\(values.count)")
                        .font(.system(size: buttonFontSize * 0.6, weight: .medium))
                }
                // 가리키는 중에는 흐린 회색이 아니라 **강조색**으로 선다.
                // 물결만으로는 자리가 좁아 눈에 안 걸린다(실측).
                .foregroundColor(guided == .next ? theme.accent : theme.textMuted)
                .frame(width: stackNextWidth)
                .frame(height: buttonHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(KeycapPressReporter(pressed: pressedBinding))
            // 화살표와 '2/3' 만 보이는 단추. 무엇을 하는지와 몇 번째인지를 말로 준다.
            .accessibilityLabel(String(format: NSLocalizedString("%@ 다음 값", comment: "Combo key: switch to the next value, %@ is the snippet title"), memo.title))
            .accessibilityValue(String(idx + 1) + "/" + String(values.count))
            .accessibilityInputLabels([
                Text(String(format: NSLocalizedString("%@ 다음 값", comment: "Combo key: switch to the next value, %@ is the snippet title"), memo.title)),
                Text(NSLocalizedString("다음 값", comment: "Voice Control name: next value of a combo key"))
            ])
        }
        .background(
            keycapShape
                .foregroundColor(keyColor)
                .overlay(
                    Group {
                        if let catColor {
                            keycapShape
                                .fill(catColor.opacity(theme.isDark ? 0.22 : 0.14))
                        }
                    }
                )
                .overlay(keycapSheen)
                .shadow(color: Color.black.opacity(skin.shadowOpacity), radius: 2, y: 1)
        )
        // 점선 테두리(콤보 구분) - "메모 구분 표시" 설정이 켜졌을 때만(iOS와 동일하게 기본 심플).
        .overlay(
            keycapShape
                .strokeBorder(visualCuesVisible ? Color.orange : .clear,
                              style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
        )
        .clipShape(keycapShape)
        // ⚠️ 물결은 **`clipShape` 뒤에** 얹는다. 좌·우 버튼에 직접 달았더니 키캡 윤곽에
        //    통째로 잘려 나가, 번져 나가야 할 물결이 잘린 조각으로 보였다. 물결은
        //    키 밖으로 나가는 것이 전부라 안쪽으로 가두면 뜻이 사라진다.
        //    (자리는 좌·우 버튼과 똑같이 잡는다 - 오른쪽 폭 + 홈 1pt)
        .overlay {
            if guided == .value {
                KeyRipple(shape: RoundedRectangle(cornerRadius: 8, style: .continuous),
                          color: theme.accent, reach: 7)
                    .padding(.trailing, stackNextWidth + 1)
            }
        }
        .overlay(alignment: .trailing) {
            if guided == .next {
                KeyRipple(shape: RoundedRectangle(cornerRadius: 8, style: .continuous),
                          color: theme.accent, reach: 7)
                    .frame(width: stackNextWidth)
            }
        }
        // 통짜 키캡 - 좌·우 어디를 눌러도 한 덩어리로 내려앉는다.
        .modifier(KeycapSurface(skin: skin,
                                cornerRadius: keycapRadius,
                                skirtColor: keycapSkirtColor,
                                pressed: pressedStackId == memo.id,
                                enabled: keycapPressEnabled))
        // 내려앉는 것과 따로, 말랑하게 줄었다 튕긴다. 두께가 없는 스킨도 이건 받는다.
        .squishPress(pressedStackId == memo.id)
    }

    /// 콤보 키 오른쪽(다음 값) 칸의 폭. 버튼과 그 위의 물결이 **같은 값**을 봐야
    /// 가리키는 자리가 어긋나지 않는다.
    private var stackNextWidth: CGFloat {
        max(46, buttonHeight)
    }

    private func insertStackValue(memo: Memo, value: String, step: Int? = nil) {
        if refuseIfExpired(memo) { return }
        noteInserted(memo, step: step ?? stackValueIndex[memo.id] ?? 0)
        if isSearching {
            withAnimation(.easeOut(duration: 0.18)) {
                hangul.reset()
                searchQuery = ""
                isSearching = false
            }
        }
        NotificationCenter.postOnMain(
            name: NSNotification.Name(rawValue: "addTextEntry"),
            object: value,
            userInfo: ["memoId": memo.id, "skipCombo": true]
        )
    }

    private func advanceStackValue(memo: Memo, count: Int) {
        guard count > 0 else { return }
        KeyboardHaptics.softTap()
        let cur = stackValueIndex[memo.id] ?? 0
        stackValueIndex[memo.id] = (cur + 1) % count
        // 값을 잠깐 보여줬다 사라지게(디졸브) 트리거.
        stackFlash[memo.id] = (stackFlash[memo.id] ?? 0) + 1
        // ⚠️ 여기서는 **글이 하나도 안 들어간다** - 값만 바뀐다. 그래서 `.memoUsed` 가
        //    나가지 않고, 튜토리얼은 이 걸음을 지났는지 알 길이 없었다. 따로 알린다.
        NotificationCenter.postOnMain(name: .stackValueAdvanced, object: nil,
                                        userInfo: ["memoId": memo.id])
    }

    private func memoAccessibilityLabel(for memo: Memo) -> String {
        var parts: [String] = [memo.title]
        if memo.isSecure { parts.append(NSLocalizedString("보안 단축어", comment: "VoiceOver: secure memo badge")) }
        if memo.isTemplate { parts.append(NSLocalizedString("템플릿", comment: "VoiceOver: template badge")) }
        if memo.isStack { parts.append(NSLocalizedString("스택", comment: "VoiceOver: combo badge")) }
        if memo.isExpired { parts.append(NSLocalizedString("기간 지남", comment: "Badge: the snippet's expiry date has passed, such as an expired gift coupon")) }
        if memo.isVideo {
            parts.append(NSLocalizedString("동영상 단축어", comment: "VoiceOver: video memo"))
        } else if memo.contentType == .image || memo.contentType == .mixed {
            parts.append(NSLocalizedString("이미지 단축어", comment: "VoiceOver: image memo"))
        } else if !memo.isSecure, !memo.value.isEmpty {
            // ⚠️ 잠긴 단축어의 값은 읽어 주지 않는다. 저장된 것이 암호문("smenc1:...")이라
            //    보이스오버가 base64 를 40글자 읽는 꼴이었고, 잠근 것을 소리로 흘리는 길이기도
            //    했다. 화면에 안 보여 주기로 한 것은 소리로도 안 나가야 한다.
            let preview = String(memo.value.strippingTemplateBraces.prefix(40))
            parts.append(preview)
        }
        return parts.joined(separator: ", ")
    }

    private func memoAccessibilityHint(for memo: Memo) -> String {
        if memo.isTemplate {
            return NSLocalizedString("탭하면 빈칸을 채워 붙여넣습니다", comment: "Template memo button hint")
        } else if memo.isStack {
            return NSLocalizedString("탭하면 여러 값이 순서대로 입력됩니다", comment: "Combo memo button hint")
        } else if memo.isSecure {
            return NSLocalizedString("탭하면 PIN 인증 후 붙여넣기합니다", comment: "Secure memo button hint")
        } else {
            return NSLocalizedString("탭하면 클립보드에 복사됩니다", comment: "Clipboard item copy hint")
        }
    }

    /// attachedTemplateId가 있는 메모용 분할 버튼 - 왼쪽: 메모값만 입력, 오른쪽: 템플릿 포함 입력
    /// 키보드에서 메모 길게 누르면 떠오르는 미리보기 - Mail 스타일
    private func memoButtonAction(for memo: Memo, bypassTemplate: Bool = false) {
        // 길게 눌러 복사한 직후에 들어온 탭은 무시한다
        // 복사만 하려 했는데 글까지 입력되면 지우는 일이 하나 더 생긴다.
        if suppressTapAfterLongPress == memo.id {
            suppressTapAfterLongPress = nil
            return
        }
        // 쓰면 지우기를 다 썼다. 넣을 줄이 없다(빈 글을 넣고 횟수만 오르면 안 된다). 앱에서 되살린다.
        if memo.isUsedUp {
            KeyboardHaptics.notify(.warning)
            return
        }
        if refuseIfExpired(memo) { return }

        // ⚠️ 여기서 햅틱을 울리지 않는다. 각 종착지가 자기 피드백을 갖고 있어서
        //    여기서도 울리면 한 번 눌렀는데 "또깍-또깍" 두 번 난다.
        //    (일반 삽입 → stamp / 이미지 → 복사 완료 / 보안 → 인증 UI)

        if isSearching {
            withAnimation(.easeOut(duration: 0.18)) {
                hangul.reset()
                searchQuery = ""
                isSearching = false
            }
        }

        let proceed = {
            if memo.contentType == .image || memo.contentType == .mixed {
                // 글도 담은 그림(티켓 · 기프티콘)은 글을 바로 넣고, 그림은 붙여넣을 수 있게 얹는다.
                // 그림만 얹으면 "한 번 누르면 채운 칸이 모두 들어가요" 라는 담는 화면의 말과 다르다.
                let entersText = memo.entersTextWithImage
                if entersText { insertMemo(memo, bypassTemplate: bypassTemplate) }
                copyImageToClipboard(memo: memo, textEntered: entersText)
                return
            }
            if memo.isSecure {
                authenticateAndInsert(memo: memo, bypassTemplate: bypassTemplate)
                return
            }
            insertMemo(memo, bypassTemplate: bypassTemplate)
        }

        proceed()
    }

    /// - Parameter learns: 커서 앞 낱말과 이 단축어의 짝을 배운다(`ShortcutLearning`). 잠근 단축어는 배우지 않는다.
    private func insertMemo(_ memo: Memo, bypassTemplate: Bool = false, learns: Bool = true) {
        if refuseIfExpired(memo) { return }
        // 동영상이 값이다. 글을 넣지 않고 클립보드에 얹는다(본문이 비어 있다).
        // 여기서 가르는 이유: 잠근 단축어의 PIN 뒤 · 자판 위 칩 · 탭이 모두 이 문을 지난다.
        if memo.isVideo {
            copyVideoToClipboard(memo: memo)
            return
        }
        guard !memo.isUsedUp else { KeyboardHaptics.notify(.warning); return }   // 다 쓴 쓰면 지우기
        if learns, !memo.isSecure, let key = ShortcutLearning.key(before: typingProxy?.typingContextBefore) {
            ShortcutLearning.note(key, memoID: memo.id)
        }
        noteInserted(memo, step: nil)
        // 보안 메모면 복호화한 값을 넣는다(PIN 인증 후 호출됨). 키 미동기화로 복호화 불가면 중단.
        let valueToInsert: String
        if SecureMemoCrypto.isEncrypted(memo.value) {
            guard let decrypted = SecureMemoCrypto.decrypt(memo.value) else {
                print("🔒 [insertMemo] 보안 키 미동기화 - 복호화 불가, 삽입 중단")
                return
            }
            valueToInsert = memo.textToUse(plain: decrypted)
        } else {
            // 쓰면 지우기면 윗줄 하나만. 지우는 일은 쓴 횟수를 올리는 곳이 한다(`MemoStore.incrementClipCount`).
            valueToInsert = memo.textToUse()
        }
        let userInfo: [String: Any] = ["memoId": memo.id]
        NotificationCenter.postOnMain(
            name: NSNotification.Name(rawValue: "addTextEntry"),
            object: valueToInsert,
            userInfo: userInfo
        )
    }

    /// - Parameter comboIndex: 잠긴 콤보에서 고른 단계. nil 이면 본체 값을 넣는다.
    private func authenticateAndInsert(memo: Memo, bypassTemplate: Bool = false, stackIndex: Int? = nil) {
        let storedHash = AppGroup.defaults?.string(forKey: DefaultsKey.keyboardSecurePinHash) ?? ""
        guard !storedHash.isEmpty else {
            KeyboardHaptics.notify(.warning)
            withAnimation { showPinNotSetToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                withAnimation { showPinNotSetToast = false }
            }
            return
        }
        pendingSecureMemo = memo
        pendingBypassTemplate = bypassTemplate
        pendingSecureStackIndex = stackIndex
        enteredPIN = ""
        pinEntryWrong = false
        showPINEntry = true
    }

    /// 잠긴 콤보의 한 단계를 복호화해서 넣는다. 키가 아직 안 내려왔으면 넣지 않는다
    /// (암호문을 그대로 흘리면 상대에게 "smenc1:..." 이 붙여넣어진다).
    private func insertSecureStackValue(memo: Memo, index: Int) {
        let raw = memo.stackValues.indices.contains(index) ? memo.stackValues[index] : memo.value
        guard !raw.isEmpty else { return }
        let value: String
        if SecureMemoCrypto.isEncrypted(raw) {
            guard let decrypted = SecureMemoCrypto.decrypt(raw) else {
                print("🔒 [insertSecureComboValue] 보안 키 미동기화 - 복호화 불가, 삽입 중단")
                return
            }
            value = decrypted
        } else {
            value = raw
        }
        insertStackValue(memo: memo, value: value, step: index)
    }

    private func verifyPIN() {
        let digest = SHA256.hash(data: Data(enteredPIN.utf8))
        let hash = digest.compactMap { String(format: "%02x", $0) }.joined()
        let storedHash = AppGroup.defaults?.string(forKey: DefaultsKey.keyboardSecurePinHash) ?? ""
        if hash == storedHash {
            showPINEntry = false
            if let memo = pendingSecureMemo {
                if let index = pendingSecureStackIndex {
                    insertSecureStackValue(memo: memo, index: index)
                } else {
                    insertMemo(memo, bypassTemplate: pendingBypassTemplate)
                }
            }
            pendingSecureMemo = nil
            pendingSecureStackIndex = nil
            enteredPIN = ""
            pinEntryWrong = false
            pendingBypassTemplate = false
        } else {
            KeyboardHaptics.notify(.error)
            enteredPIN = ""
            pinEntryWrong = true
        }
    }

    /// 이미지 단축어를 클립보드에 얹는다.
    ///
    /// ⚠️ **`UIImage` 를 거치지 않는다.** 예전에는 `loadImage()` 로 원본을 통째로 펼친 뒤
    ///    `UIPasteboard.general.image = image` 로 넘겼다. 그러면 펼친 것(3000x2000 이면 24MB)과
    ///    다시 인코딩한 것이 동시에 잡히는데, **키보드 익스텐션의 메모리 한도는 그걸 못 견딘다.**
    ///    한도를 넘으면 iOS 가 익스텐션을 조용히 죽인다 - 사용자 눈에는 에러도 없이
    ///    "눌렀는데 아무 일도 안 일어남" 으로만 보인다(사용자 신고: "앱에서는 복사되는데
    ///    키보드에서는 안 된다"). 앱에서만 되던 이유가 이것이다. 앱에는 그 한도가 없다.
    ///
    ///    파일 바이트를 그대로 건네면 펼치는 일도 인코딩도 없다.
    ///    자세한 것은 `docs/postmortem/KEYBOARD_IMAGE_MEMORY.md`.
    /// - Parameter textEntered: 글은 방금 입력창에 넣었는가. 그러면 그림만 얹는다(붙여넣을 때 글이 두 번 들어가지 않게).
    private func copyImageToClipboard(memo: Memo, textEntered: Bool = false) {
        guard requireFullAccess() else { return }
        let fileName = memo.imageFileNames.first ?? memo.imageFileName ?? ""
        guard !fileName.isEmpty,
              let data = ImageStore.data(fileName: fileName) else {
            print("⚠️ [KeyboardView] 이미지 로드 실패: \(memo.title)")
            return
        }
        // 길게 눌러 복사만 할 때는 글도 **한 항목에 함께** 얹는다(앱의 `finalizeCopy` 와 같다).
        // 받는 앱이 받을 수 있는 쪽을 가져간다.
        // 잠근 글과 빈칸이 남은 틀은 얹지 않는다. 여기는 인증도 빈칸 채우기도 거치지 않는다.
        var item: [String: Any] = [ImageStore.pasteboardType(fileName: fileName): data]
        if memo.entersTextWithImage, !textEntered {
            item[UTType.utf8PlainText.identifier] = memo.value
        }
        UIPasteboard.general.items = [item]
        noteKeyboardWroteClipboard()
        KeyboardHaptics.notify(.success)
        print("✅ [KeyboardView] 이미지 클립보드 복사 완료: \(memo.title) (\(data.count) bytes)")

        // 앱 무대에서는 복사에서 끝내지 않는다 - 입력창이 우리 것이라 붙여넣은 모습까지
        // 보여줄 수 있다. 익스텐션에서는 남의 텍스트 필드라 넣을 길이 없어 복사가 끝이다.
        if hostKind.insertsImageIntoOwnField {
            NotificationCenter.postOnMain(
                name: .addImageEntry,
                object: fileName,
                // 글을 넣을 때 이미 쓴 것으로 셌다
                userInfo: textEntered ? [:] : ["memoId": memo.id]
            )
        }

        withAnimation { showImageCopiedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { showImageCopiedToast = false }
        }
    }

    /// 동영상 단축어를 클립보드에 얹는다.
    ///
    /// ⚠️ 크기를 먼저 본다(`VideoStore.keyboardCopyLimit`). 큰 동영상을 키보드에서 통째로
    ///    올리면 iOS 가 키보드를 말없이 죽인다. 넘치면 얹지 않고 "앱에서 복사해 주세요" 라고 말한다.
    /// ⚠️ 파일이 없을 수 있다. 동영상은 iCloud 로 옮겨지지 않아서, 다른 기기에서 만든 단축어는
    ///    이름만 오고 파일은 안 온다. 그때도 말없이 끝내지 않는다.
    private func copyVideoToClipboard(memo: Memo) {
        guard requireFullAccess() else { return }
        let result = VideoStore.copyToPasteboard(fileName: memo.videoFileName ?? "",
                                                 limit: VideoStore.keyboardCopyLimit)
        if result == .copied {
            noteKeyboardWroteClipboard()
            KeyboardHaptics.notify(.success)
            print("✅ [KeyboardView.copyVideoToClipboard] 동영상 복사 완료: \(memo.title)")
            showVideoNotice(NSLocalizedString("동영상 복사됨 · 붙여넣기 하세요", comment: "Video copied toast"))
        } else {
            KeyboardHaptics.notify(.warning)
            print("⚠️ [KeyboardView.copyVideoToClipboard] 복사 못 함(\(result)): \(memo.title)")
            showVideoNotice(VideoStore.message(for: result) ?? "")
        }
    }

    /// 기간이 지난 단축어(기프티콘)면 넣지 않고 그렇다고 말한다. 지우는 일은 앱이 묻는다.
    private func refuseIfExpired(_ memo: Memo) -> Bool {
        guard memo.isExpired else { return false }
        KeyboardHaptics.notify(.warning)
        showVideoNotice(NSLocalizedString("기간이 지나서 쓸 수 없어요", comment: "Notice when tapping a snippet whose expiry date has passed, such as an expired gift coupon"))
        return true
    }

    private func showVideoNotice(_ message: String) {
        guard !message.isEmpty else { return }
        withAnimation { videoNotice = message }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            withAnimation { if videoNotice == message { videoNotice = nil } }
        }
    }

    /// 클립보드를 만지기 전에 반드시 통과해야 하는 관문.
    ///
    /// 전체 접근이 꺼져 있으면 `UIPasteboard` 접근을 iOS가 막는데 **에러도 예외도 없다.**
    /// 확인 없이 호출하면 사용자에게는 "눌렀는데 아무 일도 안 일어남"으로만 보인다.
    /// - Returns: 진행해도 되면 true. false면 이미 안내 토스트를 띄웠다.
    private func requireFullAccess() -> Bool {
        guard KeyboardCapability.hasFullAccess else {
            print("⚠️ [KeyboardView] 전체 접근 꺼짐 - 클립보드 동작 차단")
            showFullAccessNotice()
            return false
        }
        return true
    }

    // MARK: - 앱 안에서의 복사(길게 누르기)

    /// 길게 누르면 클립보드로 - **앱 안에서만.**
    ///
    /// 익스텐션에서는 같은 길게 누르기가 값을 크게 펼친다(`KeyboardMemoPeek`). 앱 무대에서는
    /// 목록으로 건너가면 값을 볼 수 있으므로, 여기서는 바로 복사한다.
    /// **고치는 일은 목록 화면에서** 한다. 무대는 써 보는 자리다.
    private struct InAppLongPressCopy: ViewModifier {
        let enabled: Bool
        let onCopy: () -> Void
        @Binding var suppressed: UUID?
        let memoId: UUID

        func body(content: Content) -> some View {
            if enabled {
                content
                    .onLongPressGesture(minimumDuration: 0.45) {
                        suppressed = memoId
                        onCopy()
                    }
                    // 길게 누르기를 모르는 사람도, 손이 불편한 사람도 쓸 수 있게.
                    .accessibilityAction(named: Text(NSLocalizedString("클립보드에 복사", comment: "Accessibility action: copy"))) {
                        onCopy()
                    }
            } else {
                content
            }
        }
    }

    // MARK: - 고친 자리 제안

    /// "매번 여기만 바꾸시네요" 한 줄. 누르면 그 자리에서 바꿔 준다.
    ///
    /// ⚠️ 단축어당 한 번만 뜬다(`EditPattern.markAsked` 는 띄우는 쪽에서 이미 찍었다).
    ///    되풀이하면 그때부터 광고로 읽힌다.
    /// ⚠️ 거절은 **거절로 남긴다.** 닫기만 하고 잊으면 다음에 또 물어보게 된다.
    @ViewBuilder
    private func editSuggestionBar(_ suggestion: (memoId: UUID, kind: EditPattern.Suggestion)) -> some View {
        HStack(spacing: 10) {
            Image(systemName: AppSymbol.textCursor)
                .font(.footnote.weight(.semibold))
                .foregroundColor(.white.opacity(0.85))

            Text(suggestion.kind == .makeTemplate
                 ? NSLocalizedString("넣고 나서 매번 같은 자리만 바꾸시네요. 그 자리를 빈칸으로 만들까요?",
                                     comment: "Suggestion bar: turn the repeatedly edited spot into a template placeholder")
                 : NSLocalizedString("넣고 나서 매번 같은 곳을 같게 고치시네요. 단축어를 그 값으로 바꿀까요?",
                                     comment: "Suggestion bar: update the snippet itself with the repeated correction"))
                .font(.body)
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 4)

            Button(NSLocalizedString("아니요", comment: "Decline the edit-pattern suggestion")) {
                EditPattern.markDeclined(for: suggestion.memoId)
                withAnimation { editSuggestion = nil }
            }
            .font(.body)
            .foregroundColor(.white.opacity(0.7))

            Button(NSLocalizedString("바꾸기", comment: "Accept the edit-pattern suggestion")) {
                let changed = EditPattern.apply(suggestion.kind, memoId: suggestion.memoId)
                withAnimation { editSuggestion = nil }
                if changed {
                    loadAllMemos()
                    KeyboardHaptics.tap()
                    withAnimation { showEditAppliedToast = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                        withAnimation { showEditAppliedToast = false }
                    }
                }
            }
            .font(.body.weight(.semibold))
            .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.black.opacity(0.82))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    /// 복사 버튼의 동작 - 이미지 문구는 이미지를, 그 밖에는 값을 클립보드에 넣는다.
    ///
    /// ⚠️ **보안 단축어는 여기서 나가지 않는다.** 길게 누르기는 인증을 거치지 않는 길이라,
    ///    값을 클립보드에 얹으면 잠가 둔 의미가 사라진다(화면에 안 보여줘도 붙여넣으면 나온다).
    ///    입력은 PIN 을 받고 나서만 되는데 복사만 무료 통행이던 구멍을 막는다.
    private func copyMemoInApp(_ memo: Memo) {
        guard !memo.isSecure else {
            KeyboardHaptics.notify(.warning)
            withAnimation { showSecureCopyBlockedToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                withAnimation { showSecureCopyBlockedToast = false }
            }
            return
        }
        if refuseIfExpired(memo) { return }
        if memo.isVideo {
            copyVideoToClipboard(memo: memo)
            return
        }
        if memo.contentType == .image || memo.contentType == .mixed,
           !(memo.imageFileNames.first ?? memo.imageFileName ?? "").isEmpty {
            copyImageToClipboard(memo: memo)
            return
        }
        guard requireFullAccess() else { return }
        guard !memo.isUsedUp else { KeyboardHaptics.notify(.warning); return }
        let text = memo.textToUse()
        UIPasteboard.general.string = text
        noteKeyboardWroteClipboard()
        MemoStore.shared.consumeIfNeeded(memo, copiedText: text)
        KeyboardHaptics.tap()
        withAnimation { showCopiedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { showCopiedToast = false }
        }
    }

    /// 롱프레스 메뉴의 "클립보드에 복사" - 전체 접근이 있어야 동작한다.
    private func copyTextToClipboard(_ text: String) {
        guard requireFullAccess() else { return }
        UIPasteboard.general.string = text
        noteKeyboardWroteClipboard()
        KeyboardHaptics.tap()
    }

    private func showFullAccessNotice() {
        KeyboardHaptics.softTap()
        withAnimation { showFullAccessToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            withAnimation { showFullAccessToast = false }
        }
    }

    private func memoButtonLabel(for memo: Memo, catColor: Color?, useTemplate: Bool = false) -> some View {
        let style = typeStyle(for: memo, useTemplate: useTemplate)
        return ZStack {
            // 기본 키 색(커스텀 색 설정 존중) 위에, 사용자 카테고리가 있을 때만 그 색을 옅게 틴트.
            // 제목 가독성을 위해 라이트 0.14 / 다크 0.22로 약하게만 입힌다.
            keycapShape
                .foregroundColor(keyColor)
                .overlay(
                    Group {
                        if let catColor {
                            keycapShape
                                .fill(catColor.opacity(theme.isDark ? 0.22 : 0.14))
                        }
                    }
                )
                .overlay(keycapSheen)
                .shadow(color: Color.black.opacity(skin.shadowOpacity), radius: 2, y: 1)

            // 메모 칸 안 텍스트는 제목. 보안 메모 자물쇠는 구분 표시 ON일 때만(앱과 동일, 기본 숨김).
            // 내용 힌트가 켜져 있으면 셀이 2초 머문 뒤 제목이 잠시 내용으로 바뀌었다 돌아온다.
            HStack(spacing: 4) {
                // 타입 심볼 - 앱 카드와 **같은 그림**(MemoTypeStyle). 예전에는 자물쇠만 있어서
                // 같은 템플릿 단축어가 앱에서는 지팡이, 키보드에서는 아무 표시도 없었다.
                if visualCuesVisible, MemoTypeStyle.hasDistinctType(memo, forceTemplate: useTemplate) {
                    Image(systemName: MemoTypeStyle.symbolName(for: memo, forceTemplate: useTemplate))
                        .font(.system(size: buttonFontSize * 0.82, weight: .semibold))
                        .foregroundColor(theme.textMuted)
                        .accessibilityHidden(true)
                }
                MemoTitleHintSwap(title: memo.title,
                                  hint: keyboardHintText(for: memo),
                                  alwaysVisible: contentPreview == .always,
                                  seed: memo.id.hashValue,
                                  fontSize: buttonFontSize,
                                  titleColor: theme.text,
                                  hintColor: theme.textMuted,
                                  accent: theme.accent,
                                  accentSoft: theme.accentSoft)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(10)
        }
        .frame(height: buttonHeight)
        // 메모 칸 기본 테두리 - 구분 표시 ON일 때만 (기본은 배경·그림자만으로 깔끔하게).
        .overlay(
            keycapShape
                .strokeBorder(visualCuesVisible ? theme.divider : .clear, lineWidth: 1)
        )
        // 타입 구분 테두리(템플릿/콤보/보안) - 색맹 친화, 기본 테두리 위에 덧입힌다.
        .overlay(
            keycapShape
                .strokeBorder(style.color,
                              style: StrokeStyle(lineWidth: style.lineWidth, dash: style.dash))
        )
    }

    /// 키보드 셀 내용 힌트 텍스트 - 설정 OFF면 nil(스왑 없음).
    /// 사용자가 메모에 힌트를 직접 적었으면 그것이 우선이되, 메모별 동기화 토글
    /// (hintShownOnKeyboard)이 꺼져 있으면 키보드에서는 스왑하지 않는다.
    /// ⚠️ 자동 요약은 보안 메모 내용 노출 금지(값이 암호문이기도 함) → nil. 앱 카드와 동일 기준.
    /// ⚠️ 키마다 그릴 때 불린다. 미리보기는 본문 전체를 한 줄로 펴는 일이라(템플릿은 정규식까지)
    ///    목록이 그대로면 단축어마다 한 번만 만든다.
    private func keyboardHintText(for memo: Memo) -> String? {
        guard contentPreview != .off else { return nil }
        refreshRenderCacheIfNeeded()
        if let cached = renderCache.hints[memo.id] { return cached }
        let hint = computeKeyboardHintText(for: memo)
        renderCache.hints[memo.id] = .some(hint)
        return hint
    }

    private func computeKeyboardHintText(for memo: Memo) -> String? {
        if let custom = memo.hint?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
            return memo.hintShownOnKeyboard ? custom : nil
        }
        guard !memo.isSecure else { return nil }
        let text = MemoPreviewFormatter.preview(for: memo, resolvedType: memo.autoDetectedType)
        return text.isEmpty ? nil : text
    }

    /// 메모 타입 시각 스타일 - 테두리 색·dash 패턴. 색맹 보조용 (색 + 패턴 이중 큐).
    /// iOS "색상 없이 구별"이 켜진 경우에만 노출(기본은 칸 경계 테두리만).
    /// 우선순위: useTemplate(템플릿 적용 셀) > 콤보 > 보안 > 본체 템플릿.
    /// 사용자가 고른 키캡 물성 프리셋. 색은 건드리지 않는다(테마·커스텀 색이 담당).
    private var skin: KeyboardSkin {
        KeyboardSkin.resolved(keyboardSkinRaw)
    }

    /// 키캡 모서리 - 테마 스케일을 스킨 비율로 조정한다.
    private var keycapRadius: CGFloat {
        skin.cornerRadius(base: theme.radiusMd)
    }

    /// 키캡 윤곽.
    /// ⚠️ 키를 그리는 곳이 여럿이라(배경·틴트·표면광·테두리·클립·가리키는 빛) 모양을
    ///    한 곳에서 꺼내 쓴다. 한 군데만 사각형으로 남으면 그 겹만 튀어나온다.
    private var keycapShape: KeycapShape {
        KeycapShape(radius: keycapRadius)
    }

    /// 눌림을 그릴 수 있는 상태인가. `KeycapButtonStyle`과 같은 조건
    /// 연출 토글이 꺼졌거나, 동작 줄이기가 켜졌거나, 두께가 0인 스킨이면 내려앉지 않는다.
    private var keycapPressEnabled: Bool {
        KeyboardHaptics.delightEnabled && !reduceMotion && skin.skirtDepth > 0
    }

    /// 키캡 옆면(스커트) 색 - 키가 얹혀 있는 두께.
    /// 사용자가 키 색을 바꿔도 항상 "그 색의 그늘"이 되도록 검정을 깔아 만든다.
    private var keycapSkirtColor: Color {
        Color.black.opacity(skin.skirtOpacity(isDark: theme.isDark))
    }

    /// 키캡 표면광 - 앱 카드의 유리에 대응하는 "빛을 받는 물성".
    ///
    /// ⚠️ 여기에는 일부러 `glassEffect` 를 쓰지 않는다. 유리는 뒤가 비쳐야 의미가 있는데
    ///    키보드 배경은 불투명해서 비칠 것이 없다. 비용(익스텐션 메모리·GPU)만 내고
    ///    납작한 반투명 판이 될 뿐이다. 대신 같은 언어의 다른 재질 - 위에서 빛을 받아
    ///    윗면이 밝고 아래로 갈수록 어두워지는 **키캡**으로 간다.
    ///    (눌리는 동작은 `KeycapButtonStyle` 이 담당한다)
    private var keycapSheen: some View {
        keycapShape
            .fill(
                LinearGradient(
                    colors: [Color.white.opacity(skin.sheenOpacity(isDark: theme.isDark)), .clear],
                    startPoint: .top, endPoint: .center
                )
            )
            .allowsHitTesting(false)
    }

    /// 앱 카드와 **같은 규칙**을 본다 (DesignSystem/MemoTypeStyle.swift).
    private func typeStyle(for memo: Memo, useTemplate: Bool) -> TypeVisualStyle {
        MemoTypeStyle.border(for: memo,
                             visualCuesVisible: visualCuesVisible,
                             forceTemplate: useTemplate,
                             accent: theme.accent)
    }

    // MARK: - 순서 바꾸기

    // 왜 여기에 있는가: 자주 쓰는 문구가 저장한 순서에 묻힌다는 이야기가 들어왔다.
    // 앱에는 이미 '순서 바꾸기'가 있지만, 문구를 실제로 고르는 자리는 키보드다.
    // 앱까지 다녀와야 순서를 고칠 수 있으면 대개 안 고친다.
    //
    // ⚠️ 들어오는 길은 **값 판 안의 버튼** 하나다. 길게 누르기는 그 판이 이미 쓰고 있어서
    //    (`MemoPeekOnLongPress`) 같은 손짓에 둘을 얹으면 한 번 눌렀는데 판도 열리고
    //    키도 들린다. 한 손짓에 주인은 하나여야 한다.

    /// 순서를 바꾸는 중인가.
    @State private var isReorderMode = false
    /// 끌어서 실시간으로 바뀌는 작업용 목록.
    ///
    /// ⚠️ 지금 보는 페이지가 아니라 **보이는 전체**다. 페이지 안에서만 바꾸게 하면
    ///    "1번 페이지의 3번을 2번 페이지 맨 위로" 같은 걸 아예 할 수 없다.
    @State private var reorderList: [Memo] = []
    /// 지금 손에 들려 있는 키. nil 이면 아무것도 안 들고 있다.
    @State private var draggingMemoId: UUID?
    /// 들고 있는 키가 지금 있는 자리(그리드 좌표계).
    @State private var dragLocation: CGPoint?
    /// 키마다의 자리. 손가락 밑에 어느 키가 있는지는 이 표로만 안다.
    @State private var reorderCellFrames: [UUID: CGRect] = [:]
    /// 방금 자리를 내준 키. 같은 키를 연달아 다시 밀지 않도록 기억해 둔다.
    @State private var lastReorderHitId: UUID?

    /// 자리를 재는 좌표계 이름. 재는 쪽(셀)과 그리는 쪽(떠 있는 키)이 같은 자를 써야 한다.
    private static let reorderSpace = "reorderSpace"

    /// 순서 바꾸기 안내 줄. 헤더 자리를 대신 쓴다.
    private var reorderBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: AppSymbol.arrowUpArrowDown)
                .font(.footnote.weight(.semibold))
                .foregroundColor(theme.accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(NSLocalizedString("잠깐 눌렀다 끌면 자리가 바뀌어요",
                                       comment: "Keyboard reorder mode: how to move a key"))
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.text)
                // 바꾼 순서가 앱에도 간다는 걸 **미리** 적는다. 끝난 뒤 알려 주면
                // 그때는 이미 "여기서만 바뀌나" 하고 앱을 열어 본 뒤다.
                Text(NSLocalizedString("바꾼 순서는 앱에도 그대로 반영돼요",
                                       comment: "Keyboard reorder mode: the order syncs to the app"))
                    .font(.body)
                    .foregroundColor(theme.textMuted)
            }
            Spacer(minLength: 0)
            // 순서를 바꾸는 동안에도 다른 키보드로 갈 수 있어야 한다. 이 모드는 위 줄을
            // 통째로 이 배너가 대신 쓰는데, 지구본이 거기 있어서 순서를 바꾸는 동안에는
            // "완료" 를 먼저 눌러야만 건너갈 수 있었다. 커스텀 키보드가 전환 수단을
            // 늘 제공해야 한다는 요건에도 걸린다.
            if KeyboardCapability.needsInputModeSwitchKey, let proxy = typingProxy {
                globeKey(proxy: proxy)
            }
            Button(action: exitReorderMode) {
                Text(NSLocalizedString("완료", comment: "Keyboard reorder mode: done"))
                    .font(.body.weight(.semibold))
                    .foregroundColor(theme.accentFg)
                    .padding(.horizontal, 14)
                    .frame(height: 30)
                    .background(theme.accent)
                    .clipShape(Capsule())
            }
            .buttonStyle(.squish)
            .frame(minHeight: 44)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(theme.surface)
    }

    /// 순서를 바꾸는 격자.
    private var reorderGrid: some View {
        ScrollView {
            LazyVGrid(columns: gridItemLayout, spacing: 10) {
                ForEach(reorderList) { memo in
                    reorderCell(for: memo)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        // 단축어 격자와 같은 이유로 가장자리 흐림을 끈다.
        .scrollEdgeEffectHidden(true, for: .all)
        .coordinateSpace(name: Self.reorderSpace)
        .onPreferenceChange(ReorderCellFrameKey.self) { reorderCellFrames = $0 }
        // 들고 있는 키는 격자 **안이 아니라 위에** 그린다. 격자 안에서 옮기면
        // 자리를 재는 자와 자리를 옮기는 손이 서로를 물어 좌표가 떨린다
        // (잰 값에 오프셋이 섞이고, 그 값으로 다시 오프셋을 정하게 된다).
        .overlay { carriedKey }
    }

    /// 격자 안의 키 하나. 순서 바꾸기 중에는 **눌러도 글이 안 들어간다** -
    /// 버튼이 아니라 겉모습(`memoButtonLabel`)만 쓴다.
    ///
    /// 이미지 단축어도 여기서는 같은 이름표 모양으로 선다. 옮길 때 보는 것은 제목이고,
    /// 크기가 제각각이면 어디로 들어가는지가 오히려 안 읽힌다.
    private func reorderCell(for memo: Memo) -> some View {
        let isCarried = draggingMemoId == memo.id
        return memoButtonLabel(for: memo, catColor: keyTint(for: memo))
            // 들려 나간 자리는 빈 자리로 남는다 - 어디서 떠났는지가 보여야 한다.
            .opacity(isCarried ? 0.22 : 1)
            .background(
                GeometryReader { geo in
                    Color.clear.preference(
                        key: ReorderCellFrameKey.self,
                        value: [memo.id: geo.frame(in: .named(Self.reorderSpace))]
                    )
                }
            )
            .contentShape(Rectangle())
            .gesture(reorderDrag(for: memo))
            // 끌기는 손이 불편한 사람에게는 없는 길이다. 한 칸씩 옮기는 길을 따로 둔다.
            .accessibilityElement(children: .combine)
            .accessibilityLabel(memo.title)
            .accessibilityValue(reorderPositionLabel(for: memo))
            .accessibilityAction(named: Text(NSLocalizedString("앞으로 옮기기",
                                                              comment: "Reorder accessibility action: move earlier"))) {
                shiftCarried(memo, by: -1)
            }
            .accessibilityAction(named: Text(NSLocalizedString("뒤로 옮기기",
                                                              comment: "Reorder accessibility action: move later"))) {
                shiftCarried(memo, by: 1)
            }
    }

    /// 지금 손에 들려 격자 위에 떠 있는 키.
    @ViewBuilder
    private var carriedKey: some View {
        if let id = draggingMemoId,
           let memo = reorderList.first(where: { $0.id == id }),
           let point = dragLocation,
           let width = reorderCellFrames[id]?.width {
            memoButtonLabel(for: memo, catColor: keyTint(for: memo))
                .frame(width: width)
                .scaleEffect(1.06)
                .shadow(color: Color.black.opacity(0.28), radius: 8, y: 4)
                .position(x: point.x, y: point.y)
                .allowsHitTesting(false)
        }
    }

    /// "3번째, 전체 12개" - 화면을 못 보는 사람에게 지금 자리를 알려 준다.
    private func reorderPositionLabel(for memo: Memo) -> String {
        guard let index = reorderList.firstIndex(where: { $0.id == memo.id }) else { return "" }
        return String(format: NSLocalizedString("%1$d번째, 전체 %2$d개",
                                                comment: "Reorder position: current index of total"),
                      index + 1, reorderList.count)
    }

    /// 키를 드는 손짓.
    ///
    /// ⚠️ 잠깐 누른 **뒤에** 끌어야 든다(`sequenced`). 바로 끌리게 하면 목록을 훑어보려는
    ///    쓸어내림까지 키를 들어 올려, 순서 바꾸기 중에는 스크롤을 아예 못 하게 된다.
    private func reorderDrag(for memo: Memo) -> some Gesture {
        LongPressGesture(minimumDuration: 0.2)
            .sequenced(before: DragGesture(minimumDistance: 0,
                                           coordinateSpace: .named(Self.reorderSpace)))
            .onChanged { value in
                guard case .second(true, let drag?) = value else { return }
                if draggingMemoId != memo.id {
                    draggingMemoId = memo.id
                    lastReorderHitId = nil
                    KeyboardHaptics.mediumTap()
                }
                dragLocation = drag.location
                moveCarriedKey(to: drag.location)
            }
            .onEnded { _ in dropCarriedKey() }
    }

    /// 손가락 밑에 다른 키가 오면 그 자리를 넘겨받는다.
    private func moveCarriedKey(to point: CGPoint) {
        guard let carried = draggingMemoId,
              let from = reorderList.firstIndex(where: { $0.id == carried }) else { return }
        guard let hit = reorderCellFrames.first(where: { $0.key != carried && $0.value.contains(point) })?.key,
              hit != lastReorderHitId,
              let to = reorderList.firstIndex(where: { $0.id == hit }) else { return }
        lastReorderHitId = hit
        withAnimation(.easeInOut(duration: 0.18)) {
            let item = reorderList.remove(at: from)
            reorderList.insert(item, at: to)
        }
        KeyboardHaptics.softTap()
    }

    /// 손을 뗐다.
    ///
    /// ⚠️ **뗄 때마다 적는다.** 키보드는 우리가 내리는 게 아니라 호스트 앱이 내린다 -
    ///    '완료'를 눌러야만 적으면, 옮겨 놓고 그대로 다른 앱으로 넘어간 사람은
    ///    다음에 열었을 때 아무것도 안 바뀐 화면을 본다.
    private func dropCarriedKey() {
        guard draggingMemoId != nil else { return }
        draggingMemoId = nil
        dragLocation = nil
        lastReorderHitId = nil
        KeyboardHaptics.tap()
        saveReorder()
    }

    /// 접근성 동작으로 한 칸 옮긴다(끌기 없이).
    private func shiftCarried(_ memo: Memo, by delta: Int) {
        guard let from = reorderList.firstIndex(where: { $0.id == memo.id }) else { return }
        let to = from + delta
        guard reorderList.indices.contains(to) else { return }
        withAnimation(.easeInOut(duration: 0.18)) {
            let item = reorderList.remove(at: from)
            reorderList.insert(item, at: to)
        }
        KeyboardHaptics.softTap()
        saveReorder()
    }

    /// 지금 순서를 앱과 같은 자리에 적고, 이 화면의 목록도 그 순서로 맞춘다.
    private func saveReorder() {
        KeyboardMemoFeed.commitManualOrder(reorderList, within: clipMemos)
        loadAllMemos()
    }

    private func enterReorderMode() {
        peekMemo = nil
        reorderList = allMemos
        draggingMemoId = nil
        dragLocation = nil
        lastReorderHitId = nil
        KeyboardHaptics.mediumTap()
        withAnimation(.easeInOut(duration: 0.22)) { isReorderMode = true }
    }

    private func exitReorderMode() {
        saveReorder()
        draggingMemoId = nil
        dragLocation = nil
        lastReorderHitId = nil
        reorderCellFrames = [:]
        KeyboardHaptics.tap()
        withAnimation(.easeInOut(duration: 0.22)) { isReorderMode = false }
    }

    // MARK: - Data Loading

    private func loadAllMemos() {
        // 앞에서 그냥 자르지 않는다. 심어 준 샘플이 앞자리를 차지한 만큼 자기 단축어가
        // 뒤로 밀려 안 보이게 되는데, 그러면 한도에서 빼 준 것을 화면에서 도로 세는 셈이다.
        allMemos = ProFeatureManager.memosWithinLimit(clipMemos)
        memosVersion &+= 1
        // '최근' 탭에 있을 때만 복사 기록을 읽는다. 다른 탭이면 그 탭을 고를 때 읽는다(`selectTab`).
        // 키보드가 뜰 때마다 보지도 않는 기록 파일을 풀던 것을 걷었다.
        if isOnRecentClips { reloadRecentClips() }
        // 탭을 세울지 알아야 해서 늘 읽는다. 몇 줄짜리 작은 파일이다.
        reloadDrafts()
        refreshQuickRowSignals()
    }

    /// 빠른 줄의 두 신호를 잰다. 목록을 다시 읽는 자리에서만 부른다.
    ///
    /// ⚠️ 앱 안 무대에서는 찾다 포기했는지를 보지 않는다. 그 판은 키보드가 아니라 연습장이고,
    ///    기록도 익스텐션만 남긴다.
    /// ⚠️ **첫 화면을 기다리게 하지 않는다.** 쓴 시각 기록(단축어마다 최대 24개)을 날짜로 바꿔
    ///    달력 규칙을 맞춰 보는 일이라, 키보드가 뜨는 순간 메인에서 하면 그만큼 늦게 뜬다.
    ///    읽기 · 계산은 메인 밖에서 하고 결과만 메인에서 꽂는다. 빠른 줄은 한 박자 늦게 채워진다.
    private func refreshQuickRowSignals(now: Date = Date()) {
        let tracksStruggle = hostKind.tracksSearchStruggle
        DispatchQueue.global(qos: .userInitiated).async {
            let due = UsageRhythm.dueMemoIDs(log: UsageRhythmLog.load(), now: now)
            let anchors = QuickRowAnchors.load()
            let struggling = tracksStruggle
                && KeyboardSessionLedger.isStruggling(KeyboardSessionLedger.load(), now: now)
            DispatchQueue.main.async {
                if rhythmDueIDs != due { rhythmDueIDs = due }
                if anchorIDs != anchors { anchorIDs = anchors }
                if searchStruggling != struggling { searchStruggling = struggling }
            }
        }
    }

    // MARK: - Free tier

    private var isFreeUser: Bool {
        !ProFeatureManager.hasFullAccess
    }

    /// 한도가 세는 개수 - **자기 것만.** 온보딩이 심어 준 샘플은 칸을 차지하지 않는다.
    /// 앱의 설정 화면·저장 관문과 같은 값을 봐야 한 화면이 두 말을 하지 않는다.
    private var ownMemoCount: Int { ProFeatureManager.ownMemoCount(clipMemos) }

    /// 키보드에서 **실제로 가려진** 개수. 5.2 부터는 만든 것을 가리지 않아 늘 0 이다
    /// (`ProFeatureManager.memosWithinLimit`). 한도에서 빼 계산하면 가리지도 않은 것을
    /// "더 보기" 라고 팔게 된다.
    private var hiddenMemoCount: Int {
        guard isFreeUser else { return 0 }
        return clipMemos.count - ProFeatureManager.memosWithinLimit(clipMemos).count
    }

    // MARK: - PIN Entry Overlay

    private var pinEntryOverlay: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()

            // 글자가 본문 크기라 낮은 키보드에서는 제목까지 서지 않는다. 그때는 제목을 빼고 까닭(또는 틀림 안내)과 숫자판만 둔다.
            ViewThatFits(in: .vertical) {
                pinCard(showsTitle: true)
                pinCard(showsTitle: false)
            }
            .padding(.horizontal, 40)
        }
    }

    private func pinCard(showsTitle: Bool) -> some View {
            VStack(spacing: 8) {
                // Header
                if showsTitle {
                HStack(spacing: 6) {
                    Image(systemName: AppSymbol.lockFill)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.orange)
                    Text(NSLocalizedString("보안 PIN 입력", comment: "PIN entry overlay title"))
                        .font(.body.weight(.semibold))
                        .foregroundColor(.primary)
                }
                .padding(.top, 14)
                }

                // ⚠️ 틀림 안내와 **같은 줄자리**를 쓴다. 키보드 높이 안에 숫자판까지 들어가야 해서
                //    줄을 하나 더 늘리면 작은 기기에서 아래가 잘린다.
                //
                // 왜 여기서 Face ID 를 말하나: 앱에서는 Face ID 로 열리는데 키보드에서만 번호를
                // 묻는다. 그 차이를 설명하지 않으면 고장으로 읽힌다(실제로 그런 문의가 왔다).
                // iOS 가 키보드 익스텐션에 LocalAuthentication 을 안 열어 준다.
                // 자세한 것은 docs/postmortem/KEYBOARD_FACEID.md
                Group {
                    if pinEntryWrong {
                        Text(NSLocalizedString("PIN이 올바르지 않습니다", comment: "PIN wrong error"))
                            .foregroundColor(.red)
                    } else {
                        Text(NSLocalizedString("키보드에서는 Face ID를 쓸 수 없어 번호로 엽니다", comment: "PIN entry: why not Face ID"))
                            .foregroundColor(.secondary)
                    }
                }
                .font(.body)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .padding(.top, showsTitle ? 0 : 14)

                // 4-dot indicator
                HStack(spacing: 14) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < enteredPIN.count ? Color.orange : Color(UIColor.systemGray4))
                            .frame(width: 11, height: 11)
                    }
                }
                .padding(.vertical, 4)

                // Number grid
                VStack(spacing: 4) {
                    ForEach([[1, 2, 3], [4, 5, 6], [7, 8, 9]], id: \.first) { row in
                        HStack(spacing: 4) {
                            ForEach(row, id: \.self) { n in
                                pinOverlayDigitKey(String(n))
                            }
                        }
                    }
                    HStack(spacing: 4) {
                        pinOverlayCancelKey
                        pinOverlayDigitKey("0")
                        pinOverlayBackspaceKey
                    }
                }
                // 숫자 판은 아랍어 화면에서도 1 2 3 순서 그대로(iOS 암호 판과 같다).
                .environment(\.layoutDirection, .leftToRight)
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .background(
                RoundedRectangle(cornerRadius: theme.radiusLg)
                    .fill(Color(UIColor.systemBackground))
                    .shadow(color: .black.opacity(0.25), radius: 10)
            )
    }

    private func pinOverlayDigitKey(_ digit: String) -> some View {
        Button {
            KeyboardHaptics.tap()
            guard enteredPIN.count < 4 else { return }
            enteredPIN.append(digit)
            pinEntryWrong = false
            if enteredPIN.count == 4 { verifyPIN() }
        } label: {
            Text(digit)
                .font(.headline.weight(.semibold))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(Color(UIColor.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
        }
        .buttonStyle(.squish)
    }

    private var pinOverlayCancelKey: some View {
        Button {
            KeyboardHaptics.softTap()
            showPINEntry = false
            pendingSecureMemo = nil
            pendingSecureStackIndex = nil
            enteredPIN = ""
            pinEntryWrong = false
        } label: {
            Text(NSLocalizedString("취소", comment: "Cancel"))
                .font(.body.weight(.medium))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(Color(UIColor.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
        }
        .buttonStyle(.squish)
    }

    private var pinOverlayBackspaceKey: some View {
        Button {
            KeyboardHaptics.tap()
            if !enteredPIN.isEmpty { enteredPIN.removeLast() }
        } label: {
            Image(systemName: AppSymbol.deleteLeft)
                .font(.subheadline.weight(.medium))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(Color(UIColor.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusXs))
                .accessibilityLabel(NSLocalizedString("지우기", comment: "Backspace button"))
        }
        .buttonStyle(.squish)
    }

    // MARK: - Color Helpers

    /// 메모가 **사용자가 만든 카테고리**에 속할 때만 그 카테고리 색을 반환한다.
    /// 카테고리가 없으면(자동 분류값만 있는 경우 포함) nil → 색을 입히지 않는다.
    /// (이전엔 자동 분류 타입에도 색을 반환해, 사용자 카테고리가 없는데도 메모에 색이
    ///  칠해지는 버그가 있었음. 카테고리는 이제 사용자가 직접 만들어 쓰므로 그 색만 사용.)

    /// 단축어 키 위에 옅게 입히는 색(즐겨찾기 분홍 · 카테고리 색).
    ///
    /// ⚠️ 키 색을 직접 골랐으면(`useCustomColors`) 입히지 않는다. 고른 색이 흰색이어도 즐겨찾기 키가
    ///    분홍으로 남아, 키 테두리 색을 바꿀 길이 없다는 신고가 왔다(2026-11). 사람이 고른 색이 먼저다.
    private func keyTint(for memo: Memo) -> Color? {
        Self.keyTint(category: categoryColorFor(memo), customKeyColorChosen: useCustomColors && !customKeyHex.isEmpty)
    }

    /// 순수한 판정. 시험이 직접 부른다.
    static func keyTint(category: Color?, customKeyColorChosen: Bool) -> Color? {
        customKeyColorChosen ? nil : category
    }

    private func categoryColorFor(_ memo: Memo) -> Color? {
        // 즐겨찾기는 카테고리처럼 분홍색 정체성을 갖는다 - 카테고리 색보다 우선(앱과 동일).
        if memo.isFavorite { return .clipFavorite }
        refreshRenderCacheIfNeeded()
        guard let idx = renderCache.userCategories.firstIndex(of: memo.category) else { return nil }
        if let hex = renderCache.customColors[memo.category], let c = Color(hex: hex) { return c }
        let palette = Color.categoryPalette
        return palette[idx % palette.count]
    }

    private func categoryIconFor(_ memo: Memo) -> String {
        if let type = ClipboardItemType.allCases.first(where: { $0.rawValue == memo.category }) {
            return type.icon
        }
        return "doc.text"
    }

    /// 사용자가 지정한 카테고리 색 - userCategoryColors_v1 에서 로드(앱과 동일 키).
    private var customCategoryColors: [String: String] {
        AppGroup.defaults?
            .dictionary(forKey: DefaultsKey.userCategoryColorsV1) as? [String: String] ?? [:]
    }

    /// iOS 앱 ClipKeyboardList.customCategoryColor과 동일한 팔레트 + 인덱스 기반
    private func colorForCategoryKey(_ key: String) -> Color {
        if key == Self.recentClipsKey { return recentTabColor }
        // 만들다 만 것이라 제 색을 내세우지 않는다. '기본' 과 같은 회색이다.
        if key == Self.draftsKey { return .gray }
        if key == "★basic" { return .gray }   // 앱 .basic 인디케이터 색과 동일
        // 파랑은 '최근' 탭의 색이다. 카테고리 기능을 끈 사람의 '전체' 한 장은 '기본' 과 같은 회색.
        if key == "★all" { return .gray }
        if key == "★favorites" { return .clipFavorite }
        if key.hasPrefix(Self.builtInPrefix) {
            return builtInTint(String(key.dropFirst(Self.builtInPrefix.count)))
        }
        refreshRenderCacheIfNeeded()
        if let hex = renderCache.customColors[key], let c = Color(hex: hex) { return c }
        let palette = Color.categoryPalette
        let idx = renderCache.userCategories.firstIndex(of: key) ?? 0
        return palette[idx % palette.count]
    }

    /// '최근' 탭의 색. **탭 줄의 다른 칩이 쓰는 색과 겹치지 않는 것**을 고른다.
    ///
    /// 기본은 파랑이고, 그래서 카테고리 기본 팔레트(`Color.categoryPalette`)에는 파랑이 없다.
    /// ⚠️ 그래도 카테고리 색은 사람이 아무 색이나 고를 수 있다(`CategorySettings` 의 ColorPicker).
    ///    그래서 후보를 차례로 대 보고, 지금 서 있는 칩 색과 멀리 떨어진 첫 색을 쓴다.
    private var recentTabColor: Color {
        let used = tabKeys
            .filter { $0 != Self.recentClipsKey }
            .map { Self.rgb(colorForCategoryKey($0), isDark: theme.isDark) }
        // 기본은 파랑. 사람이 카테고리에 파랑을 직접 골랐을 때만 다른 색으로 비킨다.
        // 흰 글자가 얹히므로 너무 밝은 색은 뒤로 둔다.
        let candidates: [Color] = [.blue, .pink, .cyan, .brown, .yellow]
        let scored = candidates.map { candidate -> (Color, Double) in
            let c = Self.rgb(candidate, isDark: theme.isDark)
            let nearest = used.map { Self.rgbDistance(c, $0) }.min() ?? .infinity
            return (candidate, nearest)
        }
        if let free = scored.first(where: { $0.1 >= Self.distinctColorDistance }) { return free.0 }
        // 다 겹치면 그나마 가장 멀리 떨어진 색.
        return scored.max(by: { $0.1 < $1.1 })?.0 ?? theme.accent
    }

    /// 두 색이 "다른 색" 으로 읽히는 RGB 거리(0~√3). 시스템 파랑과 청록(cyan)이 약 0.29 라
    /// 그보다 조금 위에 둔다.
    private static let distinctColorDistance: Double = 0.3

    private static func rgb(_ color: Color, isDark: Bool) -> (Double, Double, Double) {
        let ui = UIColor(color).resolvedColor(
            with: UITraitCollection(userInterfaceStyle: isDark ? .dark : .light))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
    }

    private static func rgbDistance(_ a: (Double, Double, Double), _ b: (Double, Double, Double)) -> Double {
        let dr = a.0 - b.0, dg = a.1 - b.1, db = a.2 - b.2
        return (dr * dr + dg * dg + db * db).squareRoot()
    }

    // MARK: - Theme-derived Colors (Paper 테마 + 사용자 커스텀 오버라이드)

    /// 기본은 iOS 앱 Paper 테마. `useCustomColors=true`이면 사용자 hex로 오버라이드.
    ///
    /// ⚠️ **익스텐션에서는 기본이 투명이다.** 뒤에 시스템 키보드 재질을 깔아 두었으므로
    ///    (`KeyboardViewController.setupSystemBackdrop`) 여기서 색을 칠하면 그 재질을 가린다.
    ///    가리면 iOS 26 이 우리 뷰 **밖에** 그리는 지구본 줄과 바탕이 갈려 이음매가 보인다.
    ///    앱 안(무대)에는 그 재질이 없으니 예전대로 테마 색을 칠한다.
    ///
    ///    색을 직접 고른 사람은 그 색이 이긴다. 고른 것을 안 보여 주면 그건 고장이다.
    private var backgroundColor: Color {
        if useCustomColors, !customBgHex.isEmpty, let custom = Color(hex: customBgHex) {
            return custom
        }
        return .clear
    }

    private var keyColor: Color {
        if useCustomColors, !customKeyHex.isEmpty, let custom = Color(hex: customKeyHex) {
            return custom
        }
        return theme.keycap
    }
}

// MARK: - 키 색

extension AppTheme {
    /// 키보드의 키 · 칩 · 작은 버튼 색.
    ///
    /// ⚠️ 다크에서는 **판보다 밝아야** 한다. 예전에는 카드와 같은 `surface`(거의 검정)를 써서
    ///    짙은 회색 판 위의 키가 판보다 어두워 묻혔다(신고: 다크모드에서 버튼이 검정색이라
    ///    잘 안 보여). iOS 기본 키보드도 다크에서는 판보다 밝은 회색 키를 쓴다.
    ///    라이트는 그대로 흰 키다.
    var keycap: Color {
        isDark ? Color(white: 0.33) : surface
    }

    /// 키 위의 흐린 글자 · 아이콘. 다크의 `textMuted` 는 밝아진 키 위에서 대비가 모자라다.
    var keycapLabel: Color {
        isDark ? text.opacity(0.85) : textMuted
    }
}

// MARK: - Memo Title ↔ Content Hint Swap

/// 키보드 메모 셀의 제목 ↔ 내용 힌트 스왑 - 키보드는 공간이 좁아 앱 카드처럼 별도 줄을
/// 두는 대신 제목 자리를 잠시 빌린다. 셀이 화면에 나타나 2초쯤 머물면 제목이 내용으로
/// 부드럽게 바뀌었다가, 잠시 후 다시 제목으로 돌아온다. 이번 등장에서 한 번만
/// 셀이 화면 밖으로 나갔다 다시 들어오면 처음부터(앱 카드 힌트와 동일 기준).
/// 셀(seed)마다 바뀌는 시점·읽히는 시간이 조금씩 달라 키보드 전체가 동시에 변하지 않는다.
/// 콤보 분할 버튼 왼쪽 라벨 - 평소엔 키(제목), flashToken이 바뀌면(→ 누르거나 처음 나타날 때)
/// 현재 값이 디졸브(블러+페이드)로 잠깐 보였다가 다시 키로 돌아온다. iOS의 값 미리보기와 같은 경험.
/// 여러 값이면 → 를 누를 때마다 값1·값2… 가 차례로 스쳐 보인다.
struct StackKeyValueLabel: View {
    let title: String
    let value: String
    /// 잠긴 콤보. 값을 **한 번도** 비추지 않는다 - 디졸브까지 끈다.
    let masked: Bool
    let fontSize: Double
    let titleColor: Color
    let valueColor: Color
    /// 변수 칩 색 - 앱 카드와 같은 테마 토큰을 받는다.
    let accent: Color
    let accentSoft: Color
    /// → 를 누르거나 처음 나타날 때 증가 - 디졸브 미리보기를 트리거하는 토큰.
    let flashToken: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingValue = false

    var body: some View {
        ZStack {
            Text(title.templateAwareAttributed(accent: accent, accentSoft: accentSoft,
                                               font: .system(size: fontSize, weight: .semibold)))
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundColor(titleColor)
                .opacity(showingValue ? 0 : 1)
                .blur(radius: !reduceMotion && showingValue ? 3 : 0)
            Text(value.isEmpty
                 ? AttributedString("-")
                 : value.templateAwareAttributed(accent: accent, accentSoft: accentSoft,
                                                 font: .system(size: fontSize * 0.92)))
                .font(.system(size: fontSize * 0.92))
                .foregroundColor(valueColor)
                .opacity(showingValue ? 1 : 0)
                .blur(radius: !reduceMotion && !showingValue ? 3 : 0)
        }
        // 이름이 길 때 어디를 접을지는 설정을 따른다(기본: 가운데 접기).
        .keyLabelTruncation(KeyLabelTruncation.current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        // flashToken 변경(→ 또는 최초 등장) 때마다: 값을 잠깐 보여줬다 다시 키로.
        // 잠긴 콤보에서는 아무것도 비추지 않는다(제목만 서 있는다).
        .task(id: flashToken) {
            showingValue = false
            guard !masked else { return }
            do {
                try await Task.sleep(for: .seconds(0.2))
                withAnimation(.easeInOut(duration: 0.45)) { showingValue = true }
                try await Task.sleep(for: .seconds(1.5))
                withAnimation(.easeInOut(duration: 0.5)) { showingValue = false }
            } catch { showingValue = false }
        }
    }
}

struct MemoTitleHintSwap: View {
    let title: String
    /// nil이면(설정 OFF·보안 메모·빈 내용) 스왑 없이 제목만 표시한다.
    let hint: String?
    /// 내용을 제목 아래에 늘 보인다(설정 ▸ 칸 안에 내용 보이기 ▸ 항상 보이기). 바뀌었다 돌아오는 연출은 없다.
    var alwaysVisible: Bool = false
    /// 셀별 위상 시드(메모 id 해시) - 스왑 시점·머묾 시간에 결정적 편차를 준다.
    let seed: Int
    let fontSize: Double
    let titleColor: Color
    let hintColor: Color
    /// 변수 칩 색 - 앱 카드와 같은 테마 토큰을 받는다.
    let accent: Color
    let accentSoft: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingHint = false

    /// 최소 2초는 머문 뒤에 바뀐다(바닥값, 앱 카드 힌트와 동일) - 카드별 편차가 더해진다.
    static let baseRevealDelay: Double = 2.0
    /// 제목 ↔ 내용 전환 시간 - 키보드는 시선 바로 아래라 확 바뀌면 어지럽다. 천천히 녹아들게.
    static let swapDuration: Double = 1.0

    /// 스왑 시점 2.0~3.6s - 셀들이 하나둘 차례로 바뀐다.
    private var revealDelay: Double { Self.baseRevealDelay + unit(0) * 1.6 }
    /// 내용이 읽히는 시간 3.2~4.6s - 전환이 느려진 만큼 읽는 시간도 살짝 여유 있게.
    private var holdDuration: Double { 3.2 + unit(1) * 1.4 }

    /// seed에서 뽑은 결정적 0..<1 (salt로 서로 독립적인 값) - 같은 셀은 항상 같은 리듬.
    private func unit(_ salt: UInt64) -> Double {
        var h = UInt64(bitPattern: Int64(seed)) &+ (salt &+ 1) &* 0x9E3779B97F4A7C15
        h ^= h >> 33
        h = h &* 0xFF51AFD7ED558CCD
        h ^= h >> 33
        return Double(h % 1024) / 1024.0
    }

    var body: some View {
        if alwaysVisible, let hint {
            stacked(hint: hint)
        } else {
            swapping
        }
    }

    /// 제목 한 줄, 그 아래 작은 글씨로 내용 한 줄.
    private func stacked(hint: String) -> some View {
        VStack(spacing: 1) {
            Text(title.templateAwareAttributed(accent: accent, accentSoft: accentSoft,
                                               font: .system(size: fontSize, weight: .semibold)))
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundColor(titleColor)
            Text(hint.templateAwareAttributed(accent: accent, accentSoft: accentSoft,
                                              font: .system(size: fontSize * 0.72)))
                .font(.system(size: fontSize * 0.72))
                .foregroundColor(hintColor)
        }
        .lineLimit(1)
        .truncationMode(.tail)
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }

    private var swapping: some View {
        ZStack {
            Text(title.templateAwareAttributed(accent: accent, accentSoft: accentSoft,
                                               font: .system(size: fontSize, weight: .semibold)))
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundColor(titleColor)
                .opacity(showingHint ? 0 : 1)
                .blur(radius: !reduceMotion && showingHint ? 3 : 0)
            if let hint {
                Text(hint.templateAwareAttributed(accent: accent, accentSoft: accentSoft,
                                                  font: .system(size: fontSize * 0.92)))
                    .font(.system(size: fontSize * 0.92))
                    .foregroundColor(hintColor)
                    .opacity(showingHint ? 1 : 0)
                    .blur(radius: !reduceMotion && !showingHint ? 3 : 0)
            }
        }
        .keyLabelTruncation(KeyLabelTruncation.current)
        .multilineTextAlignment(.center)
        // VoiceOver는 셀 버튼의 accessibilityLabel(제목+내용)이 안내 - 일시 표시는 숨김.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .task {
            // 셀이 화면을 벗어나면 task가 취소되고, 다시 나타나면 처음부터 시작된다.
            guard hint != nil else { return }
            showingHint = false
            do {
                try await Task.sleep(for: .seconds(revealDelay))
                withAnimation(.easeInOut(duration: Self.swapDuration)) { showingHint = true }
                try await Task.sleep(for: .seconds(Self.swapDuration + holdDuration))
                withAnimation(.easeInOut(duration: Self.swapDuration)) { showingHint = false }
            } catch { /* 화면 이탈로 취소 - 다음 등장 때 다시 */ }
        }
    }
}

// MARK: - Image Memo Button

// MARK: - Keycap Press (날인)

/// 문구 버튼이 **실제로 눌리는** 스타일.
///
/// 이 앱의 입력은 도장을 찍는 동작과 같다 - 한 번 눌러서, 흔적을 남기고, 끝.
/// 그래서 버튼이 그림자를 잃으며 아래로 내려가고, 뗄 때 제자리로 돌아온다.
///
/// ⚠️ 하루 20~50번 반복되는 연출이라 0.18초를 넘기지 않는다(메인 앱 `Delight.Tier.daily`와 동일).
///    타겟이 분리돼 상수를 공유할 수 없어 값만 맞춰 둔다.
/// ⚠️ 접근성 '동작 줄이기'와 사용자 토글을 모두 존중한다.
/// 키캡의 **두께와 눌림**을 입히는 단 하나의 규칙.
///
/// 스커트는 제자리에 두고 캡만 내려앉게 하려고 offset을 두 겹으로 건다:
/// 스커트를 먼저 배경으로 붙인 뒤 전체를 내리면, 스커트의 절대 위치는 그대로이고
/// 캡만 그 위로 덮인다. (`.background` → `.offset` 순서가 핵심이다)
struct KeycapSurface: ViewModifier {
    let skin: KeyboardSkin
    let cornerRadius: CGFloat
    /// 키캡 옆면(스커트) 색. 키 색에 상관없이 어둡게 깔아 두께를 만든다.
    let skirtColor: Color
    let pressed: Bool
    /// 눌림을 그릴 수 있는 상태인가(연출 토글·동작 줄이기·두께 0 스킨 반영).
    let enabled: Bool

    func body(content: Content) -> some View {
        let travel = skin.skirtDepth
        let down = pressed && enabled

        content
            // 스커트 - 평소엔 키 아래로 삐져나와 **두께**를 만들고,
            // 누르면 키가 그 위로 내려앉아 가려진다. 이 한 겹이 "또깍"의 정체다.
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(skirtColor)
                    .offset(y: (down || !enabled) ? 0 : travel)
            )
            .offset(y: down ? travel : 0)
            // 내려갈 땐 즉각(기계식 키는 travel이 거의 없다), 올라올 땐 살짝 튕기며.
            .animation(down
                       ? .easeOut(duration: skin.pressDuration)
                       : .spring(response: skin.releaseResponse, dampingFraction: skin.releaseDamping),
                       value: down)
    }
}

struct KeycapButtonStyle: ButtonStyle {
    /// 두께·눌림 곡선을 정하는 물성 프리셋.
    let skin: KeyboardSkin
    let cornerRadius: CGFloat
    let skirtColor: Color
    /// 말랑하게 줄었다 튕기는 깊이. 넓은 줄(최근 목록)은 얕게(`SquishPress.rowScale`).
    var squishScale: CGFloat = SquishPress.defaultScale

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        // 두께가 0인 스킨(납작)은 눌림도 없다 - 내려앉을 바닥이 없기 때문.
        let enabled = KeyboardHaptics.delightEnabled && !reduceMotion && skin.skirtDepth > 0
        return configuration.label
            .modifier(KeycapSurface(skin: skin,
                                    cornerRadius: cornerRadius,
                                    skirtColor: skirtColor,
                                    pressed: configuration.isPressed,
                                    enabled: enabled))
            // 내려앉는 것과 따로, 말랑하게 줄었다 튕긴다(`SquishPress`).
            // 두께가 없는 납작 스킨도 이건 받는다 - 눌렸다는 손맛이 아예 없던 자리다.
            .squishPress(configuration.isPressed, scale: squishScale)
    }
}

/// 자기 눌림 상태를 부모에게 알려 주기만 하는 스타일.
///
/// 콤보 키는 좌·우 두 영역이 각각 눌리지만 **키캡은 하나**다. 두 버튼이 각자
/// 내려앉으면 한 덩어리가 반으로 쪼개져 보인다. 그래서 눌림 표현은 부모가 통짜로
/// 그리고, 이 스타일은 "지금 눌렸다"는 사실만 올려보낸다.
struct KeycapPressReporter: ButtonStyle {
    @Binding var pressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            // 뷰 갱신 중이 아니라 갱신 이후에 반영된다 - 상태 변경 경고를 피한다.
            .onChange(of: configuration.isPressed) { _, now in pressed = now }
    }
}

// MARK: - Template Chip Rendering
// `{변수}` 칩은 앱과 키보드가 **같은 코드**를 쓴다.
// DesignSystem/TemplatePlaceholder.swift (`templateAwareAttributed`) - 양쪽 타겟에 들어간다.

// MARK: - Search Hangul Composition

/// 검색창 한글 조합 컨트롤러.
/// 검색 미니 키보드는 자모 버튼을 직접 누르는 방식이라, 자모를 그대로 append하면
/// "인사"가 "ㅇㅣㄴㅅㅏ"처럼 깨진다. 메인 입력과 동일한 `HangulComposer`(2벌식 오토마타)에
/// 통과시켜 자모를 음절로 조합한 뒤 `buffer`(가시 검색 텍스트)에 반영한다.
final class HangulSearchController: HangulInputProxy {
    /// 조합 결과가 반영된 검색 문자열 - 화면에 보이는 텍스트와 항상 일치.
    private(set) var buffer: String = ""
    private let composer = HangulComposer()

    init() { composer.proxy = self }

    /// 키 한 글자 입력 - 한글 자모는 조합되고, 영문·숫자·기호·스페이스는 현재 음절을 확정 후 그대로 삽입.
    func input(_ character: Character) { composer.input(character) }

    /// 백스페이스 - 조합 중이면 한 단계 되돌리고, 아니면 마지막 글자 삭제.
    func backspace() { composer.backspace() }

    /// 진행 중인 조합만 확정(버퍼는 유지) - 입력 언어 전환 시 반쪽 음절이 이어지지 않게 한다.
    func commitComposition() { composer.commit() }

    /// 검색 초기화 - 조합 상태와 버퍼를 모두 비운다.
    func reset() {
        composer.commit()
        buffer = ""
    }

    // MARK: HangulInputProxy
    func insertText(_ text: String) { buffer.append(text) }
    func deleteBackward() { if !buffer.isEmpty { buffer.removeLast() } }
    var text: String {
        get { buffer }
        set { buffer = newValue }
    }
}

// MARK: - 순서 바꾸기: 키마다의 자리

/// 격자 안 키들의 자리를 한 표로 모은다.
/// 손가락 밑에 어느 키가 있는지는 좌표 계산이 아니라 이 표를 두드려 안다 -
/// 열 개수·키 높이·여백이 설정마다 달라서, 계산으로는 어느 하나만 바뀌어도 어긋난다.
private struct ReorderCellFrameKey: PreferenceKey {
    static let defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

// MARK: - 위로만 조금 넘치게 자르기

/// 제 틀보다 **위로만** `bleed` 만큼 더 보여 주는 자르기 모양.
/// 키 격자의 첫 줄 물결이 스크롤뷰 위 끝에서 잘리지 않게 할 때 쓴다.
struct TopBleedClip: Shape {
    let bleed: CGFloat

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX, y: rect.minY - bleed,
                    width: rect.width, height: rect.height + bleed))
    }
}

// MARK: - 시스템 키보드 바탕

/// 앱 안에서 키보드를 세우는 자리(키보드 탭 · 설정 미리보기)가 까는 **시스템 키보드 바탕색.**
///
/// 진짜 키보드는 컨트롤러가 `UIInputView(.keyboard)` 를 깔아 시스템이 바탕을 그린다
/// (`KeyboardViewController.setupSystemBackdrop`). 같은 뷰를 앱 안에 깔아 봤지만 키보드 창
/// 밖에서는 바탕을 그리지 않고 파랗게 비었다(2026-09-27 시뮬레이터). 그래서 앱 안에서는
/// 시스템 키보드의 바탕색을 직접 칠한다. 라이트·다크 두 값만 맞추면 된다.
struct SystemKeyboardBackdrop: View {
    var body: some View {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1)
                : UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1)
        })
    }
}

// MARK: - 그리기 캐시

/// 키보드가 그릴 때마다 다시 계산하던 것들. `KeyboardView.memosVersion` 이 같으면 그대로 쓴다.
///
/// ⚠️ 참조 타입이라 body 안에서 채워도 화면을 다시 그리게 하지 않는다. 바뀌었는지는
///    `memosVersion`(단축어 · 갈래 설정)과 각 열쇠(검색어 · 페이지 · 빠른 줄 신호)가 말한다.
final class KeyboardRenderCache {
    var version = -1
    var categoryPages: [String] = []
    var userCategories: [String] = []
    var customColors: [String: String] = [:]
    var filteredKey: String?
    var filtered: [Memo] = []
    var quickRowKey: String?
    var quickRow: [(memo: Memo, reason: QuickRowPlanner.Reason)] = []
    /// 키 아래 미리보기. 값이 nil 인 것(미리보기 없음)도 기억한다.
    var hints: [UUID: String?] = [:]
    /// 종류가 비어 있던 단축어를 키보드가 분류한 결과(`FieldFit`).
    var fieldTypes: [UUID: ClipboardItemType] = [:]
    /// 스택 단계의 글을 분류한 결과(`FieldFit.picks`).
    var textTypes: [String: ClipboardItemType] = [:]
    /// 빠른 줄 맨 앞에 선 것 중 스택의 한 단계만 넣을 것(`ContextSuggest`). 단축어 id → 단계.
    var contextSteps: [UUID: Int] = [:]
}

// MARK: - 아이폰 듀오: 접힌 선

/// 키보드 창에서 시스템이 알려 준 접힌 선 띠. 키보드 컨트롤러가 그릴 때마다 적는다.
///
/// 세로로 편 듀오에서는 키보드가 아래 판 안에만 서므로 나눌 일이 없다. 띠가 **세로로 지나갈 때**
/// (가로로 편 화면)만 `split` 이 생긴다.
/// ⚠️ 시스템에 묻는 길은 iOS 27.1 `reservedRegions(kind: .division)` 이다. 27.0 SDK 로도 빌드되게
///    ObjC 이름으로 부른다(앱 쪽 `DivisionProbe` 와 같은 방식).
@MainActor
final class KeyboardFoldState: ObservableObject {
    static let shared = KeyboardFoldState()

    struct Split: Equatable {
        /// 왼쪽 판 폭(키보드 뷰 좌표). 띠가 시작하는 자리다.
        let leadWidth: CGFloat
        /// 비우는 띠의 폭. 24pt 보다 얇게 두지 않는다.
        let band: CGFloat
    }

    @Published private(set) var split: Split?

    private init() {}

    /// 키보드 뷰를 기준으로 다시 읽는다.
    func update(from view: UIView) {
        let next = Self.verticalDivision(in: view).map { band -> Split in
            let width = max(24, band.width)
            return Split(leadWidth: max(0, band.midX - width / 2), band: width)
        }
        if next != split {
            if let next { print("📐 [KeyboardFoldState.update] 키보드를 접힌 선 양쪽으로 나눔: \(next)") }
            split = next
        }
    }

    /// 세로로 지나가는 접힌 선 띠(뷰 좌표). 없거나 가로로 지나가면 nil.
    private static func verticalDivision(in view: UIView) -> CGRect? {
        guard let kindClass = NSClassFromString("UIViewReservedRegionKind") as? NSObject.Type,
              kindClass.responds(to: NSSelectorFromString("divisionRegionKind")),
              let kind = kindClass.perform(NSSelectorFromString("divisionRegionKind"))?.takeUnretainedValue(),
              view.responds(to: NSSelectorFromString("reservedRegionsOfKind:")),
              let regions = view.perform(NSSelectorFromString("reservedRegionsOfKind:"), with: kind)?
                .takeUnretainedValue() as? [NSObject] else {
            return nil
        }
        for region in regions {
            let active = (region.value(forKey: "active") as? Bool) ?? true
            guard active, let frame = (region.value(forKey: "frame") as? NSValue)?.cgRectValue,
                  !frame.isEmpty, frame.height > frame.width,
                  frame.midX > 0, frame.midX < view.bounds.width else { continue }
            return frame
        }
        return nil
    }
}
