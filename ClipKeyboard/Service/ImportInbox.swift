//
//  ImportInbox.swift
//  ClipKeyboard
//
//  일괄 가져오기로 만든 단축어가 **내 단축어에 들기 전에** 머무는 곳. 임시함 탭 '가져온 단축어' 칸.
//
//  왜 필요한가: 한 번에 수십 개가 생기면(앱 홍보 문구 49개 등) 저장하는 순간 내 목록과 키보드가
//  통째로 바뀐다. 한 번 훑어보고 넣을 것만 넣게 해 달라는 사용자 요청(2026-12)에서 왔다.
//
//  - 일괄 가져오기는 개수와 상관없이 늘 여기로 보낸다. 규칙이 하나라야 어디로 갔는지 헷갈리지 않는다.
//  - 들고 있는 것은 저장할 모양 그대로의 `Memo` 다(카테고리 · 보안 암호화 · 스택까지 끝난 것).
//    넣을 때는 내 단축어 뒤에 붙이기만 한다.
//  - 내 단축어 저장에 실패하면 여기서 지우지 않는다. 둘 다 잃는 일이 없게.
//

import Foundation

final class ImportInbox: ObservableObject {
    static let shared = ImportInbox()

    @Published private(set) var items: [Memo] = []

    private static let file = AppGroupListFile<Memo>(fileName: StorageFile.importInbox)

    private init() {
        items = Self.file.readForDisplay()
    }

    // MARK: - Public Methods

    /// 일괄 가져오기에서 만든 단축어를 검토 대기로 보낸다. 이미 기다리는 것 뒤에 붙는다.
    func stage(_ memos: [Memo]) throws {
        guard !memos.isEmpty else { return }
        let next = try Self.file.modify { $0.append(contentsOf: memos) }
        publish(next)
        print("📥 [ImportInbox.stage] \(memos.count)개를 임시함에 넣음 (대기 \(next.count)개)")
    }

    /// 고른 것을 내 단축어에 넣고 임시함에서 뺀다. 넣은 개수를 돌려준다.
    @discardableResult
    func accept(_ ids: Set<UUID>) throws -> Int {
        let picked = items.filter { ids.contains($0.id) }
        guard !picked.isEmpty else { return 0 }

        let memos = Self.appending(picked, to: try MemoStore.shared.load(type: .memo))
        try MemoStore.shared.save(memos: memos, type: .memo)
        DispatchQueue.main.async { MemoStore.shared.memos = memos }

        // 내 단축어에 들어간 뒤에만 지운다.
        try remove(ids)
        print("✅ [ImportInbox.accept] \(picked.count)개를 내 단축어에 넣음")
        return picked.count
    }

    /// 기다리는 것을 모두 내 단축어에 넣는다.
    @discardableResult
    func acceptAll() throws -> Int {
        try accept(Set(items.map(\.id)))
    }

    /// 넣지 않고 버린다.
    func discard(_ id: UUID) throws {
        try remove([id])
    }

    // MARK: - Pure

    /// 내 단축어 뒤에 붙인다. 이미 같은 id 가 있으면(두 번 눌림) 다시 붙이지 않는다.
    static func appending(_ picked: [Memo], to existing: [Memo]) -> [Memo] {
        let have = Set(existing.map(\.id))
        return existing + picked.filter { !have.contains($0.id) }
    }

    // MARK: - Private Helpers

    private func remove(_ ids: Set<UUID>) throws {
        publish(try Self.file.modify { $0.removeAll { ids.contains($0.id) } })
    }

    private func publish(_ next: [Memo]) {
        if Thread.isMainThread { items = next } else { DispatchQueue.main.async { self.items = next } }
    }
}
