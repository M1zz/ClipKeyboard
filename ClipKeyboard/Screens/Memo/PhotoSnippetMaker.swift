//
//  PhotoSnippetMaker.swift
//  ClipKeyboard
//
//  앱 안에서 사진 한 장으로 새 단축어를 만드는 한 줄기. 목록의 + 와 안내 화면(`PhotoGuideView`)이 같이 쓴다.
//
//  Pro 는 공유했을 때와 **같은 확인 화면**(`ShareSaveView`)이 뜬다. 카드 · 티켓 · 쿠폰은 칸이 채워지고
//  저장만 누르면 된다. 직접 고르고 싶으면 그 화면에서 문지르는 화면으로 간다.
//  그 밖의 사람은 지금처럼 사진 위를 문질러 고른다(`PhotoTextPicker`).
//

import SwiftUI
import LeeoKit

#if os(iOS)

struct PhotoSnippetMaker: ViewModifier {
    @Binding var source: PhotoTextSource?
    @Binding var isRecognizing: Bool
    /// 직접 고른 글. 새 단축어 화면을 이 글로 연다.
    let onText: (String) -> Void
    /// 확인 화면에서 저장했다. 단축어 이름.
    let onSaved: (String) -> Void

    @State private var draft = PhotoSnippetDraft()
    @State private var reading: ReadingPhoto?
    @State private var smearImage: UIImage?

    private struct ReadingPhoto: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    /// 시트가 닫히는 중에 다음 시트를 띄우면 삼켜진다. 닫힘을 기다렸다 연다.
    private static let sheetGap: TimeInterval = 0.4

    func body(content: Content) -> some View {
        content
            .modifier(PhotoTextPicker(
                source: $source, isRecognizing: $isRecognizing,
                onPick: { if let text = draft.pick($0) { onText(text) } },
                onAppend: { draft.append($0) },
                onLineListClosed: { if let text = draft.finish() { onText(text) } },
                onImage: QuickShortcutSave.isProOpen ? { image in after { reading = ReadingPhoto(image: image) } } : nil,
                pickedImage: $smearImage))
            .sheet(item: $reading) { photo in
                let detected = QuickShortcutSave.detect(text: "", hasImages: true)
                ShareSaveView(text: "", images: [photo.image], initialTitle: detected.title, category: detected.category,
                              onSave: { save($0, image: photo.image, category: detected.category) },
                              onCancel: { reading = nil },
                              onPickByHand: {
                                  reading = nil
                                  after { smearImage = photo.image }
                              })
            }
    }

    private func save(_ request: ShareSaveRequest, image: UIImage, category: String) -> Bool {
        let (outcome, reminder) = request.perform(text: "", images: [image], category: category)
        guard outcome != .failed else { return false }
        HapticManager.shared.success()
        reading = nil
        // 공유로 담았을 때 앱이 돌아와 보여 주는 이름. 여기서는 바로 알린다.
        let name = AppGroup.defaults?.string(forKey: DefaultsKey.sharedShortcutPendingTitle) ?? ""
        NotificationCenter.postOnMain(name: .memoDataChanged, object: nil)
        onSaved(name)
        Task { await reminder?.schedule() }
        return true
    }

    private func after(_ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.sheetGap, execute: work)
    }
}

extension View {
    /// 사진 한 장으로 새 단축어를 만든다(`PhotoSnippetMaker`).
    func photoSnippetMaker(source: Binding<PhotoTextSource?>, isRecognizing: Binding<Bool> = .constant(false),
                           onText: @escaping (String) -> Void, onSaved: @escaping (String) -> Void) -> some View {
        modifier(PhotoSnippetMaker(source: source, isRecognizing: isRecognizing, onText: onText, onSaved: onSaved))
    }
}

#endif
