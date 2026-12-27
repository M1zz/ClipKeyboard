//
//  KeyboardDocumentState.swift
//  ClipKeyboardExtension
//
//  호스트 텍스트 필드 상태 관찰 - KeyboardViewController가 textDidChange에서 업데이트하고
//  KeyboardView (SwiftUI)가 ObservedObject로 구독.
//
//  hasText · 리턴 키 종류 · 빈 칸에서 리턴을 잠글지를 노출한다.
//

import Foundation
import Combine
import LeeoCore
#if canImport(UIKit)
import UIKit
#endif

/// 이 키보드를 **누가 띄우고 있는가.**
///
/// 같은 `KeyboardView`가 두 곳에서 산다 - 진짜 키보드 익스텐션(메시지 앱 위)과
/// 메인 앱 안의 무대(`InAppKeyboardStage`). 둘은 할 수 있는 일이 다르다:
/// 앱 안에서는 클립보드가 항상 열려 있어 **복사 버튼**을 보여줄 수 있고,
/// 지구본(다음 키보드)은 아무 의미가 없다.
///
/// ⚠️ 기본값은 `.keyboardExtension` - 이 타입이 생기기 전 동작 그대로다.
///    익스텐션 쪽 호출부는 한 줄도 바뀌지 않는다.
enum KeyboardHostKind {
    /// 진짜 키보드 익스텐션. 호스트 앱의 텍스트 필드에 넣는다.
    case keyboardExtension
    /// 메인 앱 안의 미리보기 무대. 앱이 소유한 입력창에 넣는다.
    case inApp
    /// 설정 > 키보드 레이아웃의 미리보기. **진짜 키보드와 똑같이 보여야 하는** 자리다.
    /// 앱 안에서 돌지만 누를 수 없고, 모양은 익스텐션을 따른다.
    case settingsPreview
}

// MARK: - 자리마다 다른 것 (한 곳에서만 정한다)

/// 세 자리가 **무엇이 다른가**를 여기 한 곳에 모은다.
///
/// ⚠️ **모양은 세 자리 모두 같다.** 진짜 키보드 · 키보드 탭(무대) · 설정 미리보기가 같은
///    위줄(카테고리 탭 · … 로 접힌 조작 키 서랍, 보내기도 서랍 안), 같은 카테고리 탭 조건, 같은 시스템 키보드 바탕으로 선다.
///    예전에는 모양도 자리마다 갈라 두었고(`hostKind == .inApp` 열 군데), 그래서 설정에서 켠
///    보내기가 실제 키보드에서는 … 뒤에 숨고, 키보드 탭은 실물과 다르게 생겼다.
///    모양을 가르고 싶어지면 먼저 그게 정말 실물과 달라야 하는 일인지 묻는다.
///
/// ⚠️ `KeyboardView` 안에서 `hostKind == .inApp` 을 직접 비교하지 않는다. 다른 것은
///    **하는 일**뿐이고, 그것도 아래 속성으로만 가른다. 새로 갈라야 할 것이 생기면 여기
///    속성을 하나 더하고, 세 자리의 값을 모두 적는다.
extension KeyboardHostKind {

    /// 메인 앱 프로세스 안에서 도는가. 클립보드가 늘 열려 있고, 입력창이 우리 것이다.
    var runsInsideApp: Bool { self != .keyboardExtension }

    /// 접은 조작 키를 **펼친 채로** 시작하는가. 설정 미리보기는 서랍을 열어 둔다 -
    /// 모양은 진짜 키보드 그대로이면서, 지금 켜고 끄는 키가 어디에 서는지 보여야 한다.
    var startsWithControlKeysExpanded: Bool { self == .settingsPreview }

    // MARK: 하는 일

    /// 붙여넣기 전에 전체 접근 권한을 확인해야 하는가(익스텐션만).
    var requiresFullAccessForPaste: Bool { !runsInsideApp }

    /// 길게 누르면 복사하는가(앱 안). 아니면 값을 크게 펼친다(익스텐션).
    var longPressCopies: Bool { runsInsideApp }

    /// 이미지 단축어를 누르면 입력창에 그림까지 넣어 보이는가(앱 안 - 입력창이 우리 것이다).
    var insertsImageIntoOwnField: Bool { runsInsideApp }

    /// 빈칸 채우기 창 아래를 앱의 탭바만큼 비우는가.
    var reservesTabBarSpace: Bool { runsInsideApp }

    /// 빈칸 채우기 창에 "이번에만 / 별로 저장" 안내와 버튼을 보이는가.
    var showsOneOffValueHint: Bool { runsInsideApp }

