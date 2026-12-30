//
//  MemoAddComponents.swift
//  ClipKeyboard
//
//  MemoAdd에서 분리한 보조 입력 컴포넌트(토글 행/토큰 버튼/플레이스홀더 에디터/
//  붙여넣을 내용 입력). 메인 폼은 MemoAdd.swift 유지.
//

import SwiftUI
import UIKit
import PhotosUI
import LeeoKit

// MARK: - Toggle Option Row

struct ToggleOptionRow: View {
    let activeIcon: String
    let inactiveIcon: String
    let title: String
    let description: String
    let activeColor: Color
    @Binding var isOn: Bool

    @Environment(\.appTheme) private var theme

    var body: some View {
        HStack {
            Image(systemName: isOn ? activeIcon : inactiveIcon)
                .font(.title3)
                .foregroundColor(isOn ? activeColor : .secondary)
                .frame(width: 32)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .fontWeight(.medium)
                Text(description)
                    .font(.body)
                    .foregroundColor(theme.textMuted)
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(theme.surfaceAlt)
        .cornerRadius(theme.radiusMd)
        // 행 전체를 단일 스위치로 묶어 VoiceOver가 "제목, 켬/끔, 스위치"로 읽게 함
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(isOn
            ? NSLocalizedString("켬", comment: "Toggle state: on")
            : NSLocalizedString("끔", comment: "Toggle state: off")
        )
        .accessibilityHint(description)
        .modifier(ToggleTraitModifier())
    }
}

/// `.isToggle` 트레이트를 iOS 17+ 에서만 적용하는 modifier.
struct ToggleTraitModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17, *) {
            content.accessibilityAddTraits(.isToggle)
        } else {
            content
        }
    }
}

// 플레이스홀더 값 편집기
// MARK: - Quick Insert Token Button

struct QuickInsertTokenButton: View {
    let token: String
    let isNumeric: Bool
    /// 저장해 둔 값의 개수. nil 이면 숫자를 붙이지 않는다(아직 안 쓰는 빈칸).
    var valueCount: Int? = nil
    /// **색으로 가르는 두 갈래.** 내가 이미 쓰는 빈칸인가, 앱이 권하는 빈칸인가.
    ///
    /// ⚠️ 둘을 같은 색으로 두면 안 된다. 하나는 누르는 순간 **예전 값이 따라오는 것**이고
    ///    다른 하나는 이름만 들어가는 것이라, 결과가 다르다. 결과가 다르면 보이는 것도 달라야 한다.
    var tone: Tone = .suggested
    let action: () -> Void

    enum Tone {
        /// 이미 쓰고 있는 빈칸 - 키컬러.
        case mine
        /// 앱이 권하는 빈칸 - 회색.
        case suggested
    }

    @Environment(\.appTheme) private var theme

    private var foreground: Color { tone == .mine ? theme.accent : .secondary }
    private var background: Color { tone == .mine ? theme.accentSoft : Color.secondary.opacity(0.12) }
    private var border: Color {
        tone == .mine ? theme.accent.opacity(0.45) : Color.secondary.opacity(0.25)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: isNumeric ? "number" : "list.bullet")
                    .font(.system(.caption2, weight: .semibold))
                    .accessibilityHidden(true)
                // 중괄호 없이 변수명만 칩으로 표시(삽입은 {…} 형태 그대로).
                Text(token.strippingTemplateBraces)
                    .font(.body.weight(.medium))
                if let valueCount, valueCount > 0 {
                    Text("\(valueCount)")
                        .font(.caption2.weight(.semibold))
                        .leeoRolling(valueCount)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(theme.accent.opacity(0.18)))
                }
            }
            .foregroundColor(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(background)
            .cornerRadius(theme.radiusSm)
            .overlay(
                RoundedRectangle(cornerRadius: theme.radiusSm)
                    .strokeBorder(border, lineWidth: 1)
            )
        }
        .accessibilityLabel(accessibilityText)
        .accessibilityHint(tone == .mine
            ? NSLocalizedString("탭하면 이 빈칸이 들어가고, 저장해 둔 값도 함께 따라옵니다",
                                comment: "Insert existing placeholder hint")
            : NSLocalizedString("탭하면 커서 자리에 빈칸이 들어갑니다",
                                comment: "Quick insert token button hint"))
    }

    private var accessibilityText: String {
        guard let valueCount, valueCount > 0 else { return token }
        return String(format: NSLocalizedString("%1$@, 저장된 값 %2$d개",
                                                comment: "Placeholder chip with value count (a11y)"),
                      token.strippingTemplateBraces, valueCount)
    }
}

// MARK: - 이미 쓰는 빈칸

/// 이미 쓰고 있는 빈칸을 늘어놓고, 눌러서 그대로 가져다 쓰게 한다.
///
/// 왜 필요한가: 빈칸의 값은 **이름으로** 묶인다(`placeholder_values_{이름}`). 그래서 다른
/// 단축어에서 쓰던 `{회사명}` 을 그대로 치면 값이 따라온다. 문제는 그걸 알려 주는 자리가
/// 없어서, 이름을 조금 다르게 적는 순간(`{회사 이름}`) 값이 갈라진다는 것이다.
/// 목록으로 내밀면 손으로 칠 일이 없어지고, 이름도 갈라지지 않는다.
///
/// ⚠️ 값이 있는 빈칸이 앞에 온다(`PlaceholderCatalog` 가 정렬한다). 처음 쓰는 사람에게는
///    아무것도 안 보인다 - 빈 목록에 자리를 내주지 않는다.
struct UsedPlaceholderBar: View {
    let onInsert: (String) -> Void

