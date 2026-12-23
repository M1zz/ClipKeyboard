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
        QuickShortcutSave.loadShared(from: providers) { [weak self] text, pageTitle, images in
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
        let outcome: QuickShortcutSave.Outcome
        switch request {
        case .card(let title, let card, let protection):
            // 카드 사진은 넘기지 않는다. 확인한 값만 저장한다.
            outcome = QuickShortcutSave.saveAsShortcut(title: title, value: card.number, category: "카드번호",
                                                       steps: card.steps, protection: protection)
        case .shortcut(let title, let protection):
            outcome = QuickShortcutSave.saveAsShortcut(title: title, value: sharedText, category: detectedCategory,
                                                       images: sharedImages, protection: protection)
        case .inbox(let title):
            outcome = QuickShortcutSave.saveToInbox(title: title, value: sharedText,
                                                    category: detectedCategory, images: sharedImages)
        }
        guard outcome != .failed else {
            shareLog.error("📤 [Share] 저장 실패, 시트를 닫지 않는다")
            return false
        }
        didFinish = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        extensionContext?.completeRequest(returningItems: nil)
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

// MARK: - SwiftUI sheet

/// 저장 단추를 눌렀을 때 화면이 넘기는 것.
enum ShareSaveRequest {
    case card(title: String, card: CardShareDraft, protection: SharedSnippetRecord.Protection)
    case shortcut(title: String, protection: SharedSnippetRecord.Protection)
    case inbox(title: String)
}

/// 공유받은 것을 어디에 둘까.
enum ShareDestination: String, CaseIterable, Identifiable {
    /// **기본값.** 바로 쓸 수 있는 단축어 - 키보드에 곧장 올라온다.
    case shortcut
    /// 나중에 정하기 - 보관함에 두고 앱에서 추린다.
    case inbox

    var id: String { rawValue }

    var label: String {
        switch self {
        case .shortcut: return NSLocalizedString("단축어", comment: "Share destination: save as a shortcut right away")
        case .inbox:    return NSLocalizedString("보관함", comment: "Share destination: keep in the inbox for later")
        }
    }

    var explanation: String {
        switch self {
        case .shortcut:
            return NSLocalizedString("바로 키보드에 올라와요. 다른 앱에서 곧장 꺼내 쓸 수 있어요.",
                                     comment: "Share destination explanation: shortcut")
        case .inbox:
            return NSLocalizedString("보관함에 담아 둬요. 나중에 앱에서 단축어로 만들지 정하면 돼요.",
                                     comment: "Share destination explanation: inbox")
        }
    }
}

private struct ShareSaveView: View {
    let text: String
    let images: [UIImage]
    @State var title: String
    /// 카드로 읽기 전의 이름. 사진으로 담기로 하면 되돌린다.
    private let photoTitle: String
    let category: String
    let onSave: (ShareSaveRequest) -> Bool
    let onCancel: () -> Void

    /// ⚠️ 기본은 **단축어**다. 사파리에서 계좌번호를 잡아 공유한 사람은 그걸 쓰려고 온 것이지
    ///    나중에 추리려고 온 것이 아니다. 예전에는 무조건 보관함이라, 앱에 들어가
    ///    "메모로 저장"을 한 번 더 눌러야 했다.
    @State private var destination: ShareDestination = .shortcut

    /// 사진에서 읽은 카드. 값이 있으면 카드 확인 화면이 된다.
    @State private var card: CardShareDraft?
    @State private var isReadingPhoto: Bool
    @State private var protection: SharedSnippetRecord.Protection
    /// 새면 곤란한 글인가. 그러면 잠금 스위치를 보여 준다.
    private let isSensitive: Bool
    private let lockAvailable = QuickShortcutSave.isProOpen
    @State private var showSaveFailed = false

    private var isImageShare: Bool { !images.isEmpty }
    /// 공백·줄바꿈만 있는 글은 없는 것으로 본다(앱의 `MemoAddViewModel.hasContent` 와 같은 기준).
    private var canSave: Bool {
        if let card { return card.canSave }
        // 카드인지 보는 동안에는 기다린다. 먼저 저장하면 카드 사진이 그림 단축어로 남는다.
        if isReadingPhoto { return false }
        return hasContent
    }
    private var hasContent: Bool { isImageShare || !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    init(text: String, images: [UIImage], initialTitle: String, category: String,
         onSave: @escaping (ShareSaveRequest) -> Bool,
         onCancel: @escaping () -> Void) {
        self.text = text
        self.images = images
        self._title = State(initialValue: initialTitle)
        self.photoTitle = initialTitle
        self.category = category
        // 카드 사진 읽기는 Pro 다. 아니면 예전처럼 그림 단축어로 담는다. 여러 장이면 카드 한 장이 아니다.
        self._isReadingPhoto = State(initialValue: images.count == 1 && QuickShortcutSave.isProOpen)
        self.isSensitive = images.isEmpty && ShortcutSuggester.suggest(for: text).isSensitive
        self._protection = State(initialValue: images.isEmpty ? QuickShortcutSave.protection(for: text) : .init())
        self.onSave = onSave
        self.onCancel = onCancel
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(NSLocalizedString("Title", comment: "Title field")) {
                    TextField(NSLocalizedString("Title", comment: "Title field"), text: $title)
                }

                if let card, let photo = images.first {
                    CardShareForm(draft: Binding(get: { self.card ?? card }, set: { self.card = $0 }),
                                  image: photo) { useAsPhoto() }
                    ProtectionSection(protection: $protection, lockAvailable: lockAvailable)
                } else {
                    contentSection
                    destinationSection
                    if isSensitive, destination == .shortcut {
                        ProtectionSection(protection: $protection, lockAvailable: lockAvailable)
                    }
                }
            }
            .navigationTitle(NSLocalizedString("ClipKeyboard에 담기", comment: "Share extension title"))
            .navigationBarTitleDisplayMode(.inline)
            .task { await readCard() }
            // 글자 읽기가 드물게 오래 걸린다(처음 한 번 모델을 푸는 기기). 저장 단추를 끝없이 막지 않는다.
            // 늦게라도 카드로 읽히면 확인 화면으로 바뀐다.
            .task {
                try? await Task.sleep(for: .seconds(6))
                isReadingPhoto = false
            }
            .alert(NSLocalizedString("저장하지 못했어요", comment: "Share sheet alert title: saving the shared item failed"),
                   isPresented: $showSaveFailed) {
                Button(NSLocalizedString("확인", comment: "Confirm")) {}
            } message: {
                Text(NSLocalizedString("ClipKeyboard 앱을 한 번 연 뒤 다시 공유해 주세요.", comment: "Share sheet alert message: open the ClipKeyboard app once, then share again. Keep ClipKeyboard as is."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("Cancel", comment: "Cancel"), action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("Save", comment: "Save"), action: save)
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    private var contentSection: some View {
        Section(NSLocalizedString("Content", comment: "Content section")) {
            if isImageShare {
                imagePreview
                if isReadingPhoto {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(NSLocalizedString("카드인지 살펴보고 있어요", comment: "Share sheet: progress text while checking whether the shared photo is a bank card"))
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            } else {
                Text(text)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .lineLimit(8)
            }
        }
    }

    private var destinationSection: some View {
        Section {
            Picker(NSLocalizedString("어디에 담을까요?", comment: "Share sheet: destination picker"),
                   selection: $destination) {
                ForEach(ShareDestination.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Image(systemName: destination == .shortcut ? "keyboard" : "tray.and.arrow.down.fill")
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)
                Text(destination.explanation)
                    .font(.body)
                    .foregroundColor(.secondary)
                Spacer(minLength: 0)
            }

            HStack {
                Text(NSLocalizedString("분류", comment: "Share sheet: detected category label"))
                    .foregroundColor(.secondary)
                Spacer()
                Text(category)
                    .foregroundColor(.primary)
            }
            // '분류' 와 그 값을 한 줄로 읽는다.
            .accessibilityElement(children: .combine)
        }
    }

    /// 사진이 카드면 확인 화면으로 바꾼다.
    private func readCard() async {
        guard isReadingPhoto, let photo = images.first else { return }
        let scan = await CardPhotoReader.read(photo)
        isReadingPhoto = false
        guard let scan else { return }
        title = scan.name.isEmpty ? NSLocalizedString("카드번호", comment: "Card Number") : ShortcutSuggester.firstLineTitle(scan.name)
        protection = .init(locked: lockAvailable, deviceOnly: true)
        card = CardShareDraft(scan)
    }

    /// 카드가 아니라고 했다. 그림 단축어로 담는 화면으로 돌아간다.
    private func useAsPhoto() {
        card = nil
        title = photoTitle
        protection = .init()
    }

    private func save() {
        let request: ShareSaveRequest
        if let card {
            request = .card(title: title, card: card, protection: protection)
        } else if destination == .shortcut {
            request = .shortcut(title: title, protection: protection)
        } else {
            request = .inbox(title: title)
        }
        if !onSave(request) { showSaveFailed = true }
    }

    @ViewBuilder
    private var imagePreview: some View {
        if images.count == 1 {
            Image(uiImage: images[0])
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 220)
                .cornerRadius(8)
                .padding(.vertical, 4)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(images.indices, id: \.self) { i in
                        Image(uiImage: images[i])
                            .resizable()
                            .scaledToFill()
                            .frame(width: 120, height: 120)
                            .clipped()
                            .cornerRadius(8)
                    }
                }
                .padding(.vertical, 4)
            }
            Text(String(format: NSLocalizedString("%d images", comment: "Image count label"), images.count))
                .font(.body)
                .foregroundColor(.secondary)
        }
    }
}