    /// 검색으로 헤매는지 재는가(진짜 키보드의 세션 기록이 있을 때만 뜻이 있다).
    var tracksSearchStruggle: Bool { !runsInsideApp }

    /// 빈칸 값 옆의 + 가 **앱을 열어** 값 추가 칸으로 가는가(진짜 키보드만).
    /// 앱 안(무대 · 설정 미리보기)은 그 자리에서 적는다(`showsOneOffValueHint`).
    var opensAppToAddValue: Bool { self == .keyboardExtension }

    /// 전체 접근이 꺼져 있다고 위에 한 줄 알리는가.
    ///
    /// 진짜 키보드에서 꺼져 있을 때만. 꺼져 있으면 진동·복사한 글 꺼내기·클립보드 복사가
    /// iOS 차원에서 **아무 말 없이** 막힌다. 키보드 익스텐션이 낯선 사람은 고장인 줄 안다.
    /// 앱 안(무대 · 설정 미리보기)은 전체 접근이라는 개념이 없다.
    ///
    /// ⚠️ 빈칸 채우기 창의 "의견 보내기" 줄은 뺐다. 키보드는 높이가 좁아 그 한 줄이
    ///    빈칸 하나만큼 자리를 먹었고, 누르는 사람은 거의 없었다. 앱의 채우기 창에는 남아 있다.
    var showsFullAccessNotice: Bool {
        showsFullAccessNotice(hasFullAccess: KeyboardCapability.hasFullAccess)
    }

    /// 판정 자체. 전역 값(`KeyboardCapability`)을 받지 않고 인자로 받아, 시험이 다른 시험과
    /// 같은 전역을 다투지 않게 한다(앱 안 키보드 시험은 그 값을 true 로 둔다).
    func showsFullAccessNotice(hasFullAccess: Bool) -> Bool {
        self == .keyboardExtension && !hasFullAccess
    }

    /// 복사한 글을 '최근' 탭에 **알아서** 담는가(묻지 않고 클립보드를 읽는다).
    ///
    /// - 진짜 키보드: 전체 접근이 켜져 있을 때만. 꺼져 있으면 iOS 가 읽게 두지 않는다.
    /// - 키보드 탭(무대): 앱이 클립보드를 알아서 읽어도 되는 때만(`appMayAutoReadClipboard`).
    ///   앱이 읽는 순간 iOS 가 "붙여넣기 허용?" 을 묻기 때문에, 클립보드 목록과 같은 관문을 쓴다.
    /// - 설정 미리보기: 읽지 않는다. 보여 주기만 하는 자리다.
    var autoCollectsClipboard: Bool {
        switch self {
        case .keyboardExtension: return KeyboardCapability.hasFullAccess
        case .inApp:             return Self.appMayAutoReadClipboard()
        case .settingsPreview:   return false
        }
    }

    /// 앱이 채운다(`PastePermissionGuidance.mayAutoReadClipboard`). 그 관문은 앱 타겟에만 있어서
    /// 익스텐션과 같이 쓰는 이 파일이 직접 부르지 못한다. 채우기 전에는 읽지 않는 쪽이 기본이다.
    static var appMayAutoReadClipboard: () -> Bool = { false }
}

final class KeyboardDocumentState: ObservableObject {
    /// 지금 되돌릴 수 있는 것. 넣은 뒤 잠깐, 다음 글자를 치기 전까지만 있다.
    @Published private(set) var undo: InsertionUndo?
    /// 칩이 지운 낱말. 바로 뒤에 넣는 글(`noteInserted`)이 가져간다.
    var replacedWord = ""

    /// 되돌리기가 서 있는 시간. 알아채고 누르기에 넉넉하되, 자리를 오래 차지하지 않게.
    static let undoWindow: TimeInterval = 6

