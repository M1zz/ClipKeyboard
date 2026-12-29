//
//  MemoAddViewModel.swift
//  ClipKeyboard
//

import Foundation
import SwiftUI
#if os(iOS)
import UIKit
#endif

// MARK: - MemoAddViewModel

/// 콤보의 "이어지는 단계" 한 칸.
///
/// ⚠️ **id 를 갖는 이유**가 이 타입의 존재 이유다. 예전에는 그냥 `[String]` 이었고 화면이
///    `ForEach(continuations.indices, id: \.self)` 로 돌면서 `$continuations[idx]` 로
///    바인딩을 걸었다. 그러면 한 칸을 지우는 순간 SwiftUI 가 아직 살아 있는 옛 인덱스로
///    바인딩을 한 번 더 읽어 **Index out of range 로 앱이 죽는다.**
///    단계마다 제 id 를 들고 있으면 ForEach 가 무엇이 사라졌는지 알아 그런 일이 없다.
struct ContinuationStep: Identifiable, Equatable {
    let id = UUID()
    var text: String
}

@MainActor
final class MemoAddViewModel: ObservableObject {

    // MARK: - Dependencies

    private let memoRepository: MemoRepositoryProtocol

    // MARK: - Editing Context

    /// 편집 대상 메모 - onAppear(memoId:)에서 repository 조회 후 할당.
    /// init 시점에는 nil이고, 편집 모드면 onAppear에서 채워진다.
    private(set) var editingMemo: Memo?

    // MARK: - Draft(임시 저장) Context

    /// "임시 저장 보기"에서 이어쓰기로 진입했을 때 그 드래프트 id. 저장/폐기 시 이 드래프트를 정리한다.
    var resumedDraftId: UUID?
    /// "템플릿으로 만들기"의 원본 단축어 id - keepOriginalSource가 꺼져 있으면 저장 시 원본을 함께 삭제한다.
    var templateSourceMemoId: UUID?
    /// 기존(원본) 단축어 남기기 - 기본 ON. 끄면 새 단축어 저장과 같은 쓰기에서 원본이 제거된다.
    @Published var keepOriginalSource: Bool = true
    /// 정식 저장을 커밋했는지 - 저장 후 화면이 닫힐 때 임시저장이 다시 생기지 않게 하는 가드.
    private var didCommitSave = false
    /// 새로 적는 중에 임시저장한 드래프트의 id. 한 화면에서 여러 번 남겨도(뒤로 갈 때·닫을 때)
    /// 같은 장을 고쳐 쓴다. 없으면 부를 때마다 드래프트가 한 장씩 늘어난다.
    private var autosaveDraftId: UUID?
    /// 진입 직후(onAppear 완료 시점)의 입력 스냅샷 - 제안 카드/템플릿 프리필을 "사용자 입력"으로
    /// 오인해 드래프트를 만들지 않도록, 여기서 달라졌을 때만 새 드래프트를 생성한다.
    private var initialKeyword = ""
    private var initialValue = ""
    private var initialHint = ""

    // MARK: - Input Fields (@Published)

    @Published var keyword: String = ""
    @Published var value: String = ""
    @Published var hint: String = ""
    /// 힌트를 키보드에서도 표시(제목과 잠시 스왑)할지 - 힌트가 비어있으면 무의미. 기본 ON.
    @Published var hintShownOnKeyboard: Bool = true
    @Published var selectedCategory: String = "텍스트"

    /// 사람이 **저장 화면에서 직접 고른** 카테고리. 빈 문자열이면 "기본"(자동 분류에 맡김).
    ///
    /// ⚠️ `selectedCategory` 와 다른 값이다. 저쪽은 **내용의 갈래**(텍스트·이미지)라
    ///    본문 편집기 모양까지 정한다("이미지" 면 풀-이미지 모드). 여기는 **어느 칸에
    ///    들어갈지**다. 둘을 한 칸에 담았더니 이미지 단축어를 '업무'에 넣는 순간
    ///    편집기가 이미지 모드에서 튕겨 나갔다.
    ///
    /// 왜 생겼나: 사용자 피드백.
    ///
    /// > 저장할 때 카테고리 지정할 수 있게 해주세영
    /// > 기본 가서 다시 카테고리로 보내는 거 불편해요
    @Published var userCategory: String = ""

    /// 이 화면을 **열 때** 정해져 있던 카테고리. 초기화는 여기까지만 되돌린다.
    ///
    /// ⚠️ 초기화가 카테고리까지 비우면 안 된다. '업무' 탭에서 + 로 들어와 쓰다가
    ///    다시 쓰려고 초기화를 눌렀는데 기본으로 돌아가 버리면, 저장한 것이 기본에 가 있다.
    ///    그게 이 기능이 없애려던 바로 그 불편이다.
    private var initialUserCategory: String = ""
    @Published var isSecure: Bool = false
    /// 쓰면 지우기 - 한 번 쓸 때마다 윗줄 하나가 나가고 지워진다(`Memo.consumesOnUse`).
    @Published var consumesOnUse: Bool = false
    /// 만료일(`Memo.expiresAt`). nil 이면 기간이 없다.
    @Published var expiresAt: Date?
    /// 쓰면 지우기로 이미 나간 줄들(먼저 나간 것부터). 편집 화면에서 줄마다 · 한꺼번에 되살린다.
    /// 잠근 단축어여도 여기서는 평문이다. 저장할 때 다시 잠근다(`Memo.usedLines`).
    @Published var usedLines: [String] = []
    /// 카드에 보일 아이콘(`Memo.icon`). 이모지 · 심볼 · 내 그림.
    @Published var icon: SnippetIcon?
    @Published var isTemplate: Bool = false
    @Published var isFavorite: Bool = false
    /// "이어지는 메모" 단계들(본문 value=1단계, 이 배열=2..N단계). 비어있으면 일반 메모.
    @Published var continuations: [ContinuationStep] = []

    /// 저장용 콤보 단계 = [본문] + 카드에 딸린 것 + 비어있지 않은 이어지는 단계들. 이어지는 단계가 없으면 빈 배열(=일반 메모).
    private var resolvedStackValues: [String] {
        let extra = CardDetails.steps(expiry: cardExpiry, cvc: cardCVC, pinPrefix: cardPinPrefix) + continuations
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return extra.isEmpty ? [] : ([value] + extra)
    }

    // MARK: - 새면 곤란한 값 (2026-12 사용자 요청)
    //
    // 내용이 카드번호 같은 모양이면 그 종류에 맞는 것을 더 받고, 어디에 저장되는지를 그 자리에서 말한다.
    // - 카드번호: 유효기간 · CVC · 비밀번호 앞 2자리(`CardDetails`). 이어지는 단계로 저장된다
    // - 이 기기에만 두기(`Memo.deviceOnly`): iCloud 백업 · 동기화에 싣지 않는다

