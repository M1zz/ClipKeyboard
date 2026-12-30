//
//  MemoCardSurface.swift
//  ClipKeyboard
//
//  단축어 카드의 **얼굴**. 제스처는 없다, 그리기만 한다.
//
//  세 화면이 같은 얼굴을 쓴다: 목록 격자(탭·꾹 누르기), 순서 바꾸기(흔들림·드래그),
//  여러 개 고르기(체크). 손이 닿는 방식만 다르고 카드가 어떻게 생겼는지는 하나여야 한다.
//
//  ⚠️ `ClipKeyboardList` 안에 있던 것을 꺼냈다. 거기서는 화면이 쥐고 있는 열댓 개의
//     상태를 아무 데서나 집어 쓸 수 있어서, 카드 하나를 고치려면 3,400줄짜리 화면을
//     통째로 읽어야 했다. 여기서는 **필요한 것을 다 받아 온다.** 무엇에 기대는지가
//     생성자 한 줄에 다 적혀 있고, 그게 이 파일이 존재하는 이유다.
//

import LeeoKit
import SwiftUI

struct MemoCardSurface: View {

    let memo: Memo

    /// 지금 만들어 둔 카테고리 목록. 색과 심볼이 이 목록에서의 자리로 정해진다
    /// (`categoryTint` · `categorySymbol`), 그래서 이름만으로는 못 그린다.
    let categories: [String]

    /// 카드 높이 - 디스플레이 설정(작게 110 / 보통 140 / 크게 180).
    let cardHeight: CGFloat

    /// 메모 구분 표시 - 타입 아이콘·즐겨찾기·카테고리 심볼을 윗줄에 세울지.
    let showsVisualCues: Bool

    /// 내용 힌트 자리를 둘지. 켜져 있으면 보여줄 것이 없어도 자리는 잡는다
    /// (카드마다 높이가 들쭉날쭉하면 격자가 흔들린다).
    let showsContentHint: Bool

    /// 내용을 늘 보일지. false 면 잠깐 맺혔다 사라진다.
    let contentAlwaysVisible: Bool

    /// 목록 뒤에 사진이 깔려 있는가 - 글자 뒤 할로를 깔지 정하는 데만 쓴다.
    let hasListBackground: Bool

    /// 이 카드가 지금 내용 대신 동전을 보여줄 차례인가(금고 스킨).
    let showsCoin: Bool

    /// 재정렬 격자용 경량 렌더링 - 내용 힌트와 동전을 생략한다.
    /// 흔들림(repeatForever 회전)과 매 프레임 경합하는 비용을 줄여 드래그를 매끄럽게.
    let lightweight: Bool

    @Environment(\.appTheme) private var theme
    /// 설정 ▸ 손쉬운 사용 ▸ 디스플레이 및 텍스트 크기 ▸ 색상 없이 구별.
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    /// 미리 써 보기: 링크 단축어에 그 페이지의 제목과 그림을 얹는다(`LinkPreviewStore`). 기본은 꺼짐.
    @AppStorage(LeeoPreview.key(LinkPreviewStore.featureID)) private var linkPreviewOn = false
    @State private var loadedLink: LinkPreview?

    init(memo: Memo,
         categories: [String],
         cardHeight: CGFloat,
         showsVisualCues: Bool,
         showsContentHint: Bool,
         contentAlwaysVisible: Bool = false,
         hasListBackground: Bool,
         showsCoin: Bool = false,
         lightweight: Bool = false) {
        self.memo = memo
        self.categories = categories
        self.cardHeight = cardHeight
        self.showsVisualCues = showsVisualCues
        self.showsContentHint = showsContentHint
        self.contentAlwaysVisible = contentAlwaysVisible
        self.hasListBackground = hasListBackground
        self.showsCoin = showsCoin
        self.lightweight = lightweight
    }

    // MARK: - Body

