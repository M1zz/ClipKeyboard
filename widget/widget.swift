//
//  widget.swift
//  widget
//
//  Created by hyunho lee on 2/1/26.
//

import WidgetKit
import SwiftUI
import AppIntents

// MARK: - 체크 연두

extension Color {
    /// **체크 표시는 언제나 연두다.** 앱의 `Color.checkGreen` 과 같은 값이다.
    ///
    /// ⚠️ 왜 베껴 두는가: 위젯 타겟은 폴더가 통째로 동기화되는 그룹이라
    ///    (`PBXFileSystemSynchronizedRootGroup`) `ClipKeyboard/Extensions/ColorExtension.swift`
    ///    를 끌어다 쓸 수 없다. 값을 옮길 때는 **두 곳을 같이** 고칠 것.
    ///
    /// ⚠️ 진짜 연두(#9ACD32)는 흰 바탕에서 1.9:1 이라 안 보인다. 라이트는 읽히는 선까지
    ///    눌러 내린 연두, 다크는 마음껏 밝은 연두다(앱 쪽 `CheckGreenTests` 가 그 선을 지킨다).
    static var checkGreen: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0xA8/255, green: 0xE0/255, blue: 0x63/255, alpha: 1)
                : UIColor(red: 0x52/255, green: 0x90/255, blue: 0x1A/255, alpha: 1)
        })
    }

    /// 채워진 체크(`checkmark.circle.fill`) 안쪽 표시색.
    /// 흰색이면 다크의 밝은 연두 위에서 1.4:1 로 사라진다.
    static let checkOnGreen = Color(red: 0x10/255, green: 0x14/255, blue: 0x0A/255)
}

// MARK: - Timeline Provider

struct FavoriteMemoProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> FavoriteMemoEntry {
        FavoriteMemoEntry(
            date: Date(),
            memo: nil,
            configuration: SelectMemoIntent()
        )
    }

    func snapshot(for configuration: SelectMemoIntent, in context: Context) async -> FavoriteMemoEntry {
        let memo = loadSelectedMemo(configuration: configuration)
        return FavoriteMemoEntry(date: Date(), memo: memo, configuration: configuration)
    }

    func timeline(for configuration: SelectMemoIntent, in context: Context) async -> Timeline<FavoriteMemoEntry> {
        let now = Date()
        let memo = loadSelectedMemo(configuration: configuration)
        let copied = memo.map { CopyFeedback.justCopied(memoID: $0.id.uuidString, now: now) } ?? false

        // 방금 복사했으면 **두 칸**을 만든다 - 지금은 "복사됨", 잠시 뒤 원래 모습으로.
        // 한 칸만 두면 확인 문구가 다음 갱신(15분)까지 남아 거짓말이 된다.
        var entries = [FavoriteMemoEntry(date: now, memo: memo, configuration: configuration, justCopied: copied)]
        if copied {
            let revertAt = now.addingTimeInterval(CopyFeedback.window)
            entries.append(FavoriteMemoEntry(date: revertAt, memo: memo, configuration: configuration))
        }

        // 15분마다 갱신
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: now)!
        return Timeline(entries: entries, policy: .after(nextUpdate))
    }

    private func loadSelectedMemo(configuration: SelectMemoIntent) -> WidgetMemo? {
        if let selectedMemo = configuration.memo {
            return SharedMemoLoader.loadMemo(id: UUID(uuidString: selectedMemo.id) ?? UUID())
        }
        // 선택 없으면 첫 번째 즐겨찾기 메모 자동 선택
        return SharedMemoLoader.loadFavoriteMemos().first
    }
}

// MARK: - Timeline Entry

struct FavoriteMemoEntry: TimelineEntry {
    let date: Date
    let memo: WidgetMemo?
    let configuration: SelectMemoIntent
    /// 방금 복사했는가 - 위젯은 토스트를 띄울 수 없어 잠깐 문구를 바꿔 알린다.
    var justCopied: Bool = false
}

// MARK: - Widget Views