    @Environment(\.appTheme) private var theme
    @State private var items: [PlaceholderSummary] = []

    var body: some View {
        Group {
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(NSLocalizedString("이미 쓰는 빈칸", comment: "Placeholders already in use label"))
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundColor(theme.textMuted)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(items) { item in
                                QuickInsertTokenButton(token: item.token,
                                                       isNumeric: item.isNumeric,
                                                       valueCount: item.valueCount,
                                                       tone: .mine) {
                                    onInsert(item.token)
                                    #if os(iOS)
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    #endif
                                }
                            }
                        }
                        .padding(.horizontal, 1)   // 테두리가 잘리지 않게
                    }

                    Text(NSLocalizedString("누르면 그 빈칸이 들어가고, 예전에 넣어 둔 값도 함께 따라와요",
                                           comment: "Placeholders already in use hint"))
                        .font(.caption)
                        .foregroundColor(theme.textFaint)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        let memos = (try? MemoStore.shared.load(type: .memo)) ?? []
        items = PlaceholderCatalog.insertable(from: memos)
    }
}

struct PlaceholderValueEditor: View {
    let placeholder: String
    @Binding var values: [String]
    @Environment(\.appTheme) private var theme
    @State private var newValue: String = ""
    @State private var isAdding: Bool = false

    private var isNumeric: Bool { TemplateVariableProcessor.isNumericToken(placeholder) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(placeholder.strippingTemplateBraces)
                    .font(.body)
                    .fontWeight(.semibold)

                // 타입 뱃지 - 숫자 입력 vs 선택지
                HStack(spacing: 4) {
                    Image(systemName: isNumeric ? "number" : "list.bullet")
                        .font(.system(.caption2, weight: .semibold))
                        .accessibilityHidden(true)
                    Text(isNumeric
                         ? NSLocalizedString("숫자 입력", comment: "Numeric placeholder badge")
                         : NSLocalizedString("선택지", comment: "Selection placeholder badge"))
                        .font(.system(.caption2, weight: .semibold))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color.secondary.opacity(0.12))
                .cornerRadius(theme.radiusXs)

                Spacer()

                Button {
                    isAdding.toggle()
                } label: {
                    Image(systemName: isAdding ? "xmark.circle.fill" : "plus.circle.fill")
                        .foregroundColor(isAdding ? .red : .accentColor)
                }
                .accessibilityLabel(isAdding
                    ? NSLocalizedString("입력 취소", comment: "Cancel value input")
                    : NSLocalizedString("값 추가", comment: "Add combo value button"))
            }

            // 값 목록
            if !values.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(values, id: \.self) { value in
                            HStack(spacing: 6) {
                                Text(value)
                                    .font(.body)

                                Button {
                                    values.removeAll { $0 == value }
                                } label: {
                                    Image(systemName: AppSymbol.xmarkCircleFill)
                                        .font(.caption2)
                                        .foregroundColor(.red)
                                }
                                .accessibilityLabel(String(format: NSLocalizedString("%@ 삭제", comment: "Delete value"), value))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.accentColor.opacity(0.1))
                            .cornerRadius(theme.radiusMd)
                        }
                    }
                }
            }

            // 값 추가
            if isAdding {
                HStack(spacing: 8) {
                    TextField(NSLocalizedString("값 입력", comment: "Placeholder value input"), text: $newValue)
                        .clipRoundedField()
                        .font(.body)

                    Button {
                        if !newValue.isEmpty && !values.contains(newValue) {
                            values.append(newValue)
                            newValue = ""
                            isAdding = false
                        }
                    } label: {
                        Text(NSLocalizedString("추가", comment: "Add"))
                            .font(.body)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(newValue.isEmpty ? Color.gray : Color.accentColor)
                            .foregroundColor(.white)
                            .cornerRadius(theme.radiusSm)
                    }
                    .disabled(newValue.isEmpty)
                }
            }
        }
        .padding()
        .background(theme.surface)
        .cornerRadius(theme.radiusSm)
    }
}

// MARK: - 새면 곤란한 값

