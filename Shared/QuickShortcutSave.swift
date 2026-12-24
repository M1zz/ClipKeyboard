//
//  QuickShortcutSave.swift
//  ClipKeyboardShareExtension / ClipKeyboardActionExtension
//
//  **앱 밖에서 단축어를 만드는 유일한 길.** 공유 확장(앱 줄)과 동작 확장(목록)이 같은 파일을 쓴다.
//
//  ⚠️ 두 익스텐션은 메인 앱 코드를 못 쓴다(타겟이 다르다). 그래서 `Memo` 의 JSON 을 손으로
//     쓰는데, 이걸 확장마다 한 벌씩 두면 한쪽만 고쳐지는 날이 반드시 온다.
//     스키마를 아는 곳은 **여기 하나**여야 한다.
//     (앱이 읽을 수 있는지는 `ClipKeyboardTests/ShareExtensionMemoWriteTests` 가 지킨다)
//
//  ⚠️ 날짜는 **2001 기준 초**(`timeIntervalSinceReferenceDate`)로 적는다.
//     메인 앱이 기본 `JSONEncoder` 를 쓰기 때문이다 - epoch(1970)로 적으면 31년 어긋난
//     시각이 되어 최근순 정렬이 무너지고, 화면에서는 "왜 맨 아래 있지"로만 보인다.
//
//  ⚠️ `memos.data` 는 **메인 앱이 통째로 덮어쓰는 파일**이다. 여기서 덧붙인 것을 앱이 모른 채
//     저장하면 사라진다. 그래서 바꾼 시각을 App Group 에 남기고(`memos.externalChangeAt`),
//     앱은 돌아올 때 그 표식을 보고 다시 읽는다.
//

import Foundation
import UIKit
import ImageIO
import UniformTypeIdentifiers
import os

private let saveLog = Logger(subsystem: "com.Ysoup.TokenMemo.share", category: "quicksave")

/// `loadShared` 가 읽은 것을 모으는 그릇. **메인에서만** 쓴다.
private final class SharedItemsBox: @unchecked Sendable {
    var images: [UIImage] = []
    var texts: [String] = []
    var urls: [String] = []
}

enum QuickShortcutSave {

    enum Outcome {
        /// 바로 쓸 수 있는 단축어로 저장됐다.
        case shortcut
        /// 보관함에 담겼다(사용자가 골랐거나, 단축어 저장이 안전하지 않아 물러섰다).
        case inbox
        /// 아무것도 못 했다.
        case failed
    }

    // MARK: - 제목·분류 자동 판정

    /// 공유·동작 확장이 **같은 규칙**으로 제목과 분류를 정한다.
    static func detect(text: String, hasImages: Bool) -> (title: String, category: String) {
        if hasImages {
            return (NSLocalizedString("Image", comment: "Default title for image memo"), "기본")
        }
        // 글의 모양을 보는 규칙은 앱과 **같은 곳**에 있다(`ShortcutSuggester`).
        let suggestion = ShortcutSuggester.suggest(for: text)
        return (suggestion.title, suggestion.category)
    }

    /// 저장할 값. 걸리적거리는 것(앞뒤 공백 · `mailto:` · 링크의 추적 꼬리표)을 걷는다.
    ///
    /// ⚠️ 오늘 날짜를 `{날짜}` 로 바꾸는 제안은 여기서 쓰지 않는다. 확장에는 그 바뀐 모습을
    ///    고칠 편집 화면이 없어서, 공유한 글이 말없이 다른 글이 된다.
    static func cleanedValue(_ text: String) -> String {
        let suggestion = ShortcutSuggester.suggest(for: text)
        return suggestion.kind == .datedText ? text.trimmingCharacters(in: .whitespacesAndNewlines) : suggestion.value
    }

    // MARK: - 받은 글 읽기

    /// `loadItem` 이 넘긴 것을 글로 바꾼다. 앱마다 넘기는 모양이 다르다.
    ///
    /// ⚠️ 예전에는 `item as? String` 하나만 봤다. 서식 있는 글(`NSAttributedString`) · `Data` ·
    ///    글 파일의 주소로 넘기는 앱에서는 빈 글이 되어 저장 단추가 꺼진 채로 떴다.
    static func text(from item: Any?) -> String? {
        switch item {
        case let string as String:
            return string
        case let attributed as NSAttributedString:
            return attributed.string
        case let url as URL:
            // 파일이면 그 안의 글을, 웹 주소면 주소를.
            if url.isFileURL { return try? String(contentsOf: url, encoding: .utf8) }
            return url.absoluteString
        case let data as Data:
            return String(data: data, encoding: .utf8)
        default:
            return nil
        }
    }