    /// 글을 통째로 넣었다. **넣은 뒤에** 부른다(넣는 길이 앞의 되돌리기를 거둔다).
    func noteInserted(_ text: String, caretFromEnd: Int = 0, memoID: UUID? = nil) {
        let next = InsertionUndo(text: text, caretFromEnd: caretFromEnd, replacedWord: replacedWord, memoID: memoID)
        replacedWord = ""
        guard !text.isEmpty else { return }
        undo = next
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.undoWindow) { [weak self] in
            if self?.undo?.id == next.id { self?.undo = nil }
        }
    }

    /// 넣은 글을 지우기로 한 글자 지웠다. 잘못 넣은 것을 보면 손이 지우기부터 간다. 남은 만큼을 한 번에 걷게 둔다.
    func noteDeleted() {
        guard var next = undo else { return }
        guard next.caretFromEnd == 0, next.text.count > 1 else { undo = nil; return }
        next.text.removeLast()
        undo = next
    }

    /// 글을 치거나 캐럿을 옮겼다. 글자마다 불리므로 있을 때만 알린다.
    func dropUndo() {
        if undo != nil { undo = nil }
    }

    /// 호스트 텍스트 필드에 입력된 텍스트가 있는지.
    /// false면 KeyboardView의 X(clear all) 버튼 등 텍스트가 있어야 의미있는 UI를 숨김.
    @Published var hasText: Bool = false

    /// 호스트가 리턴 키에 무엇을 기대하는가. 위챗 입력창이면 `.send`, 사파리 검색창이면 `.search`.
    ///
    /// 왜 들고 있나: 리턴 키의 **이름을 우리가 짓지 않기 위해서**다. 우리가 할 수 있는 일은
    /// 줄바꿈을 넣는 것뿐이라, 그것이 '보내기'가 될지 '검색'이 될지는 호스트가 정한다.
    /// 호스트가 말한 대로 적어야 그 글자를 찾던 사람이 그 글자를 본다.
    @Published var returnKeyType: UIReturnKeyType = .default

    /// 호스트가 **빈 칸에서는 리턴을 잠가 달라**고 했는가(`enablesReturnKeyAutomatically`).
    ///
    /// 검색창·보내기창이 이것을 켠다. 시스템 키보드가 빈 검색창에서 `검색` 을 흐리게
    /// 잠그는 근거가 바로 이 값이고, 우리도 같은 값을 보고 같이 잠근다.
    ///
    /// 왜 필요한가: 리턴 키를 글이 없어도 세우기로 하고 나니(같은 줄의 지우기·X 와 맞추려고),
    /// 빈 검색창에 강조색 `검색` 이 눌리게 서 있었다. 눌러도 줄바꿈 하나가 들어갈 뿐이라
    /// 아무 일도 일어나지 않는다. 이름이 있는 키는 그 이름의 일을 할 것처럼 보인다.
    @Published var returnNeedsText: Bool = false

    /// 커서가 문장 첫머리에 있는가(입력칸의 대문자 규칙까지 따져서). 자판이 Shift 를 저절로 켤 때 본다.
    /// 참 · 거짓이 바뀔 때만 알린다. 글자마다 판 전체를 다시 그리지 않게.
    @Published var startsSentence: Bool = false

    /// 지금 입력칸이 무엇을 받는 칸이라고 말했는가(카드번호 · 이메일 · 주소). 말이 없으면 nil.
    /// 빠른 줄이 이 값을 보고 맞는 단축어를 맨 앞에 세운다(`FieldFit`). 앱 안 무대에서는 늘 nil 이다.
    @Published var fieldKind: FieldFit.Kind?

    /// 이 칸의 자리표(`FieldFit.signature`). 넣던 자리를 배우고 꺼낼 때 쓴다. 평범한 칸이면 nil.
    @Published var fieldSignature: String?

    /// 아이폰 설정 ▸ 키보드 ▸ 텍스트 대치에 사람이 넣어 둔 것. 자판 위 칩이 단축어와 함께 본다(`TypedShortcut`).
    /// 키보드가 뜰 때 한 번 받는다. 앱 안 무대에서는 비어 있다.
    @Published var textReplacements: [TypedShortcut.Replacement] = []

    /// 입력칸에서 지금 골라 둔 글(친 글이든 붙여넣은 글이든). 자판 위에 "단축어로 저장" 칩이 선다.
    /// 고른 글이 바뀔 때만 알린다. 앱 안 무대에서는 늘 nil 이다.
    @Published var selectedText: String?

    /// 골라 둔 글이 저장할 만한가. 앞뒤 빈칸을 걷고 두 글자는 돼야 한다(한 글자 · 빈칸만 고른 것은 칩을 세우지 않는다).
    static func savableSelection(_ raw: String?) -> String? {
        let picked = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return picked.count >= 2 ? picked : nil
    }

    /// 사람이 캐럿을 옮겨 짓던 낱말이 입력칸에서 확정됐다. 오를 때마다 자판이 조합을 새로 시작한다.
    /// 낱말을 짓는 중에 캐럿을 옮길 때만 오르므로 글자마다 판을 다시 그리지 않는다.
    @Published var composingInterrupted = 0

    /// 지금 리턴 키를 눌러도 소용없는가. **판정은 여기 하나뿐이다.**
    ///
    /// 앱 안의 무대는 그 트레잇을 켜지 않으므로 늘 거짓이고, 거기서는 줄바꿈이 제 일을 한다.
    var returnKeyIsLocked: Bool { returnNeedsText && !hasText }

    // composerResetToken 은 걷었다. 받아 보던 TypingKeyboardView 가 이 값을 더 이상 보지 않는데,
    // 키보드가 뜰 때마다 올라가 화면 전체를 한 번 더 그리게 했다.
}

