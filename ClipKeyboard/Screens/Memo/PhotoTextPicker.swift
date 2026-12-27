//
//  PhotoTextPicker.swift
//  ClipKeyboard
//
//  사진 속 글자를 값으로 가져오는 한 줄기: 사진 고르기(카메라 · 보관함) → 글자 읽기 →
//  문질러 담기(`SmearTextPickerView`) 또는 줄 목록에서 고르기(`PhotoValuePicker`).
//
//  만들기 화면의 "스캔해서 글자 넣기" 와 목록 + 의 "사진 찍어서 만들기" 가 같은 길을 쓴다.
//
//  ⚠️ 사진은 남기지 않는다. 여기서 사진은 글자를 담아 온 그릇일 뿐이다.
//  ⚠️ 읽은 것을 값에 곧바로 쏟아붓지 않는다. 카드 한 장에서도 카드사 이름 · 영문 이름 ·
//     유효기간이 함께 읽힌다. 필요한 곳만 고르게 해야 사진이 입력을 대신한다.
//

import SwiftUI

#if os(iOS)

/// 글자를 읽을 사진을 어디서 가져오는가.
enum PhotoTextSource: String, Identifiable {
    case camera
    case library

    var id: String { rawValue }

    /// 찍을 수 있으면 카메라, 없으면(시뮬레이터 · 카메라 없는 기기) 보관함.
    static var preferred: PhotoTextSource {
        UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .library
    }
}

struct PhotoTextPicker: ViewModifier {
    /// 값이 서면 그 길로 사진을 고른다.
    @Binding var source: PhotoTextSource?
    /// 글자를 읽는 중. 부르는 쪽이 여는 단추를 잠글 때 쓴다.
    @Binding var isRecognizing: Bool
    /// 고른 글자. 화면은 스스로 닫힌다.
    let onPick: (String) -> Void
    /// 줄 목록에서 한 줄을 이어 담았다(닫히지 않는다). 두 줄짜리 주소처럼 여러 줄이 한 값일 때.
    let onAppend: (String) -> Void
    /// 줄 목록이 닫혔다. 이어 담은 줄을 모아 두었다가 이때 쓰는 쪽을 위한 것.
    var onLineListClosed: () -> Void = {}
    /// 사진을 먼저 받아 갈 곳. nil 이면 바로 글자를 읽어 문지르는 화면으로 간다.
    var onImage: ((UIImage) -> Void)?
    /// 이미 고른 사진. 값이 서면 사진을 다시 고르지 않고 문지르는 화면으로 간다.
    var pickedImage: Binding<UIImage?> = .constant(nil)

    /// 읽어낸 줄들. 값이 있으면 줄 목록에서 고르는 시트가 뜬다(문지르기 어려운 사람의 길).
    @State private var recognizedLines: [String]?
    /// 읽어낸 사진과 글자 자리. 값이 있으면 문질러 담는 화면이 뜬다.
    @State private var smearSource: SmearSource?
    @State private var showNoTextFound = false

    func body(content: Content) -> some View {
        content
            .sheet(item: $source) { source in
                ImagePickerView(sourceType: source == .camera ? .camera : .photoLibrary) { image in
                    if let image, let onImage { onImage(image) } else { recognizeText(in: image) }
                }
                .ignoresSafeArea()
            }
            .onChange(of: pickedImage.wrappedValue) { _, image in
                guard let image else { return }
                pickedImage.wrappedValue = nil
                recognizeText(in: image)
            }
            .sheet(item: $smearSource) { source in
                SmearTextPickerView(
                    image: source.image,
                    layout: source.layout,
                    onPick: onPick,
                    onSwitchToLineList: {
                        // ⚠️ 시트가 닫히는 중에 다음 시트를 띄우면 삼켜진다. 닫힘을 기다렸다 연다.
                        let lines = source.layout.plainLines
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            recognizedLines = lines
                        }
                    }
                )
            }
            .sheet(isPresented: Binding(
                get: { recognizedLines != nil },
                set: { if !$0 { recognizedLines = nil } }
            ), onDismiss: onLineListClosed) {
                if let lines = recognizedLines {
                    PhotoValuePicker(lines: lines, onPick: onPick, onAppend: onAppend)
                }
            }
            .alert(NSLocalizedString("글자를 찾지 못했어요", comment: "No text found in photo alert title"),
                   isPresented: $showNoTextFound) {
                Button(NSLocalizedString("확인", comment: "Confirm")) {}
            } message: {
                Text(NSLocalizedString("사진에서 읽을 수 있는 글자가 없었어요. 글자가 크고 또렷하게 나온 사진으로 다시 해보세요.",
                                       comment: "No text found in photo alert message"))
            }
    }

    /// 고른 사진에서 글자와 **글자가 있는 자리**를 읽어 문질러 담는 화면으로 넘긴다.
    private func recognizeText(in image: UIImage?) {
        guard let image else { return }
        isRecognizing = true
        OCRService.shared.recognizeLayout(from: image) { layout in
            isRecognizing = false
            guard !layout.isEmpty else {
                showNoTextFound = true
                return
            }
            smearSource = SmearSource(image: image, layout: layout)
        }
    }
}

extension View {
    /// 사진 속 글자를 골라 받는다(`PhotoTextPicker`).
    func photoTextPicker(source: Binding<PhotoTextSource?>,
                         isRecognizing: Binding<Bool> = .constant(false),
                         onPick: @escaping (String) -> Void,
                         onAppend: @escaping (String) -> Void,
                         onLineListClosed: @escaping () -> Void = {}) -> some View {
        modifier(PhotoTextPicker(source: source, isRecognizing: isRecognizing,
                                 onPick: onPick, onAppend: onAppend, onLineListClosed: onLineListClosed))
    }
}

/// 사진에서 고른 글을 모아 새 단축어의 내용으로 만든다(목록 + 의 "사진 찍어서 만들기").
///
/// 문질러 담거나 줄 하나를 고르면 그 글이 내용이다. 줄 목록에서 여러 줄을 이어 담았으면
/// 목록이 닫힐 때 줄바꿈으로 이은 것이 내용이다.
struct PhotoSnippetDraft: Equatable {
    private(set) var appended: [String] = []

    mutating func append(_ line: String) {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { appended.append(trimmed) }
    }

    /// 고른 글이 내용이다. 이어 담던 줄은 버린다(줄 목록의 "이 줄로" 와 같다).
    mutating func pick(_ text: String) -> String? {
        appended = []
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// 줄 목록이 닫혔다. 이어 담은 줄이 있으면 그것이 내용이다.
    mutating func finish() -> String? {
        defer { appended = [] }
        return appended.isEmpty ? nil : appended.joined(separator: "\n")
    }
}

#endif