    /// 공유 시트가 넘긴 것(그림 · 글 · 링크)을 모두 읽는다. 공유 확장과 동작 확장이 같은 길로 읽는다.
    /// `completion` 은 메인에서 한 번 불린다. `pageTitle` 은 링크와 같이 온 짧은 한 줄(페이지 제목)이다.
    /// `maxDimension` 은 그림의 긴 변. 글자를 읽을 화면은 크게 받는다. 저장할 때는 어차피 다시 줄인다(`persistImages`).
    static func loadShared(from providers: [NSItemProvider], maxDimension: CGFloat = maxImageDimension,
                           completion: @escaping (_ text: String, _ pageTitle: String?, _ images: [UIImage]) -> Void) {
        let imageType = UTType.image.identifier
        let textType = UTType.plainText.identifier
        let urlType = UTType.url.identifier
        let group = DispatchGroup()
        // ⚠️ 콜백은 **여러 백그라운드 스레드에서 동시에** 온다. 그림은 그 자리에서 줄이고,
        //    배열에 담는 것은 메인에서만 한다(같은 배열에 동시에 쓰면 메모리가 깨져 죽는다).
        let box = SharedItemsBox()

        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(imageType) {
                group.enter()
                provider.loadItem(forTypeIdentifier: imageType, options: nil) { item, error in
                    // UIImage · 파일 URL · Data(스크린샷 공유 등) 어느 것이 와도 줄인 그림이 된다.
                    let image = downsampledImage(from: item, maxDimension: maxDimension)
                    if image == nil {
                        saveLog.error("📤 [QuickSave] 이미지 로드 실패: item=\(String(describing: type(of: item))), error=\(String(describing: error))")
                    }
                    DispatchQueue.main.async {
                        if let image { box.images.append(image) }
                        group.leave()
                    }
                }
                continue
            }
            // 글과 링크는 **둘 다** 본다. 한 덩어리가 둘을 같이 들고 올 때가 있다.
            if provider.hasItemConformingToTypeIdentifier(textType) {
                group.enter()
                provider.loadItem(forTypeIdentifier: textType, options: nil) { item, _ in
                    let string = text(from: item)
                    DispatchQueue.main.async {
                        if let string { box.texts.append(string) }
                        group.leave()
                    }
                }
            }
            if provider.hasItemConformingToTypeIdentifier(urlType) {
                group.enter()
                provider.loadItem(forTypeIdentifier: urlType, options: nil) { item, _ in
                    // 파일 주소는 링크가 아니다. 그 글은 위의 글 갈래가 읽는다.
                    let link = (item as? URL).flatMap { $0.isFileURL ? nil : $0.absoluteString }
                    DispatchQueue.main.async {
                        if let link { box.urls.append(link) }
                        group.leave()
                    }
                }
            }
        }

