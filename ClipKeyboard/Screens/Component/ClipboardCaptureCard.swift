//
//  ClipboardCaptureCard.swift
//  ClipKeyboard
//

import SwiftUI
import LeeoKit

/// 감지 타입 → 메모 제목(키) 자동 제안.
/// 이 앱의 핵심 루프는 "키(제목) 저장 → 탭하면 값 복사"이므로,
/// 복사한 내용의 타입에서 키를 추론해 제목 입력 마찰을 없앤다.
extension ClipboardItemType {
    /// "내 이메일", "내 계좌번호" 처럼 재사용 맥락의 제목을 제안한다.
    /// 개인 데이터성 타입은 "내 %@", 그 외(링크·송장 등)는 타입명 그대로.
    var suggestedMemoTitle: String {
        // ⚠️ 돈 · 신원이 걸린 것(계좌 · 카드 · IBAN …)에는 "내" 를 붙이지 않는다. 그 번호는
        //    송금하려고 복사한 **남의 것**일 때가 많다. 남의 계좌를 "내 계좌번호" 라 부르며
        //    저장하자고 하는 카드는 앱이 내 금융 정보를 집어 간 것처럼 읽혔다(1점 리뷰 "Scam", 2026-11).
        if isSensitive { return localizedName }
        switch self {
        case .text, .image, .url, .trackingNumber, .confirmationCode,
             .declarationNumber, .ipAddress, .vehiclePlate, .medicalRecord:
            return localizedName
        default:
            return String(format: NSLocalizedString("내 %@", comment: "Suggested memo title: My <type>"), localizedName)
        }
    }
}

/// "방금 복사함" 카드가 복사한 글을 **무엇이라고 부르고 어떻게 보일지** - 순수 함수.
///
/// 왜 따로 두나: 1점 리뷰가 이 카드를 "Scam" 이라 불렀다(2026-11). 앱을 열면 iOS 붙여넣기 허용 창
/// 다음에 돈 그림(💵)과 함께 숫자가 통째로 크게 서고, 한 번 누르면 "내 계좌번호" 로 저장됐다.
/// 그런데 계좌번호 판정은 숫자 10~14자리면 무엇이든 걸리는 약한 규칙이다(신뢰도 0.6).
/// 주문번호 · 송장번호를 복사해도 앱이 "당신의 계좌번호" 라고 우긴 셈이다.
///
/// 규칙
/// - 돈 · 신원이 걸린 종류인데 **확신이 없으면** 그냥 글로 부른다(그림 · 제목 · 저장 종류 모두).
/// - 확신이 있어도 카드에는 **끝 네 자리만** 보인다. 키보드의 붙여넣기 칩 · '최근' 페이지와 같은 규칙이다.
enum FreshClipboardPresentation {

    /// 이보다 낮으면 돈 · 신원이 걸린 종류라고 부르지 않는다.
    /// (`FeatureFit` 이 생체잠금을 권할 때 쓰는 문턱과 같다)
    static let sensitiveNamingConfidence = 0.7

    /// 카드가 부를 종류.
    static func displayedType(_ type: ClipboardItemType, confidence: Double) -> ClipboardItemType {
        if type.isSensitive && confidence < sensitiveNamingConfidence { return .text }
        return type
    }

    /// 카드에 보일 글. 돈 · 신원이 걸린 것은 끝 네 자리만. 저장되는 값은 원문 그대로다.
    static func preview(_ value: String, type: ClipboardItemType) -> String {
        guard type.isSensitive else { return value }
        let tail = String(value.filter { !$0.isWhitespace && !$0.isNewline }.suffix(4))
        return "\u{2022}\u{2022}\u{2022}\u{2022} " + tail
    }
}

/// 방금 복사한 글이 **만들어질 타일**의 모습으로 격자 첫 칸에 선다. 한 탭으로 메모로 저장.
/// 점선은 아직 안 만든 것이라는 뜻이고, 저장하면 이 자리에 진짜 타일이 앉는다.
/// 제목(키)은 감지 타입에서 자동 제안되어, 별도 입력 없이 바로 저장된다.
struct ClipboardCaptureCard: View {

    @Environment(\.appTheme) private var theme