    @ViewBuilder
    var body: some View {
        let imageFileName = memo.imageFileNames.first ?? memo.imageFileName ?? ""
        let hasImage = !imageFileName.isEmpty

        // ⚠️ 카드는 **단색 면 하나**다. 유리도, 두께도, 그림자도, 타입 테두리도 없다.
        //    종류(템플릿·콤보·보안)는 좌상단 아이콘이, 카테고리는 색이 말한다.
        //
        //    예외는 스택 하나다. 여러 값을 차례로 넣는 단축어라 **여러 장이 쌓인 묶음**으로
        //    보여야 한 장짜리와 손이 다르게 간다(`stackedCard`).
        Group {
            if memo.isStack {
                stackedCard(imageFileName: imageFileName, hasImage: hasImage)
            } else {
                face(imageFileName: imageFileName, hasImage: hasImage, minHeight: cardHeight)
            }
        }
        // 기간이 지난 것은 흐리게. 쓸 수 없다는 것이 한눈에 보여야 한다.
        .opacity(memo.isExpired ? 0.45 : 1)
        .task(id: linkURL) {
            loadedLink = nil
            // 순서 바꾸기 격자는 새로 부르지 않는다(이미 받은 것만 그린다)
            guard let linkURL, !lightweight else { return }
            loadedLink = await LinkPreviewStore.shared.preview(for: linkURL)
        }
    }

    // MARK: - 링크 미리보기

    private var linkURL: URL? {
        linkPreviewOn ? LinkPreviewStore.link(in: memo) : nil
    }

    private var link: LinkPreview? {
        guard let linkURL else { return nil }
        return loadedLink ?? LinkPreviewStore.shared.cached(linkURL)
    }

    /// 카드 한 장의 얼굴.
    private func face(imageFileName: String, hasImage: Bool, minHeight: CGFloat) -> some View {
        let link = self.link
        // 페이지 그림도 사진 카드와 같은 규칙을 따른다(흰 글자, 그늘)
        let hasPhoto = hasImage || link?.image != nil
        let onColor = isColored(hasImage: hasPhoto)

        return VStack(alignment: .leading, spacing: 0) {
            if showsCueRow {
                cueRow(onColor: onColor)
                Spacer(minLength: 16)
            }
            titleRow(onColor: onColor)
            if let link, !showsCoin {
                Spacer(minLength: 8)
                Text(link.title)
                    .font(.body)
                    .lineLimit(1)
                    .foregroundColor(onColor ? .white.opacity(0.85) : .secondary)
                    .frame(height: ContentHintPreview.zoneHeight)
            } else if showsContentHint {
                Spacer(minLength: 8)
                hintZone(onColor: onColor)
            }
        }
        // 유리 카드 글자 가독성 - 유리는 뒤 배경(사진·색)에 따라 글자가 묻힐 수 있어,
        // 글 내용 뒤에 은은한 할로를 깐다. 언제 까는지는 `textHaloColor` 참고.
        .modifier(CardTextHalo(color: textHaloColor(hasImage: hasPhoto, onColor: onColor)))
        .padding(16)
        // 모든 메모 셀 동일 높이: 제목 2줄(최대 콘텐츠)보다 큰 값으로 floor를 잡아
        // 1줄·2줄 제목 모두 같은 높이로 정렬되게 한다. (제목은 2줄로 제한)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        // 배경은 단색이 그대로 얼굴이다(사진 카드는 사진).
        //
        // ⚠️ 예전에는 텍스트 카드에 `glassEffect` 를 얹었다. 걷어낸 이유는 그 유리가
        //    **뒤를 실시간으로 읽어야** 하기 때문이다. 카테고리 페이지를 넘길 때는 옆
        //    페이지가 지어졌다 헐리기를 반복하는데, 그 사이 유리가 읽을 뒤가 없어
        //    카드가 번쩍인다. `CardGlass` 주석에 그 증상이 이미 적혀 있었고
        //    (0.27~0.67초 동안 잿빛), 변형을 `.clear` 에서 `.regular` 로 바꿔 완화했을 뿐
        //    없애지는 못했다. 유리를 안 쓰면 읽을 뒤가 없어도 될 일이 없다.
        //
        //    색 정체성(즐겨찾기 분홍·카테고리 색)은 그대로다. 유리의 tint 로 내던 것을
        //    `cardBackground` 가 단색으로 낸다. 같은 규칙, 같은 색이다.
        .background {
            if let image = link?.image {
                CardPhoto(image: image, shade: CardPhoto.pageShade)
            } else {
                cardBackground(imageFileName: imageFileName, hasImage: hasImage)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: theme.radiusXl, style: .continuous))
        // 카드를 바탕에서 살짝 띄운다. 색이 없는 카드는 바탕과 같은 흰 면이라, 그림자가
        // 없으면 어디까지가 한 장인지 경계로만 읽어야 했다.
        //
        // ⚠️ 옅고 낮게. 진한 그림자는 카드를 단추가 아니라 **떠 있는 판**으로 만들고,
        //    격자에서 여덟 장이 한꺼번에 떠 있으면 그것대로 시끄럽다.
        .shadow(color: Self.shadowColor(isDark: theme.isDark), radius: 4, x: 0, y: 2)
    }

