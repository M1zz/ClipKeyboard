//
// KeyboardViewController.swift
// TokenKeyboard
//
// Created by hyunho lee on 2023/05/24.
//

import UIKit
import SwiftUI

// clipMemos는 앱 무대(InAppKeyboardStage)와 공유하므로 KeyboardMemoFeed.swift로 옮겼다.
// ⚠️ 예전에는 여기에 단축어 사본이 네 벌 더 있었다(clipKey · clipValue · clipMemoId · memoData).
//    아무도 읽지 않았고, memoData 는 비우지 않아 다시 읽을 때마다 커졌다. 메모리가 빠듯한 키보드라 걷었다.

class KeyboardViewController: UIInputViewController {
    @IBOutlet var nextKeyboardButton: UIButton!

    private var deleteTimer: Timer?
    private var deleteStartTime: Date?
    private var notificationTokens: [NSObjectProtocol] = []
    /// 이번 판에서 글자를 직접 쳤다고 이미 적었는가. 키마다 저장소를 다시 쓰지 않으려고 든다.
    private var sessionTypedNoted = false
    /// 이번 판에서 **우리 자판으로** 글을 쳤는가. 쳤다면 우리가 '쓰던 키보드' 이므로
    /// 단축어를 넣은 뒤에도 다른 키보드로 넘기지 않는다(`returnToPreviousKeyboardIfWanted`).
    private var typedOnTypingPanel = false
    /// 우리 자판으로 치고 있는 줄(캐럿 앞 마지막 줄). 리턴이나 보내기로 끝나면 센다(`TypedPhrases`).
    /// 세지 않을 칸이거나 우리 자판으로 치지 않았으면 nil.
    private var typingLine: String?
    /// 자판이 밑줄 친 글로 보여 둔 낱말(`setComposingText`). 사람이 캐럿을 옮겨 입력칸이 그 밑줄을
    /// 확정해 버렸는지 가릴 때 본다.
    private var composingShown: String { composing.shown }
    /// 짓는 글자를 입력칸에 어떻게 두었는가(밑줄 · 풀어 둔 보통 글). 입력칸에 할 일은 여기서 나온다.
    private var composing = ComposingMark()
    /// 손이 멎으면 밑줄을 푼다. 밑줄이 있는 동안에는 입력칸이 캐럿을 못 옮기게 한다(`ComposingMark`).
    private var composingSettleTimer: Timer?
    private let composingSettleDelay: TimeInterval = 0.5
    /// 밑줄을 그을 때 캐럿 앞에 있던, 밑줄 밖의 글.
    private var contextBeforeComposing = ""
    /// 캐럿을 옮겼는지는 손이 멎은 뒤에 본다(`composingLostIfCaretMoved`).
    private var caretCheckTimer: Timer?

    /// 넣은 직후 "사용자가 캐럿을 앞으로 옮겨 거기서 쓰는지" 지켜보는 동안의 메모지.
    /// 여기 담긴 것을 `CursorMemory` 가 배운다. 자세한 이유는 그 파일 머리말.
    private struct CaretWatch {
        let memoId: UUID
        /// 토큰이 제거된, 실제로 넣은 글.
        let insertedText: String
        /// 넣은 **직후**의 캐럿 앞 글.
        let beforeAtInsert: String
        /// 캐럿이 앞으로 옮겨 간 거리(아직 거기서 쓰기 전이라 후보다).
        var candidateOffset: Int?
        let startedAt: Date
    }
    private var caretWatch: CaretWatch?

    /// 지켜보는 시간. 이보다 오래 지나면 같은 문장을 고치는 중이라고 보기 어렵다.
    private let caretWatchWindow: TimeInterval = 30

    /// 넣은 글이 **결국 어떤 모양이 됐는지** 보려고 들고 있는 메모지.
    /// 여기서 나온 차이를 `EditPattern` 이 읽는다.
    private struct EditWatch {
        let memoId: UUID
        /// 토큰이 제거된, 실제로 넣은 글.
        let insertedText: String
        /// 넣기 **직전**까지 캐럿 앞에 있던 글. 고쳐진 구간을 잘라내는 왼쪽 울타리.
        let headBeforeInsert: String
        /// 넣은 직후 캐럿 뒤에 있던 글. 오른쪽 울타리.
        let tailAtInsert: String
        let startedAt: Date
    }
    private var editWatch: EditWatch?

    /// 손이 멎고 이만큼 지나면 "다 썼다"고 본다. 남의 앱 보내기 버튼은 볼 수 없어서
    /// 멎은 시간으로 대신한다.
    private let editSettleDelay: TimeInterval = 1.5
    private var editSettleTimer: Timer?

    private func configureNextKeyboardButton() {
        self.nextKeyboardButton = UIButton(type: .system)
        self.nextKeyboardButton.setTitle(NSLocalizedString("Next Keyboard", comment: "Title for 'Next Keyboard' button"), for: [])
        self.nextKeyboardButton.sizeToFit()
        self.nextKeyboardButton.translatesAutoresizingMaskIntoConstraints = false

        self.nextKeyboardButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)

        self.view.addSubview(self.nextKeyboardButton)