/// 카드번호처럼 새면 곤란한 값을 저장할 때 서는 칸.
///
/// 하는 일은 셋이다. 이 값이 어디에 있는지 말하고(약속), 카드번호면 함께 넣을 것을 더 받고
/// (유효기간 · CVC · 비밀번호 앞 2자리), 이 기기 밖으로 내보내지 않게 하는 스위치를 둔다.
///
/// ⚠️ 약속 문구는 스위치 상태를 그대로 따른다. 켜져 있지 않은데 "이 기기에만" 이라고 말하지 않는다.
///    켜지 않아도 참인 것은 "저희에게는 오지 않는다" 까지다(백업 · 동기화는 그 사람의 iCloud 로 간다).
/// ⚠️ CVC 는 넣고 싶은 사람만 넣는다. 꼭 채워야 하는 칸처럼 보이지 않게 그 말을 같이 둔다. 비밀번호 전체는 받지 않는다.
struct SensitiveValueSection: View {
    let isCard: Bool
    @Binding var expiry: String
    @Binding var cvc: String
    @Binding var pinPrefix: String
    @Binding var deviceOnly: Bool
    /// 카드 칸을 못 쓰는 요금제. 칸을 누르면 `onLockedTap`.
    let detailsLocked: Bool
    let onLockedTap: () -> Void

    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            promise
            if isCard { cardFields }
            ToggleOptionRow(
                activeIcon: AppSymbol.lockIphone,
                inactiveIcon: AppSymbol.iphone,
                title: NSLocalizedString("이 기기에만 두기", comment: "Toggle on the snippet editor: keep this snippet only on this device, out of iCloud backup and sync"),
                description: NSLocalizedString("앱의 iCloud 백업과 다른 기기에 싣지 않아요", comment: "Toggle description: this snippet is left out of the app's iCloud backup and is not synced to the user's other devices"),
                activeColor: .green,
                isOn: $deviceOnly
            )
        }
    }

    /// 이 값이 어디에 있는가. 스위치를 따라 바뀐다.
    private var promise: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: AppSymbol.lockShieldFill)
                .font(.title3)
                .foregroundColor(.green)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(deviceOnly
                     ? NSLocalizedString("이 기기 밖으로 내보내지 않아요", comment: "Privacy promise headline when the snippet is kept on this device only")
                     : NSLocalizedString("저희에게는 오지 않아요", comment: "Privacy promise headline: the snippet's content is never sent to the app's developer"))
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundColor(theme.text)
                Text(deviceOnly
                     ? NSLocalizedString("앱의 iCloud 백업에도, 다른 기기에도 싣지 않아요. 저희에게도 오지 않아요.", comment: "Privacy promise body when kept on this device only: not in the app's iCloud backup, not synced to other devices, never sent to the developer")
                     : NSLocalizedString("iCloud 백업이나 동기화를 켜 두었다면 내 iCloud에만 실려요.", comment: "Privacy promise body when not device-only: if the user turned on iCloud backup or sync, it goes only to the user's own iCloud"))
                    .font(.footnote)
                    .foregroundColor(theme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(Color.green.opacity(0.08))
        .cornerRadius(theme.radiusMd)
        .accessibilityElement(children: .combine)
    }

    private var cardFields: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    field(NSLocalizedString("유효기간", comment: "Card expiry date field label")) {
                        TextField("", text: $expiry, prompt: Text(verbatim: "MM/YY"))
                            .keyboardType(.numberPad)
                            .onChange(of: expiry) { _, new in
                                let formatted = CardDetails.formatExpiry(new)
                                if formatted != new { expiry = formatted }
                            }
                    }
                    field(NSLocalizedString("CVC (선택)", comment: "Optional field label: the card's 3 or 4 digit security code. Keep CVC as is.")) {
                        SecureField("", text: $cvc, prompt: Text(verbatim: "•••"))
                            .keyboardType(.numberPad)
                            .onChange(of: cvc) { _, new in
                                let formatted = CardDetails.formatCVC(new)
                                if formatted != new { cvc = formatted }
                            }
                    }
                }
                field(NSLocalizedString("비밀번호 앞 2자리", comment: "Field label: the first two digits of the card PIN, which Korean online payment forms ask for")) {
                    SecureField("", text: $pinPrefix, prompt: Text(verbatim: "••"))
                        .keyboardType(.numberPad)
                        .onChange(of: pinPrefix) { _, new in
                            let formatted = CardDetails.formatPinPrefix(new)
                            if formatted != new { pinPrefix = formatted }
                        }
                }
            }
            .disabled(detailsLocked)
            .overlay {
                if detailsLocked {
                    // 못 쓰는 요금제: 칸 자리를 누르면 요금제를 보여 준다.
                    Button(action: onLockedTap) { Color.clear.contentShape(Rectangle()) }
                        .accessibilityLabel(NSLocalizedString("카드 정보 함께 넣기", comment: "Paywall title: keep a card's expiry date and first two PIN digits with the card number so one key enters them in turn"))
                }
            }
            Text(NSLocalizedString("키보드에서 누를 때마다 채운 칸이 차례로 들어가요.", comment: "Card details hint: each tap on the keyboard key enters the next filled field in order (card number, expiry date, CVC, PIN digits)"))
                .font(.body)
                .foregroundColor(theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            Text(NSLocalizedString("CVC는 원할 때만 넣으세요. 이 기기에만 잠가서 보관해요. 비밀번호 전체는 저장하지 마세요.", comment: "Card details note: the CVC is optional and is kept locked on this device only; do not save the full PIN"))
                .font(.body)
                .foregroundColor(theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func field<Input: View>(_ label: String, @ViewBuilder input: () -> Input) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(label)
                    .font(.footnote)
                    .foregroundColor(theme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if detailsLocked {
                    Text(verbatim: "Pro")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(theme.accent)
                }
            }
            input()
                .font(.body.monospacedDigit())
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(theme.surfaceAlt)
                .cornerRadius(theme.radiusSm)
                .accessibilityLabel(label)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Content Input Section

struct ContentInputSection: View {
    @Binding var value: String
    let selectedCategory: String
    @Binding var isFocused: Bool
    @Binding var autoDetectedType: ClipboardItemType?
    @Binding var autoDetectedConfidence: Double
    @Binding var attachedImages: [ImageWrapper]
    /// 붙인 동영상(`MemoAddViewModel.attachedVideoURL`). 있으면 동영상이 값이고 글 칸은 숨는다.
    @Binding var attachedVideoURL: URL?
    /// 편집 중인 단축어의 동영상이 이 기기에 없다(다른 기기에서 만든 것).
    var hasMissingVideo: Bool = false
    /// 이 기기에 없던 동영상을 지웠다.
    var onRemoveMissingVideo: (() -> Void)?
    /// 템플릿 작성 모드 - 숫자형 카테고리여도 글자/{변수}를 칠 수 있게 기본 키보드를 강제한다.
    var forceTextKeyboard: Bool = false
    /// 처음 만드는 사람을 짚어 주는 중이면 지금 걸음(`MemoAddCoach.swift`).
    /// 이 칸은 **값을 가져오는 줄**과 **실제 내용**으로 나뉘어서 걸음도 둘이다.
    var coachStep: MemoAddCoachStep?
    /// 사진에서 값을 담았다. 그 값이 여권·카드처럼 가려야 할 것이면 부르는 쪽이 잠금을 켠다.
    var onValueFromPhoto: ((String) -> Void)?
    /// 열리면서 바로 띄울 고르기. 단순한 화면의 붙이기 메뉴에서 넘어올 때 쓴다. 띄운 뒤 비운다.
    var pendingAttach: Binding<AttachKind?> = .constant(nil)

    /// 값으로 붙일 수 있는 것.
    enum AttachKind { case image, video }

    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// v4.0.8: 현재 value가 카테고리의 샘플 값과 동일한지 - 매번 판정.
    /// 사용자가 수정하면 자동으로 false. 우연히 샘플과 같아지면 다시 true (드문 케이스).
    private var isSampleValue: Bool {
        Constants.isSampleValue(value, forCategory: selectedCategory)
    }

    @State private var showImagePicker = false
    @State private var showVideoPicker = false
    @State private var videoPickerItem: PhotosPickerItem?
    /// 고른 동영상을 줄이는 중. 몇 초~몇십 초 걸린다.
    @State private var isPreparingVideo = false
    @State private var showToast = false
    @State private var toastMessage = ""

    // 사진 속 글자로 값 채우기 - 사진을 **붙이는** 것(attachedImages)과 다른 일이다.
    // 저쪽은 그림을 값으로 삼고, 이쪽은 그림에서 글자만 꺼내 텍스트 값으로 넣는다.
    /// 값이 서면 그 길(카메라 · 보관함)로 사진을 골라 글자를 읽는다(`PhotoTextPicker`).
    @State private var photoTextSource: PhotoTextSource?
    @State private var isRecognizingText = false
    /// 치는 동안 미뤄 둔 자동 분류. 손을 멈추면 한 번 돈다(`scheduleClassify`).
    @State private var classifyTask: Task<Void, Never>?

    /// 긴 글은 칠 때마다 분류하지 않고, 0.25초 손을 멈추면 한 번 분류한다.
    ///
    /// ⚠️ 예전에는 한 글자마다 정규식 20개 남짓으로 본문 전체를 다시 분류했다. 긴 글을
    ///    붙여 넣고 고칠 때 글자마다 그만큼 돌았다.
    /// ⚠️ 짧은 글은 그 자리에서 분류한다. 비용이 작고, 미루면 치자마자 저장할 때 이전 글의
    ///    분류가 남아 엉뚱한 카테고리로 갈 수 있다(`MemoAddViewModel.determineFinalCategory`).
    private func scheduleClassify(_ newValue: String) {
        classifyTask?.cancel()
        guard !newValue.isEmpty else { return }
        if newValue.count < 200 {
            let classification = ClipboardClassificationService.shared.classify(content: newValue)
            autoDetectedType = classification.type
            autoDetectedConfidence = classification.confidence
            return
        }
        classifyTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            let classification = ClipboardClassificationService.shared.classify(content: newValue)
            autoDetectedType = classification.type
            autoDetectedConfidence = classification.confidence
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 라벨 - 이 값이 단축어를 탭했을 때 붙여넣어지는 내용.
            HStack(spacing: 8) {
                Text(NSLocalizedString("붙여넣을 내용", comment: "Content label: what gets pasted when user taps the memo"))
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(theme.textMuted)

                Spacer()

                // 클립보드에 있는 것을 그대로 담는다. **무엇인지 맞히지 않는다.**
                //
                // `PasteButton` 은 시스템이 붙여넣기를 대신 처리하므로 "붙여넣기 허용?"
                // 프롬프트가 뜨지 않는다. 우리가 `UIPasteboard` 를 직접 읽으면 매번 묻는다.
                PasteButton(payloadType: String.self) { strings in
                    guard let first = strings.first, !first.isEmpty else { return }
                    // 이미 적은 것을 지우지 않는다. 비어 있을 때만 채우고, 아니면 뒤에 잇는다.
                    value = value.isEmpty ? first : value + "\n" + first
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.capsule)
                .controlSize(.small)

                sourceMenu
            }

            // 인식은 몇 초 걸릴 수 있다 - 아무 반응이 없으면 눌린 줄 모르고 다시 누른다.
            if isRecognizingText {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(NSLocalizedString("사진에서 글자를 읽는 중…", comment: "Recognizing text in photo"))
                        .font(.subheadline)
                        .foregroundColor(theme.textMuted)
                }
                .accessibilityElement(children: .combine)
            }

            // 줄이는 데 시간이 걸린다. 반응이 없으면 다시 누른다.
            if isPreparingVideo {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(NSLocalizedString("동영상을 준비하는 중…", comment: "Preparing (compressing) attached video"))
                        .font(.body)
                        .foregroundColor(theme.textMuted)
                }
                .accessibilityElement(children: .combine)
            }

            if let attachedVideoURL {
                AttachedVideoRow(
                    url: attachedVideoURL,
                    onReplace: { showVideoPicker = true },
                    onRemove: { removeAttachedVideo() }
                )
            } else if hasMissingVideo {
                MissingVideoRow(
                    onReplace: { showVideoPicker = true },
                    onRemove: { onRemoveMissingVideo?() }
                )
            }

            if selectedCategory == "이미지" {
                // ── "이미지" 카테고리: 풀-이미지 모드 ──
                if let firstImage = attachedImages.first {
                    VStack(spacing: 12) {
                        Image(uiImage: firstImage.image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxHeight: 300)
                            .cornerRadius(theme.radiusMd)
                            .overlay(
                                RoundedRectangle(cornerRadius: theme.radiusMd)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )

                        HStack(spacing: 12) {
                            Button {
                                showImagePicker = true
                            } label: {
                                HStack {
                                    Image(systemName: AppSymbol.photoBadgePlus)
                                    Text(NSLocalizedString("이미지 변경", comment: "Change image"))
                                }
                                .font(.body)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.accentColor.opacity(0.1))
                                .foregroundColor(.accentColor)
                                .cornerRadius(theme.radiusSm)
                            }

                            Button {
                                withAnimation(reduceMotion ? nil : .default) { attachedImages.removeAll() }
                            } label: {
                                HStack {
                                    Image(systemName: AppSymbol.trash)
                                    Text(NSLocalizedString("이미지 제거", comment: "Remove image"))
                                }
                                .font(.body)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.red.opacity(0.1))
                                .foregroundColor(.red)
                                .cornerRadius(theme.radiusSm)
                            }
                        }
                    }
                    .padding(.vertical, 12)
                } else {
                    // 아직 이미지 미선택 - 큰 placeholder
                    Button {
                        showImagePicker = true
                    } label: {
                        VStack(spacing: 16) {
                            Image(systemName: AppSymbol.photoOnRectangleAngled)
                                .font(.system(size: 60))
                                .foregroundColor(.gray.opacity(0.5))

                            Text(NSLocalizedString("이미지를 선택하세요", comment: "Select an image"))
                                .font(.headline)
                                .foregroundColor(theme.textMuted)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 250)
                        .background(theme.surfaceAlt)
                        .cornerRadius(theme.radiusMd)
                        .overlay(
                            RoundedRectangle(cornerRadius: theme.radiusMd)
                                .strokeBorder(Color.accentColor.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                        )
                    }
                    .buttonStyle(.squish)
                }
            } else {
                // 일반 카테고리: 텍스트 + 선택적 이미지 첨부
                if let firstImage = attachedImages.first {
                    HStack(spacing: 10) {
                        Image(uiImage: firstImage.image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 72, height: 72)
                            .cornerRadius(theme.radiusSm)
                            .clipped()

                        VStack(alignment: .leading, spacing: 6) {
                            Text(NSLocalizedString("배경 이미지", comment: "Attached image label"))
                                .font(.body)
                                .foregroundColor(theme.textMuted)
                            HStack(spacing: 8) {
                                Button {
                                    showImagePicker = true
                                } label: {
                                    Label(NSLocalizedString("변경", comment: "Change image"), systemImage: AppSymbol.photoBadgePlus)
                                        .font(.body)
                                        .foregroundColor(.accentColor)
                                }
                                Button {
                                    withAnimation(reduceMotion ? nil : .default) { attachedImages.removeAll() }
                                } label: {
                                    Label(NSLocalizedString("제거", comment: "Remove image"), systemImage: AppSymbol.trash)
                                        .font(.body)
                                        .foregroundColor(.red)
                                }
                            }
                        }
                        Spacer()
                    }
                    .padding(10)
                    .background(theme.surfaceAlt)
                    .cornerRadius(theme.radiusMd)
                }

                // v4.0.8: 샘플 값이면 안내 배너 - "수정해서 사용하세요"
                if isSampleValue {
                    HStack(spacing: 8) {
                        Image(systemName: AppSymbol.pencilTip)
                            .font(.body)
                            .foregroundColor(.orange)
                        Text(NSLocalizedString("샘플: 수정해서 사용하세요", comment: "Sample value hint"))
                            .font(.body)
                            .fontWeight(.semibold)
                            .foregroundColor(Color("OrangeText"))
                        Spacer()
                        Button {
                            value = ""
                        } label: {
                            Text(NSLocalizedString("지우기", comment: "Clear sample"))
                                .font(.caption2)
                                .foregroundColor(Color("OrangeText"))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.orange.opacity(0.15))
                                .cornerRadius(theme.radiusXs)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.08))
                    .cornerRadius(theme.radiusSm)
                }

                // 이미지를 값으로 첨부하면 텍스트 값 입력은 비활성화(숨김) - 이미지가 곧 값.
                // 동영상도 마찬가지다.
                if attachedImages.isEmpty && attachedVideoURL == nil && !hasMissingVideo {
                // 텍스트 테마: syntax highlighting + 동적 높이 입력칸.
                // [Your Name] 같은 더미 placeholder는 빨간 굵은 글씨로 강조 - 사용자가
                // "여기는 직접 수정해야 한다"는 걸 즉시 인지. iOS TextField는 attributed
                // 표시를 지원 안 해 UITextView wrapper로 처리.
                #if os(iOS)
                HighlightedTextEditor(
                    text: $value,
                    placeholder: placeholderText,
                    keyboardType: keyboardTypeForTheme,
                    isFocused: $isFocused
                )
                .frame(minHeight: 60, maxHeight: 240)
                .padding(.horizontal, 4)
                .padding(.vertical, 4)
                .background(theme.surfaceAlt)
                .cornerRadius(theme.radiusMd)
                .memoAddCoachRipple(coachStep == .content, radius: theme.radiusMd)
                .accessibilityLabel(NSLocalizedString("붙여넣을 내용", comment: "Content label: what gets pasted when user taps the memo"))
                .onChange(of: value) { _, newValue in
                    // 카드번호·IBAN 처럼 모양이 정해진 값은 적는 대로 다듬는다(`ValueFormat`).
                    // 다듬은 값이 다시 들어오면 그때 분류한다 - 한 번 고친 값은 그대로라 돌지 않는다.
                    if let formatted = formattedValue(newValue), formatted != newValue {
                        value = formatted
                        return
                    }
                    scheduleClassify(newValue)
                }
                #else
                TextField(placeholderText, text: $value, axis: .vertical)
                    .font(.body)
                    .lineLimit(2...10)
                    // 붙여넣을 원문 - 자동 수정이 내용을 훼손하지 않게.
                    .autocorrectionDisabled()
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .background(theme.surfaceAlt)
                    .cornerRadius(theme.radiusMd)
                    .accessibilityLabel(NSLocalizedString("붙여넣을 내용", comment: "Content label: what gets pasted when user taps the memo"))
                    .onChange(of: value) { _, newValue in scheduleClassify(newValue) }
                #endif
                }

                // 큰 "이미지 추가" 버튼은 "내용 추가"(콤보 단계 추가, MemoAdd 쪽)로 대체됨.
                // 이미지 첨부는 헤더 우측 아이콘(클립보드/사진 라이브러리)으로 계속 가능.
            }
        }
        .sheet(isPresented: $showImagePicker) {
            ImagePickerView { image in
                if let image = image {
                    withAnimation(reduceMotion ? nil : .default) {
                        attachedImages.append(ImageWrapper(image: image))
                        value = "" // 이미지를 값으로 쓰므로 텍스트 값은 비운다.
                        removeAttachedVideo() // 값은 하나다. 그림을 붙이면 동영상은 뗀다.
                    }
                }
            }
        }
        .onAppear {
            switch pendingAttach.wrappedValue {
            case .image: showImagePicker = true
            case .video: showVideoPicker = true
            case nil: break
            }
            pendingAttach.wrappedValue = nil
        }
        .photosPicker(isPresented: $showVideoPicker, selection: $videoPickerItem, matching: .videos)
        .onChange(of: videoPickerItem) { _, item in
            guard let item else { return }
            videoPickerItem = nil
            importVideo(item)
        }
        // 사진 속 글자 읽기 - 고른 사진은 **첨부하지 않는다.** 글자만 꺼내 쓰고 사진은 버린다.
        .photoTextPicker(source: $photoTextSource, isRecognizing: $isRecognizingText,
                         onPick: { picked in
                             value = picked
                             onValueFromPhoto?(picked)
                         },
                         onAppend: { line in
                             // 두 줄짜리 주소처럼 여러 줄이 한 값일 때 - 줄바꿈으로 잇는다.
                             value = value.isEmpty ? line : value + "\n" + line
                             onValueFromPhoto?(value)
                         })
        .overlay(
            // Toast 메시지
            VStack {
                if showToast {
                    Text(toastMessage)
                        .font(.body)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.8))
                        .foregroundColor(.white)
                        .cornerRadius(theme.radiusSm)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .padding(.top, 8)
                }
                Spacer()
            }
            .animation(.easeInOut, value: showToast)
        )
    }

    /// 글자를 치는 대신 값을 채우는 길 셋(스캔 · 이미지 · 동영상)을 모은 메뉴. 라벨 줄의 붙여넣기 옆에 선다.
    ///
    /// ⚠️ 예전엔 설명이 붙은 두 줄짜리 행 셋이 본문 칸 위에 늘 서 있었다. 대부분 글 한 줄을
    ///    적으러 오는 화면이라, 안 쓰는 길이 본문 칸을 아래로 밀었다. 이름만 남겨 메뉴 하나로 접는다.
    ///
    /// ⚠️ 붙여넣기는 옆의 `PasteButton` 이 맡는다. 본문을 길게 눌러 붙이는 길도 그대로 있다.
    private var sourceMenu: some View {
        Menu {
            // 사진 속 글자 → 값. 계좌번호·카드번호처럼 **보고 옮겨 적던 것**이
            // 이 앱에 들어오는 가장 흔한 경로라 위에 둔다. 사진은 남지 않는다.
            Menu {
                Section {
                    Button {
                        photoTextSource = .library
                    } label: {
                        Label(NSLocalizedString("사진 보관함에서", comment: "Read text from photo library"),
                              systemImage: AppSymbol.photo)
                    }
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Button {
                            photoTextSource = .camera
                        } label: {
                            Label(NSLocalizedString("카메라로 찍어서", comment: "Read text using the camera"),
                                  systemImage: AppSymbol.cameraViewfinder)
                        }
                    }
                } header: {
                    // 사진을 고르기 **전에** 무슨 일이 일어나는지 알려 준다.
                    // 찍고 나서야 알면, 필요한 글자가 안 나오게 찍은 뒤다.
                    Text(NSLocalizedString("필요한 글자만 손가락으로 문질러 담아요",
                                           comment: "Read-text menu header: smear to pick"))
                }
            } label: {
                Label(NSLocalizedString("스캔해서 글자 넣기", comment: "Scan text into the value row title"),
                      systemImage: AppSymbol.textViewfinder)
            }
            .disabled(isRecognizingText)

            // 그림 자체가 값이 되는 길. 위와 달리 사진이 **남는다.**
            Button {
                showImagePicker = true
            } label: {
                Label(NSLocalizedString("이미지 붙이기", comment: "Attach image row title"),
                      systemImage: AppSymbol.photoBadgePlus)
            }

            // 동영상 자체가 값이 되는 길. 키보드에서 누르면 클립보드에 복사된다.
            // 사용자 요청(2026-11, 중국어): "啥时候能快捷发视频"
            Button {
                showVideoPicker = true
            } label: {
                Label(NSLocalizedString("동영상 붙이기", comment: "Attach video row title"),
                      systemImage: AppSymbol.videoBadgePlus)
            }
            .disabled(isPreparingVideo)
        } label: {
            Image(systemName: AppSymbol.plus)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(theme.accent)
                .frame(width: 30, height: 30)
                .background(Circle().fill(theme.accentSoft))
                .contentShape(Circle())
        }
        .accessibilityLabel(NSLocalizedString("사진에서 가져오기", comment: "Bulk import: OCR section header"))
        // 안 골라도 되는 자리다. 직접 칠 사람은 안내 띠를 눌러 지나간다.
        .memoAddCoachRipple(coachStep == .inputMethod, radius: 15)
    }

    // Toast 메시지 표시
    // MARK: - Video

    /// 고른 동영상을 줄여 붙인다. 실패하면 말하고 지금 붙은 것은 그대로 둔다.
    private func importVideo(_ item: PhotosPickerItem) {
        isPreparingVideo = true
        Task { @MainActor in
            defer { isPreparingVideo = false }
            do {
                let prepared = try await VideoAttachmentImport.prepare(item)
                withAnimation(reduceMotion ? nil : .default) {
                    removeAttachedVideo()
                    attachedVideoURL = prepared
                    // 값은 하나다. 동영상을 붙이면 그림과 글은 뗀다.
                    attachedImages.removeAll()
                    value = ""
                }
            } catch {
                print("❌ [ContentInputSection.importVideo] \(error)")
                showToastMessage(VideoAttachmentImport.message(for: error))
            }
        }
    }

    /// 붙인 동영상을 뗀다. 아직 저장 안 한 임시 파일이면 지운다(저장된 파일은 지우지 않는다).
    private func removeAttachedVideo() {
        if let url = attachedVideoURL, !VideoStore.isStored(url) {
            try? FileManager.default.removeItem(at: url)
        }
        attachedVideoURL = nil
        if hasMissingVideo { onRemoveMissingVideo?() }
    }

    private func showToastMessage(_ message: String) {
        toastMessage = message
        showToast = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showToast = false
        }
    }

    private var placeholderText: String {
        guard let type = ClipboardItemType(rawValue: selectedCategory) else {
            return NSLocalizedString("내용을 입력하세요", comment: "Default placeholder")
        }

        switch type {
        case .email: return "example@email.com"
        case .phone: return AppLanguage.contentLanguageCode == "ko" ? "010-1234-5678" : "+1 555 123 4567"
        case .address: return NSLocalizedString("서울시 강남구 테헤란로 123", comment: "Address placeholder")
        case .url: return "https://example.com"
        case .creditCard: return "1234-5678-9012-3456"
        case .bankAccount: return "123-456789-12-345"
        case .passportNumber: return "M12345678"
        case .declarationNumber: return "P123456789012"
        case .postalCode: return "12345"
        case .name: return NSLocalizedString("홍길동", comment: "Name placeholder")
        case .birthDate: return "1990-01-01"
        case .taxID: return "123-45-6789"
        case .insuranceNumber: return "A12345678"
        case .vehiclePlate: return NSLocalizedString("12가1234", comment: "Vehicle plate placeholder")
        case .ipAddress: return "192.168.0.1"
        case .membershipNumber: return "M123456"
        case .trackingNumber: return "1Z999AA10123456784"
        case .confirmationCode: return "ABC123XYZ"
        case .medicalRecord: return "MR-2024-001"
        case .employeeID: return "E12345"
        default: return NSLocalizedString("내용을 입력하세요", comment: "Default placeholder")
        }
    }

    /// 모양이 정해진 값이면 그 모양으로 다듬은 글. 아니면 nil(건드리지 않는다).
    ///
    /// ⚠️ 템플릿(`{`)이나 여러 줄 글은 건드리지 않는다. 카드번호 칸에 적힌 안내 문장까지
    ///    숫자만 남기고 지워 버리면 그건 돕는 게 아니다.
    private func formattedValue(_ text: String) -> String? {
        guard !forceTextKeyboard,
              !text.contains("{"), !text.contains("\n"),
              let format = ValueFormat(category: selectedCategory) else { return nil }
        return format.format(text)
    }

    private var keyboardTypeForTheme: UIKeyboardType {
        // 템플릿 작성 중이거나 본문에 {변수}가 있으면 글자 입력이 필요하므로 항상 기본 키보드.
        if forceTextKeyboard || value.contains("{") { return .default }
        if let format = ValueFormat(category: selectedCategory) { return format.keyboardType }
        guard let type = ClipboardItemType(rawValue: selectedCategory) else {
            return .default
        }

        switch type {
        case .email: return .emailAddress
        case .phone, .creditCard, .bankAccount, .postalCode, .taxID, .insuranceNumber: return .numberPad
        case .ipAddress: return .decimalPad
        case .url: return .URL
        case .birthDate: return .numberPad
        default: return .default
        }
    }
}