        group.notify(queue: .main) {
            let combined = ShortcutSuggester.combineShared(texts: box.texts, urls: box.urls)
            completion(combined.value, combined.title, box.images)
        }
    }

    // MARK: - 단축어로 저장

    /// 생체 잠금과 카드 사진 읽기를 쓸 수 있는가(Pro). 판정은 앱이 하고 확장은 앱이 적어 둔 답을 읽는다
    /// (`ProFeatureManager.mirrorForExtensions`).
    static var isProOpen: Bool {
        guard let store = AppGroup.defaults else { return false }
        return ExtensionAccess.isProOpen(in: store)
    }

    /// 이 글을 저장할 때의 보호. 공유 화면은 이 값에서 시작해 사람이 바꿀 수 있고, 동작 확장은 그대로 쓴다.
    static func protection(for text: String) -> SharedSnippetRecord.Protection {
        .suggested(for: ShortcutSuggester.suggest(for: text), lockAvailable: isProOpen)
    }

    /// 바로 쓸 수 있는 단축어로 저장한다 - 키보드에 곧장 올라온다.
    /// 안전하지 않은 상황(파일을 읽지 못함·쓰기 실패)에서는 **덮어쓰지 않고** 보관함으로 물러선다.
    ///
    /// - Parameter steps: 차례로 넣을 값들. nil 이면 글의 모양을 보고 정한다.
    /// - Parameter protection: 잠금과 "이 기기에만 두기". nil 이면 글의 모양을 보고 정한다.
    /// ⚠️ 보호하기로 한 것은 보관함으로 물러서지 않는다. 보관함은 맨글로 적는다. 저장하지 않고 실패로 알린다.
    @discardableResult
    static func saveAsShortcut(id: String = UUID().uuidString,
                               title: String,
                               value: String,
                               category: String,
                               images: [UIImage] = [],
                               steps explicitSteps: [String]? = nil,
                               protection explicitProtection: SharedSnippetRecord.Protection? = nil,
                               expiresAt: Date? = nil) -> Outcome {
        let suggestion = ShortcutSuggester.suggest(for: value)
        let protection = explicitProtection
            ?? (images.isEmpty ? .suggested(for: suggestion, lockAvailable: isProOpen) : .init())
        let isProtected = protection != .init()
        guard let containerURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppGroup.identifier) else {
            saveLog.error("📤 [QuickSave] App Group 컨테이너 접근 실패")
            return .failed
        }

        let memosURL = containerURL.appendingPathComponent("memos.data")
        var memos: [[String: Any]] = []
        if let data = try? Data(contentsOf: memosURL),
           let decoded = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            memos = decoded
        } else if FileManager.default.fileExists(atPath: memosURL.path) {
            // ⚠️ 읽지 못한 파일을 덮어쓰면 남의 단축어가 통째로 날아간다.
            saveLog.error("📤 [QuickSave] memos.data 를 읽지 못함. 덮어쓰지 않는다")
            if isProtected { return .failed }
            return saveToInbox(title: title, value: value, category: category, images: images)
        }

        let imageFileNames = persistImages(images, id: id, containerURL: containerURL)
        let hasText = !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let contentType = imageFileNames.isEmpty ? "text" : (hasText ? "mixed" : "image")

        // 여러 값짜리(로그인 · 카드 묶음 · 연락처)는 한 키가 차례로 넣는 스택으로. 앱과 같은 규칙이다.
        let steps = explicitSteps ?? (imageFileNames.isEmpty ? suggestion.steps : [])
        let name = SharedSnippetRecord.title(title, value: value, suggestion: suggestion)
        guard let newMemo = SharedSnippetRecord.make(
            id: id, title: name, value: value, steps: steps, category: category,
            contentType: contentType, imageFileNames: imageFileNames,
            protection: protection, expiresAt: expiresAt, encrypt: SecureMemoCrypto.encrypt
        ) else {
            saveLog.error("📤 [QuickSave] 잠그지 못했다. 맨글로 저장하지 않는다")
            return .failed
        }
        // 맨 앞에 둔다 - 방금 담은 것이 목록 위에 보여야 "들어갔구나"가 확인된다.
        memos.insert(newMemo, at: 0)

        do {
            let data = try JSONSerialization.data(withJSONObject: memos, options: [])
            try data.write(to: memosURL, options: .atomic)
            markExternalChange()
            // 앱이 돌아왔을 때 "방금 공유한 것이 여기 있다" 를 보여 주게 이름을 남긴다.
            AppGroup.defaults?.set(name, forKey: DefaultsKey.sharedShortcutPendingTitle)
            saveLog.info("📤 [QuickSave] 단축어로 저장 완료, 총 \(memos.count)개")
            return .shortcut
        } catch {
            saveLog.error("📤 [QuickSave] 단축어 저장 실패: \(error)")
            if isProtected { return .failed }
            return saveToInbox(title: title, value: value, category: category, images: images)
        }
    }

    // MARK: - 보관함에 담기

    /// 나중에 정하도록 빠른 메모(Inbox)에 보류 저장한다.
    ///
    /// ⚠️ 스키마는 메인 앱의 `QuickNote` Codable 과 정확히 일치해야 한다
    ///    `createdAt` 은 **epoch 초**이고, `contentType` 은 "text"/"image"/"mixed" 다.
    ///    (단축어 쪽과 날짜 기준이 다르다. 저쪽은 `Memo` 의 Date 라 2001 기준이다)
    @discardableResult
    static func saveToInbox(title: String,
                            value: String,
                            category: String,
                            images: [UIImage] = []) -> Outcome {
        guard let containerURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppGroup.identifier) else {
            saveLog.error("📤 [QuickSave] App Group 컨테이너 접근 실패")
            return .failed
        }

        let inboxURL = containerURL.appendingPathComponent("quicknotes.data")
        var notes: [[String: Any]] = []
        if let data = try? Data(contentsOf: inboxURL),
           let decoded = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            notes = decoded
        } else if FileManager.default.fileExists(atPath: inboxURL.path) {
            // ⚠️ 읽지 못한 보관함을 덮어쓰면 담아 둔 것이 한 줄만 남는다(위 `memos.data` 와 같은 막이).
            saveLog.error("📤 [QuickSave] quicknotes.data 를 읽지 못함. 덮어쓰지 않는다")
            return .failed
        }

        let id = UUID().uuidString
        let imageFileNames = persistImages(images, id: id, containerURL: containerURL)
        let hasText = !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let contentType = imageFileNames.isEmpty ? "text" : (hasText ? "mixed" : "image")

        notes.append([
            "id": id,
            "text": value,
            "imageFileNames": imageFileNames,
            "contentType": contentType,
            "createdAt": Date().timeIntervalSince1970,
            "source": "share",
            "suggestedTitle": title,
            "suggestedCategory": category
        ])

        do {
            let data = try JSONSerialization.data(withJSONObject: notes, options: [])
            try data.write(to: inboxURL, options: .atomic)
            AppGroup.defaults?.set(Date().timeIntervalSince1970,
                                                     forKey: "quicknote.lastSavedAt")
            saveLog.info("📤 [QuickSave] 보관함 저장 완료, 총 \(notes.count)개")
            return .inbox
        } catch {
            saveLog.error("📤 [QuickSave] 보관함 저장 실패: \(error)")
            return .failed
        }
    }

    // MARK: - 거들기

    /// 앱이 돌아올 때 다시 읽도록 표식을 남긴다. 이게 없으면 앱이 낡은 목록으로 덮어쓴다.
    private static func markExternalChange() {
        AppGroup.defaults?.set(Date().timeIntervalSince1970, forKey: DefaultsKey.memosExternalChangeAt)
    }

    private static func persistImages(_ images: [UIImage], id: String, containerURL: URL) -> [String] {
        guard !images.isEmpty else { return [] }
        let imagesDir = containerURL.appendingPathComponent("Images")
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)

        var names: [String] = []
        for (index, image) in images.enumerated() {
            let fileName = index == 0 ? "\(id).jpg" : "\(id)_\(index).jpg"
            let fileURL = imagesDir.appendingPathComponent(fileName)
            if let data = resized(image, maxDimension: 1024).jpegData(compressionQuality: 0.7) {
                try? data.write(to: fileURL, options: .atomic)
                names.append(fileName)
            }
        }
        return names
    }

    private static func resized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        guard size.width > maxDimension || size.height > maxDimension else { return image }
        let ratio = min(maxDimension / size.width, maxDimension / size.height)
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        // ⚠️ scale 을 1 로 둔다. 기본값은 화면 배율(3x)이라 1024 가 아니라 3072 픽셀로 그려진다.
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    // MARK: - 받은 그림 읽기

    /// 저장하는 그림의 가장 긴 변. 받을 때부터 이 크기로 줄여 둔다.
    static let maxImageDimension: CGFloat = 1024

    /// `loadItem` 이 넘긴 것(UIImage · 파일 URL · Data)을 **줄인 그림**으로 바꾼다.
    ///
    /// ⚠️ 원본을 펼치지 않는다. 1200만 화소 사진 한 장이 펼치면 약 48MB 라,
    ///    여러 장이면 확장의 메모리 한도를 넘어 죽는다. 파일·Data 는 ImageIO 로
    ///    줄인 크기로만 풀어낸다. 백그라운드에서 부른다.
    static func downsampledImage(from item: Any?, maxDimension: CGFloat = maxImageDimension) -> UIImage? {
        if let image = item as? UIImage {
            return resized(image, maxDimension: maxDimension)
        }
        let source: CGImageSource?
        if let url = item as? URL {
            source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary)
        } else if let data = item as? Data {
            source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary)
        } else {
            return nil
        }
        guard let source else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