        self.nextKeyboardButton.leadingAnchor.constraint(equalTo: self.view.leadingAnchor).isActive = true
        self.nextKeyboardButton.bottomAnchor.constraint(equalTo: self.view.bottomAnchor).isActive = true
    }

    /// SwiftUI에서 관찰하는 호스트 텍스트 필드 상태 - textDidChange에서 갱신
    private let documentState = KeyboardDocumentState()
    /// 자판 띠가 비면 그만큼 낮춘다(`KeyboardStripFold`).
    private let stripFold = KeyboardStripFold()
    private lazy var keyboardView: KeyboardView = KeyboardView(typingProxy: self, documentState: documentState,
                                                               stripFold: stripFold)
    private var hostingController: UIHostingController<KeyboardView>?
    /// 연달아 끝까지 못 뜨면 다음부터 최소 화면으로 연다(`KeyboardCrashGuard`).
    private let crashGuard = KeyboardCrashGuard.make()
    /// 이 판이 뜨는 길의 어디까지 왔는가(`KeyboardLaunchTrail`). 앞으로만 간다.
    private var launchStage: KeyboardLaunchStage = .load

    /// 단계를 앞으로 옮기고 적는다. 이미 지난 단계면 아무것도 쓰지 않는다(레이아웃마다 불린다).
    private func advanceLaunchStage(to stage: KeyboardLaunchStage) {
        let order: [KeyboardLaunchStage] = [.load, .idle, .layout, .appearing, .shown]
        guard let now = order.firstIndex(of: launchStage), let next = order.firstIndex(of: stage), next > now else { return }
        launchStage = stage
        KeyboardLaunchTrail.mark(stage, in: AppGroup.defaults)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        // 키보드는 앱과 **다른 프로세스**라 앱에서 고른 언어를 스스로 다시 세워야 한다.
        // 화면을 만들기 전에 부른다 - 키 이름이 한 번 그려진 뒤에는 안 바뀐다.
        AppLanguage.applyStored()

        setupHeightConstraint()
        configureNextKeyboardButton()

        // 호스트 앱이 뒤로 가면 키보드도 같이 내려가고, 그 프로세스는 곧 정리된다. 뜬 지 3초 안에
        // 그렇게 내려간 판은 `viewWillDisappear` 없이 사라질 수 있어 "끝까지 못 뜸" 으로 남았다.
        // 사용자가 다른 데로 간 것이지 죽은 것이 아니다(허브의 `launch_incomplete:keyboard` 를 부풀린다).
        NotificationCenter.default.addObserver(
            self, selector: #selector(hostWillLeave),
            name: .NSExtensionHostWillResignActive, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(hostWillLeave),
            name: .NSExtensionHostDidEnterBackground, object: nil)

        // 처음 자판 언어를 고르는 규칙이 바뀌었다. 예전에 띄운 적 있는 사람은 쓰던 목록을 그대로 둔다.
        // ⚠️ 아래에서 `keyboardExtensionDidLoad` 를 적기 전이어야 한다.
        TypingPrefs.keepLegacyDefaultIfNeeded()
        // 앱이나 iOS 에서 언어를 바꾸고 왔으면 그 언어로 연다. 화면을 만들기 전이어야 한다.
        TypingPrefs.followSettingLanguage()

        // ⚠️ 무거운 준비(단축어 읽기 · SwiftUI 판)보다 **먼저** 묻는다. 죽는 자리가 그 안이다.
        // 직전 실행이 못 떴으면 **어디서** 멈췄는지도 함께 적는다. 보이지도 않은 채 정리된 실행은
        // 죽은 것으로 치지 않는다(`KeyboardLaunchTrail.opensSafeMode`).
        if KeyboardLaunchTrail.begin(crashGuard, defaults: AppGroup.defaults) {
            print("🛟 [KeyboardViewController] 직전 실행들이 끝까지 못 떠서 최소 화면으로 연다")
            setupSystemBackdrop()
            presentSafeModeKeyboard()
            AppGroup.defaults?.set(true, forKey: DefaultsKey.keyboardExtensionDidLoad)
            advanceLaunchStage(to: .idle)
            return
        }

        loadMemos()
        setupNotificationObservers()
        setupHostingController()  // 화면 전체에 SwiftUI 키보드만 표시
        loadTextReplacements()

        AppGroup.defaults?
            .set(true, forKey: DefaultsKey.keyboardExtensionDidLoad)

        // 여기까지 왔으면 읽기 · 판 만들기는 무사히 끝났다. 이 뒤로는 보이라는 말이 올 때까지 우리 코드가 돌지 않는다.
        advanceLaunchStage(to: .idle)
        print("✅ viewDidLoad 완료, fullscreen SwiftUI keyboard")
    }

    /// 사람이 아이폰에 넣어 둔 텍스트 대치를 받아 둔다. 사전에는 연락처 이름도 섞여 오는데,
    /// 그것은 친 것과 넣을 것이 같아서 걸러진다.
    private func loadTextReplacements() {
        requestSupplementaryLexicon { [weak self] lexicon in
            let replacements = lexicon.entries
                .filter { $0.userInput != $0.documentText }
                .map { TypedShortcut.Replacement(shortcut: $0.userInput, phrase: $0.documentText) }
            DispatchQueue.main.async { self?.documentState.textReplacements = replacements }
        }
    }

    @objc private func openMainAppPaywall() {
        guard let url = URL(string: "clipkeyboard://paywall") else { return }
        openContainingApp(url)
    }

    // MARK: - 세이프 모드

    /// 단축어 판 없이 뜨는 최소 화면. 다음 키보드로 넘기기 · 앱 열기만 둔다.
    ///
    /// ⚠️ SwiftUI 판(`KeyboardView`)을 쓰지 않는다. 죽던 자리가 거기일 수 있다. UIKit 만으로 세운다.
    ///    다음에 뜰 때는 평소대로 다시 시도한다(`LeeoCrashLoopGuard` - 무사히 뜨면 횟수가 0 으로).
    private func presentSafeModeKeyboard() {
        let title = UILabel()
        title.text = NSLocalizedString("키보드를 잠시 가볍게 띄웠어요", comment: "Keyboard safe mode title: shown after the keyboard failed to open twice")
        title.font = .preferredFont(forTextStyle: .headline)
        title.textAlignment = .center
        title.numberOfLines = 0

        let message = UILabel()
        message.text = NSLocalizedString("단축어를 불러오다 문제가 있었어요. 다음에 열 때 다시 불러와요. 계속되면 앱을 열어 주세요.", comment: "Keyboard safe mode message")
        message.font = .preferredFont(forTextStyle: .body)
        message.textColor = .secondaryLabel
        message.textAlignment = .center
        message.numberOfLines = 0

        var nextConfig = UIButton.Configuration.gray()
        nextConfig.title = NSLocalizedString("다음 키보드", comment: "Keyboard safe mode: switch to the next keyboard")
        nextConfig.image = UIImage(systemName: AppSymbol.globe)
        nextConfig.imagePadding = 6
        let nextButton = UIButton(configuration: nextConfig)
        nextButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)

        var openConfig = UIButton.Configuration.filled()
        openConfig.title = NSLocalizedString("Open App", comment: "Open main app button")
        let openButton = UIButton(configuration: openConfig)
        openButton.addTarget(self, action: #selector(openMainApp), for: .touchUpInside)

        let buttons = UIStackView(arrangedSubviews: [nextButton, openButton])
        buttons.axis = .horizontal
        buttons.spacing = 12
        buttons.distribution = .fillEqually

        let stack = UIStackView(arrangedSubviews: [title, message, buttons])
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }

    /// 앱을 열어 전체 접근 켜는 법(`FullAccessGuideView`)을 띄운다.
    private func openMainAppFullAccessGuide() {
        guard let url = URL(string: "clipkeyboard://fullaccess") else { return }
        openContainingApp(url)
    }

    /// 앱을 열어 이 빈칸의 값 추가 칸을 띄운다(빈칸 채우기의 +).
    private func openMainAppPlaceholderValueAdd(token: String) {
        var components = URLComponents()
        components.scheme = "clipkeyboard"
        components.host = "placeholder"
        components.queryItems = [URLQueryItem(name: "token", value: token)]
        guard let url = components.url else { return }
        openContainingApp(url)
    }

    /// 앱을 열어 '최근' 의 이 글을 단축어로 저장하는 시트를 띄운다(최근 줄의 +).
    private func openMainAppSaveClip(id: String) {
        var components = URLComponents()
        components.scheme = "clipkeyboard"
        components.host = "saveclip"
        components.queryItems = [URLQueryItem(name: "id", value: id)]
        guard let url = components.url else { return }
        openContainingApp(url)
    }

    /// 앱을 열어 '임시 저장' 의 이 단축어를 이어 쓴다('임시 저장' 줄의 연필).
    private func openMainAppResumeDraft(id: String) {
        var components = URLComponents()
        components.scheme = "clipkeyboard"
        components.host = "draft"
        components.queryItems = [URLQueryItem(name: "id", value: id)]
        guard let url = components.url else { return }
        openContainingApp(url)
    }

    /// 앱을 연다(세이프 모드). 결제 화면이 아니라 앱 첫 화면으로 간다.
    @objc private func openMainApp() {
        guard let url = URL(string: "clipkeyboard://") else { return }
        openContainingApp(url)
    }

    /// 키보드에서 앱을 여는 길은 여기 하나다.
    ///
    /// ⚠️ 응답 체인에서 `UIApplication` 을 **먼저** 찾아 `open(_:options:)` 을 부른다.
    ///    `UIApplication` 도 옛 `openURL:` 에 응답하지만 iOS 18 부터 그 메시지는 아무 일도 하지 않는다.
    ///    세이프 모드 버튼이 `openURL:` 만 보고 있어서 "앱을 열어 주세요" 화면의 앱 열기가 눌리지 않았다
    ///    (2026-10-07 문의). 세 버튼이 같은 길을 따로 베껴 두었던 탓이다.
    private func openContainingApp(_ url: URL) {
        var responder: UIResponder? = self
        let selector = sel_registerName("openURL:")
        while let current = responder {
            if let application = current as? UIApplication {
                application.open(url, options: [:], completionHandler: nil)
                return
            }
            if current.responds(to: selector) {
                _ = current.perform(selector, with: url)
                return
            }
            responder = current.next
        }
        print("⚠️ [KeyboardViewController.openContainingApp] \(url.host ?? "root") 열기 실패")
    }

    // MARK: - viewDidLoad Helpers

    /// 키보드의 키. 회전할 때 상수만 갈아 끼우려고 들고 있는다.
    private var heightConstraint: NSLayoutConstraint?

    /// 높이를 **시스템 키보드와 같게** 세운다.
    ///
    /// 예전에는 `254` 고정이었다. 그 숫자에는 지금 근거가 없다. 주석은 "SwiftUI 영역(200)
    /// + 하단 바(54)" 였는데 그 하단 UIKit 바는 이미 없어졌고(아래 `setupHostingController`),
    /// 남은 건 기기마다 어긋나는 상수 하나뿐이었다. 회전도 보지 않아 가로에서는 시스템
    /// 키보드보다 한참 높았다.
    ///
    /// ⚠️ 우선순위가 핵심이다. `.defaultHigh`(750) 로 두면 iOS 가 **자기 기본 높이로 한 번
    ///    세운 뒤** 우리 값으로 끌어당기고, 그 변화를 애니메이션한다. 키보드가 뜰 때 높이가
    ///    팍 튀어 버그처럼 보이던 것이 이것이다. 999 면 첫 레이아웃부터 우리 값으로 선다.
    ///    (1000 = `.required` 는 시스템이 입력 뷰에 거는 제약과 충돌해 로그를 더럽힌다)
    ///
    ///    그리고 높이가 실제 시스템 키보드와 같아지면 애니메이션할 차이 자체가 사라진다.
    ///    두 증상은 뿌리가 하나였다.
    private func setupHeightConstraint() {
        let constraint = view.heightAnchor.constraint(equalToConstant: desiredHeight)
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        heightConstraint = constraint
        stripFold.fullHeight = desiredHeight
        noteOwnHeights(full: desiredHeight)
        // 자판 띠가 비거나 차면 높이만 다시 건다. 칩이 서고 내리는 것이라 짧게 움직인다.
        stripFold.onChange = { [weak self] in
            UIView.animate(withDuration: 0.18, delay: 0, options: [.curveEaseOut, .beginFromCurrentState]) {
                self?.applyHeight()
            }
        }
    }

    /// 지금 화면에서 우리 판이 가질 높이. 앱이 재 둔 시스템 키보드 값이 바탕이 된다.
    /// (없으면 화면 비율로 어림한다. `KeyboardHeightBook` 머리말 참고)
    private var desiredHeight: CGFloat {
        KeyboardHeightBook.height(for: screenSize,
                                  content: contentMetrics,
                                  preset: KeyboardHeightPreset.current)
    }

    /// 우리 판이 지금 무엇을 그리는지. 키 높이와 칸 수는 사용자가 설정에서 바꾼다.
    ///
    /// ⚠️ **여기서 defaults 를 직접 읽지 않는다.** 예전에는 읽었고, 앱의 무대는 제 나름의
    ///    셈을 따로 갖고 있었다. 그래서 키를 크게 잡으면 진짜 키보드만 커지고 무대는
    ///    그대로였다. 읽는 곳을 `KeyboardHeightBook` 한 군데로 모아 둔다.
    private var contentMetrics: KeyboardHeightBook.ContentMetrics {
        KeyboardHeightBook.currentContentMetrics()
    }

    /// 화면 크기. 익스텐션에는 씬이 늦게 붙어 `view.window` 가 비어 있는 순간이 있으므로
    /// 그때는 화면을 직접 본다.
    private var screenSize: CGSize {
        ScreenSize.of(view)
    }

    /// 회전 등으로 화면이 바뀐 뒤 높이를 다시 맞춘다.
    private func applyHeight() {
        let full = desiredHeight
        if stripFold.fullHeight != full { stripFold.fullHeight = full }
        let target = full - stripFold.requested
        noteOwnHeights(full: full)
        guard let heightConstraint, heightConstraint.constant != target else { return }
        heightConstraint.constant = target
        view.layoutIfNeeded()
    }

    /// 우리 판이 서는 높이를 앱에 알린다. 앱이 이 높이를 시스템 키보드 높이로 적지 않게 한다
    /// (`KeyboardHeightBook.isOwnKeyboard`).
    ///
    /// ⚠️ 띠를 접은 높이는 **접기 전에 미리** 적는다. 접은 뒤에 적으면 앱이 그 높이를 먼저 받아
    ///    시스템 높이로 적을 수 있다(App Group 은 프로세스 사이에 늦게 닿는다).
    ///    자판 줄 수는 4 · 5 뿐이라 둘 다 적고, 지금 실제로 접은 높이도 함께 적는다.
    private func noteOwnHeights(full: CGFloat) {
        let folded = [4, 5].map { rows -> CGFloat in
            let metrics = NativeKeyMetrics(size: CGSize(width: screenSize.width, height: full),
                                           rowCount: rows, columns: 10)
            return full - (metrics.stripHeight - NativeKeyMetrics.foldedStripHeight).rounded()
        }
        KeyboardHeightBook.noteOwnHeights(full: full,
                                          shown: folded + [full - stripFold.requested],
                                          for: screenSize)
    }

    /// 가로와 세로는 시스템 키보드 높이가 완전히 다르다.
    ///
    /// ⚠️ 회전 **애니메이션 안에서** 바꾼다. 끝난 뒤에 바꾸면 회전이 멎은 다음 한 번 더
    ///    움찔하는데, 그게 정확히 없애려는 그 움직임이다.
    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { [weak self] _ in
            self?.applyHeight()
        })
    }

    /// SwiftUI KeyboardView를 호스팅하고, 하단 bottomView를 생성하여 반환
    /// SwiftUI KeyboardView를 화면 전체에 호스팅. 하단 UIKit 바 제거됨
    /// globe/space/backspace/return은 모두 SwiftUI 키보드 (특히 Type 탭) 안에 통합.
    private func setupHostingController() {
        setupSystemBackdrop()

        let hostingVC = UIHostingController(rootView: keyboardView)
        self.hostingController = hostingVC
        addChild(hostingVC)

        let myKeyboardView = hostingVC.view!
        myKeyboardView.translatesAutoresizingMaskIntoConstraints = false
        myKeyboardView.backgroundColor = .clear
        myKeyboardView.clipsToBounds = true
        // ⚠️ UIView 는 기본으로 손가락 하나만 받는다. 그대로 두면 앞 키를 떼기 전에 다음 키를 누르는
        //    빠른 타자에서 뒤 입력이 통째로 버려진다(2026-10 "내 속도로 치면 씹힌다" 사용자 신고).
        view.isMultipleTouchEnabled = true
        myKeyboardView.isMultipleTouchEnabled = true
        view.addSubview(myKeyboardView)
        hostingVC.didMove(toParent: self)
        view.backgroundColor = .clear

        NSLayoutConstraint.activate([
            myKeyboardView.topAnchor.constraint(equalTo: view.topAnchor),
            myKeyboardView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            myKeyboardView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            myKeyboardView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    /// 시스템 키보드와 **같은 바탕**을 우리 판 뒤에 깐다.
    ///
    /// ⚠️ 왜 우리가 색을 칠하면 안 되나: iOS 26 은 우리 뷰 **바깥에** 지구본·받아쓰기 줄을
    ///    직접 그린다. 그 줄의 바탕은 시스템 키보드 재질(반투명)이라 뒤에 있는 앱 색을
    ///    받아 간다. 우리가 그 위쪽을 불투명한 회색으로 칠하면 두 바탕이 갈려 **이음매가
    ///    한 줄 그어진 것처럼** 보인다. 카톡처럼 배경이 푸른 앱에서 특히 도드라졌다.
    ///
    /// `UIInputView(inputViewStyle: .keyboard)` 은 그 재질을 그대로 그려 주는 유일한 공개 API 다.
    /// 이걸 맨 뒤에 깔고 SwiftUI 는 투명하게 두면, 우리 판과 시스템 줄이 한 장으로 이어진다.
    ///
    /// ⚠️ 사용자가 키보드 배경색을 직접 골랐으면 그 색이 이 위를 덮는다
    ///    (`KeyboardView.backgroundColor`). 고른 사람의 선택이 우선이다.
    private func setupSystemBackdrop() {
        let backdrop = UIInputView(frame: .zero, inputViewStyle: .keyboard)
        backdrop.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(backdrop, at: 0)
        NSLayoutConstraint.activate([
            backdrop.topAnchor.constraint(equalTo: view.topAnchor),
            backdrop.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backdrop.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backdrop.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func setupNotificationObservers() {
        let t1 = NotificationCenter.default.addObserver(forName: Notification.Name.filterChanged, object: nil, queue: nil) { [weak self] _ in
            self?.loadMemos()
        }
        let t2 = NotificationCenter.default.addObserver(forName: Notification.Name.addTextEntry, object: nil, queue: nil) { [weak self] notification in
            self?.handleAddTextEntry(notification)
        }
        let t3 = NotificationCenter.default.addObserver(forName: Notification.Name.templateInputComplete, object: nil, queue: .main) { [weak self] notification in
            self?.handleTemplateInputComplete(notification)
        }
        let t4 = NotificationCenter.default.addObserver(forName: Notification.Name.openMainAppPaywall, object: nil, queue: .main) { [weak self] _ in
            self?.openMainAppPaywall()
        }
        let t5 = NotificationCenter.default.addObserver(forName: Notification.Name.openFullAccessGuide, object: nil, queue: .main) { [weak self] _ in
            self?.openMainAppFullAccessGuide()
        }
        let t6 = NotificationCenter.default.addObserver(forName: Notification.Name.openPlaceholderValueAdd, object: nil, queue: .main) { [weak self] note in
            guard let token = note.object as? String else { return }
            self?.openMainAppPlaceholderValueAdd(token: token)
        }
        let t7 = NotificationCenter.default.addObserver(forName: Notification.Name.saveRecentClipAsSnippet, object: nil, queue: .main) { [weak self] note in
            guard let id = note.object as? String else { return }
            self?.openMainAppSaveClip(id: id)
        }
        // 언어를 바꾸면 자판 줄 수에 따라 높이 바닥이 달라진다(4줄 43%, 5줄 46%). 값이 그대로면 `applyHeight` 가 바로 돌아 나온다.
        let t8 = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: AppGroup.defaults, queue: .main) { [weak self] _ in
            self?.applyHeight()
        }
        let t9 = NotificationCenter.default.addObserver(forName: Notification.Name.resumeDraft, object: nil, queue: .main) { [weak self] note in
            guard let id = note.object as? String else { return }
            self?.openMainAppResumeDraft(id: id)
        }
        notificationTokens = [t1, t2, t3, t4, t5, t6, t7, t8, t9]
    }

    private func handleAddTextEntry(_ notification: Notification) {
        print("🔔 addTextEntry 알림 수신")
        guard let text = notification.object as? String,
              let userInfo = notification.userInfo,
              let memoId = userInfo["memoId"] as? UUID else {
            print("❌ 텍스트 또는 메모 ID가 없습니다")
            return
        }

        print("📝 텍스트: \(text)")
        print("🆔 메모 ID: \(memoId)")

        // skipCombo=true면(콤보 분할 버튼에서 값 하나만 삽입) 순차 자동입력을 건너뛴다.
        let skipStack = (userInfo["skipCombo"] as? Bool) ?? false
        if !skipStack, handleStackMemoIfNeeded(text: text, memoId: memoId) { return }

        let customPlaceholders = extractCustomPlaceholders(from: text)
        print("🔍 발견된 커스텀 플레이스홀더: \(customPlaceholders)")

        if !customPlaceholders.isEmpty {
            print("✅ 템플릿 입력 오버레이 표시")
            NotificationCenter.postOnMain(
                name: Notification.Name.showTemplateInput,
                object: nil,
                userInfo: ["text": text, "placeholders": customPlaceholders, "memoId": memoId]
            )
        } else {
            print("⚡ 자동 변수만 치환해서 바로 입력")
            insertProcessedText(text, memoId: memoId)
            trackKeyboardPaste(memoId: memoId)
            returnToPreviousKeyboardIfWanted(after: skipStack ? .stackSingleValue : .snippetFinished)
        }
    }

    /// Combo 메모(자식 메모 참조)인 경우 자식들의 value를 stackInterval 간격으로 순차 입력.
    /// - Returns: Combo 처리를 했으면 true
    private func handleStackMemoIfNeeded(text: String, memoId: UUID) -> Bool {
        guard let memo = clipMemos.first(where: { $0.id == memoId }), !memo.stackValues.isEmpty else { return false }
        // 보안 콤보 - 단계 값 복호화(PIN 인증은 KeyboardView에서 이미 통과).
        // 키 미동기화로 암호문이 남으면 암호문을 타이핑하지 않도록 중단한다.
        let values = SecureMemoCrypto.decryptSteps(memo.stackValues)
        guard !values.isEmpty else { return false }
        if values.contains(where: { SecureMemoCrypto.isEncrypted($0) }) {
            print("🔒 [handleComboMemoIfNeeded] 보안 키 미동기화 - 스택 복호화 불가, 입력 중단")
            return true
        }

        print("🔄 Combo 메모 '\(memo.title)' - 자식 \(values.count)개 순차 입력 (간격 \(memo.stackInterval)s)")
        insertStackValuesSequentially(values, interval: memo.stackInterval, index: 0, memoId: memoId)
        trackKeyboardPaste(memoId: memoId)
        return true
    }

    /// 콤보 자식 값들을 interval 간격으로 하나씩 입력(정책 A). 자동변수 치환 포함.
    /// - Parameter inserted: 앞 단계까지 들어간 글. 되돌리기는 모든 단계를 한 번에 걷는다.
    private func insertStackValuesSequentially(_ values: [String], interval: TimeInterval, index: Int, memoId: UUID? = nil,
                                               inserted: String = "") {
        guard index < values.count else { return }

        if index < values.count - 1 {
            // 중간 단계 - 커서를 옮기면 다음 단계가 엉뚱한 자리에 들어간다.
            // 그래서 마지막 단계에서만 커서 토큰을 살린다.
            let processed = TemplateVariableProcessor.resolveCursor(in: processTemplateVariables(in: values[index])).text
            textDocumentProxy.insertText(processed)
            KeyboardHaptics.mediumTap()
            DispatchQueue.main.asyncAfter(deadline: .now() + interval) { [weak self] in
                self?.insertStackValuesSequentially(values, interval: interval, index: index + 1, memoId: memoId,
                                                    inserted: inserted + processed)
            }
        } else {
            // 마지막 항목 - 여기서만 커서 위치를 반영하고 날인으로 마무리.
            insertProcessedText(values[index], memoId: memoId, after: inserted)
            // 마지막 값에서만 넘긴다(중간 단계는 위 분기라 여기 오지 않는다).
            returnToPreviousKeyboardIfWanted(after: .snippetFinished)
        }
    }

    private func handleTemplateInputComplete(_ notification: Notification) {
        print("✅ templateInputComplete 수신")
        guard let userInfo = notification.userInfo,
              let text = userInfo["text"] as? String,
              let inputs = userInfo["inputs"] as? [String: String] else { return }

        let memoId = userInfo["memoId"] as? UUID
        let baseMemoId = userInfo["baseMemoId"] as? UUID

        var processedText = text
        print("   원본 텍스트: \(processedText)")

        for (placeholder, value) in inputs {
            print("   [\(placeholder)] -> [\(value)]")
            processedText = processedText.replacingOccurrences(of: placeholder, with: value)
        }

        processedText = processTemplateVariables(in: processedText)

        // 다음 번호를 골랐으면 새로 적어 둔다(안 적으면 다음번에도 같은 번호를 내놓는다).
        rememberNextSequenceValues(inputs, templateId: memoId)

        // v4.0.8: attached 흐름이면 base 메모 본문과 결합 (옵션 X - \n 이어붙이기)
        if let baseId = baseMemoId,
           let baseMemo = (try? MemoStore.shared.load(type: .memo))?.first(where: { $0.id == baseId }) {
            let combined = baseMemo.value.isEmpty ? processedText : "\(baseMemo.value)\n\(processedText)"
            print("🔗 [attachedTemplate] 결합 출력: \(combined)")
            insertResolvedText(combined, memoId: baseId)
            trackKeyboardPaste(memoId: baseId)
        } else {
            print("   최종 텍스트: \(processedText)")
            print("📝 textDocumentProxy.insertText 호출")
            insertResolvedText(processedText, memoId: memoId)
            trackKeyboardPaste(memoId: memoId)
        }
        print("✅ 입력 완료!")
        returnToPreviousKeyboardIfWanted(after: .snippetFinished)
    }

    // MARK: - 쓰던 키보드로 돌아가기

    /// 단축어를 넣은 뒤 쓰던 키보드로 돌아간다(설정 ▸ 키보드 ▸ "단축어 넣고 쓰던 키보드로").
    ///
    /// ⚠️ iOS 에는 **앞** 키보드로 가는 공개 API 가 없다. `advanceToNextInputMode()` 는 목록의
    ///    **다음** 글자 키보드로 간다. 사람들은 대개 쓰던 키보드에서 지구본으로 우리에게 왔으므로
    ///    그 다음이 쓰던 키보드인 경우가 많지만, 키보드가 셋 이상이면 다른 것이 나올 수 있다.
    ///    설정 설명에 그대로 적어 두었다. 우리 키보드 하나뿐이면 갈 곳이 없어 아무 일도 없다.
    /// ⚠️ 이 판에서 우리 자판으로 글을 쳤으면 넘기지 않는다. 그 사람에게는 우리가 쓰던 키보드다.
    /// ⚠️ 잠깐 뒤에 넘긴다. 날인 햅틱과 들어간 글을 본 다음에 키보드가 바뀌어야 무엇이 일어났는지 안다.
    /// 어느 때 넘기는지는 `SnippetReturnPolicy` 한 곳이 정한다.
    private func returnToPreviousKeyboardIfWanted(after insertion: SnippetReturnPolicy.Insertion) {
        guard SnippetReturnPolicy.shouldSwitch(after: insertion,
                                               enabled: KeyboardPrefs.returnAfterSnippet.value(),
                                               typedOnTypingPanel: typedOnTypingPanel) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.view.window != nil else { return }
            print("⌨️ [KeyboardViewController.returnToPreviousKeyboard] 단축어를 넣어 다음 키보드로 넘깁니다")
            // 글자 키보드만 도는 것이 오히려 맞다(쓰던 키보드가 이모지 키보드일 일은 없다).
            // globe-ok: 지구본이 아니라 단축어를 넣은 뒤 쓰던 키보드로 돌아가는 자리에서 부른다
            self.advanceToNextInputMode()
        }
    }

    /// 넣기를 마친 빈칸 값 가운데 **다음 번호**만 새로 적는다(`PlaceholderSequence.shouldRemember`).
    /// ⚠️ 고른 값의 자리는 옮기지 않는다 - 순서는 사람이 정한다(5.0.7).
    private func rememberNextSequenceValues(_ inputs: [String: String], templateId: UUID?) {
        let store = PredefinedValuesStore.shared
        for (placeholder, value) in inputs {
            let stored = store.getValues(for: placeholder)
            guard PlaceholderSequence.shouldRemember(chosen: value, stored: stored, token: placeholder) else { continue }
            store.addValue(value,
                           for: placeholder,
                           sourceMemoId: templateId,
                           sourceMemoTitle: placeholder.strippingTemplateBraces)
        }
    }

    @objc func spacePressed(button: UIButton) {
        print("⌨️ Space 버튼이 눌렸습니다!")
        (textDocumentProxy as UIKeyInput).insertText(" ")
    }

    @objc func returnPressed(button: UIButton) {
        print("↩️ Return 버튼이 눌렸습니다!")
        (textDocumentProxy as UIKeyInput).insertText("\n")
    }

    @objc private func handleLongPress(_ gestureRecognizer: UIGestureRecognizer) {
        if gestureRecognizer.state == .began {
            deleteStartTime = Date()
            // 즉시 첫 삭제 실행
            textDocumentProxy.deleteBackward()
            // 타이머 시작 (0.1초마다 삭제, 1초 이후에는 단어 단위로 삭제)
            deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                let elapsed = Date().timeIntervalSince(self.deleteStartTime ?? Date())
                if elapsed >= 1.0 {
                    self.deleteWordBackward()
                } else {
                    self.textDocumentProxy.deleteBackward()
                }
            }
        } else if gestureRecognizer.state == .ended || gestureRecognizer.state == .cancelled {
            // 손가락을 떼면 타이머 중지
            deleteTimer?.invalidate()
            deleteTimer = nil
            deleteStartTime = nil
        }
    }

    /// 커서 앞의 공백/줄바꿈과 단어 하나를 한 번에 삭제
    private func deleteWordBackward() {
        guard let context = textDocumentProxy.documentContextBeforeInput, !context.isEmpty else {
            textDocumentProxy.deleteBackward()
            return
        }

        var charsToDelete = 0
        var sawNonWhitespace = false
        for character in context.reversed() {
            let isBoundary = character.isWhitespace || character.isNewline
            if sawNonWhitespace && isBoundary {
                break
            }
            if !isBoundary {
                sawNonWhitespace = true
            }
            charsToDelete += 1
        }

        if charsToDelete == 0 {
            charsToDelete = 1
        }

        for _ in 0..<charsToDelete {
            textDocumentProxy.deleteBackward()
        }
    }

    @objc private func backSpacePressed(button: UIButton) {
        print("⬅️ Backspace 버튼이 눌렸습니다!")
        (textDocumentProxy as UIKeyInput).deleteBackward()
    }

    /// 키보드에서 메모 붙여넣기 시 App Group UserDefaults에 카운트 기록
    /// 메인 앱의 ReviewManager가 이 값을 동기화하여 리뷰 요청 트리거로 사용
    /// memoId가 주어지면 해당 메모의 clipCount + lastUsedAt도 업데이트한다.
    private func trackKeyboardPaste(memoId: UUID? = nil) {
        KeyboardSessionLedger.noteInserted()
        if let groupDefaults = AppGroup.defaults {
            let count = groupDefaults.integer(forKey: DefaultsKey.keyboardPasteCount) + 1
            groupDefaults.set(count, forKey: DefaultsKey.keyboardPasteCount)
            print("📊 [Keyboard] 붙여넣기 카운트: \(count)")
        }

        if let memoId {
            do {
                try MemoStore.shared.incrementClipCount(for: memoId)
            } catch {
                print("⚠️ [Keyboard] 사용량 업데이트 실패: \(error)")
            }
        }

        // 메모/콤보/템플릿 입력은 host의 textDidChange를 거치지 않을 수 있어 X 버튼 상태를 명시적으로 갱신.
        updateHasTextState()
    }

    deinit {
        deleteTimer?.invalidate()
        caretCheckTimer?.invalidate()
        notificationTokens.forEach { NotificationCenter.default.removeObserver($0) }
    }

    override func viewWillLayoutSubviews() {
        // 이 UIKit 버튼은 SwiftUI 호스팅 뷰에 완전히 가려 어차피 보이지 않는다.
        // 다음 키보드 전환은 KeyboardView의 지구본 버튼(categoryTabRow)이 담당한다.
        // 버튼 자체는 `handleInputModeList` 타깃 때문에 남겨 두고 숨기기만 한다.
        self.nextKeyboardButton?.isHidden = true
        // 첫 레이아웃이 곧 첫 그림이다. `viewWillAppear` 보다 먼저 올 수도 있어 여기서도 적는다.
        // 창에 붙지 않은 레이아웃은 따로 적는다. 보이지도 않은 판이 "보이다 죽음" 에 섞이지 않게.
        advanceLaunchStage(to: viewIfLoaded?.window == nil ? .layout : .appearing)
        super.viewWillLayoutSubviews()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // 아이폰 듀오를 가로로 펴면 키보드가 접힌 선을 가로지른다. 선 자리를 다시 읽어 키보드를 나눈다.
        KeyboardFoldState.shared.update(from: view)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        advanceLaunchStage(to: .appearing)
        // iOS "전체 접근 허용" 상태를 익스텐션 전역에 반영.
        // 여기서 갱신하는 이유: 사용자가 설정에서 토글하면 익스텐션이 재시작되므로
        // 키보드가 뜰 때마다 읽으면 항상 최신이다.
        // ⚠️ `needsInputModeSwitchKey` 는 여기서 읽지 않는다. 호스트의 문서 상태가 아직 안 와서
        //    UIKit 안에서 doesNotRecognizeSelector 예외로 죽는다(5.0.7~5.1.5, 25건).
        //    `viewDidAppear` 에서 읽는다. (docs/postmortem/KEYBOARD_INPUT_MODE_SWITCH_CRASH.md)
        KeyboardCapability.update(hasFullAccess: hasFullAccess)
        // 앱의 키보드 설정이 "켜져 있어요 / 꺼져 있어요" 를 말할 수 있게 남긴다.
        // 꺼져 있으면 이 쓰기가 막힐 수 있다 - 앱은 true 만 믿는다(`DefaultsKey.keyboardFullAccessGranted`).
        AppGroup.defaults?.set(hasFullAccess, forKey: DefaultsKey.keyboardFullAccessGranted)
        // 사용자가 앱에서 높이를 바꿨을 수 있다. 익스텐션 프로세스는 키보드를 내려도
        // 살아 있어서, 여기서 다시 읽지 않으면 다음에 뜰 때도 예전 높이 그대로다
        // (프로세스가 죽었다 살아날 때까지, 즉 언제 반영될지 모르는 상태가 된다).
        // 값이 그대로면 `applyHeight` 가 바로 돌아 나온다.
        applyHeight()
        // 등장 **전에** 한 번 재 둔다. 첫 프레임이 이미 제 높이로 그려지게 하는 것이라
        // 남긴다(등장 뒤에 부르는 것과는 성격이 다르다, `viewDidAppear` 참고).
        view.layoutIfNeeded()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        advanceLaunchStage(to: .shown)
        // ⚠️ 여기서 `view.layoutIfNeeded()` 를 부르지 않는다. 등장 애니메이션이 **끝난 뒤**라,
        //    이 시점의 레이아웃 변화는 사용자 눈에 한 번 더 움찔하는 것으로 보인다.
        //    높이는 `viewDidLoad` 에서 이미 옳게 세워지고(999 우선순위), 회전은
        //    `viewWillTransition` 이 회전 애니메이션 안에서 처리한다.
        // 지구본 키가 필요한지는 여기서 읽는다(`viewWillAppear` 의 경고 참고).
        // 첫 그림은 지난번 값으로 그렸으니, 달라졌을 때만 다시 그린다.
        if KeyboardCapability.updateInputModeSwitchKey(needsInputModeSwitchKey) {
            documentState.objectWillChange.send()
        }
        // 호스트 필드가 이미 텍스트를 가진 채로 키보드가 떴을 때도 X 버튼이 즉시 보이도록 초기 상태 반영
        updateHasTextState()
        // App Group 비콘 - 키보드 사용 timestamp 기록 (메인 앱 launch 시 Analytics로 전송)
        KeyboardBeacon.recordUse()
        // 이 판에서 무엇을 넣는지 본다 - 넣지 않고 닫는 판이 잦으면 찾다가 포기하는 것이다.
        KeyboardSessionLedger.begin()
        sessionTypedNoted = false
        typedOnTypingPanel = false
        typingLine = nil
        // 햅틱 엔진 사전 깨우기 - 첫 키 입력 지연 제거 (빠른 타이핑 시 버벅임 방지)
        KeyboardHaptics.prepare()
        // iOS 는 화면 가장자리 몸짓(아래에서 올리기 · 왼쪽에서 밀기)을 가리려고 키보드 창의 터치를
        // 잠깐 붙잡아 둔다. 그래서 맨 아랫줄 · 양 끝 키만 늦게 눌렸다. 붙잡지 않게 한다.
        view.window?.gestureRecognizers?.forEach { $0.delaysTouchesBegan = false }
        // 뜨고 몇 초 버티면 "끝까지 떴다" 로 적는다. 그리는 도중에 죽으면 표식이 남는다.
        crashGuard.markLaunchSucceededAfterSurvivalDelay()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // 몇 초 안에 내린 사람을 죽은 것으로 세지 않는다.
        crashGuard.markLaunchSucceeded()
        // 키보드가 내려가면 입력칸이 밑줄 글을 확정한다. 들고 있으면 다음에 뜰 때 다시 넣는다.
        dropComposing()
    }

    /// 호스트 앱이 비활성 · 백그라운드로 간다. 여기까지 왔으면 이 판은 뜨다가 죽은 것이 아니다.
    @objc private func hostWillLeave() {
        crashGuard.markLaunchSucceeded()
    }


    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        KeyboardSessionLedger.end()
    }

    override func textWillChange(_ textInput: UITextInput?) {

    }

    override func textDidChange(_ textInput: UITextInput?) {
        var textColor: UIColor
        let proxy = self.textDocumentProxy
        if proxy.keyboardAppearance == UIKeyboardAppearance.dark {
            textColor = UIColor.white
        } else {
            textColor = UIColor.black
        }
        // ⚠️ 옵셔널로 부른다. 이 버튼은 `viewDidLoad` 에서 생기는 암시적 언래핑 값인데, 글이 바뀌었다는
        //    알림은 뷰를 만들기 전에도 올 수 있다. 그때 그냥 부르면 nil 을 풀다 죽는다.
        self.nextKeyboardButton?.setTitleColor(textColor, for: [])
        cursorMoveSettled()
        // SwiftUI 관찰 가능한 hasText 상태 갱신 - clearAll(X) 버튼 표시 여부에 사용
        updateHasTextState()
        updateSelectedText()
        // 앞으로 옮겨 간 자리에서 글이 바뀌었으면 그 자리를 배운다.
        commitCaretWatchIfTyped()
        // 손이 멎으면 넣은 글이 어떤 모양이 됐는지 본다.
        restartEditSettleTimer()
        // 앱이 입력칸을 바꿨으면(보내고 비우기 등) 밑줄 글은 이미 확정됐다.
        // 칸이 텅 비었으면 바로 놓는다. 한 글자만 쳐서 보내면 아래 검사로는 앞 글이 같아 보여 못 가린다.
        if !proxy.hasText, (proxy.documentContextBeforeInput ?? "").isEmpty, (proxy.documentContextAfterInput ?? "").isEmpty {
            documentState.dropUndo()
            // 친 줄이 있었는데 칸이 비었다: 앱의 보내기 단추로 보낸 것이다.
            finishTypingLine()
            dropComposing()
        } else {
            scheduleCaretCheck()
        }
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        cursorMoveSettled()
        scheduleCaretCheck()
        // 커서 이동 시에도 텍스트 존재 여부가 바뀔 수 있어 다시 확인
        updateHasTextState()
        updateSelectedText()
        // 넣은 글 안쪽으로 캐럿이 갔는지 적어 둔다(아직 배우지는 않는다).
        noteCaretMove()
    }

    /// 캐럿이 옮겨졌는지 보는 검사(`composingLostIfCaretMoved`)를 손이 멎은 뒤로 미룬다.
    ///
    /// ⚠️ 알림이 온 그 자리에서 보지 않는다. 자판이 쓴 글도 이 알림을 부르는데, 빨리 치면 그때 읽는
    ///    캐럿 앞 글이 한두 키 전 모습이다. 그걸 캐럿 이동으로 읽어 짓던 글자를 확정해서, 천지인처럼
    ///    한 글자에 키를 여러 번 누르면 글자가 잘렸다(ㅅ ㅎ 가 ㅆ 이 못 되고, 가 ㄴ 이 간 이 못 됨.
    ///    2026-10 사용자 신고 "10키입력시 자꾸 글자가 잘려나가"). 키가 멎고 입력칸이 따라온 뒤에 본다.
    private func scheduleCaretCheck() {
        caretCheckTimer?.invalidate()
        guard !composingShown.isEmpty else { caretCheckTimer = nil; return }
        caretCheckTimer = Timer.scheduledTimer(withTimeInterval: caretCheckDelay, repeats: false) { [weak self] _ in
            self?.caretCheckTimer = nil
            self?.composingLostIfCaretMoved()
        }
    }

    private let caretCheckDelay: TimeInterval = 0.3

    /// 스페이스를 밀어 옮기는 커서 이동의 줄(`moveCursor`).
    private var cursorMoves = CursorMoveQueue()
    private var cursorMoveTimer: Timer?
    private let cursorMoveReplyWait: TimeInterval = 0.15

    /// 낱말을 짓는 중에 사람이 캐럿을 다른 데로 옮기면, 입력칸이 밑줄 친 낱말을 그 자리에 확정한다.
    /// 자판은 그 낱말을 아직 짓는 줄 알아서, 다음 키가 옮긴 자리에 낱말을 통째로 다시 쓴다.
    /// 캐럿 앞이 보여 둔 낱말로 끝나지 않으면 확정하고 자판에 새로 짓게 알린다.
    ///
    /// ⚠️ 확정(`unmarkText`)부터 한다. 잘못 알아챘을 때도 글이 사라지지 않고 낱말이 끊길 뿐이다.
    private func composingLostIfCaretMoved() {
        guard !composingShown.isEmpty else { return }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        // 캐럿 앞이 밑줄 글로 끝나거나(밑줄을 앞 글에 넣어 주는 앱), 밑줄을 그을 때와 같으면(넣지 않는 앱) 그대로다.
        // ⚠️ 둘째를 빼면 밑줄을 앞 글에 넣지 않는 앱에서 키마다 조합이 끊겨 글자가 쪼개진다.
        guard !before.hasSuffix(composingShown), before != contextBeforeComposing else { return }
        // 입력칸이 이미 그 자리에 확정했다. 다시 넣지 않고 밑줄만 푼다.
        dropComposing()
    }

    /// 짓던 글자를 입력칸에 둔 채 자판에서 놓는다. 입력칸이 이미 확정한 글을 다시 넣지 않게 한다.
    ///
    /// ⚠️ 이게 없으면 "안녕" 을 치고 키보드를 내렸다 올리면, 다음 키에 "녕" 이 한 번 더 들어갔다
    ///    (2026-10 사용자 신고 "버퍼에 한 글자 남는 것 같은").
    private func dropComposing() {
        caretCheckTimer?.invalidate()
        caretCheckTimer = nil
        guard !composingShown.isEmpty else { return }
        composingSettleTimer?.invalidate()
        if composing.drop() { textDocumentProxy.unmarkText() }
        documentState.composingInterrupted &+= 1
    }

    /// 입력칸에서 골라 둔 글을 자판에 알린다("단축어로 저장" 칩). 두 글자는 돼야 저장할 만한 글이다.
    private func updateSelectedText() {
        let next = KeyboardDocumentState.savableSelection(textDocumentProxy.selectedText)
        if documentState.selectedText != next { documentState.selectedText = next }
    }

    private func updateHasTextState() {
        let proxy = self.textDocumentProxy
        let before = proxy.documentContextBeforeInput ?? ""
        let after = proxy.documentContextAfterInput ?? ""
        let hasAny = !before.isEmpty || !after.isEmpty
        // 리턴 키의 이름은 호스트가 정한다. 같은 자리에서 함께 읽어 둔다 - 이 함수가
        // 필드가 바뀔 때(viewDidAppear)와 글이 바뀔 때 모두 불리는 유일한 곳이라서다.
        // `UITextInputTraits` 의 선택 요구사항이라 옵셔널로 온다. 안 주면 기본 리턴이다.
        let wantedReturn = proxy.returnKeyType ?? .default
        // 빈 칸에서 리턴을 잠글지도 호스트가 정한다. 검색창·보내기창이 이것을 켠다.
        let needsText = proxy.enablesReturnKeyAutomatically ?? false
        // 자판의 저절로 대문자. 키보드가 막 떴을 때는 트레잇이 아직 안 와 있어서 자판이
        // 혼자 읽으면 놓친다. 필드가 바뀔 때마다 여기서 다시 알린다.
        let startsSentence = TypingKeyboardPanel.wantsCapital(
            before: proxy.documentContextBeforeInput,
            rule: proxy.autocapitalizationType ?? .sentences)
        // 무엇을 받는 칸인지. 칸이 바뀔 때마다 여기서 다시 읽는다(빠른 줄의 '이 칸에 맞음').
        let fieldKind = FieldFit.kind(contentType: proxy.textContentType ?? nil, keyboardType: proxy.keyboardType)
        let fieldSignature = FieldFit.signature(contentType: proxy.textContentType ?? nil,
                                                keyboardType: proxy.keyboardType, returnKeyType: proxy.returnKeyType)
        // @Published 갱신은 메인 스레드에서
        let apply = { [weak self] in
            guard let self else { return }
            if self.documentState.hasText != hasAny { self.documentState.hasText = hasAny }
            if self.documentState.returnKeyType != wantedReturn { self.documentState.returnKeyType = wantedReturn }
            if self.documentState.returnNeedsText != needsText { self.documentState.returnNeedsText = needsText }
            if self.documentState.startsSentence != startsSentence { self.documentState.startsSentence = startsSentence }
            if self.documentState.fieldKind != fieldKind { self.documentState.fieldKind = fieldKind }
            if self.documentState.fieldSignature != fieldSignature { self.documentState.fieldSignature = fieldSignature }
        }
        if Thread.isMainThread {
            apply()
        } else {
            DispatchQueue.main.async(execute: apply)
        }
    }

    private func loadMemos() {
        do {
            let allMemos = try MemoStore.shared.load(type: .memo)
            print("📱 [KeyboardViewController.loadMemos] 메모 로드 완료 - 총 \(allMemos.count)개")

            let filtered = filterExcludedMemos(allMemos)
            let userFiltered = applyUserFilter(filtered)
            let sorted = sortMemos(userFiltered)

            populateKeyboardData(sorted)
        } catch {
            print("❌ Error loading memos: \(error.localizedDescription)")
        }
    }

    /// 키보드에서 표시할 메모 필터 - 보안 메모는 표시하되 탭 시 인증 요구 (KeyboardView에서 처리)
    private func filterExcludedMemos(_ memos: [Memo]) -> [Memo] {
        return memos
    }

    /// 사용자 선택 필터(테마/템플릿/즐겨찾기) 적용
    private func applyUserFilter(_ memos: [Memo]) -> [Memo] {
        if let theme = selectedTheme {
            let result = memos.filter { $0.category == theme }
            print("   🏷️ 테마 필터 적용 (\(theme)) - \(result.count)개")
            return result
        } else if showOnlyTemplates {
            let result = memos.filter { $0.isTemplate }
            print("   🔍 템플릿 필터 적용 - \(result.count)개")
            return result
        } else if showOnlyFavorites {
            let result = memos.filter { $0.isFavorite }
            print("   ⭐ 즐겨찾기 필터 적용 - \(result.count)개")
            return result
        }
        return memos
    }

    /// clipMemos 채우기
    ///
    /// ⚠️ 단축어 하나하나를 로그로 풀어 쓰지 않는다. 키보드는 메모리 한도(약 60MB)가
    ///    빠듯한데 불러올 때마다 모든 본문·빈칸 값을 문자열로 만들고 있었다.
    ///    본문을 기기 로그에 남기는 것도 옳지 않다(보안 단축어 포함).
    private func populateKeyboardData(_ memos: [Memo]) {
        clipMemos = memos
        print("✅ [KeyboardViewController] clipMemos 배열에 \(clipMemos.count)개 저장 완료\n")
    }

    /// 정렬 규칙은 앱 무대와 공유한다(KeyboardMemoFeed) - 두 곳에서 순서가 달라지지 않게.
    private func sortMemos(_ memos: [Memo]) -> [Memo] {
        KeyboardMemoFeed.sorted(memos)
    }

    // 템플릿 관련 함수들
    private func extractCustomPlaceholders(from text: String) -> [String] {
        TemplatePlaceholder.customTokens(in: text)
    }

    private func processTemplateVariables(in text: String) -> String {
        // 클립보드는 **토큰이 있을 때만** 읽는다. iOS 16+ 는 읽을 때마다 붙여넣기 프롬프트를
        // 띄우므로 미리 읽어 두면 아무 이유 없이 프롬프트가 뜬다.
        var clipboard: String?
        if TemplateVariableProcessor.containsClipboardToken(text) {
            if KeyboardCapability.hasFullAccess {
                clipboard = UIPasteboard.general.string
            } else {
                // 전체 접근이 없으면 클립보드를 못 읽는다. 조용히 빈칸을 넣으면
                // 사용자는 "왜 아무것도 안 들어왔지"만 알게 되므로 이유를 알려 준다.
                print("⚠️ [processTemplateVariables] 전체 접근 꺼짐 - {clipboard} 치환 불가")
                NotificationCenter.postOnMain(name: .needsFullAccess, object: nil)
            }
        }
        // 커서 토큰은 남긴다 - 바로 아래 insertProcessedText가 위치 계산에 쓴다.
        return TemplateVariableProcessor.process(text, clipboard: clipboard, keepCursorToken: true)
    }

    /// 문구를 실제로 넣는 단 하나의 경로.
    ///
    /// 자동 변수 치환 → 커서 위치 해석 → 삽입 → 캐럿 되돌리기 → 날인 순.
    /// 삽입 지점이 여러 곳(일반·템플릿·attached)이라 여기로 모아 두지 않으면
    /// 커서 토큰이 어떤 경로에서만 동작하는 사태가 난다.
    private func insertProcessedText(_ raw: String, memoId: UUID? = nil, after earlier: String = "") {
        insertResolvedText(processTemplateVariables(in: raw), memoId: memoId, after: earlier)
    }

    /// 치환이 이미 끝난 텍스트를 커서 토큰만 해석해서 넣는다.
    /// (플레이스홀더 입력을 거친 경로는 치환을 자기가 하므로 이쪽으로 들어온다)
    ///
    /// `memoId` 가 있으면 캐럿 자리를 **배우고 써먹는다**(`CursorMemory`).
    /// 토큰이 이미 있으면 배우지도 쓰지도 않는다. 사용자가 직접 정한 자리가 언제나 이긴다.
    /// `earlier` 는 같은 스택에서 먼저 들어간 글이다(되돌릴 때 함께 걷는다).
    private func insertResolvedText(_ processed: String, memoId: UUID? = nil, after earlier: String = "") {
        let resolved = TemplateVariableProcessor.resolveCursor(in: processed)
        let text = resolved.text
        // 넣기 **전**의 캐럿 앞뒤. 나중에 고쳐진 구간을 잘라낼 울타리로 쓴다.
        let headBeforeInsert = textDocumentProxy.documentContextBeforeInput ?? ""

        // 토큰이 없을 때만 배운 자리를 꺼내 쓴다.
        var offsetFromEnd = resolved.offsetFromEnd
        var usedLearned = false
        if resolved.offsetFromEnd == 0,
           let memoId,
           let learned = CursorMemory.offset(for: memoId, textLength: text.count) {
            offsetFromEnd = learned
            usedLearned = true
        }

        textDocumentProxy.insertText(text)
        if offsetFromEnd > 0 {
            // 삽입 직후 캐럿은 문장 끝에 있다 - 정해진 자리까지 되돌린다.
            textDocumentProxy.adjustTextPosition(byCharacterOffset: -offsetFromEnd)
        }
        KeyboardHaptics.stamp()
        documentState.noteInserted(earlier + text, caretFromEnd: offsetFromEnd, memoID: memoId)

        beginCaretWatchIfNeeded(memoId: memoId,
                                insertedText: text,
                                hasExplicitToken: resolved.offsetFromEnd > 0,
                                usedLearned: usedLearned)
        beginEditWatchIfNeeded(memoId: memoId,
                               insertedText: text,
                               headBeforeInsert: headBeforeInsert)
    }

    // MARK: - 캐럿 자리 배우기

    /// 넣은 뒤 지켜보기 시작. 이미 자리가 정해진 경우(토큰·학습값)에는 지켜보지 않는다.
    ///
    /// ⚠️ 처음 적용한 순간에만 한 줄 알린다. 조용히 해 주는 게 목적이라 매번 말하지 않고,
    ///    그렇다고 한 번도 안 알리면 사용자가 자기 키보드가 왜 이러는지 모른다.
    private func beginCaretWatchIfNeeded(memoId: UUID?,
                                         insertedText: String,
                                         hasExplicitToken: Bool,
                                         usedLearned: Bool) {
        guard let memoId else { caretWatch = nil; return }

        if usedLearned {
            caretWatch = nil
            if CursorMemory.markNoticedIfFirstTime(for: memoId) {
                NotificationCenter.postOnMain(name: .cursorMemoryApplied,
                                                object: nil,
                                                userInfo: ["memoId": memoId])
            }
            return
        }

        guard !hasExplicitToken, !insertedText.isEmpty else { caretWatch = nil; return }

        caretWatch = CaretWatch(memoId: memoId,
                                insertedText: insertedText,
                                beforeAtInsert: textDocumentProxy.documentContextBeforeInput ?? "",
                                candidateOffset: nil,
                                startedAt: Date())
    }

    /// 캐럿이 옮겨 갔다. 넣은 글 **안쪽**으로 간 것이면 후보로 적어 둔다.
    /// 아직 배우지는 않는다. 거기서 실제로 쓰기 시작해야 뜻이 있는 이동이다.
    private func noteCaretMove() {
        guard var watch = caretWatch else { return }
        guard Date().timeIntervalSince(watch.startedAt) <= caretWatchWindow else {
            caretWatch = nil
            return
        }
        let now = textDocumentProxy.documentContextBeforeInput ?? ""
        guard let offset = CursorMemory.offsetFromCaretMove(insertedText: watch.insertedText,
                                                            beforeContextAtInsert: watch.beforeAtInsert,
                                                            beforeContextNow: now) else { return }
        watch.candidateOffset = offset
        caretWatch = watch
    }

    /// 옮겨 간 자리에서 글이 바뀌었다. 이제야 "거기가 시작점이었다"고 볼 수 있다.
    private func commitCaretWatchIfTyped() {
        guard let watch = caretWatch, let offset = watch.candidateOffset else { return }
        caretWatch = nil
        guard Date().timeIntervalSince(watch.startedAt) <= caretWatchWindow else { return }
        CursorMemory.observe(memoId: watch.memoId,
                             offsetFromEnd: offset,
                             textLength: watch.insertedText.count)
    }

    // MARK: - 고친 자리 알아채기

    /// 넣은 글이 결국 어떤 모양이 되는지 지켜보기 시작.
    /// 이미 물어봤거나 거절한 단축어는 지켜보지 않는다.
    private func beginEditWatchIfNeeded(memoId: UUID?, insertedText: String, headBeforeInsert: String) {
        cancelEditSettleTimer()
        guard let memoId,
              !insertedText.isEmpty,
              insertedText.count <= EditPattern.maxTextLength else { editWatch = nil; return }

        let record = EditPattern.record(for: memoId)
        guard record?.declined != true, record?.asked != true else { editWatch = nil; return }

        editWatch = EditWatch(memoId: memoId,
                              insertedText: insertedText,
                              headBeforeInsert: headBeforeInsert,
                              tailAtInsert: textDocumentProxy.documentContextAfterInput ?? "",
                              startedAt: Date())
    }

    /// 글이 바뀔 때마다 "다 썼나" 재는 시계를 다시 건다.
    /// 남의 앱 보내기 버튼은 볼 수 없어서, 손이 멎은 것으로 대신한다.
    private func restartEditSettleTimer() {
        guard editWatch != nil else { return }
        cancelEditSettleTimer()
        editSettleTimer = Timer.scheduledTimer(withTimeInterval: editSettleDelay, repeats: false) { [weak self] _ in
            self?.evaluateEditWatch()
        }
    }

    private func cancelEditSettleTimer() {
        editSettleTimer?.invalidate()
        editSettleTimer = nil
    }

    /// 손이 멎었다. 넣은 글이 어떤 모양이 됐는지 잘라내 견준다.
    ///
    /// ⚠️ 울타리(앞뒤 글)가 그대로일 때만 본다. 울타리가 흔들렸다는 건 사용자가
    ///    넣은 글 **바깥**까지 손댔다는 뜻이라, 잘라낸 구간이 넣은 글이라고 믿을 수 없다.
    private func evaluateEditWatch() {
        cancelEditSettleTimer()
        guard let watch = editWatch else { return }
        editWatch = nil

        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let after = textDocumentProxy.documentContextAfterInput ?? ""
        let whole = before + after

        guard whole.hasPrefix(watch.headBeforeInsert), whole.hasSuffix(watch.tailAtInsert) else { return }
        let middle = String(whole.dropFirst(watch.headBeforeInsert.count).dropLast(watch.tailAtInsert.count))
        guard !middle.isEmpty else { return }

        guard let diff = EditPattern.diff(inserted: watch.insertedText, edited: middle) else { return }
        guard let suggestion = EditPattern.observe(memoId: watch.memoId,
                                                   diff: diff,
                                                   textLength: watch.insertedText.count) else { return }

        EditPattern.markAsked(for: watch.memoId)
        NotificationCenter.postOnMain(name: .editPatternSuggestion,
                                        object: nil,
                                        userInfo: ["memoId": watch.memoId,
                                                   "suggestion": suggestion.rawValue])
    }

}

// MARK: - 자주 친 말 (TypedPhrases)

extension KeyboardViewController {
    /// 지금 치는 줄을 적어 둔다. 우리 자판으로 친 판에서, 셀 만한 칸일 때만.
    ///
    /// ⚠️ 줄은 메모리에만 들고 있다가 끝날 때 `TypedPhrases.note` 가 거른 뒤에만 센다.
    /// ⚠️ 밑줄 친(조합 중인) 글자는 캐럿 앞 글에 아직 없을 수 있다. 리턴에서는 엔진이 먼저 확정하므로 빠지지 않는다.
    fileprivate func trackTypingLine() {
        let proxy = textDocumentProxy
        guard typedOnTypingPanel,
              TypedPhrases.countsField(contentType: proxy.textContentType ?? nil, keyboardType: proxy.keyboardType) else {
            typingLine = nil
            return
        }
        let line = (proxy.documentContextBeforeInput ?? "").components(separatedBy: "\n").last ?? ""
        typingLine = line.isEmpty ? nil : line
    }

    /// 줄이 끝났다(리턴 · 보내기). 적어 둔 줄을 한 번 센다.
    fileprivate func finishTypingLine() {
        guard let line = typingLine else { return }
        typingLine = nil
        TypedPhrases.note(line: line)
    }
}

// MARK: - TypingInputProxy

extension KeyboardViewController: TypingInputProxy {
    /// 키보드 host 앱 텍스트 필드에 문자 입력
    /// 자체 입력은 host의 textDidChange를 거치지 않으므로 hasText를 명시적으로 갱신.
    func insertText(_ text: String) {
        // ⚠️ 키마다 불리는 길이라 로그를 남기지 않는다(빨리 칠 때 그만큼 늦는다).
        documentState.dropUndo()
        if !composingShown.isEmpty { finishComposingText() }
        textDocumentProxy.insertText(text)
        updateHasTextState()
        noteTypedOnTypingPanel()
        trackTypingLine()
    }

    private func noteTypedOnTypingPanel() {
        // 자판이 떠 있는 동안 들어온 글은 우리 자판으로 친 것이다(단축어 판의 붙여넣기 키는 단축어 판에서만 보인다).
        if !typedOnTypingPanel,
           KeyboardPrefs.showsTypingKey.value(),
           AppGroup.defaults?.string(forKey: TypingPrefs.modeKey) == KeyboardInputMode.typing.rawValue {
            typedOnTypingPanel = true
        }
        // 글자를 직접 친 판은 "찾다가 포기한 판" 이 아니다. 한 판에 한 번만 적는다.
        if !sessionTypedNoted {
            sessionTypedNoted = true
            KeyboardSessionLedger.noteTyped()
        }
    }
    /// 한 글자 삭제
    func deleteBackward() {
        documentState.noteDeleted()
        if !composingShown.isEmpty { finishComposingText() }
        textDocumentProxy.deleteBackward()
        updateHasTextState()
        trackTypingLine()
    }
    /// 짓는 낱말을 밑줄 친 글로 보인다. 기본 키보드처럼 낱말 아래에 밑줄이 생기고,
    /// 키 하나에 입력칸을 한 번만 건드린다.
    func setComposingText(_ text: String, replacing shown: String) {
        documentState.dropUndo()
        // 밑줄 밖에 있던 글(캐럿 앞). 캐럿을 옮겼는지 가릴 때 쓴다(`composingLostIfCaretMoved`).
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        contextBeforeComposing = before.hasSuffix(composingShown) ? String(before.dropLast(composingShown.count)) : before
        // ⚠️ 빈 밑줄 글로 지우지 않는다. 앱에 따라 빈 값을 무시해 옛 글자가 밑줄째 남았다가,
        //    다음 확정 때 튀어나왔다. 확정한 뒤 그 글자 수만큼 지운다(`ComposingMark.show`).
        applyComposing(composing.show(text))
        composingSettleTimer?.invalidate()
        if !text.isEmpty {
            noteTypedOnTypingPanel()
            // 손이 멎으면 밑줄을 풀어 둔다. 안 그러면 입력칸을 꾹 눌러 캐럿을 옮길 수 없다.
            composingSettleTimer = Timer.scheduledTimer(withTimeInterval: composingSettleDelay, repeats: false) { [weak self] _ in
                guard let self else { return }
                self.applyComposing(self.composing.settle())
            }
        }
        // 기다리던 검사는 키가 멎을 때까지 다시 미룬다.
        if caretCheckTimer != nil { scheduleCaretCheck() }
        updateHasTextState()
        trackTypingLine()
    }
    /// 밑줄 친 글을 그 글 그대로 넣어 확정한다.
    ///
    /// ⚠️ `unmarkText` 로 확정하지 않는다. 바로 뒤에 오는 다음 밑줄(`setMarkedText`)이나 글자가
    ///    밑줄이 풀리기 전에 닿아 확정한 글자를 덮어썼다("아니" 를 치면 "니" 만 남음, 2026-10 사용자 신고).
    ///    밑줄 자리에 글을 넣으면 그 자리가 바뀌며 확정된다(기본 입력기가 하는 방식).
    func finishComposingText() {
        composingSettleTimer?.invalidate()
        applyComposing(composing.finish())
    }

    /// `ComposingMark` 가 낸 일을 입력칸에 차례로 한다.
    private func applyComposing(_ steps: [ComposingMark.Step]) {
        let proxy = textDocumentProxy
        for step in steps {
            switch step {
            case .deleteBackward(let count):
                for _ in 0..<count { proxy.deleteBackward() }
            case .mark(let text):
                proxy.setMarkedText(text, selectedRange: NSRange(location: (text as NSString).length, length: 0))
            case .insert(let text):
                proxy.insertText(text)
                // 이 확정에 입력칸이 대답하기 전에 커서를 옮기면 그 이동이 사라진다(`CursorMoveQueue`).
                cursorMoves.hold()
            }
        }
    }
    /// 밑줄 자리에 `text` 를 넣어 한 번에 확정한다. 밑줄을 먼저 줄이지 않는다(`ComposingText.commit`).
    func finishComposingText(with text: String, replacing shown: String) {
        composingSettleTimer?.invalidate()
        applyComposing(composing.finish(with: text))
        noteTypedOnTypingPanel()
        updateHasTextState()
        trackTypingLine()
    }
    /// 엔터 입력
    func insertNewline() {
        print("⌨️ [TypingProxy.insertNewline]")
        documentState.dropUndo()
        // 리턴으로 줄이 끝났다(보내기든 줄바꿈이든). 엔진은 이미 조합을 확정했다.
        trackTypingLine()
        finishTypingLine()
        textDocumentProxy.insertText("\n")
        updateHasTextState()
    }
    /// `advanceToNextInputMode()`는 UIInputViewController에 이미 있어 별도 구현 불요.
    ///
    /// ⚠️ 다만 지구본 키는 그쪽을 쓰지 않는다 - 아래 `attachInputModeSwitch(to:)` 참고.

    /// 지구본 키를 iOS 가 직접 다루게 넘긴다.
    ///
    /// 왜 우리가 처리하면 안 되나: `advanceToNextInputMode()` 는 **글자 키보드만** 돈다.
    /// 이모지 키보드는 그 회전에 끼지 않아서, 다른 키보드를 함께 쓰는 사람이 지구본을
    /// 몇 번을 눌러도 이모지에 닿지 못한다(사용자 제보).
    /// `handleInputModeList(from:with:)` 는 시스템 지구본과 **같은 물건**이라
    /// 탭은 다음 키보드로 넘기고, 길게 누르면 이모지가 들어 있는 목록을 띄운다.
    /// 단 이 동작은 UIControl 의 터치 이벤트를 통째로 받아야 나오므로
    /// `.allTouchEvents` 로 붙인다(일부만 붙이면 길게 누르기가 죽는다).
    func attachInputModeSwitch(to button: UIButton) {
        button.addTarget(self,
                         action: #selector(handleInputModeList(from:with:)),
                         for: .allTouchEvents)
    }

    /// 지우기 전에 캐럿을 넣은 글 끝으로 보낸다(`{커서}` 로 가운데에 섰을 수 있다).
    func undoInsertion(_ undo: InsertionUndo) -> Bool {
        let proxy = textDocumentProxy
        documentState.dropUndo()
        guard undo.matches(before: proxy.documentContextBeforeInput, after: proxy.documentContextAfterInput) else { return false }
        // 넣은 글에서 캐럿 자리 · 고친 자리를 배우던 것도 그만둔다.
        caretWatch = nil
        editWatch = nil
        cancelEditSettleTimer()
        if !undo.tail.isEmpty { proxy.adjustTextPosition(byCharacterOffset: undo.tail.utf16.count) }
        for _ in undo.text { proxy.deleteBackward() }
        if !undo.replacedWord.isEmpty { proxy.insertText(undo.replacedWord) }
        updateHasTextState()
        return true
    }

    func cursorRight() {
        documentState.dropUndo()
        textDocumentProxy.adjustTextPosition(byCharacterOffset: 1)
    }

    /// 커서를 글자 수만큼 옮긴다. 바로 보내지 않고 차례를 세운다(`CursorMoveQueue`).
    func moveCursor(by offset: Int) {
        guard offset != 0 else { return }
        documentState.dropUndo()
        cursorMoves.add(offset)
        sendNextCursorMove()
    }

    /// ⚠️ 입력칸은 거리를 UTF-16 단위로 센다. 이모지 하나는 둘이라, 글자 수를 그대로 주면
    ///    이모지 한가운데에 서거나 덜 간다. 옮길 글자를 읽어 그 길이로 준다.
    /// ⚠️ 줄 첫머리에서는 앞 글이 비어 온다(입력칸은 지금 문단만 준다). 그때는 한 칸씩 가서 줄을 넘는다.
    private func sendNextCursorMove() {
        if let offset = cursorMoves.next() {
            let proxy = textDocumentProxy
            let units: Int
            if offset < 0 {
                let before = proxy.documentContextBeforeInput ?? ""
                units = before.isEmpty ? -1 : -before.suffix(-offset).utf16.count
            } else {
                let after = proxy.documentContextAfterInput ?? ""
                units = after.isEmpty ? 1 : after.prefix(offset).utf16.count
            }
            proxy.adjustTextPosition(byCharacterOffset: units)
        }
        // 대답을 알리지 않는 입력칸도 있다. 조금 기다렸다가 다음 것을 보낸다.
        cursorMoveTimer?.invalidate()
        cursorMoveTimer = nil
        guard cursorMoves.isWaiting else { return }
        cursorMoveTimer = Timer.scheduledTimer(withTimeInterval: cursorMoveReplyWait, repeats: false) { [weak self] _ in
            self?.cursorMoveSettled()
        }
    }

    /// 입력칸이 글 · 캐럿이 바뀌었다고 알렸다. 기다리던 커서 이동이 있으면 다음 것을 보낸다.
    private func cursorMoveSettled() {
        guard cursorMoves.isWaiting else { return }
        cursorMoves.settled()
        sendNextCursorMove()
    }

    var typingContextBefore: String? {
        textDocumentProxy.documentContextBeforeInput
    }
    /// 입력칸이 말하지 않으면 기본 키보드처럼 문장 단위로 본다.
    var typingAutocapitalization: UITextAutocapitalizationType {
        textDocumentProxy.autocapitalizationType ?? .sentences
    }
    func clearAll() {
        // 지우기 단추로 비운 줄은 보낸 말이 아니다.
        typingLine = nil
        documentState.dropUndo()
        guard let before = textDocumentProxy.documentContextBeforeInput, !before.isEmpty else { return }
        for _ in before { textDocumentProxy.deleteBackward() }
        updateHasTextState()
    }
}

// MARK: - 키 클릭음

/// iOS에 "이 입력 뷰는 키 클릭음을 낸다"고 알린다.
///
/// 이걸 채택하지 않으면 `UIDevice.current.playInputClick()` 을 아무리 호출해도
/// **조용히 무시된다.** 반대로 채택했다고 항상 울리는 것도 아니다
/// 실제 재생 여부는 사용자의 **설정 > 사운드 및 햅틱 > 키보드 클릭음** 이 정한다.
/// 우리가 켜고 끄는 게 아니라 사용자가 이미 정해 둔 취향을 따르는 구조다.
extension KeyboardViewController: UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}