struct FavoriteMemoWidgetView: View {
    var entry: FavoriteMemoEntry
    @Environment(\.widgetFamily) var widgetFamily

    var body: some View {
        switch widgetFamily {
        case .accessoryCircular:
            accessoryCircularView
        case .accessoryRectangular:
            accessoryRectangularView
        case .accessoryInline:
            accessoryInlineView
        case .systemSmall:
            systemSmallView
        default:
            systemSmallView
        }
    }

    // MARK: - 잠금화면: 원형
    private var accessoryCircularView: some View {
        copyTap {
            ZStack {
                AccessoryWidgetBackground()
                if entry.justCopied {
                    Image(systemName: "checkmark")
                        .font(.title2)
                } else if entry.memo != nil {
                    Image(systemName: "doc.on.clipboard")
                        .font(.title2)
                } else {
                    Image(systemName: "heart.slash")
                        .font(.title3)
                }
            }
            // 그림만 있는 칸이라 VoiceOver 에는 무엇이 복사되는지 말로 알린다.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(circularAccessibilityLabel)
        }
    }

    private var circularAccessibilityLabel: String {
        if entry.justCopied { return NSLocalizedString("복사됨", comment: "Widget: copied confirmation") }
        if let memo = entry.memo { return memo.title }
        return NSLocalizedString("즐겨찾기 없음", comment: "No favorites widget")
    }

    // MARK: - 잠금화면: 직사각형
    private var accessoryRectangularView: some View {
        copyTap { rectangularContent }
    }

    private var rectangularContent: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let memo = entry.memo {
                HStack(spacing: 4) {
                    Image(systemName: entry.justCopied ? "checkmark.circle.fill" : "heart.fill")
                        .font(.caption2)
                        .accessibilityHidden(true)
                    Text(memo.title.widgetTemplateAttributed(font: .headline))
                        .font(.headline)
                        .lineLimit(1)
                }
                Text(entry.justCopied
                     ? AttributedString(NSLocalizedString("복사됨", comment: "Widget: copied confirmation"))
                     : memo.value.widgetTemplateAttributed(font: .body))
                    .font(.body)
                    .lineLimit(2)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 4) {
                    Image(systemName: "heart.slash")
                        .font(.caption2)
                        .accessibilityHidden(true)
                    Text(NSLocalizedString("즐겨찾기 없음", comment: "No favorites widget"))
                        .font(.headline)
                }
                Text(NSLocalizedString("단축어를 즐겨찾기에 추가하세요", comment: "Add memo to favorites"))
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - 잠금화면: 인라인
    // ⚠️ 인라인은 글자 한 줄만 허용해 버튼을 얹을 수 없다 - 여기만 앱을 여는 방식으로 남는다.
    private var accessoryInlineView: some View {
        Group {
            if let memo = entry.memo {
                Label(memo.title, systemImage: "heart.fill")
            } else {
                Label(
                    NSLocalizedString("즐겨찾기 없음", comment: "No favorites widget"),
                    systemImage: "heart.slash"
                )
            }
        }
        .widgetURL(copyURL)
    }