    let value: String
    let detectedType: ClipboardItemType
    /// 자동 제안된 제목(키) - 원탭 저장 시 그대로 사용.
    let suggestedTitle: String
    /// 편집 화면에 채울 값. 다듬은 것(추적 꼬리표를 뗀 링크, 오늘 날짜를 빈칸으로 바꾼 글)이다.
    /// nil 이면 복사한 글 그대로.
    var editValue: String? = nil
    /// 편집 화면에 미리 골라 둘 카테고리. 비어 있으면 기본.
    var editCategory: String = ""
    /// 최근 7일 안에 이 글을 복사한 횟수(`RepeatCopyLedger`). 2 이상이면 한 줄로 짚어 준다.
    var repeatCopies: Int = 0
    let onDismiss: () -> Void
    /// 한 탭 즉시 저장 (제안된 제목으로).
    let onSaveDirect: () -> Void
    /// "편집"으로 진입 - 카드만 닫고 MemoAdd로 이동.
    let onEditTap: () -> Void
    /// "편집" 을 세우는가. 화면 이동 틀 밖(키보드 탭의 무대)에서는 갈 곳이 없어 뺀다.
    var showsEdit: Bool = true
    /// 이 시간이 지나면 저절로 사라진다. 그동안 테두리를 따라 선이 줄어든다.
    var lifetime: TimeInterval = ClipboardCaptureCard.defaultLifetime
    /// 시간이 다 됐다. 부르는 쪽이 "닫기" 와 같게 처리한다.
    var onTimeout: () -> Void = {}
    /// 격자 안이면 옆 타일과 같은 높이. 격자 밖(키보드 탭의 무대)은 nil 이라 내용만큼 선다.
    var cardHeight: CGFloat? = nil