// MARK: - OCR Text Picker Sheet

/// 캡쳐/첨부 이미지에서 OCR로 인식된 텍스트 중 메모 값으로 담을 줄을 고르는 시트.
/// 여러 줄을 선택해 합칠 수 있다(예: 주소처럼 여러 줄로 나뉜 값).
struct OCRTextPickerSheet: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let candidates: [String]
    /// 선택한 줄들을 값으로 담는다.
    let onApply: ([String]) -> Void

    @State private var selected: Set<Int> = []

    var body: some View {
        sheetBody
            .foldSheetCompanion(title: NSLocalizedString("입력될 결과", comment: "Live preview header"),
                                value: selected.sorted().compactMap { candidates.indices.contains($0) ? candidates[$0] : nil }) {
                FoldLinesCompanion(lines: $0)
            }
    }

    @ViewBuilder
    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(NSLocalizedString("이미지에서 인식한 텍스트예요. 단축어 값으로 담을 줄을 골라주세요.", comment: "OCR picker subtitle"))
                        .font(.body)
                        .foregroundColor(theme.textMuted)
                        .padding(.bottom, 4)

                    ForEach(Array(candidates.enumerated()), id: \.offset) { index, line in
                        row(index: index, line: line)
                    }

                    Spacer(minLength: 90)
                }
                .padding(16)
            }
            .background(theme.bg.ignoresSafeArea())
            .navigationTitle(NSLocalizedString("값 선택", comment: "OCR picker title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(NSLocalizedString("취소", comment: "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(NSLocalizedString("모두", comment: "OCR picker: select all")) {
                        if selected.count == candidates.count {
                            selected.removeAll()
                        } else {
                            selected = Set(candidates.indices)
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                applyButton
            }
        }
    }

    private func row(index: Int, line: String) -> some View {
        let isOn = selected.contains(index)
        return Button {
            HapticManager.shared.light()
            if isOn { selected.remove(index) } else { selected.insert(index) }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(.title3))
                    .foregroundColor(isOn ? Color.checkGreen : theme.textFaint)
                    .accessibilityHidden(true)
                Text(line)
                    .font(.body)
                    .foregroundColor(theme.text)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
            .background(theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: theme.radiusMd, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.radiusMd, style: .continuous)
                    .stroke(isOn ? Color.accentColor.opacity(0.5) : theme.divider, lineWidth: isOn ? 1.5 : 0.5)
            )
        }
        .buttonStyle(.squish)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityLabel(line)
        .accessibilityHint(NSLocalizedString("탭하면 값에 담기/제외", comment: "VoiceOver: toggle OCR line"))
    }

    private var applyButton: some View {
        let count = selected.count
        return Button {
            let lines = candidates.enumerated()
                .filter { selected.contains($0.offset) }
                .map { $0.element }
            onApply(lines)
            dismiss()
        } label: {
            Text(count > 0
                 ? String(format: NSLocalizedString("선택한 %d줄 담기", comment: "OCR picker apply button (count)"), count)
                 : NSLocalizedString("줄을 골라주세요", comment: "OCR picker apply button (none)"))
                .font(.body.weight(.semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(count > 0 ? Color.accentColor : Color.gray)
                .clipShape(RoundedRectangle(cornerRadius: theme.radiusMd, style: .continuous))
        }
        .buttonStyle(.squish)
        .disabled(count == 0)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .translucentBackground(.regularMaterial)
    }
}

// MARK: - 배운 캐럿 자리 스위치

/// 키보드가 스스로 배운 "넣은 뒤 캐럿이 설 자리"를 끄고 켜는 줄.
///
/// ⚠️ 이건 **끄는 스위치이지 켜는 스위치가 아니다.** 켜는 일은 사용자가 같은 자리로
///    세 번 돌아갔을 때 앱이 알아서 한다. 여기까지 오는 사람은 "왜 커서가 여기 서지?"를
///    묻는 사람이라, 답 한 줄과 되돌리는 길만 있으면 된다.
///
/// ⚠️ `CursorMemory` 는 관찰 가능한 물건이 아니라(App Group UserDefaults 다) 상태를
///    여기서 들고 있어야 스위치가 즉시 반응한다.
struct CursorMemoryToggleRow: View {
    let memoId: UUID
    @State private var isOn: Bool = true

    var body: some View {
        ToggleOptionRow(
            activeIcon: AppSymbol.textCursor,
            inactiveIcon: AppSymbol.textCursor,
            title: NSLocalizedString("넣은 뒤 커서 자리 기억", comment: "Learned caret position toggle"),
            description: NSLocalizedString("여기서 자주 이어 쓰셔서 커서를 그 자리에 세워요", comment: "Learned caret position toggle description"),
            activeColor: .accentColor,
            isOn: Binding(
                get: { isOn },
                set: { newValue in
                    isOn = newValue
                    if newValue { CursorMemory.turnOn(for: memoId) }
                    else { CursorMemory.turnOff(for: memoId) }
                }
            )
        )
        .onAppear { isOn = !(CursorMemory.learned(for: memoId)?.off ?? false) }
    }
}

// MARK: - 쓴 줄 (쓰면 지우기)

/// 쓰면 지우기로 이미 나간 줄들. 줄마다 되살리기, 머리에 모두 되살리기.
///
/// 사용자 요청(2026-11, 중국어): 잘못 눌러 나간 코드를 되살리고, 다 쓴 목록을 처음으로 돌리고 싶다.
/// 버튼 하나("처음으로")만 두지 않은 까닭: 쿠폰처럼 한 번 준 코드는 돌아오면 안 된다. 그래서 줄마다 고른다.
struct UsedLinesSection: View {
    let lines: [String]
    let onRestore: (Int) -> Void
    let onRestoreAll: () -> Void

    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(format: NSLocalizedString("쓴 줄 %d개", comment: "Header: lines already used on a consume-on-use snippet"),
                            lines.count))
                    .font(.body.weight(.medium))
                Spacer()
                Button(NSLocalizedString("모두 되살리기", comment: "Button: put every used line back")) {
                    HapticManager.shared.success()
                    onRestoreAll()
                }
                .font(.body)
            }
            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                HStack {
                    Text(line)
                        .font(.body)
                        .foregroundColor(theme.textMuted)
                        .strikethrough(true, color: theme.textMuted)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    Button {
                        HapticManager.shared.success()
                        onRestore(index)
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.body.weight(.semibold))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(String(format: NSLocalizedString("%@ 되살리기", comment: "VoiceOver: put this used line back"), line))
                }
            }
            Text(NSLocalizedString("되살린 줄은 다음에 가장 먼저 들어가요. 저장해야 남아요.",
                                   comment: "Footer: restored line goes first next time, needs save"))
                .font(.body)
                .foregroundColor(theme.textMuted)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(theme.surfaceAlt)
        .cornerRadius(theme.radiusMd)
    }
}