// MARK: - 키보드 크래시 루프 가드

/// 키보드가 뜰 때마다 같은 자리에서 죽으면, 다음부터 단축어 판 없이 **최소 화면**으로 뜬다.
///
/// 왜: 5.1.5 에서 키보드가 켤 때마다 죽는 사고가 있었다(2026-09-26 문의). 앱에는
/// `LaunchGuard` 가 있었지만 키보드에는 아무것도 없어서, 사용자는 앱을 지우고 다시 깔 때까지
/// 키보드를 한 번도 못 썼다. 두 번 연달아 끝까지 못 뜨면 세이프 모드로 연다.
///
/// ⚠️ 키보드(쓰는 쪽)와 앱(허브로 보내는 쪽)이 **같은 이름 · 같은 App Group** 을 봐야 한다.
///    그래서 만드는 곳을 여기 하나로 둔다. 앱은 끝나지 못한 횟수를 `launch_incomplete:keyboard`
///    로 보낸다(`ClipKeyboardApp` 의 분석 단계). 릴리즈 건강 카드가 그 이벤트를 불안정 신호로 읽는다.
enum KeyboardCrashGuard {
    static func make() -> LeeoCrashLoopGuard {
        LeeoCrashLoopGuard(name: "keyboard", defaults: AppGroup.defaults ?? .standard)
    }
}

// MARK: - 뜨는 길의 어디까지 갔는가

/// 키보드가 뜨는 길의 단계. 끝까지 못 뜬 실행이 **어디서** 멈췄는지 가르는 데 쓴다.
///
/// 왜: 허브의 `launch_incomplete:keyboard` 는 "끝까지 못 떴다" 하나뿐이라, 단축어를 읽다 죽은 것과
/// 그리다 메모리로 꺼진 것과 **보이지도 않은 채 정리된 것**이 한 숫자였다
/// (docs/postmortem/KEYBOARD_LAUNCH_INCOMPLETE_STAGES.md).
enum KeyboardLaunchStage: String {
    /// `viewDidLoad` 안. 단축어를 읽고 SwiftUI 판을 만든다.
    case load
    /// `viewDidLoad` 는 끝났고, 아직 보이라는 말도 첫 레이아웃도 없다. **우리 코드는 돌지 않는다.**
    case idle
    /// 첫 레이아웃이 왔는데 아직 창에 붙지 않았다. 보여 줄 키보드인지 iOS 가 미리 만들어 보는 것인지 모른다.
    /// 우리 그림이 도는 자리라 사고로 센다. `appearing` 과 섞지 않으려고 이름만 가른다.
    case layout
    /// 보이기 시작했다(`viewWillAppear` 또는 창에 붙은 첫 레이아웃). 첫 그림을 그린다.
    case appearing
    /// 떴다(`viewDidAppear`). 몇 초 버티면 성공으로 적힌다.
    case shown
}

/// 단계 표식과, 끝까지 못 뜬 실행의 단계 기록.
///
/// 세는 일은 `LeeoCrashLoopGuard` 가 그대로 한다. 여기는 **어디서** 를 덧붙일 뿐이다.
/// ⚠️ 표식은 적자마자 디스크로 민다. 바로 다음 줄에서 죽을 수 있는 값이라서다(가드와 같은 이유).
enum KeyboardLaunchTrail {

    /// 기록해 두는 단계 수의 상한. 앱을 오래 안 열어도 끝없이 쌓이지 않게.
    static let maxPending = 10

    static func mark(_ stage: KeyboardLaunchStage, in defaults: UserDefaults?) {
        guard let defaults else { return }
        defaults.set(stage.rawValue, forKey: DefaultsKey.keyboardLaunchStage)
        defaults.synchronize()
    }

    static func lastStage(in defaults: UserDefaults?) -> KeyboardLaunchStage? {
        defaults?.string(forKey: DefaultsKey.keyboardLaunchStage).flatMap(KeyboardLaunchStage.init(rawValue:))
    }