    /// 윗줄(타입 아이콘 · 하트 · 카테고리 심볼)을 세울지.
    ///
    /// 구분 표시는 기본이 꺼짐이라, 그대로면 즐겨찾기와 카테고리는 **카드 색으로만** 구별된다.
    /// '색상 없이 구별'을 켠 사람에게는 색이 뜻하는 것이 있는 카드에 한해 윗줄을 세워
    /// 하트 · 카테고리 심볼로 같은 것을 모양으로도 알려 준다.
    private var showsCueRow: Bool {
        if showsVisualCues { return true }
        return differentiateWithoutColor && (memo.isFavorite || hasCustomCategory)
    }

    /// 카드 그림자 색. 어두운 테마에서는 더 진하게 - 어두운 바탕에서 옅은 그림자는 안 보인다.
    static func shadowColor(isDark: Bool) -> Color {
        Color.black.opacity(isDark ? 0.34 : 0.10)
    }

    // MARK: - 스택

    /// 스택 한 칸에서 뒷장이 앞장보다 오른쪽 아래로 밀려나는 거리.
    /// 3 이다. 5 로 두니 두께가 도드라져 입체 카드로 읽혔다. 스택인 줄만 알면 된다.
    static let stackStep: CGFloat = 3

    /// 여러 장이 쌓인 스택 카드.
    ///
    /// **바깥 크기는 한 장짜리 카드와 똑같다.** 그 안에서 앞장이 두 칸만큼 작아져 왼쪽 위에
    /// 붙고, 뒤로 두 장이 한 칸씩 오른쪽 아래로 밀려 쌓인다. 맨 뒷장의 오른쪽 아래 모서리가
    /// 한 장짜리 카드의 오른쪽 아래 모서리와 같은 자리에 온다.
    ///
    /// ⚠️ 뒷장을 카드 **밖으로** 빼지 않는다. 밖으로 비치게 하면 격자에서 스택만 한 뼘 크고,
    ///    줄 간격(12pt)을 먹어 아랫줄 카드에 닿는다. 같은 칸 안에서 쌓아야 격자가 흔들리지 않는다.
    /// ⚠️ 뒷장은 앞장보다 옅게 칠한다. 같은 색이면 한 덩어리로 붙어 보여 장 구분이 사라진다.
    private func stackedCard(imageFileName: String, hasImage: Bool) -> some View {
        let step = Self.stackStep
        let depth = step * 2
        let tint = stackSheetTint(hasImage: hasImage)
        let shape = RoundedRectangle(cornerRadius: theme.radiusXl, style: .continuous)

        return face(imageFileName: imageFileName, hasImage: hasImage, minHeight: cardHeight - depth)
            // 앞장은 두 칸만큼 작게, 왼쪽 위에.
            .padding(.trailing, depth)
            .padding(.bottom, depth)
            // 뒷장 둘. 앞장과 같은 크기로, 한 칸씩 오른쪽 아래로 민다.
            .background(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    // 뒷장에도 그림자를 준다. 같은 평면에 색만 옅은 면을 깔면 겹쳐 보이지 않고
                    // 그냥 옅은 테두리로 읽힌다. 층마다 그림자가 있어야 쌓인 것이 된다.
                    shape
                        .fill(tint.opacity(0.12))
                        .padding(.leading, depth)
                        .padding(.top, depth)
                        .shadow(color: Self.shadowColor(isDark: theme.isDark), radius: 3, x: 0, y: 1)
                    shape
                        .fill(tint.opacity(0.22))
                        .padding(.leading, step)
                        .padding(.top, step)
                        .padding(.trailing, step)
                        .padding(.bottom, step)
                        .shadow(color: Self.shadowColor(isDark: theme.isDark), radius: 3, x: 0, y: 1)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }

    /// 뒷장의 색. 앞장이 색을 가지면 그 색을, 무색·사진 카드는 테마의 옅은 글자색을 쓴다
    /// (무색 카드 뒤에 같은 흰 면을 깔면 밝은 배경에서 안 보인다).
    private func stackSheetTint(hasImage: Bool) -> Color {
        if !hasImage {
            if memo.isFavorite { return .clipFavorite }
            if hasCustomCategory { return categoryTint(for: memo.category, in: categories) }
        }
        return theme.textFaint
    }

    // MARK: - 줄 셋

    /// 구분 표시 ON일 때만 서는 윗줄(좌: 타입 아이콘 / 우: 즐겨찾기·카테고리 심볼).
    private func cueRow(onColor: Bool) -> some View {
        HStack(alignment: .top, spacing: 4) {
            // 보안 메모는 제목 왼쪽 자물쇠로 표시하므로 상단 타입 아이콘에서는 생략(중복 방지).
            if !memo.isSecure {
                typeIcon(onColor: onColor)
            }
            Spacer()
            if memo.isFavorite {
                Image(systemName: AppSymbol.heartFill)
                    .font(.title2)
                    .foregroundColor(onColor ? .white.opacity(0.9) : .clipFavorite)
                    .accessibilityHidden(true)
            } else if hasCustomCategory {
                // 카테고리에 이모지 · 그림을 골랐으면 그것을, 아니면 카테고리 심볼.
                if let icon = customCategoryIcon(for: memo.category), icon.symbolName == nil {
                    SnippetIconView(icon: icon, size: 26)
                } else {
                    Image(systemName: categorySymbol(for: memo.category, in: categories))
                        .font(.title2)
                        .foregroundColor(onColor
                            ? .white.opacity(0.85)
                            : categoryTint(for: memo.category, in: categories))
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private func titleRow(onColor: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            // 보안 단축어 자물쇠 - **구분 표시 설정과 무관하게 언제나 보인다.**
            //
            // ⚠️ 예전에는 구분 표시가 켜져 있을 때만 그렸다. 그 설정은 기본이 꺼짐이라,
            //    대부분의 사람에게 보안 단축어와 보통 단축어가 **겉으로 구별되지 않았다.**
            //    구분 표시는 "있으면 좋은 꾸밈"을 켜는 스위치지, 잠겨 있다는 사실을
            //    감출 스위치가 아니다.
            //    (목록 행 모양은 원래부터 봉랍을 늘 보여 준다, `MemoRowView`)
            if memo.isSecure {
                Image(systemName: AppSymbol.lockFill)
                    .font(.title3)
                    .foregroundColor(onColor ? .white.opacity(0.9) : theme.textMuted)
                    .accessibilityHidden(true)
            }
            // 사용자가 고른 아이콘 - 구분 표시 설정과 무관하게 **고른 사람에게는 늘** 보인다.
            if let icon = SnippetIcon(raw: memo.icon) {
                SnippetIconView(icon: icon, size: 26, tint: onColor ? .white : theme.text)
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 8 }
            }
            // 템플릿 변수 {…}는 카드 제목에서도 원문이 아닌 칩(하이라이트)으로.
            Text(memo.title.templateAwareAttributed(theme: theme, font: .title2.weight(.semibold)))
                .font(.title2.weight(.semibold))
                .foregroundColor(onColor ? .white : theme.text)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            // 쓰면 지우기 단축어는 몇 장 남았는지가 곧 내용이다.
            if memo.isExpired {
                CardBadge(text: CardBadge.expired, onColor: onColor)
            } else if let remaining = memo.remainingUses {
                CardBadge(text: CardBadge.remaining(remaining), onColor: onColor)
            }
        }
    }

    /// 제목 아래 내용 힌트 - 카드가 화면에 2초쯤 머물면 한 번 살며시 맺혔다가
    /// 흩어지듯 사라진다(이번 등장에서는 끝). 설정(메모 표시)에서 켜기/끄기.
    ///
    /// 방금 쓴 카드는 이 자리에 **내용 대신 동전**을 보여준다. 겹쳐 얹으면 내용이
    /// 안 읽히고, 옆에 두면 카드 높이가 흔들린다. 같은 자리를 번갈아 쓰면 둘 다 해결된다.
    @ViewBuilder
    private func hintZone(onColor: Bool) -> some View {
        if !lightweight, showsCoin {
            VaultCardBadge(savedSeconds: VaultLedger.earnedSeconds(for: memo),
                           onColor: onColor)
                .frame(height: ContentHintPreview.zoneHeight, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.opacity.combined(with: .scale(scale: 0.7, anchor: .leading)))
        } else if !lightweight, let hint = Self.fishbowlText(for: memo) {
            ContentHintPreview(text: hint, seed: memo.id.hashValue, onColor: onColor,
                               alwaysVisible: contentAlwaysVisible)
        } else {
            Color.clear.frame(height: ContentHintPreview.zoneHeight)
        }
    }

    /// 키보드 키와 **같은 그림**을 쓴다 (DesignSystem/MemoTypeStyle.swift).
    private func typeIcon(onColor: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: MemoTypeStyle.symbolName(for: memo))
                .font(.title2)
                .foregroundStyle(onColor ? Color.white.opacity(0.9) : theme.textFaint)
        }
        .accessibilityHidden(true)
    }

    // MARK: - 색 고르기

    private var hasCustomCategory: Bool {
        CategoryStore.shared.isFeatureEnabled && categories.contains(memo.category)
    }

    /// 카드 배경이 짙은 색(컬러드)인지 - 글자·아이콘 색을 여기서 갈라 정한다.
    /// 색은 '카테고리'를 뜻한다. 타입(템플릿·콤보)은 색이 아니라 좌상단 아이콘으로 구분하고,
    /// 보안은 색이 아니라 자물쇠 심볼로만 구분한다(카드 색은 카테고리를 따른다).
    private func isColored(hasImage: Bool) -> Bool {
        if hasImage { return true }
        if memo.isFavorite { return true }
        return hasCustomCategory
    }

    /// 글자 뒤 할로 색. nil 이면 할로를 아예 깔지 않는다(`CardTextHalo` 참고).
    ///
    /// - 사진 카드: 자체 그라디언트가 가독성을 책임진다 → 없음
    /// - 색 카드(즐겨찾기·카테고리): 흰 글자라 어두운 할로
    /// - 무색 카드: **뒤에 사진이 깔렸을 때만.** 민 바탕에서는 테마 배경색과 같은 색이라
    ///   보이지도 않으면서 카드마다 화면 밖 합성만 한 번씩 더 만든다.
    private func textHaloColor(hasImage: Bool, onColor: Bool) -> Color? {
        if hasImage { return nil }
        if onColor { return Color.black.opacity(0.55) }
        return hasListBackground ? theme.bg : nil
    }

    @ViewBuilder
    private func cardBackground(imageFileName: String, hasImage: Bool) -> some View {
        if hasImage {
            // 그늘(가독성 그라디언트)은 `MemoImageBackground` 안으로 들어갔다.
            // 여기서 얹으면 사진이 오기 전에도 깔려서 카드가 검게 보인다.
            MemoImageBackground(fileName: imageFileName)
        } else if memo.isFavorite {
            // 즐겨찾기 = 분홍 (카테고리 색이므로 항상 표시)
            Color.clipFavorite
        } else if hasCustomCategory {
            // 색 = 카테고리 (항상 표시)
            categoryTint(for: memo.category, in: categories)
        } else {
            // 보안 메모도 카테고리 색(없으면 기본 표면색)을 따른다 - 회색으로 칠하지 않는다.
            theme.surface
        }
    }

    // MARK: - 글자 (화면들이 함께 쓴다)

    /// 카드 어항 미리보기 텍스트 - 제목 아래에서 물고기처럼 나타났다 사라질 내용 한 줄.
    /// 사용자가 메모에 힌트를 직접 적었으면 그것이 우선(보안 메모도 - 직접 쓴 한 줄이라 안전).
    /// ⚠️ 자동 요약은 보안 메모 내용 노출 금지(자물쇠 카드에서 값이 떠다니면 안 됨) → nil.
    static func fishbowlText(for memo: Memo) -> String? {
        if let custom = memo.hint?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
            return custom
        }
        guard !memo.isSecure else { return nil }
        let text = MemoPreviewFormatter.preview(for: memo, resolvedType: memo.autoDetectedType)
        return text.isEmpty ? nil : text
    }

