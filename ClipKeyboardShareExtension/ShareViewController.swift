//
//  ShareViewController.swift
//  ClipKeyboardShareExtension
//
//  iOS Share Sheet에서 이미지/텍스트/URL 받아 ClipKeyboard 메모로 빠르게 저장.
//  메인 앱과 App Group을 공유해 MemoStore 파일에 직접 append.
//

import UIKit
import SwiftUI
import UniformTypeIdentifiers
import os

/// 익스텐션은 print가 Console에 안 잡힘 - Console.app에서
/// subsystem:com.Ysoup.TokenMemo.share 필터로 확인.
private let shareLog = Logger(subsystem: "com.Ysoup.TokenMemo.share", category: "share")

@objc(ShareViewController)
class ShareViewController: UIViewController {

    private var sharedText: String = ""
    private var sharedImages: [UIImage] = []
    private var detectedTitle: String = ""
    private var detectedCategory: String = "기본"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        loadSharedItems()
    }

    private func loadSharedItems() {
        // 덩어리가 여럿이면 전부 본다. 첫 덩어리만 보면 글과 링크를 따로 넘기는 앱에서 한쪽을 잃는다.
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        guard !providers.isEmpty else {
            presentSheet()
            return
        }

        // 읽는 길은 동작 확장과 **같은 곳**에 있다(`QuickShortcutSave.loadShared`).
        // 한 장이면 글자를 읽으므로 크게 받는다. 여러 장이면 읽지 않으니 메모리를 아낀다.
        let size = providers.count == 1 ? PhotoReader.readSizes[0] : QuickShortcutSave.maxImageDimension
        QuickShortcutSave.loadShared(from: providers, maxDimension: size) { [weak self] text, pageTitle, images in
            guard let self else { return }
            self.sharedText = images.isEmpty ? QuickShortcutSave.cleanedValue(text) : text
            self.sharedImages = images
            self.computeDefaults(pageTitle: pageTitle)
            self.presentSheet()
        }
    }

    private func computeDefaults(pageTitle: String?) {
        // 판정 규칙은 동작 확장과 **같은 곳**에 있다 - 두 곳이 다르게 이름 지으면 안 된다.
        let detected = QuickShortcutSave.detect(text: sharedText, hasImages: !sharedImages.isEmpty)
        // 링크와 같이 온 페이지 제목이 있으면 그것이 가장 좋은 이름이다.
        detectedTitle = sharedImages.isEmpty ? (pageTitle.map(ShortcutSuggester.firstLineTitle) ?? detected.title) : detected.title
        detectedCategory = detected.category
    }

    private func presentSheet() {
        let host = UIHostingController(
            rootView: ShareSaveView(
                text: sharedText,
                images: sharedImages,
                initialTitle: detectedTitle,
                category: detectedCategory,
                onSave: { [weak self] request in self?.save(request) ?? false },
                onCancel: { [weak self] in
                    self?.cancel()
                }
            )
        )
        host.modalPresentationStyle = .formSheet
        present(host, animated: true)
    }

    /// 저장하고 시트를 닫는다. 저장하지 못했으면 false. 시트를 닫지 않고 화면이 그 사실을 말한다.
    /// 실제 쓰기는 `QuickShortcutSave` 가 한다.
    private func save(_ request: ShareSaveRequest) -> Bool {
        guard !didFinish else { return true }
        let (outcome, reminder) = request.perform(text: sharedText, images: sharedImages, category: detectedCategory)
        guard outcome != .failed else {
            shareLog.error("📤 [Share] 저장 실패, 시트를 닫지 않는다")
            return false
        }
        didFinish = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        // 만료 알림을 건 다음에 끝낸다. 끝내면 확장이 바로 사라져 알림이 안 걸릴 수 있다.
        Task { @MainActor in
            await reminder?.schedule()
            extensionContext?.completeRequest(returningItems: nil)
        }
        return true
    }

    private func cancel() {
        guard !didFinish else { return }
        didFinish = true
        extensionContext?.cancelRequest(withError: NSError(domain: "ClipKeyboardShareCancel", code: 0))
    }

    /// 요청은 한 번만 끝낸다. 저장을 두 번 누르거나 저장 뒤 취소가 오면
    /// ExtensionFoundation 이 예외를 던져 확장이 죽는다(SIGABRT).
    private var didFinish = false
}