    /// 지금 내용의 모양. 화면이 이 값을 보고 그 종류의 칸을 세운다.
    @Published private(set) var valueKind: ClipboardItemType?
    @Published var cardExpiry = ""
    @Published var cardPinPrefix = ""
    /// 넣고 싶은 사람만 넣는다. 다 적히면 잠금과 "이 기기에만 두기" 를 켠다(`noteCVC`).
    @Published var cardCVC = ""
    @Published var deviceOnly = false
    /// 사람이 스위치를 직접 만졌는가. 만졌으면 앱이 대신 켜고 끄지 않는다.
    private var deviceOnlyTouched = false
    /// 앱이 켜 둔 것인가. 내용이 카드번호가 아니게 되면 도로 끈다.
    private var deviceOnlyAuto = false

    /// 스위치를 사람이 바꿨다.
    func setDeviceOnly(_ on: Bool) {
        deviceOnly = on
        deviceOnlyTouched = true
        deviceOnlyAuto = false
    }

    /// CVC 를 사람이 적었다. 다 적힌 순간 잠금과 "이 기기에만 두기" 를 켠다.
    ///
    /// ⚠️ 켜기만 하고 끄지 않으며, 사람이 스위치를 만졌으면 그 뜻을 따른다. 잠금은 쓸 수 있는 요금제에서만 켠다.
    func noteCVC(was old: String) {
        guard CardDetails.isCVC(cardCVC), !CardDetails.isCVC(old) else { return }
        if ProFeatureManager.isBiometricLockAvailable { isSecure = true }
        if !deviceOnlyTouched { deviceOnly = true }
    }

    /// 내용이 바뀌었다. 모양을 다시 보고 그 종류에 맞게 맞춘다.
    ///
    /// ⚠️ 새로 만드는 카드번호는 "이 기기에만 두기" 를 켠 채로 시작한다. 가장 새면 안 되는 값이라
    ///    싣는 쪽이 고르는 일이어야 한다. 이미 있던 단축어의 값은 건드리지 않는다.
    func noteValueShape() {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        var kind: ClipboardItemType?
        if !text.isEmpty, text.count < 200 {
            let guess = ClipboardClassificationService.shared.classify(content: text)
            if guess.type != .text, guess.confidence >= 0.7 { kind = guess.type }
        }
        if kind != valueKind { valueKind = kind }

        if kind == .creditCard {
            absorbCardDetails()
            if editingMemo == nil, !deviceOnlyTouched, !deviceOnly {
                deviceOnly = true
                deviceOnlyAuto = true
            }
        } else if deviceOnlyAuto {
            deviceOnly = false
            deviceOnlyAuto = false
        }
    }