    /// 그리드 셀 VoiceOver 합성 라벨 - 제목 + 상태(즐겨찾기/이미지/보안/템플릿/콤보/카테고리).
    static func accessibilityLabel(for memo: Memo, categories: [String]) -> String {
        var parts: [String] = [memo.title]
        if LinkPreviewStore.isOn, let url = LinkPreviewStore.link(in: memo),
           let page = LinkPreviewStore.shared.cached(url)?.title {
            parts.append(page)
        }
        if memo.isFavorite { parts.append(NSLocalizedString("즐겨찾기", comment: "Category: favorites")) }
        if memo.contentType == .image || memo.contentType == .mixed {
            parts.append(NSLocalizedString("이미지 단축어", comment: "VoiceOver: image memo badge"))
        }
        if memo.isSecure { parts.append(NSLocalizedString("보안 단축어", comment: "VoiceOver: secure memo badge")) }
        if memo.isTemplate { parts.append(NSLocalizedString("템플릿", comment: "VoiceOver: template badge")) }
        if memo.isStack { parts.append(NSLocalizedString("스택", comment: "VoiceOver: combo badge")) }
        if let remaining = memo.remainingUses { parts.append(CardBadge.remaining(remaining)) }
        if memo.isExpired { parts.append(CardBadge.expired) }
        if CategoryStore.shared.isFeatureEnabled, categories.contains(memo.category) {
            parts.append(NSLocalizedString(memo.category, comment: "Category name"))
        }
        return parts.joined(separator: ", ")
    }
}