    /// 떠 있는 시간(사용자 요청 2026-10-18: 10초 지나면 그냥 사라지게).
    static let defaultLifetime: TimeInterval = 10

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverOn
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// 세기 시작한 때. 테두리 선의 길이는 여기서 지난 시간으로 매 프레임 계산한다.
    ///
    /// ⚠️ `withAnimation` 으로 1 → 0 을 걸지 않는다. 카드가 화면에 그려지기 전에 걸린 애니메이션은
    ///    SwiftUI 가 건너뛰어 선이 처음부터 0 이었다(실측: 선이 아예 안 보였다).
    @State private var startedAt: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            headerRow
            preview
            Spacer(minLength: 0)
            saveButton
        }
        .padding(14)
        // 옆 타일과 높이를 맞춘다. 줄이 모자라면 미리보기가 먼저 줄어든다.
        // 손쉬운 사용의 큰 글씨는 격자가 한 열이라, 그때는 글이 잘리지 않게 늘어나게 둔다.
        .frame(maxWidth: .infinity,
               minHeight: cardHeight,
               maxHeight: dynamicTypeSize.isAccessibilitySize ? nil : cardHeight,
               alignment: .topLeading)
        .background(cardShape.fill(theme.surface))
        .overlay(
            cardShape.strokeBorder(Color.accentColor.opacity(0.35),
                                   style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
        )
        // 남은 시간. 테두리를 따라 은은한 선이 줄어든다. 시계처럼 읽히지 않게 숫자는 두지 않는다.
        .overlay {
            if counts && !reduceMotion, let startedAt {
                TimelineView(.animation) { context in
                    let elapsed = context.date.timeIntervalSince(startedAt)
                    cardShape
                        .trim(from: 0, to: max(0, 1 - elapsed / lifetime))
                        .stroke(Color.accentColor.opacity(0.55),
                                style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 2)
        // 글이 바뀌면(새로 복사하고 왔으면) 처음부터 다시 센다.
        .task(id: value) { await countDown() }
    }

    /// 옆 단축어 타일과 같은 모서리.
    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.radiusXl, style: .continuous)
    }

    /// 저절로 사라지는가. VoiceOver 를 켠 사람에게는 카드가 읽는 도중에 없어지면 안 된다.
    private var counts: Bool { lifetime > 0 && !voiceOverOn }

    private func countDown() async {
        guard counts else { return }
        startedAt = Date()
        try? await Task.sleep(for: .seconds(lifetime))
        guard !Task.isCancelled else { return }
        onTimeout()
    }

    // MARK: - Subviews

    /// 종류는 아이콘으로, 반복 복사는 횟수로. 타일 폭에 문장이 들어가지 않는다.
    private var headerRow: some View {
        HStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: detectedType.icon)
                    .foregroundColor(Color.fromName(detectedType.color))
                Text(NSLocalizedString("Just copied", comment: "Inline capture card: just copied hint"))
                    .foregroundColor(theme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(NSLocalizedString("Just copied", comment: "Inline capture card: just copied hint")
                                + ", " + detectedType.localizedName)

            if repeatCopies >= RepeatCopyLedger.Threshold.repeatCopies {
                Label("\(repeatCopies)", systemImage: AppSymbol.clockArrowCirclepath)
                    .labelStyle(.titleAndIcon)
                    .foregroundColor(theme.accent)
                    .lineLimit(1)
                    .accessibilityLabel(String(format: NSLocalizedString("이번 주에 %d번째 복사한 글이에요",
                                                                         comment: "Clipboard capture card: the same text was copied N times within 7 days"),
                                               repeatCopies))
            }

            Spacer(minLength: 0)

            // 내용의 일부인 작은 닫기. 누르는 자리만 넉넉히 잡고 줄 높이는 늘리지 않는다.
            Button(action: onDismiss) {
                Image(systemName: AppSymbol.xmark)
                    .foregroundColor(theme.textFaint)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.squish)
            .padding(-14)
            .accessibilityLabel(NSLocalizedString("Dismiss", comment: "Inline capture card: dismiss button"))
        }
        .font(.caption.weight(.semibold))
    }

    /// 글을 누르면 제목을 고쳐 저장하는 화면으로. 갈 곳이 없는 무대에서는 글만 보인다.
    @ViewBuilder
    private var preview: some View {
        if showsEdit {
            FoldLink {
                MemoAdd(insertedKeyword: suggestedTitle, insertedValue: editValue ?? value,
                        insertedCategory: editCategory.isEmpty ? "텍스트" : editCategory)
            } label: {
                previewText
            }
            .buttonStyle(.squish)
            .simultaneousGesture(TapGesture().onEnded { onEditTap() })
            .accessibilityHint(NSLocalizedString("편집", comment: "Inline capture card: edit before saving"))
        } else {
            previewText
        }
    }

    private var previewText: some View {
        Text(FreshClipboardPresentation.preview(value, type: detectedType))
            .font(.subheadline.weight(.medium))
            .foregroundColor(theme.text)
            .lineLimit(3)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 한 탭 즉시 저장 - 제안된 제목으로 바로 메모 생성.
    /// ⚠️ 줄바꿈을 허용하지 않는다. 글자를 키운 화면에서 세 줄로 접혀 단추가 원이 됐었다.
    private var saveButton: some View {
        Button(action: onSaveDirect) {
            HStack(spacing: 4) {
                Image(systemName: AppSymbol.plus)
                    .font(.caption2.weight(.bold))
                    .accessibilityHidden(true)
                Text(NSLocalizedString("단축어로 저장", comment: "Inline capture card: save as memo (one tap)"))
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundColor(Color.accentForeground)
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(Color.accentColor)
            .clipShape(Capsule())
            .contentShape(Rectangle().inset(by: -5))
        }
        .buttonStyle(.squish)
        .accessibilityHint(
            String(format: NSLocalizedString("%@ 제목으로 바로 저장", comment: "VoiceOver hint: save with suggested title"), suggestedTitle)
        )
    }
}

// MARK: - 목록 밖에서 같은 카드를 보이기

/// "방금 복사함" 카드를 **목록 밖(키보드 탭의 무대)** 에서도 보이게 하는 통로.
///
/// 클립보드를 읽고 저장하는 일은 목록의 뷰모델이 한다(`ClipKeyboardListViewModel.checkFreshClipboard`).
/// 목록은 무대 밑에 늘 깔려 있어 앱에 들어올 때마다 그 확인이 돈다. 무대는 여기서 결과만 본다.
///
/// ⚠️ 무대가 클립보드를 따로 읽지 않는다. 두 곳이 읽으면 iOS 의 "붙여넣기 허용?" 이 두 번 뜬다.
@MainActor
final class FreshClipboardOffer: ObservableObject {
    static let shared = FreshClipboardOffer()
    private init() {}

    struct Snapshot: Equatable {
        let value: String
        let detectedType: ClipboardItemType
        let suggestedTitle: String
        let repeatCopies: Int
    }

    @Published private(set) var snapshot: Snapshot?
    private weak var owner: ClipKeyboardListViewModel?

    func update(from viewModel: ClipKeyboardListViewModel) {
        owner = viewModel
        let next: Snapshot? = viewModel.hasFreshClipboard ? Snapshot(
            value: viewModel.value,
            detectedType: viewModel.clipboardDetectedType,
            suggestedTitle: viewModel.suggestedClipboardTitle,
            repeatCopies: viewModel.clipboardRepeatCopies) : nil
        if next != snapshot { snapshot = next }
    }

    func save(into category: String) { owner?.saveClipboardAsMemo(into: category) }
    func dismiss() { owner?.dismissClipboardCapture() }
}

#if DEBUG
struct ClipboardCaptureCard_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            ClipboardCaptureCard(
                value: "example@test.com",
                detectedType: .email,
                suggestedTitle: "내 이메일",
                onDismiss: {},
                onSaveDirect: {},
                onEditTap: {}
            )
            .padding()
        }
    }
}
#endif