    /// 이어지는 단계에 유효기간 · 앞 2자리 모양이 있으면 카드 칸으로 옮긴다(고칠 때, 붙여넣은 묶음을 나눴을 때).
    ///
    /// ⚠️ 카드 칸을 못 쓰는 요금제에서는 옮기지 않는다. 옮기면 직접 만들어 쓰던 단계를 못 고치게 된다.
    private func absorbCardDetails() {
        guard ProFeatureManager.isCardDetailsAvailable, !continuations.isEmpty else { return }
        let found = CardDetails.split(continuations.map(\.text))
        guard found.expiry != nil || found.pinPrefix != nil else { return }
        var kept = continuations
        if cardExpiry.isEmpty, let expiry = found.expiry,
           let index = kept.firstIndex(where: { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) == expiry }) {
            cardExpiry = expiry
            kept.remove(at: index)
            // CVC 는 유효기간 바로 다음 단계다(`CardDetails.split`). 방금 뺀 자리에 와 있다.
            if cardCVC.isEmpty, let cvc = found.cvc, kept.indices.contains(index),
               kept[index].text.trimmingCharacters(in: .whitespacesAndNewlines) == cvc {
                cardCVC = cvc
                kept.remove(at: index)
            }
        }
        if cardPinPrefix.isEmpty, let pin = found.pinPrefix,
           let index = kept.firstIndex(where: { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) == pin }) {
            cardPinPrefix = pin
            kept.remove(at: index)
        }
        if kept != continuations { continuations = kept }
    }

    // MARK: - 글 모양 알아보기 (2026-12 사용자 요청)
    //
    // 붙여넣거나 다 쓴 내용의 모양(로그인 · 이메일 · 카드번호 …)을 보고 그에 맞게 맞춰 둔다.
    // 규칙은 복사 · 공유로 만들 때와 같은 `ShortcutSuggester` 에 있다.
    // - 이름이 비어 있으면 이름을 채운다
    // - 여러 값짜리(로그인 · 카드 묶음 · 연락처)는 한 키가 차례로 넣게 나눈다
    // - 새면 안 되는 것은 잠근다(잠금을 쓸 수 있는 사람만, 켜기만 하고 끄지 않는다)
    // ⚠️ 사람이 정한 것은 덮지 않는다. 바꾼 것은 한 줄로 말하고 되돌릴 수 있게 한다.

    /// 방금 알아보고 맞춰 둔 모양. 화면이 한 줄로 말한다.
    @Published var recognizedKind: ShortcutSuggestion.Kind?
    private var recognitionUndo: (keyword: String, value: String, continuations: [ContinuationStep], isSecure: Bool)?
    /// 이미 본 글. 같은 글로 두 번 맞추지 않는다(되돌린 뒤 다시 바뀌지 않게).
    private var recognizedText: String?
    /// 앞서 알아보며 **앱이** 채운 이름. 쓰는 중에 이메일로 먼저 알아봤다가 로그인으로 바뀌면
    /// 그 이름은 사람이 지은 것이 아니므로 새 이름으로 바꾼다.
    private var autoFilledTitle: String?

    func recognizePattern() {
        guard editingMemo == nil, attachedImages.isEmpty, attachedVideoURL == nil,
              detectedPlaceholders.isEmpty, continuations.isEmpty else { return }
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text != recognizedText else { return }
        recognizedText = text
        let suggestion = ShortcutSuggester.suggest(for: text)
        // 그냥 글은 맞출 것이 없다. 오늘 날짜를 빈칸으로 바꾸는 제안은 쓰는 중인 글을 말없이 바꾸므로 여기서 쓰지 않는다.
        guard suggestion.kind != .text, suggestion.kind != .datedText else { return }

        let before = (keyword: keyword, value: value, continuations: continuations, isSecure: isSecure)
        if keyword.trimmingCharacters(in: .whitespaces).isEmpty || keyword == autoFilledTitle {
            keyword = suggestion.title
            autoFilledTitle = suggestion.title
        }
        if let first = suggestion.steps.first {
            value = first
            continuations = suggestion.steps.dropFirst().map(ContinuationStep.init(text:))
        } else {
            value = suggestion.value
            autoDetectedType = ClipboardClassificationService.shared.classify(content: suggestion.value).type
        }
        if suggestion.isSensitive, ProFeatureManager.isBiometricLockAvailable { isSecure = true }

        guard before.keyword != keyword || before.value != value
                || !continuations.isEmpty || before.isSecure != isSecure else { return }
        recognitionUndo = before
        recognizedKind = suggestion.kind
        recognizedText = value.trimmingCharacters(in: .whitespacesAndNewlines)
        print("🔍 [MemoAddViewModel.recognizePattern] \(suggestion.kind.rawValue) 로 맞춤")
    }

    func undoRecognition() {
        guard let before = recognitionUndo else { return }
        keyword = before.keyword
        value = before.value
        continuations = before.continuations
        cardExpiry = ""
        cardPinPrefix = ""
        cardCVC = ""
        isSecure = before.isSecure
        recognitionUndo = nil
        recognizedKind = nil
        autoFilledTitle = nil
        recognizedText = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Template Placeholder 관련

    @Published var detectedPlaceholders: [String] = []
    @Published var placeholderValues: [String: [String]] = [:]

    // MARK: - 자동 분류 관련

    @Published var autoDetectedType: ClipboardItemType?
    @Published var autoDetectedConfidence: Double = 0.0

    // MARK: - 최근 사용 카테고리

    @Published var recentlyUsedCategories: [String] = []

    // MARK: - UI 상태

    @Published var showAlert: Bool = false
    @Published var showEmojiPicker: Bool = false
    @Published var showDocumentScanner: Bool = false
    @Published var showImagePicker: Bool = false
    @Published var isProcessingOCR: Bool = false
    /// OCR로 인식된 텍스트 후보들 - 사용자가 값으로 담을 줄을 직접 고른다.
    @Published var ocrCandidates: [String] = []
    @Published var showOCRPicker: Bool = false
    @Published var showToast: Bool = false
    @Published var toastMessage: String = ""
    @Published var showPaywall: Bool = false
    @Published var paywallTrigger: ProFeatureManager.LimitType?

    // MARK: - 이미지 첨부

    @Published var attachedImages: [ImageWrapper] = []

    // MARK: - 동영상 첨부

    /// 붙인 동영상. 새로 고른 것은 임시 폴더에(`VideoStore.prepareAttachment`), 편집 중 그대로 둔 것은
    /// App Group 안에 있다. 저장할 때 임시 것만 App Group 으로 옮긴다(`saveAttachedVideo`).
    @Published var attachedVideoURL: URL?

    // MARK: - 저장할 수 있는가

    /// 넣을 것이 있는가. 글이든 그림이든 하나는 있어야 한다. **저장 버튼과 저장 검사가 같이 본다.**
    ///
    /// ⚠️ 공백·줄바꿈만 있는 글은 없는 것으로 본다. 키보드에 빈 키가 생기고, 눌러도
    ///    아무것도 안 들어간 것처럼 보인다(`BasicScenarioTests` 가 찾았다).
    var hasContent: Bool {
        !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attachedImages.isEmpty
            || attachedVideoURL != nil || hasMissingVideo
    }

    /// 그림 · 동영상이 붙어 있는가(이 기기에 없는 동영상도 붙은 것이다).
    var hasAttachment: Bool {
        !attachedImages.isEmpty || attachedVideoURL != nil || hasMissingVideo
    }

    /// 내용 칸을 글 상자 하나로만 그려도 되는가. 처음 쓰는 사람의 단순한 화면이 묻는다.
    ///
    /// ⚠️ 붙인 것이 있거나 붙이려는 중이면 단순한 화면이어도 원래 내용 칸을 쓴다.
    ///    글 상자만 그리면 붙인 그림이 보이지 않고, 새로 붙일 길도 없다
    ///    (2026-12 사용자 신고: 새로 깐 뒤 이미지를 못 붙인다).
    func showsPlainContent(simple: Bool, attaching: Bool) -> Bool {
        simple && !attaching && !hasAttachment
    }

    /// 제목이 있는가. 공백만 있으면 목록과 키보드에 이름 없는 키가 선다.
    var hasTitle: Bool {
        !keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Alert 메시지 (계산 프로퍼티)

    var alertMessage: String {
        if !hasTitle {
            return NSLocalizedString("제목을 입력하세요", comment: "Alert: title required")
        }
        return NSLocalizedString("내용을 입력하세요", comment: "Alert: content required")
    }

    // MARK: - Init

    init(
        memoRepository: MemoRepositoryProtocol,
        editingMemo: Memo? = nil
    ) {
        self.memoRepository = memoRepository
        self.editingMemo = editingMemo
    }

    // MARK: - 카테고리 선택

    /// 고를 수 있는 사용자 카테고리 목록.
    var availableUserCategories: [String] { CategoryStore.shared.allCategories }

    /// 저장 화면에서 카테고리를 골랐다. 빈 문자열이면 "기본".
    func selectUserCategory(_ name: String) {
        userCategory = name
        if !name.isEmpty { updateRecentlyUsedCategories(name) }
    }

    /// 그 자리에서 카테고리를 새로 만들고 곧바로 고른다.
    ///
    /// ⚠️ 만드는 길이 여기 없으면, 카테고리를 하나도 안 만든 사람에게는 이 줄이
    ///    "기본" 하나뿐인 고장난 칸으로 보인다.
    /// - Returns: 만들어졌으면 true. 이름이 비었거나 이미 있으면 false(그래도 그 이름을 고른다).
    @discardableResult
    func createAndSelectUserCategory(_ rawName: String) -> Bool {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return false }
        // "General" 처럼 기본 탭과 같은 이름을 친 사람은 기본을 고른 것이다.
        guard !CategoryBucketRule.isReservedName(name) else {
            selectUserCategory("")
            return false
        }
        let added = CategoryStore.shared.add(name)
        // 카테고리를 처음 만드는 사람은 기능이 꺼져 있을 수 있다. 만들었는데 탭이
        // 안 서면 "저장했는데 사라졌다"가 된다.
        CategoryStore.shared.enableFeature()
        selectUserCategory(name)
        return added
    }

    /// v4.0.8: 백지 부담 줄이기 - 카테고리에 맞는 샘플 자동 채움 (value + keyword).
    /// 1) value/keyword가 비어있거나
    /// 2) 이전 카테고리의 샘플 그대로(=사용자가 수정 안 함)일 때만 갱신.
    /// 사용자가 직접 입력한 값은 절대 덮어쓰지 않는다.
    /// onAppear 에서 카테고리를 정할 때 호출한다.
    private func applySampleIfAppropriate(newCategory: String, previousCategory: String) {
        // 1) 붙여넣을 내용 (value)
        if let sample = Constants.sampleValue(for: newCategory) {
            if value.isEmpty || Constants.isSampleValue(value, forCategory: previousCategory) {
                value = sample
                isSampleValue = true
            }
        }
        // 2) 키보드에 표시할 이름 (keyword) - 카테고리 다국어명을 기본값으로
        if let titleSample = Constants.sampleTitle(for: newCategory) {
            if keyword.isEmpty || Constants.isSampleTitle(keyword, forCategory: previousCategory) {
                keyword = titleSample
            }
        }
    }

    // MARK: - v4.0.8 Sample value tracking

    /// 현재 value가 카테고리 샘플과 동일한지 (= 사용자가 아직 수정 안 함).
    /// View에서 바인딩의 set 콜백에서 갱신해야 사용자 수정 즉시 false로 바뀜.
    @Published var isSampleValue: Bool = false

    // MARK: - onAppear 초기화

    func onAppear(
        memoId: UUID? = nil,
        insertedKeyword: String = "",
        insertedValue: String = "",
        insertedCategory: String = "텍스트",
        insertedIsTemplate: Bool = false,
        insertedIsSecure: Bool = false,
        insertedIsStack: Bool = false,
        insertedStackValues: [String] = [],
        insertedHint: String = "",
        insertedIsFavorite: Bool = false
    ) {
        // 편집 대상 메모 해석 - memoId 있으면 repository에서 조회해 editingMemo 설정.
        // 이게 없으면 saveMemo가 "수정"이 아닌 "새 메모"로 처리하여 원본이 안 지워짐.
        if editingMemo == nil, let id = memoId,
           let resolved = (try? memoRepository.fetchAll())?.first(where: { $0.id == id }) {
            editingMemo = resolved
        }

        // 들어온 카테고리가 **사용자 카테고리**면 그건 갈 칸 이야기다.
        // `selectedCategory`(내용의 갈래)에 섞지 않고 따로 받는다.
        // 카테고리 탭에서 + 를 눌러 들어온 경우가 여기다 - 누른 그 칸에 그대로 저장된다.
        // ⚠️ 목록을 **새로 읽고** 묻는다. 카테고리는 여러 곳(목록 화면 · 키보드 · 동기화)이
        //    App Group 에 바로 쓰는데, 이 저장소가 들고 있는 목록은 앱을 켤 때 읽은 그대로다.
        //    방금 만든 카테고리에서 + 를 누르면 "없는 카테고리"로 읽혀 칸이 기본으로 보였다.
        CategoryStore.shared.reload()
        let insertedIsUserCategory = CategoryStore.shared.allCategories.contains(insertedCategory)
        if insertedIsUserCategory {
            userCategory = insertedCategory
            initialUserCategory = insertedCategory
        }
        let insertedTypeCategory = insertedIsUserCategory ? "텍스트" : insertedCategory

        // 수정 모드 초기화
        if !insertedKeyword.isEmpty {
            keyword = insertedKeyword
        }

        if !insertedValue.isEmpty {
            value = insertedValue

            if insertedTypeCategory != "텍스트" {
                // 명시적 갈래로 진입(이미지 단축어 추가 카드 등)
                // 자동 분류로 덮어쓰지 않고 진입한 갈래를 그대로 사용.
                selectedCategory = insertedTypeCategory
            } else {
                // 기본 카테고리로 진입한 경우만 자동 분류 수행 (클립보드에서 온 새 메모 등)
                let classification = ClipboardClassificationService.shared.classify(content: insertedValue)
                autoDetectedType = classification.type
                autoDetectedConfidence = classification.confidence

                // 자동으로 테마 설정
                let suggestedCategory = Constants.categoryForClipboardType(classification.type)
                let prev = selectedCategory
                selectedCategory = suggestedCategory
                applySampleIfAppropriate(newCategory: suggestedCategory, previousCategory: prev)

                // 민감한 정보는 자동으로 보안 모드
                let sensitiveTypes: [ClipboardItemType] = [.creditCard, .bankAccount, .passportNumber, .taxID]
                isSecure = sensitiveTypes.contains(classification.type)

                print("🔍 [MemoAddViewModel] 자동 분류: \(classification.type.rawValue) → 테마: \(suggestedCategory)")
            }
        } else {
            let prev = selectedCategory
            selectedCategory = insertedTypeCategory
            // 빈 메모로 진입 시점에도 인접 갈래에 매핑이 있으면 샘플 자동 채움.
            // "텍스트"이면 sampleValue가 없어 자연스럽게 no-op.
            applySampleIfAppropriate(newCategory: insertedTypeCategory, previousCategory: prev)
        }

        // 편집 모드: 기존 메모의 카테고리를 그대로 보존한다.
        // (위 자동 분류 블록이 선택 카테고리를 건드렸을 수 있으므로 여기서 확정적으로 덮어쓴다.
        //  템플릿·콤보·일반 메모 모두 카테고리가 자동 재분류로 사라지지 않게 하는 핵심.)
        if editingMemo != nil {
            selectedCategory = insertedTypeCategory
            // 사용자 카테고리에 들어 있던 단축어는 고쳐도 그 칸에 남아야 한다.
            if insertedIsUserCategory { userCategory = insertedCategory }
        }

        isTemplate = insertedIsTemplate
        if editingMemo == nil { isFavorite = insertedIsFavorite }

        // 편집 모드면 기존 메모의 hint + 콤보 단계 로드 (본문=1단계, 나머지=이어지는 단계)
        if let existing = editingMemo {
            hint = existing.hint ?? ""
            hintShownOnKeyboard = existing.hintShownOnKeyboard
            deviceOnly = existing.deviceOnly
            consumesOnUse = existing.consumesOnUse
            expiresAt = existing.expiresAt
            let usedPlain = existing.usedLines.flatMap { SecureMemoCrypto.isEncrypted($0) ? SecureMemoCrypto.decrypt($0) : $0 }
            usedLines = ConsumableLines.lines(in: usedPlain ?? "")
            icon = SnippetIcon(raw: existing.icon)
            // 동영상 단축어: 파일이 이 기기에 있을 때만 보여 준다. 없으면(다른 기기에서 만든 것)
            // 비워 두고, 저장할 때 원래 이름을 지킨다(`saveAttachedVideo`).
            if let name = existing.videoFileName, let url = VideoStore.url(fileName: name) {
                attachedVideoURL = url
            }
            if !existing.stackValues.isEmpty {
                // 보안 콤보면 단계 값이 암호문 - 편집용으로 복호화해 보여준다.
                let steps = SecureMemoCrypto.decryptSteps(existing.stackValues)
                continuations = steps.dropFirst().map(ContinuationStep.init(text:))
                if value.isEmpty { value = steps.first ?? "" }
            }
        } else if !insertedHint.isEmpty {
            hint = insertedHint
        }

        if !insertedIsSecure && autoDetectedType == nil {
            isSecure = insertedIsSecure
        }

        // 보안 메모 편집: 저장된 값이 암호문이면 평문으로 풀어 보여준다.
        // (편집 후 저장 시 applyMemoToList 가 다시 암호화)
        if SecureMemoCrypto.isEncrypted(value) {
            value = SecureMemoCrypto.decrypt(value) ?? value
        }

        // 본문에 {변수}가 있으면 템플릿 도우미가 바로 보이도록 진입 시 1회 감지.
        detectPlaceholders()

        // 초기 플레이스홀더 감지 및 로드
        detectPlaceholders()
        loadPlaceholderValues()
        // 값을 다 푼 뒤에 모양을 본다(잠근 단축어는 위에서 평문이 됐다).
        noteValueShape()

        // 최근 사용 카테고리 로드
        recentlyUsedCategories = UserDefaults.standard.stringArray(forKey: DefaultsKey.recentlyUsedCategories) ?? []

        // 드래프트 판정용 진입 스냅샷 - 프리필(제안 카드·샘플·이어쓰기)을 기준선으로 삼아,
        // 이후 사용자가 실제로 고친 경우에만 새 드래프트가 생기게 한다.
        initialKeyword = keyword
        initialValue = value
        initialHint = hint
    }

    // MARK: - 이어지는 메모(콤보 단계)

    func addContinuation() { continuations.append(ContinuationStep(text: "")) }

    /// ⚠️ 인덱스가 아니라 **id 로** 지운다. 인덱스로 받으면 지우는 순간 화면이 들고 있던
    ///    옛 번호로 지워서 엉뚱한 칸이 사라진다(그리고 그 번호가 범위를 벗어나면 죽는다).
    func removeContinuation(id: ContinuationStep.ID) {
        continuations.removeAll { $0.id == id }
    }

    // MARK: - 초기화 (리셋)

    // MARK: - 쓴 줄 되살리기

    /// 잘못 쓴 한 줄을 되살린다. 다음에 나갈 줄(본문 맨 위)로 돌아간다. 저장해야 남는다.
    func restoreUsedLine(at index: Int) {
        let after = ConsumableLines.restoring(at: index, value: value,
                                              used: usedLines.isEmpty ? nil : usedLines.joined(separator: "\n"))
        value = after.value
        usedLines = ConsumableLines.lines(in: after.used ?? "")
    }

    /// 쓴 줄을 모두 되살린다. 처음 넣었던 차례로.
    func restoreAllUsedLines() {
        let after = ConsumableLines.restoringAll(value: value, used: usedLines.joined(separator: "\n"))
        value = after.value
        usedLines = []
    }

    func reset() {
        keyword = ""
        value = ""
        hint = ""
        hintShownOnKeyboard = true
        selectedCategory = "텍스트"
        userCategory = initialUserCategory
        isSecure = false
        consumesOnUse = false
        expiresAt = nil
        usedLines = []
        icon = nil
        isTemplate = false
        continuations = []
        cardExpiry = ""
        cardPinPrefix = ""
        cardCVC = ""
        deviceOnly = false
        deviceOnlyTouched = false
        deviceOnlyAuto = false
        attachedVideoURL = nil
        print("🔄 [MemoAddViewModel] 폼 초기화 완료")
    }

    // MARK: - Draft (임시 저장)

    /// 저장하지 않고 화면을 떠날 때 호출 - 사용자가 직접 입력한 의미있는 내용이 있으면 자동 임시저장한다.
    /// - 기존 메모 편집 중이거나(editingMemo != nil), 이미 정식 저장했으면(didCommitSave) 대상이 아니다.
    /// - 새 작성: 진입 스냅샷에서 실제로 고쳤고(제안 카드/샘플 프리필 그대로면 제외) 본문이 있을 때만.
    /// - 이어쓰기(resumedDraftId): 내용이 비워졌으면 드래프트 삭제, 아니면 수정 여부와 무관하게 보존/갱신.
    func saveDraftIfNeeded() {
        guard editingMemo == nil, !didCommitSave else { return }

        let trimmedValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedKeyword = keyword.trimmingCharacters(in: .whitespacesAndNewlines)

        func persistDraft(id: UUID) {
            DraftStore.shared.save(SavedDraft(
                id: id,
                keyword: trimmedKeyword,
                value: value,
                hint: hint,
                category: selectedCategory,
                isSecure: isSecure,
                isFavorite: isFavorite
            ))
        }

        // 이어쓰기로 들어온 드래프트: 비우면 삭제, 아니면 항상 유지(안 고쳤어도 삭제되면 안 됨).
        if let draftId = resumedDraftId {
            if trimmedValue.isEmpty {
                DraftStore.shared.remove(draftId)
            } else {
                persistDraft(id: draftId)
            }
            return
        }

        // 이미 한 번 남긴 새 작성: 이어쓰기와 같은 규칙으로 그 장을 고쳐 쓴다.
        if let draftId = autosaveDraftId {
            if trimmedValue.isEmpty {
                DraftStore.shared.remove(draftId)
                autosaveDraftId = nil
            } else {
                persistDraft(id: draftId)
            }
            return
        }

        // 새 작성: 사용자가 진입 후 실제로 입력/수정한 경우에만. (임시저장은 텍스트 기반)
        let edited = value != initialValue || keyword != initialKeyword || hint != initialHint
        guard edited, !trimmedValue.isEmpty, !isSampleValue else { return }
        let draftId = UUID()
        autosaveDraftId = draftId
        persistDraft(id: draftId)
    }

    /// 내용의 첫 줄을 최대 20자로 잘라 제목을 자동 생성한다.
    func autoGeneratedTitle() -> String {
        let first = value.components(separatedBy: "\n").first ?? value
        return String(first.trimmingCharacters(in: .whitespaces).prefix(20))
    }

    // MARK: - 저장

    func saveMemo(dismiss: @escaping () -> Void) {
        guard validateMemoInput() else { return }
        guard checkProLimitsForNewMemo() else { return }

        // 손으로 친 한 판이 끝났다. 쓸 만한 표본이면 넘기고, 아니면 조용히 버린다
        // (붙여넣었거나·너무 짧거나·중간에 오래 멈췄으면 표본이 아니다).
        typingRun.commit()
        typingRun = TypingRun(startingWith: value)

        do {
            var loadedMemos = try memoRepository.fetchAll()
            let imageFileNames = try saveAttachedImages()
            let videoFileName = try saveAttachedVideo()
            let finalCategory = determineFinalCategory()
            updateRecentlyUsedCategories(finalCategory)

            let isNewMemo = editingMemo == nil

            let (finalMemoId, finalMemoTitle) = try applyMemoToList(
                &loadedMemos,
                imageFileNames: imageFileNames,
                videoFileName: videoFileName,
                finalCategory: finalCategory
            )

            // "템플릿으로 만들기" - 기존 단축어 남기기를 끈 경우 같은 쓰기에서 원본을 제거(원자적).
            if !keepOriginalSource, let sourceId = templateSourceMemoId, sourceId != finalMemoId {
                loadedMemos.removeAll { $0.id == sourceId }
            }

            try memoRepository.save(loadedMemos)
            savePlaceholderValues(memoId: finalMemoId, memoTitle: finalMemoTitle)

            // 정식 저장 성공 - 이어쓰던 임시저장이 있으면 정리하고, 종료 시 재-임시저장 방지.
            didCommitSave = true
            if let draftId = resumedDraftId { DraftStore.shared.remove(draftId) }
            if let draftId = autosaveDraftId { DraftStore.shared.remove(draftId) }

            // 손으로 잇달아 만드는 중인지 센다 - 줄줄이 만들고 있으면 목록이 한 번에
            // 정리하는 길을 내놓는다(`BulkImportNudge`). 대량 가져오기로 만든 것은
            // 이 경로를 안 지나므로 저절로 빠진다.
            if isNewMemo { BulkImportNudge.recordManualCreate() }

            // 가려야 할 것을 방금 저장했는가 - 생체잠금을 권할 자리인지 남긴다.
            // ⚠️ 남기는 것은 **시각 하나뿐**이다. 무엇을 저장했는지는 어디에도 안 적는다
            //    (민감한 값을 다루는 자리에서 그 값을 또 어딘가에 적는 것이 사고다).
            if isNewMemo, !value.isEmpty, !ProFeatureManager.isBiometricLockAvailable {
                let guess = ClipboardClassificationService.shared.classify(content: value)
                if guess.type.isSensitive, guess.confidence >= 0.7 {
                    PurchaseMomentManager.noteSensitiveSaved()
                }
            }

            // Analytics - 새 메모일 때만 (수정은 제외)
            if isNewMemo {
                let memoType: String
                if isTemplate { memoType = "template" } else if videoFileName != nil { memoType = "video" } else if !imageFileNames.isEmpty && !value.isEmpty { memoType = "mixed" } else if !imageFileNames.isEmpty { memoType = "image" } else { memoType = "text" }
                AnalyticsService.logMemoCreated(memoType: memoType, memoCount: loadedMemos.count)
            }

            // 목록이 **이 단축어가 보이는 자리로** 옮겨 갈 수 있게 알린다.
            // (피드백: "저장한 위치의 카테고리, 저장된 거 바로 보이는 위치로 도달하게
            //  해주세요. 순간 길 헤매요.")
            if isNewMemo { NotificationCenter.postOnMain(name: .memoSaved, object: finalMemoId) }

            showToastMessage(NSLocalizedString("저장됨", comment: "Saved toast"))
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { dismiss() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                ReviewManager.shared.requestReviewIfAppropriate()
            }
            print("✅ [MemoAddViewModel] 메모 저장 완료: \(finalMemoTitle)")
        } catch {
            // 저장 실패 시 화면을 닫지 않는다(작성 내용 보존) - 토스트로 알리고 사용자가 재시도할 수 있게 한다.
            print("❌ [MemoAddViewModel.saveMemo] 메모 저장 실패: \(error)")
            showToastMessage(NSLocalizedString("저장에 실패했습니다. 다시 시도해주세요.", comment: "Memo save failed toast"))
        }
    }

    // MARK: - Template Placeholder

    func onValueChanged() {
        detectPlaceholders()
        // 이 사람이 실제로 얼마나 빨리 치는지 지켜본다. 이 앱에서 "손으로 했다면"을
        // 가정이 아니라 관측으로 말할 수 있는 유일한 자리다(TypingSpeedMeter 참고).
        typingRun.note(value, at: Date())
    }

    /// 값 편집기에서 지금 치고 있는 한 판. 저장할 때 표본으로 넘긴다.
    /// ⚠️ 실패해도 아무 일도 안 일어난다 - 재는 일이 저장을 방해하면 안 된다.
    private var typingRun = TypingRun()

    // MARK: - OCR

    #if os(iOS)
    func processOCRImages(_ images: [UIImage]) {
        isProcessingOCR = true
        var allTexts: [String] = []
        let group = DispatchGroup()

        for image in images {
            group.enter()
            OCRService.shared.recognizeText(from: image) { texts in
                allTexts.append(contentsOf: texts)
                group.leave()
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            self.isProcessingOCR = false
            let candidates = self.buildOCRCandidates(allTexts)
            guard !candidates.isEmpty else {
                print("❌ [OCR] 인식된 텍스트가 없습니다")
                self.showToastMessage(NSLocalizedString("인식된 텍스트가 없어요", comment: "OCR: no text recognized toast"))
                return
            }
            print("✅ [OCR] 인식된 텍스트 후보 \(candidates.count)개")
            // 자동으로 값에 쏟아붓지 않고 - 사용자가 담을 줄을 직접 고르게 한다.
            self.ocrCandidates = candidates
            self.showOCRPicker = true
        }
    }
    #endif

    // MARK: - Toast

    func showToastMessage(_ message: String) {
        toastMessage = message
        showToast = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            self?.showToast = false
        }
    }

    // MARK: - 최근 사용 카테고리

    func updateRecentlyUsedCategories(_ category: String) {
        var recent = UserDefaults.standard.stringArray(forKey: DefaultsKey.recentlyUsedCategories) ?? []
        recent.removeAll { $0 == category }
        recent.insert(category, at: 0)
        recent = Array(recent.prefix(5))
        UserDefaults.standard.set(recent, forKey: DefaultsKey.recentlyUsedCategories)
        recentlyUsedCategories = recent
    }

    // MARK: - Private Helpers

    private func validateMemoInput() -> Bool {
        if !hasTitle {
            showAlert = true
            return false
        }
        if !hasContent {
            showAlert = true
            return false
        }
        return true
    }

    private func checkProLimitsForNewMemo() -> Bool {
        guard editingMemo == nil else { return true }
        do {
            let existingMemos = try memoRepository.fetchAll()
            let templateCount = existingMemos.filter { $0.isTemplate }.count
            let imageMemoCount = existingMemos.filter { !$0.imageFileNames.isEmpty }.count

            if isTemplate && !ProFeatureManager.canAddTemplate(currentCount: templateCount) {
                paywallTrigger = .template
                showPaywall = true
                return false
            }
            // 동영상도 그림 단축어와 같은 한도로 센다(따로 한도를 두면 페이월 문구 · 가격 설명이 늘어난다).
            let mediaMemoCount = imageMemoCount + existingMemos.filter { $0.isVideo && $0.imageFileNames.isEmpty }.count
            let addsMedia = !attachedImages.isEmpty || attachedVideoURL != nil
            if addsMedia && !ProFeatureManager.canAddImageMemo(currentImageMemoCount: mediaMemoCount) {
                paywallTrigger = .imageMemo
                showPaywall = true
                return false
            }
            // 심어 준 샘플은 세지 않는다 - 아무것도 안 만든 사람이 4/10 에서
            // 시작하면 안 된다(`ownMemoCount`).
            if !ProFeatureManager.canAddMemo(currentCount: ProFeatureManager.ownMemoCount(existingMemos)) {
                paywallTrigger = .memo
                showPaywall = true
                return false
            }
        } catch {
            // 로드 실패 시 제한 체크를 건너뛰고 저장을 허용 (사용자 흐름 차단 방지)
            print("⚠️ [MemoAddViewModel.checkProLimitsForNewMemo] 기존 메모 로드 실패, Pro 제한 체크 건너뜀: \(error)")
        }
        return true
    }

    private func saveAttachedImages() throws -> [String] {
        var fileNames: [String] = []
        #if os(iOS)
        for wrapper in attachedImages {
            // 줄여서 저장한다(긴 변 2048px, 투명한 곳이 없으면 JPEG). 확장자는 형식에 따라 정해진다.
            fileNames.append(try ImageStore.save(wrapper.image))
        }
        #endif
        return fileNames
    }

    /// 붙인 동영상을 App Group 에 두고 이름을 돌려준다. 동영상이 없으면 nil.
    ///
    /// - 새로 고른 것(임시 폴더): App Group 으로 옮긴다.
    /// - 편집 중 그대로 둔 것: 이름만 다시 쓴다.
    /// - 편집 중인데 이 기기에 파일이 없던 것(다른 기기에서 만든 것): 사용자가 지우지 않았으면
    ///   원래 이름을 지킨다. 여기서 nil 로 쓰면 파일이 있는 기기의 단축어까지 글 단축어가 된다.
    ///
    /// ⚠️ 옛 파일은 지우지 않는다. 되돌리기 이력이 그 이름을 들고 있을 수 있다.
    private func saveAttachedVideo() throws -> String? {
        #if os(iOS)
        if let url = attachedVideoURL {
            if VideoStore.isStored(url) { return url.lastPathComponent }
            let name = try VideoStore.adopt(url)
            // 다시 저장해도 두 번 옮기지 않게 App Group 의 자리로 바꿔 둔다.
            attachedVideoURL = VideoStore.url(fileName: name)
            return name
        }
        if let existing = editingMemo?.videoFileName, !existing.isEmpty,
           VideoStore.url(fileName: existing) == nil, !removedMissingVideo {
            return existing
        }
        #endif
        return nil
    }

    /// 이 기기에 없던 동영상을 사용자가 지웠다. 저장할 때 원래 이름을 지키지 않는다.
    @Published var removedMissingVideo = false

    /// 편집 중인 단축어의 동영상이 이 기기에 없는가(다른 기기에서 만든 것).
    var hasMissingVideo: Bool {
        guard let name = editingMemo?.videoFileName, !name.isEmpty, !removedMissingVideo else { return false }
        #if os(iOS)
        return attachedVideoURL == nil && VideoStore.url(fileName: name) == nil
        #else
        return false
        #endif
    }

    private func determineFinalCategory() -> String {
        // 0) **사람이 고른 카테고리가 가장 세다.** 저장 화면에서 고른 자리가 곧 갈 자리다.
        //    자동 분류가 이걸 덮으면 "골랐는데 딴 데 가 있다"가 된다.
        if !userCategory.isEmpty { return userCategory }
        // 0) 편집 모드면 기존 카테고리를 그대로 유지(자동 재분류로 덮어쓰지 않음).
        //    신규 메모만 자동 분류 대상. 템플릿/콤보 포함 모든 메모의 카테고리 보존.
        if editingMemo != nil { return selectedCategory }
        // 1) autoDetectedType이 setupView 시점에 채워져 있으면 그대로 사용
        if selectedCategory == "텍스트", let detected = autoDetectedType, detected != .text {
            print("🎨 [MemoAddViewModel] 테마 - 기본값 사용 중 → 자동 분류 적용: '\(detected.rawValue)'")
            return detected.rawValue
        }
        // 2) selectedCategory가 기본값("텍스트")인데 사용자가 value를 직접 입력한 경우
        //    value 변경에 자동 분류가 반응하지 않으므로 저장 시점에 한 번 더 분류 시도.
        //    이게 없으면 메모 카드의 분류 배지(resolvedType)와 저장된 category가 어긋남.
        if selectedCategory == "텍스트", !value.isEmpty {
            let result = ClipboardClassificationService.shared.classify(content: value)
            if result.type != .text && result.confidence >= 0.7 {
                print("🎨 [MemoAddViewModel] 테마 - 저장 시점 재분류 적용: '\(result.type.rawValue)' (신뢰도 \(result.confidence))")
                return result.type.rawValue
            }
        }
        print("🎨 [MemoAddViewModel] 테마 - 사용자 선택 우선: '\(selectedCategory)'")
        return selectedCategory
    }

    private func applyMemoToList(
        _ loadedMemos: inout [Memo],
        imageFileNames: [String],
        videoFileName: String?,
        finalCategory: String
    ) throws -> (memoId: UUID, memoTitle: String) {
        // 동영상이 값이면 글은 담지 않는다(키보드는 동영상만 얹는다. 글이 남으면 보이지 않는 값이 된다).
        if videoFileName != nil { value = "" }
        let variables = extractTemplateVariables(from: value)
        let contentType: ClipboardContentType = {
            if !value.isEmpty && !imageFileNames.isEmpty { return .mixed }
            if !imageFileNames.isEmpty { return .image }
            return .text
        }()

        // 보안 단축어는 저장 시점에 값·콤보 단계를 암호화한다(편집 화면은 평문으로 다룸).
        // 보안 해제 상태면 남아있을 수 있는 암호문을 평문으로 되돌린다. 모두 idempotent.
        let storedValue: String
        let storedStackValues: [String]
        if isSecure {
            storedValue = SecureMemoCrypto.encrypt(value) ?? value
            storedStackValues = SecureMemoCrypto.encryptSteps(resolvedStackValues)
        } else {
            storedValue = SecureMemoCrypto.isEncrypted(value) ? (SecureMemoCrypto.decrypt(value) ?? value) : value
            storedStackValues = SecureMemoCrypto.decryptSteps(resolvedStackValues)
        }

        // 쓴 줄은 쓰면 지우기일 때만 뜻이 있다. 끄면 버린다. 잠근 것이면 본문처럼 잠근다.
        let storedUsedLines: String? = {
            guard consumesOnUse, !usedLines.isEmpty else { return nil }
            let joined = usedLines.joined(separator: "\n")
            return isSecure ? (SecureMemoCrypto.encrypt(joined) ?? joined) : joined
        }()

        if let existing = editingMemo,
           let index = loadedMemos.firstIndex(where: { $0.id == existing.id }) {
            var updatedMemo = loadedMemos[index]
            updatedMemo.title = keyword
            updatedMemo.value = storedValue
            updatedMemo.hint = hint.isEmpty ? nil : hint
            updatedMemo.hintShownOnKeyboard = hintShownOnKeyboard
            updatedMemo.consumesOnUse = consumesOnUse
            updatedMemo.expiresAt = expiresAt
            updatedMemo.usedLines = storedUsedLines
            updatedMemo.icon = icon?.raw
            updatedMemo.lastEdited = Date()
            updatedMemo.category = finalCategory
            updatedMemo.isSecure = isSecure
            updatedMemo.deviceOnly = deviceOnly
            updatedMemo.templateVariables = variables   // isTemplate은 계산형(변수 있으면 자동)
            updatedMemo.setStackValues(storedStackValues)   // isCombo는 계산형(이어지는 단계 있으면 자동)
            updatedMemo.placeholderValues = placeholderValues
            updatedMemo.imageFileNames = imageFileNames
            updatedMemo.contentType = contentType
            updatedMemo.videoFileName = videoFileName
            // childMemoIds/comboInterval는 기존 값 보존(콤보 편집은 ComboList에서)
            loadedMemos[index] = updatedMemo
            return (existing.id, keyword)
        } else {
            if !ProFeatureManager.canAddMemo(currentCount: ProFeatureManager.ownMemoCount(loadedMemos)) {
                // 무엇 때문에 띄웠는지 같이 넘긴다. 빠지면 허브에 출처 없는 페이월로 남는다.
                paywallTrigger = .memo
                showPaywall = true
                throw CancellationError()
            }
            let newId = UUID()
            var newMemo = Memo(
                id: newId,
                title: keyword,
                value: storedValue,
                lastEdited: Date(),
                isFavorite: isFavorite,
                category: finalCategory,
                isSecure: isSecure,
                templateVariables: variables,   // isTemplate은 계산형(변수 있으면 자동)
                placeholderValues: placeholderValues,
                stackValues: storedStackValues,
                imageFileNames: imageFileNames,
                contentType: contentType,
                hint: hint.isEmpty ? nil : hint,
                hintShownOnKeyboard: hintShownOnKeyboard,
                consumesOnUse: consumesOnUse
            )
            newMemo.icon = icon?.raw
            newMemo.deviceOnly = deviceOnly
            newMemo.expiresAt = expiresAt
            newMemo.videoFileName = videoFileName
            loadedMemos.append(newMemo)
            ReviewManager.shared.incrementMemoCreatedCount()
            return (newId, keyword)
        }
    }

    /// ⚠️ 값마다 `addPlaceholderValue` 를 되풀이해 부르지 않는다. 그 함수는 하나씩
    ///    **맨 앞에** 꽂으므로 적어 둔 순서가 통째로 뒤집힌다. 목록은 통째로 넘긴다.
    ///    (`MemoStore.mergePlaceholderValues` 머리말 참고)
    private func savePlaceholderValues(memoId: UUID, memoTitle: String) {
        for placeholder in detectedPlaceholders {
            guard let values = placeholderValues[placeholder], !values.isEmpty else { continue }
            MemoStore.shared.mergePlaceholderValues(
                values,
                for: placeholder,
                sourceMemoId: memoId,
                sourceMemoTitle: memoTitle
            )
        }
    }

    /// ⚠️ 예전에는 자동 변수 목록을 여기에 다섯 개만 따로 적어 두었다. 본진
    ///    (`TemplateVariableProcessor.autoVariableTokens`)이 스무 개 넘게 늘어난 뒤에도
    ///    이 목록은 그대로여서, `{도시}` 같은 자동 변수가 "값을 채워야 하는 칸"으로 잡혔다.
    private func detectPlaceholders() {
        detectedPlaceholders = TemplatePlaceholder.customTokens(in: value)
    }

    private func loadPlaceholderValues() {
        for placeholder in detectedPlaceholders {
            let values = MemoStore.shared.loadPlaceholderValues(for: placeholder)
            placeholderValues[placeholder] = values.map { $0.value }
        }
    }

    private func extractTemplateVariables(from text: String) -> [String] {
        TemplatePlaceholder.names(in: text)
    }

    // MARK: - OCR Private Helpers

    #if os(iOS)
    /// 인식 텍스트에서 선택 후보 목록을 만든다.
    /// 카테고리에 맞는 스마트 파싱 결과(카드번호·주소)를 맨 앞 추천으로 올리고,
    /// 이어서 인식된 줄들을 중복 제거해 나열한다.
    private func buildOCRCandidates(_ texts: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        func push(_ s: String) {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty, !seen.contains(t) else { return }
            seen.insert(t)
            result.append(t)
        }
        // 1) 카테고리 스마트 파싱을 맨 앞 추천으로
        if let categoryType = ClipboardItemType(rawValue: selectedCategory) {
            switch categoryType {
            case .creditCard:
                if let card = OCRService.shared.parseCardInfo(from: texts)["카드번호"] { push(card) }
            case .address:
                push(OCRService.shared.parseAddress(from: texts))
            default:
                break
            }
        }
        // 2) 인식된 줄들
        texts.forEach { push($0) }
        return result
    }

    /// 사진에서 값을 담았다. 여권·카드처럼 가려야 할 것이면 보안 단축어로 돌린다.
    ///
    /// ⚠️ 손으로 붙여넣은 값은 진입할 때 분류가 이미 잠금을 켜 준다. 사진에서 담는 길은
    ///    그걸 지나지 않아, 가장 잠가야 할 여권·카드가 잠기지 않은 채 저장됐다.
    ///    규칙: `FeatureFit.shouldLockValueFromPhoto`
    func noteValueFromPhoto(_ text: String) {
        let guess = ClipboardClassificationService.shared.classify(content: text)
        guard FeatureFit.shouldLockValueFromPhoto(type: guess.type,
                                                  confidence: guess.confidence,
                                                  lockAvailable: ProFeatureManager.isBiometricLockAvailable,
                                                  alreadySecure: isSecure) else { return }
        isSecure = true
        showToastMessage(String(format: NSLocalizedString("%@ 같아서 Face ID로 잠가 둘게요",
                                                          comment: "Toast: value read from a photo looks sensitive (e.g. passport number), so the snippet was set to secure"),
                                guess.type.localizedName))
        print("🔒 [MemoAddViewModel.noteValueFromPhoto] 사진에서 읽은 \(guess.type.rawValue) → 보안 단축어")
    }

    /// 사용자가 고른 줄(들)을 값에 담는다. 기존 값이 있으면 줄바꿈으로 이어 붙인다.
    func applyOCRSelection(_ lines: [String]) {
        let chosen = lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        showOCRPicker = false
        guard !chosen.isEmpty else { return }
        let joined = chosen.joined(separator: "\n")
        if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            value = joined
        } else {
            value += "\n" + joined
        }
        showToastMessage(NSLocalizedString("값에 담았어요", comment: "OCR: applied selection toast"))
        noteValueFromPhoto(joined)
    }
    #endif
}
