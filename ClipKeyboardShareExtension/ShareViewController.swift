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
        let outcome: QuickShortcutSave.Outcome
        var reminder: (id: String, title: String, expiry: Date)?
        switch request {
        case .card(let title, let card, let protection):
            // 카드 사진은 넘기지 않는다. 확인한 값만 저장한다.
            outcome = QuickShortcutSave.saveAsShortcut(title: title, value: card.number, category: "카드번호",
                                                       steps: card.steps, protection: protection)
        case .values(let title, let values, let category, let keepsPhoto, let protection):
            outcome = QuickShortcutSave.saveAsShortcut(title: title, value: values.first ?? "", category: category,
                                                       images: keepsPhoto ? sharedImages : [],
                                                       steps: values.count > 1 ? values : [], protection: protection)
        case .coupon(let title, let coupon, let keepsPhoto):
            let id = UUID().uuidString
            outcome = QuickShortcutSave.saveAsShortcut(id: id, title: title,
                                                       value: coupon.code.trimmingCharacters(in: .whitespaces),
                                                       category: detectedCategory, images: keepsPhoto ? sharedImages : [],
                                                       steps: [], protection: .init(), expiresAt: coupon.expiry)
            if outcome == .shortcut, let expiry = coupon.expiry,
               AppGroup.defaults?.object(forKey: DefaultsKey.extensionExpiryAlerts) as? Bool ?? true {
                reminder = (id, title, expiry)
            }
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
        // 만료 알림을 건 다음에 끝낸다. 끝내면 확장이 바로 사라져 알림이 안 걸릴 수 있다.
        Task { @MainActor in
            if let reminder { await CouponExpiry.schedule(id: reminder.id, title: reminder.title, expiry: reminder.expiry) }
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

// MARK: - SwiftUI sheet

/// 저장 단추를 눌렀을 때 화면이 넘기는 것.
enum ShareSaveRequest {
    case card(title: String, card: CardShareDraft, protection: SharedSnippetRecord.Protection)
    /// 기프티콘. 만료일이 있으면 만료 전에 알리고, 지나면 쓸 수 없다.
    case coupon(title: String, coupon: CouponScan, keepsPhoto: Bool)
    /// 사진에서 고른 값. 여럿이면 차례로 넣는다.
    case values(title: String, values: [String], category: String, keepsPhoto: Bool,
                protection: SharedSnippetRecord.Protection)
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
    /// 앱이 마지막으로 지어 준 이름. 지금 이름이 이것과 다르면 사람이 고친 것이라 덮지 않는다.
    @State private var suggestedTitle: String
    /// 사진을 읽기 전의 이름. 사진으로 담기로 하면 되돌린다.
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
    /// 사진에서 읽은 기프티콘. 값이 있으면 쿠폰 확인 화면이 된다.
    @State private var coupon: CouponScan?
    /// 사진에서 찾은 값들과 그중 고른 것.
    @State private var findings = PhotoFindings()
    @State private var picked: Set<String> = []
    /// 값과 함께 그림도 담는가. 기프티콘은 켜고, 고른 값은 끈 채로 시작한다.
    @State private var keepsPhoto = false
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
        if let coupon { return !coupon.code.trimmingCharacters(in: .whitespaces).isEmpty }
        // 읽는 동안에도 저장할 수 있다. 그림 그대로 담으려는 사람을 붙잡지 않는다.
        return hasContent
    }
    private var hasContent: Bool { isImageShare || !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// 고른 값들. 화면에 선 차례대로다.
    private var pickedValues: [PhotoValue] {
        (findings.values + findings.otherLines).filter { picked.contains($0.id) }
    }

    init(text: String, images: [UIImage], initialTitle: String, category: String,
         onSave: @escaping (ShareSaveRequest) -> Bool,
         onCancel: @escaping () -> Void) {
        self.text = text
        self.images = images
        self._title = State(initialValue: initialTitle)
        self._suggestedTitle = State(initialValue: initialTitle)
        self.photoTitle = initialTitle
        self.category = category
        // 사진 읽기는 Pro 다. 아니면 예전처럼 그림 단축어로 담는다. 여러 장이면 읽지 않는다.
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
                } else if let coupon, let photo = images.first {
                    CouponShareForm(coupon: Binding(get: { self.coupon ?? coupon }, set: { self.coupon = $0 }),
                                    keepsPhoto: $keepsPhoto, image: photo) { useAsPhoto() }
                } else {
                    contentSection
                    if !findings.values.isEmpty || !findings.otherLines.isEmpty {
                        PhotoValuesSection(findings: findings, picked: $picked)
                    }
                    if picked.isEmpty {
                        destinationSection
                    } else {
                        KeepPhotoSection(keepsPhoto: $keepsPhoto)
                        // 그림은 잠기지 않는다. 그림을 담으면서 값만 잠그면 잠갔다고 믿게 된다.
                        if pickedValues.contains(where: \.isSensitive), !keepsPhoto {
                            ProtectionSection(protection: $protection, lockAvailable: lockAvailable)
                        }
                    }
                    if isSensitive, destination == .shortcut {
                        ProtectionSection(protection: $protection, lockAvailable: lockAvailable)
                    }
                }
            }
            .navigationTitle(NSLocalizedString("ClipKeyboard에 담기", comment: "Share extension title"))
            .navigationBarTitleDisplayMode(.inline)
            .task { await readPhoto() }
            .onChange(of: picked) { _, _ in pickedChanged() }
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

    /// 사진에서 아무것도 내놓지 못한 까닭. 말없이 그림만 보이면 고장으로 보인다.
    private var photoNotice: String? {
        guard images.count == 1 else { return nil }
        if !lockAvailable {
            return NSLocalizedString("사진 속 번호와 글자를 골라 담는 것은 Pro에서 할 수 있어요.", comment: "Share sheet note: picking numbers and text out of a shared photo is a Pro feature")
        }
        guard findings.values.isEmpty, findings.otherLines.isEmpty else { return nil }
        return NSLocalizedString("사진에서 글자를 찾지 못했어요. 그림으로 담을 수 있어요.", comment: "Share sheet note: no text was found in the shared photo; it can still be saved as an image")
    }

    private var contentSection: some View {
        Section(NSLocalizedString("Content", comment: "Content section")) {
            if isImageShare {
                imagePreview
                if isReadingPhoto {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(NSLocalizedString("사진에서 글자를 읽고 있어요", comment: "Share sheet: progress text while reading text and barcodes from the shared photo"))
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                } else if let photoNotice {
                    Text(photoNotice)
                        .font(.body)
                        .foregroundColor(.secondary)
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

    /// 사진을 읽는다. 카드와 기프티콘은 확인 화면으로, 그 밖에는 찾은 값을 고르는 칸으로.
    private func readPhoto() async {
        guard isReadingPhoto, let photo = images.first else { return }
        let reading = await PhotoReader.read(photo)
        isReadingPhoto = false
        findings = reading.findings
        if let scan = reading.card {
            suggestTitle(scan.name.isEmpty ? NSLocalizedString("카드번호", comment: "Card Number") : scan.name)
            protection = .init(locked: lockAvailable, deviceOnly: true)
            card = CardShareDraft(scan)
        } else if let scan = findings.coupon {
            suggestTitle(scan.name.isEmpty ? NSLocalizedString("쿠폰 번호", comment: "Share sheet field label: the number of a gift coupon read from a photo") : scan.name)
            keepsPhoto = true
            coupon = scan
        }
    }

    /// 카드나 기프티콘이 아니라고 했다. 그림으로 담거나 값을 고르는 화면으로 돌아간다.
    private func useAsPhoto() {
        card = nil
        coupon = nil
        keepsPhoto = false
        suggestTitle(photoTitle)
        protection = .init()
    }

    /// 고른 것이 바뀌었다. 이름과 잠금을 고른 값에 맞춘다.
    private func pickedChanged() {
        suggestTitle(pickedValues.first?.label ?? photoTitle)
        protection.locked = lockAvailable && pickedValues.contains(where: \.isSensitive)
    }

    /// 이름을 지어 준다. 사람이 이미 고쳤으면 그대로 둔다.
    private func suggestTitle(_ name: String) {
        guard title == suggestedTitle else { return }
        suggestedTitle = ShortcutSuggester.firstLineTitle(name)
        title = suggestedTitle
    }

    private func save() {
        let request: ShareSaveRequest
        if let card {
            request = .card(title: title, card: card, protection: protection)
        } else if let coupon {
            request = .coupon(title: title, coupon: coupon, keepsPhoto: keepsPhoto)
        } else if !picked.isEmpty {
            let values = pickedValues.map(\.text)
            let kind = values.count == 1 ? ShortcutSuggester.suggest(for: values[0]).category : "기본"
            // 새면 곤란한 값이 하나라도 있고 그림을 담지 않을 때만 잠근다(화면에 스위치가 선 때와 같다).
            let guarded = !keepsPhoto && pickedValues.contains(where: \.isSensitive)
            request = .values(title: title, values: values, category: kind, keepsPhoto: keepsPhoto,
                              protection: guarded ? protection : .init())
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