    /// 실행 맨 앞에서 부른다. **true 면 최소 화면(세이프 모드)으로 연다.**
    ///
    /// 가드가 직전 실행을 "끝나지 못함" 으로 셌으면, 그 실행이 남긴 단계를 함께 적는다.
    static func begin(_ crashGuard: LeeoCrashLoopGuard, defaults: UserDefaults?) -> Bool {
        let previous = lastStage(in: defaults)
        let before = crashGuard.consecutiveIncompleteLaunches
        let guardSaysSafe = crashGuard.beginLaunch()
        if crashGuard.consecutiveIncompleteLaunches > before {
            noteIncomplete(at: previous, in: defaults)
        }
        mark(.load, in: defaults)
        let lastIncomplete = defaults?.string(forKey: DefaultsKey.keyboardLastIncompleteStage)
        return opensSafeMode(guardSaysSafe: guardSaysSafe, lastIncompleteStage: lastIncomplete)
    }

    /// 세이프 모드로 열 것인가.
    ///
    /// ⚠️ 가장 최근에 못 뜬 실행이 `idle` 에서 사라졌으면 평소대로 연다. 그 실행은 `viewDidLoad` 를
    ///    무사히 마쳤고 그 뒤로 우리 코드가 돈 적이 없다. iOS 가 보이지 않는 키보드를 정리한 것이지
    ///    뜨다가 죽은 것이 아니다. 그걸 두 번 세면 멀쩡한 키보드가 단축어 없이 열린다.
    ///    (앱 쪽 `awaiting-scene` 을 멈춘 런치로 읽지 않는 것과 같은 규칙이다)
    static func opensSafeMode(guardSaysSafe: Bool, lastIncompleteStage: String?) -> Bool {
        guardSaysSafe && lastIncompleteStage != KeyboardLaunchStage.idle.rawValue
    }

    /// 직전 실행이 끝나지 못했다. 멈춘 단계를 적는다(모르면 빈 글).
    static func noteIncomplete(at stage: KeyboardLaunchStage?, in defaults: UserDefaults?) {
        guard let defaults else { return }
        let raw = stage?.rawValue ?? ""
        var pending = defaults.stringArray(forKey: DefaultsKey.keyboardIncompleteStages) ?? []
        pending.append(raw)
        if pending.count > maxPending { pending.removeFirst(pending.count - maxPending) }
        defaults.set(pending, forKey: DefaultsKey.keyboardIncompleteStages)
        defaults.set(raw, forKey: DefaultsKey.keyboardLastIncompleteStage)
    }

    /// 아직 안 보낸 단계들을 꺼내고 비운다. 앱이 허브로 보낼 때 부른다.
    static func takePendingStages(in defaults: UserDefaults?) -> [String] {
        guard let defaults else { return [] }
        let pending = defaults.stringArray(forKey: DefaultsKey.keyboardIncompleteStages) ?? []
        if !pending.isEmpty { defaults.removeObject(forKey: DefaultsKey.keyboardIncompleteStages) }
        return pending
    }

    /// 허브로 보낼 것. `sources` 는 `launch_incomplete:<source>` 의 뒷부분이다.
    struct Report: Equatable {
        /// 뜨다가 멈춘 실행. 단계를 알면 `keyboard-load` 처럼, 모르면 `keyboard`.
        var sources: [String]
        /// 보이지 않은 채 정리된 실행 수. 불안정 신호로 세지 않는다.
        var idleExits: Int
    }

    /// 한 번에 보내는 상한(가드의 `maxEventsPerReport` 와 같다).
    static let maxEventsPerReport = 3

    /// 가드가 센 횟수(`missed`)와 단계 기록을 맞춘다.
    ///
    /// - 단계 기록이 횟수보다 적으면(단계를 적기 전 판의 기록) 남는 몫은 단계 없이 `keyboard` 로 보낸다.
    /// - `idle` 은 `launch_incomplete` 로 보내지 않는다.
    static func report(missed: Int, stages: [String]) -> Report {
        let known = stages.suffix(max(0, missed))
        let unknownCount = max(0, missed - known.count)
        let idle = known.filter { $0 == KeyboardLaunchStage.idle.rawValue }.count
        var sources = known
            .filter { $0 != KeyboardLaunchStage.idle.rawValue }
            .map { $0.isEmpty ? "keyboard" : "keyboard-\($0)" }
        sources.append(contentsOf: Array(repeating: "keyboard", count: unknownCount))
        return Report(sources: Array(sources.prefix(maxEventsPerReport)),
                      idleExits: min(idle, maxEventsPerReport))
    }
}
