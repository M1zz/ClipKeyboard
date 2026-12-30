//
//  LinkPreviewStore.swift
//  ClipKeyboard
//
//  링크 단축어의 **제목과 그림**. 저장한 값이 링크 하나뿐인 단축어에만 붙는다.
//
//  지금은 미리 써 보기다(설정 ▸ 앞으로 만들 기능의 스위치, 기본 꺼짐). 끄면 카드는 예전 그대로고
//  페이지도 불러오지 않는다. 정식으로 낼 때는 스위치를 걷어 내고 **Pro** 에 둔다(새 기능은 Pro).
//
//  ⚠️ 페이지를 부르는 것은 그 사이트에 "누가 열었다" 를 알리는 일이다. 그래서
//     - 켠 사람만, 링크마다 **한 번만** 부른다(받은 것은 이 기기의 Caches 에 둔다. iCloud 로 가지 않는다)
//     - 보안 단축어 · 로그인 정보가 든 주소 · 집 안 기기 주소는 부르지 않는다
//

#if os(iOS)
import CryptoKit
import LeeoKit
import LinkPresentation
import UIKit

struct LinkPreview {
    let title: String
    let image: UIImage?
}

@MainActor
final class LinkPreviewStore {

    typealias Fetch = @MainActor (URL) async -> LinkPreview?

    static let shared = LinkPreviewStore()
    /// 로드맵 항목의 id 이자 미리 써 보기 스위치의 이름.
    nonisolated static let featureID = "link.preview"
    nonisolated static var isOn: Bool { LeeoPreview.isOn(featureID) }

    /// 받은 제목과 그림이 사는 곳. 다시 받을 수 있는 것이라 Caches 에 둔다(자리가 모자라면 시스템이 비운다).
    nonisolated static var defaultDirectory: URL {
        URL.cachesDirectory.appendingPathComponent("LinkPreviews", isDirectory: true)
    }

    private let directory: URL
    private let fetch: Fetch
    private let memory = NSCache<NSString, Entry>()
    /// 이번에 앱을 켠 동안 못 받은 링크. 카드가 보일 때마다 다시 두드리지 않는다.
    private var failed: Set<String> = []
    /// 부르는 중인 링크. 같은 링크의 카드가 둘이어도 한 번만 부른다.
    private var running: [String: Task<LinkPreview?, Never>] = [:]
    /// 한 번에 하나씩 부른다. 켜자마자 링크 수십 개를 한꺼번에 열지 않는다.
    private var last: Task<LinkPreview?, Never>?

    private final class Entry {
        let preview: LinkPreview
        init(_ preview: LinkPreview) { self.preview = preview }
    }

    init(directory: URL = LinkPreviewStore.defaultDirectory, fetch: @escaping Fetch = LinkPreviewStore.load) {
        self.directory = directory
        self.fetch = fetch
        memory.countLimit = 60
    }

    // MARK: - 어떤 단축어인가

    /// 미리보기를 붙일 링크. 값이 https 링크 하나뿐일 때만 준다.
    nonisolated static func link(in memo: Memo) -> URL? {
        guard !memo.isSecure, !memo.isTemplate, !memo.isStack,
              memo.imageFileNames.isEmpty, (memo.imageFileName ?? "").isEmpty else { return nil }
        let text = memo.value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.lowercased().hasPrefix("https://"),
              !text.contains(where: \.isWhitespace),
              let parts = URLComponents(string: text),
              parts.user == nil, parts.password == nil,
              let host = parts.host?.lowercased(), isPublic(host) else { return nil }
        return parts.url
    }

    /// 누구나 여는 주소인가. 숫자 주소와 집 안 기기 이름(`nas.local`)은 부르지 않는다.
    nonisolated private static func isPublic(_ host: String) -> Bool {
        guard host.contains("."), !host.contains(":"), !host.hasSuffix(".local"), !host.hasSuffix(".localhost"),
              let top = host.split(separator: ".").last else { return false }
        return !top.allSatisfy(\.isNumber)
    }

    // MARK: - 꺼내기

    /// 이미 메모리에 있는 것. 카드를 그릴 때 바로 얹어 빈 자리가 보이지 않게 한다.
    func cached(_ url: URL) -> LinkPreview? {
        memory.object(forKey: url.absoluteString as NSString)?.preview
    }

    func preview(for url: URL) async -> LinkPreview? {
        let key = url.absoluteString
        if let hit = cached(url) { return hit }
        if let saved = read(key) { return remember(saved, key) }
        if failed.contains(key) { return nil }
        if let task = running[key] { return await task.value }

        let before = last
        let task = Task { [fetch] in
            _ = await before?.value
            return await fetch(url)
        }
        running[key] = task
        last = task
        let found = await task.value
        running[key] = nil
        guard let found else {
            failed.insert(key)
            return nil
        }
        write(found, key)
        return remember(found, key)
    }

    private func remember(_ preview: LinkPreview, _ key: String) -> LinkPreview {
        memory.setObject(Entry(preview), forKey: key as NSString)
        return preview
    }

    // MARK: - 파일

    /// 주소에는 글자 제한이 없어 파일 이름으로는 지문을 쓴다.
    private func file(_ key: String, _ ext: String) -> URL {
        let name = SHA256.hash(data: Data(key.utf8)).map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent(name).appendingPathExtension(ext)
    }

    private func read(_ key: String) -> LinkPreview? {
        guard let title = try? String(contentsOf: file(key, "txt"), encoding: .utf8) else { return nil }
        return LinkPreview(title: title, image: UIImage(contentsOfFile: file(key, "jpg").path))
    }

    private func write(_ preview: LinkPreview, _ key: String) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            // 그림 먼저. 글이 있으면 다 받은 것으로 읽는다
            try preview.image?.jpegData(compressionQuality: 0.8)?.write(to: file(key, "jpg"), options: .atomic)
            try Data(preview.title.utf8).write(to: file(key, "txt"), options: .atomic)
        } catch {
            // 못 적으면 다음에 다시 받는다. 화면에는 이미 나왔다
            AppLog.error(.store, "❌ [LinkPreviewStore.write] \(error.localizedDescription)")
        }
    }

    // MARK: - 페이지 부르기

    /// 카드 폭의 세 배면 넉넉하다(`MemoImageBackground` 와 같은 크기).
    private static let maxPixel: CGFloat = 600

    static func load(_ url: URL) async -> LinkPreview? {
        let provider = LPMetadataProvider()
        provider.timeout = 10
        guard let metadata = try? await provider.startFetchingMetadata(for: url) else { return nil }
        let title = metadata.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        var image: UIImage?
        if let item = metadata.imageProvider {
            image = await withCheckedContinuation { done in
                _ = item.loadObject(ofClass: UIImage.self) { object, _ in done.resume(returning: object as? UIImage) }
            }
        }
        guard !title.isEmpty || image != nil else { return nil }
        return LinkPreview(title: title.isEmpty ? (url.host() ?? "") : title, image: image.map(shrunk))
    }

    private static func shrunk(_ image: UIImage) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxPixel else { return image }
        let ratio = maxPixel / longest
        return image.preparingThumbnail(of: CGSize(width: image.size.width * ratio, height: image.size.height * ratio)) ?? image
    }
}
#endif
