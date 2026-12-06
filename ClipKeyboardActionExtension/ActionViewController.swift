//
//  ActionViewController.swift
//  ClipKeyboardActionExtension
//
//  공유 시트 **아래쪽 목록**(동작)에 뜨는 한 줄 - 누르면 화면 없이 그 자리에서 단축어가 된다.
//
//  왜 따로 있는가: 공유 확장(`com.apple.share-services`)은 시트 **윗줄(앱)** 에만 나온다.
//  아래 목록에 나오려면 동작 확장(`com.apple.ui-services`)이 별도로 있어야 한다.
//  같은 시트인데 자리가 둘로 나뉘어 있고, 사용자는 자기가 자주 보는 자리에서 찾는다.
//
//  ⚠️ **화면을 띄우지 않는다.** 윗줄의 공유 확장은 제목을 고치고 보관함/단축어를 고르는
//     자리이고, 이쪽은 "그냥 넣어 둬"를 한 번에 끝내는 자리다. 둘 다 시트를 띄우면
//     굳이 둘일 이유가 없다.
//
//  ⚠️ 저장 로직을 여기 두지 않는다 - `Shared/QuickShortcutSave.swift` 하나만 스키마를 안다.
//     확장마다 한 벌씩 두면 한쪽만 고쳐지는 날이 반드시 온다.
//

import UIKit
import UniformTypeIdentifiers
import os

private let actionLog = Logger(subsystem: "com.Ysoup.TokenMemo.share", category: "action")

@objc(ActionViewController)
class ActionViewController: UIViewController {

    private var text: String = ""
    private var images: [UIImage] = []
    /// 링크와 같이 온 페이지 제목.
    private var pageTitle: String?

    override func viewDidLoad() {
        super.viewDidLoad()
        // 화면이 없다 - 시트가 그대로 닫히고 저장만 일어난다.
        view.backgroundColor = .clear
        loadInput()
    }

    private func loadInput() {
        // 덩어리가 여럿이면 전부 본다. 첫 덩어리만 보면 글과 링크를 따로 넘기는 앱에서 한쪽을 잃는다.
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        guard !providers.isEmpty else {
            // ⚠️ viewDidLoad 는 시스템이 요청을 시작하는 도중(`beginRequest`)에 불린다. 그 자리에서 곧장
            //    completeRequest 를 부르면 ExtensionFoundation 이 예외를 던져 확장이 죽는다(SIGABRT).
            //    한 차례 뒤로 미룬다.
            DispatchQueue.main.async { [weak self] in self?.finish() }
            return
        }

        // 읽는 길은 공유 확장과 **같은 곳**에 있다(`QuickShortcutSave.loadShared`).
        QuickShortcutSave.loadShared(from: providers) { [weak self] text, pageTitle, images in
            guard let self else { return }
            self.text = images.isEmpty ? QuickShortcutSave.cleanedValue(text) : text
            self.pageTitle = pageTitle
            self.images = images
            self.save()
        }
    }

    private func save() {
        let hasText = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard hasText || !images.isEmpty else {
            actionLog.info("🎬 [Action] 담을 것이 없다")
            finish()
            return
        }

        // 제목·분류 판정은 공유 확장과 같은 규칙을 쓴다.
        let detected = QuickShortcutSave.detect(text: text, hasImages: !images.isEmpty)
        // 링크와 같이 온 페이지 제목이 있으면 그것이 가장 좋은 이름이다.
        let title = images.isEmpty ? (pageTitle.map(ShortcutSuggester.firstLineTitle) ?? detected.title) : detected.title
        let outcome = QuickShortcutSave.saveAsShortcut(title: title,
                                                       value: text,
                                                       category: detected.category,
                                                       images: images)
        actionLog.info("🎬 [Action] 저장 결과 \(String(describing: outcome), privacy: .public)")

        // 화면이 없으니 성공을 알릴 곳이 진동뿐이다.
        UINotificationFeedbackGenerator().notificationOccurred(outcome == .failed ? .error : .success)
        finish()
    }

    /// 요청은 한 번만 끝낸다. 두 번 끝내면 ExtensionFoundation 이 예외를 던진다.
    private var didFinish = false

    private func finish() {
        guard !didFinish else { return }
        didFinish = true
        extensionContext?.completeRequest(returningItems: nil)
    }
}