// MARK: - 카드가 어떻게 보일지

/// 카드 얼굴을 정하는 설정 묶음.
///
/// 화면마다 이 값들을 따로 읽어 오면 한쪽만 고쳐진 채로 남아서, 같은 카드가 목록에서와
/// 순서 바꾸기에서 달라 보인다. 한 번 만들어 건네주면 그럴 일이 없다.
struct MemoCardStyle {
    var categories: [String]
    var cardHeight: CGFloat
    var showsVisualCues: Bool
    var showsContentHint: Bool
    var contentAlwaysVisible: Bool = false
    var hasListBackground: Bool

    func surface(for memo: Memo,
                 showsCoin: Bool = false,
                 lightweight: Bool = false) -> MemoCardSurface {
        MemoCardSurface(
            memo: memo,
            categories: categories,
            cardHeight: cardHeight,
            showsVisualCues: showsVisualCues,
            showsContentHint: showsContentHint,
            contentAlwaysVisible: contentAlwaysVisible,
            hasListBackground: hasListBackground,
            showsCoin: showsCoin,
            lightweight: lightweight
        )
    }
}

// MARK: - 남은 장 수 · 기간 지남

/// 카드 제목 옆 작은 알약. 쓰면 지우기에 몇 줄이 남았는지, 또는 기간이 지났는지.
struct CardBadge: View {
    let text: String
    let onColor: Bool
    @Environment(\.appTheme) private var theme