    private var emptyFavoritesText: some View {
        VStack(spacing: 4) {
            Text(NSLocalizedString("즐겨찾기 없음", comment: "No favorites widget"))
                .font(.body.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(NSLocalizedString("단축어를 즐겨찾기에 추가하세요", comment: "Add memo to favorites"))
                .font(.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.center)
    }

    // MARK: - 홈화면: Small (탭하면 그 자리에서 복사)
    private var systemSmallView: some View {
        copyTap { smallContent }
    }

    private var smallContent: some View {
        Group {
            if let memo = entry.memo {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: "heart.fill")
                            .font(.caption)
                            .foregroundStyle(.pink)
                            .accessibilityHidden(true)
                        Text(memo.title.widgetTemplateAttributed(font: .body.weight(.semibold)))
                            .font(.body)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                    }

                    Text(memo.value.widgetTemplateAttributed(font: .body))
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)

                    Spacer()

                    // 평소에는 비워 둔다. 복사한 직후에만 됐다고 말한다.
                    if entry.justCopied {
                        HStack {
                            Spacer()
                            Label(NSLocalizedString("복사됨", comment: "Widget: copied confirmation"),
                                  systemImage: "checkmark.circle.fill")
                                .font(.body)
                                .foregroundStyle(Color.checkGreen)
                        }
                    }
                }
            } else {
                // 즐겨찾기 없는 상태
                // 안내 글이 긴 언어에서는 그림을 빼고 글만 둔다.
                ViewThatFits(in: .vertical) {
                    VStack(spacing: 8) {
                        Image(systemName: "heart.slash")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                        emptyFavoritesText
                    }
                    emptyFavoritesText
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .widgetURL(copyURL)
    }

    // MARK: - 탭 동작

    /// 값이 있으면 **앱을 열지 않고 그 자리에서** 복사한다.
    ///
    /// ⚠️ 예전에는 `widgetURL` 로 앱을 띄운 뒤 복사했다. 계좌번호 하나 붙여넣자고
    ///    하던 일에서 튕겨 나갔다 돌아와야 했으니, 앱을 직접 여는 것과 별 차이가 없었다.
    ///
    /// 즐겨찾기가 없을 때만 앱을 연다 - 그때는 만들러 가야 하니 앱이 맞다.
    @ViewBuilder
    private func copyTap<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if let memo = entry.memo, !memo.isSecure {
            Button(intent: CopyMemoValueIntent(memoID: memo.id.uuidString)) {
                content()
            }
            .buttonStyle(.plain)
        } else {
            content().widgetURL(copyURL)
        }
    }

    // MARK: - URL (버튼을 못 얹는 인라인 위젯·즐겨찾기 없음 상태에서만)

    private var copyURL: URL? {
        if let memo = entry.memo {
            return URL(string: "clipkeyboard://copy?id=\(memo.id.uuidString)")
        }
        return URL(string: "clipkeyboard://")
    }
}

// MARK: - Widget Definition

struct FavoriteMemoWidget: Widget {
    let kind: String = "FavoriteMemoWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: SelectMemoIntent.self,
            provider: FavoriteMemoProvider()
        ) { entry in
            FavoriteMemoWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName(
            NSLocalizedString("즐겨찾기 단축어", comment: "Favorite memo widget name")
        )
        .description(
            NSLocalizedString("즐겨찾기 단축어를 탭하여 바로 복사합니다. 단축어를 왼쪽으로 밀어 즐겨찾기를 설정하세요.", comment: "Favorite memo widget description")
        )
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .systemSmall
        ])
    }
}

// MARK: - Preview

#Preview(as: .accessoryRectangular) {
    FavoriteMemoWidget()
} timeline: {
    FavoriteMemoEntry(
        date: .now,
        memo: WidgetMemo.preview,
        configuration: SelectMemoIntent()
    )
    FavoriteMemoEntry(
        date: .now,
        memo: nil,
        configuration: SelectMemoIntent()
    )
}

// MARK: - Preview Helper

extension WidgetMemo {
    static var preview: WidgetMemo? {
        let json = """
        {"id":"00000000-0000-0000-0000-000000000001","title":"계좌번호","value":"110-123-456789","isFavorite":true,"lastEdited":"2026-01-01T00:00:00Z","category":"계좌번호","isSecure":false}
        """
        return try? JSONDecoder().decode(WidgetMemo.self, from: json.data(using: .utf8)!)
    }
}

// MARK: - `{변수}` 칩

// 앱·키보드와 **같은 코드**(TemplatePlaceholder.swift)로 그린다. 위젯에는 앱 테마가
// 없으므로 색만 시스템 강조색으로 잡는다. 그래도 "중괄호는 안 보인다"는 규칙은 같다.
private extension String {
    func widgetTemplateAttributed(font: Font) -> AttributedString {
        templateAwareAttributed(accent: .accentColor,
                                accentSoft: Color.accentColor.opacity(0.15),
                                font: font)
    }
}