    static var expired: String {
        NSLocalizedString("기간 지남", comment: "Badge: the snippet's expiry date has passed, such as an expired gift coupon")
    }

    static func remaining(_ count: Int) -> String {
        if count == 0 { return NSLocalizedString("다 씀", comment: "Badge: consume-on-use snippet with no lines left") }
        return String(format: NSLocalizedString("%d개 남음", comment: "Badge: lines left on a consume-on-use snippet"), count)
    }

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .monospacedDigit()
            .foregroundColor(onColor ? .white : theme.accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(onColor ? Color.white.opacity(0.22) : theme.accent.opacity(0.12)))
            .accessibilityHidden(true)
    }
}

// MARK: - 카드를 누르면 무엇이 일어나나

/// 목록 카드의 손짓과 그 결과. 화면(`ClipKeyboardList.memoGridCell`)은 여기에 묻기만 한다.
///
/// 기본은 누르면 복사, 꾹 누르면 메뉴다. 설정 ▸ 단축어의 "카드를 누르면 메뉴 열기" 를 켜면 뒤집힌다.
/// 왜 뒤집을 수 있게 했나: 쓰는 일은 키보드에서 하고 앱에는 고치러 들어오는 사람이 있다.
/// 그 사람에게 누르면 복사는 매번 헛손질이고, 쓰면 지우기 단축어에서는 고치려던 한 번에
/// 윗줄이 지워진다(2026-11 사용자 요청).
enum MemoCardGesture {
    case tap
    case longPress

    enum Action: Equatable {
        case copy
        case menu
    }

    /// 두 손짓은 늘 서로 다른 일을 한다. 어느 쪽으로 두어도 복사와 메뉴에 모두 닿는다.
    func action(tapOpensMenu: Bool) -> Action {
        switch self {
        case .tap: return tapOpensMenu ? .menu : .copy
        case .longPress: return tapOpensMenu ? .copy : .menu
        }
    }
}
