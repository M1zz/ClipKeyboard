//
//  ImageDateReminderCenter.swift
//  ClipKeyboard
//
//  이미지 단축어에 적힌 날짜를 읽어 **그날이 오기 전에 알림**으로 알려 준다.
//
//  - 쿠폰(교환권 · 상품권)이면 만료 3일 전과 하루 전 아침에.
//  - 쿠폰이 아니어도 날짜가 적혀 있으면 하루 전 아침에.
//  - 이미 그 시각이 지났으면 그날 아침에. 그것도 지났으면 알리지 않는다.
//
//  ⚠️ 글자는 **기기 안에서만** 읽는다(Vision). 읽은 글은 어디에도 남기지 않고, 남기는 것은
//     "이 그림에서 이 날짜를 찾았다" 뿐이다. 알림에는 단축어 이름과 날짜만 싣는다.
//  ⚠️ 잠근 단축어는 읽지 않는다. 잠금 화면 알림에 그 이름이 뜨면 안 된다.
//  ⚠️ 그림 하나는 **한 번만** 읽는다(`records`). OCR 은 비싸서 앱을 앞으로 올 때마다 돌리면 안 된다.
//     한 번에 읽는 장수도 묶는다(`scanBatch`).
//

import Foundation

#if os(iOS)
import UIKit
import UserNotifications

/// 그림 하나를 읽은 결과. 날짜가 없으면 `date` 가 nil 이다(읽었다는 표시로만 남는다).
struct ImageDateRecord: Codable, Equatable {
    let memoId: UUID
    let imageName: String
    var date: Date?
    var isCoupon: Bool
}

@MainActor
final class ImageDateReminderCenter: NSObject, UNUserNotificationCenterDelegate {

    static let shared = ImageDateReminderCenter()
    private override init() { super.init() }

    /// 한 번에 읽는 그림 수. 그림이 많은 사람의 첫 실행이 OCR 로 뜨거워지지 않게 한다.
    nonisolated static let scanBatch = 5

    /// 새로 날짜를 찾았을 때 화면에 한 줄 알린다(목록의 토스트).
    var onFound: ((String) -> Void)?

    private var isScanning = false
    private var scheduledThisLaunch = false
    /// 마지막으로 맞춘 만료 알림의 내용. 같으면 다시 걸지 않는다.
    private var expirySignature: [String]?
    private var observers: [NSObjectProtocol] = []

    // MARK: - 켜고 끄기

    nonisolated static var isEnabled: Bool { AppPrefs.imageDateReminders.value(in: .standard) }

    /// 앱이 뜰 때 한 번. 단축어가 바뀌면 다시 본다.
    func start() {
        guard observers.isEmpty else { return }
        // 앱이 떠 있을 때 온 알림도 배너로 보인다. 다른 곳이 이미 받고 있으면 건드리지 않는다.
        let center = UNUserNotificationCenter.current()
        if center.delegate == nil { center.delegate = self }
        for name in [Notification.Name.memoDataChanged, UIApplication.didBecomeActiveNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            })
        }
        refresh()
    }

    /// 설정에서 껐다. 걸어 둔 알림을 모두 거둔다. 읽은 기록은 남긴다(다시 켜면 다시 읽지 않고 건다).
    func disable() {
        cancelAll()
    }

    // MARK: - 읽고 걸기

    /// 아직 안 읽은 그림을 읽고, 찾은 날짜로 알림을 건다. 사라진 단축어의 알림은 거둔다.
    func refresh() {
        guard Self.isEnabled else { return }
        refreshExpiries()
        guard !isScanning else { return }
        isScanning = true
        // 파일 읽기와 OCR 은 메인 밖에서.
        Task.detached(priority: .utility) {
            let memos = ((try? MemoStore.shared.load(type: .memo)) ?? []).filter { !$0.isSecure && !$0.isVideo && $0.expiresAt == nil }   // 만료일이 적힌 것은 그 날짜로 알린다
            var targets: [(memo: Memo, imageName: String)] = []
            for memo in memos {
                for name in Self.imageNames(of: memo) { targets.append((memo, name)) }
            }
            var records = Self.loadRecords()
            // 사라진 단축어 · 바뀐 그림의 기록을 걷는다.
            let alive = Set(targets.map { Self.key($0.memo.id, $0.imageName) })
            let gone = records.filter { !alive.contains(Self.key($0.memoId, $0.imageName)) }
            records.removeAll { record in gone.contains(record) }

            let known = Set(records.map { Self.key($0.memoId, $0.imageName) })
            let unread = targets.filter { !known.contains(Self.key($0.memo.id, $0.imageName)) }.prefix(Self.scanBatch)
            var fresh: [ImageDateRecord] = []
            for target in unread {
                guard let image = ImageStore.load(fileName: target.imageName) else {
                    // 못 여는 그림을 매번 다시 열지 않는다.
                    fresh.append(ImageDateRecord(memoId: target.memo.id, imageName: target.imageName, date: nil, isCoupon: false))
                    continue
                }
                let text = await Self.recognizedText(in: image)
                let finding = ImageDateFinder.find(in: text)
                fresh.append(ImageDateRecord(memoId: target.memo.id, imageName: target.imageName,
                                             date: finding?.date, isCoupon: finding?.isCoupon ?? ImageDateFinder.isCoupon(text)))
            }
            records.append(contentsOf: fresh)
            Self.saveRecords(records)
            let titles = Dictionary(memos.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
            let allRecords = records
            let goneRecords = gone
            let freshRecords = fresh
            await MainActor.run {
                let center = ImageDateReminderCenter.shared
                center.cancel(goneRecords)
                // 알림은 실행마다 한 번, 그리고 새 그림을 읽었을 때만 다시 건다. 단축어를 쓸 때마다 걸 이유가 없다.
                if !center.scheduledThisLaunch || !freshRecords.isEmpty {
                    center.scheduledThisLaunch = true
                    center.schedule(allRecords, titles: titles, announcing: freshRecords)
                }
                center.isScanning = false
                // 아직 남았으면 이어서 읽는다.
                if unread.count == Self.scanBatch { center.refresh() }
            }
        }
    }

    /// 만료일이 있는 단축어의 알림을 지금 목록에 맞춘다. 지웠거나 만료일을 없앤 것의 알림은 거둔다.
    private func refreshExpiries() {
        Task.detached(priority: .utility) {
            // 못 읽었으면 그대로 둔다. 빈 목록으로 보고 걸어 둔 알림을 모두 거두면 안 된다.
            guard let memos = try? MemoStore.shared.load(type: .memo) else { return }
            // 잠근 것은 이름을 싣지 않는다. 잠금 화면에 뜬다.
            let requests = memos.flatMap { memo in
                memo.expiresAt.map {
                    CouponExpiry.requests(id: memo.id.uuidString, title: memo.isSecure ? "" : memo.title, expiry: $0,
                                          isTicket: memo.category == TicketPhotoParser.category)
                } ?? []
            }
            await MainActor.run { ImageDateReminderCenter.shared.applyExpiries(requests) }
        }
    }

    private func applyExpiries(_ requests: [UNNotificationRequest]) {
        let signature = requests.map { "\($0.identifier)|\($0.content.body)" }
        guard signature != expirySignature else { return }
        expirySignature = signature
        let center = UNUserNotificationCenter.current()
        let wanted = Set(requests.map(\.identifier))
        center.getPendingNotificationRequests { pending in
            let center = UNUserNotificationCenter.current()
            let stale = pending.map(\.identifier).filter { $0.hasPrefix(CouponExpiry.identifierPrefix) && !wanted.contains($0) }
            center.removePendingNotificationRequests(withIdentifiers: stale)
        }
        guard !requests.isEmpty else { return }
        // 걸 것이 처음 생겼을 때만 허용을 묻는다.
        Task {
            guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
            for request in requests { try? await center.add(request) }
            print("🔔 [ImageDateReminderCenter.applyExpiries] 만료 알림 \(requests.count)개를 맞췄다")
        }
    }

    /// 단축어에 붙은 그림 파일 이름(여러 장 · 옛 한 장).
    nonisolated static func imageNames(of memo: Memo) -> [String] {
        var names = memo.imageFileNames.filter { !$0.isEmpty }
        if let single = memo.imageFileName, !single.isEmpty, !names.contains(single) { names.append(single) }
        return names
    }

    nonisolated private static func recognizedText(in image: UIImage) async -> String {
        await withCheckedContinuation { continuation in
            OCRService.shared.recognizeText(from: image) { lines in
                continuation.resume(returning: lines.joined(separator: "\n"))
            }
        }
    }

    // MARK: - 알림 시각

    /// 알릴 시각들 - **순수 함수.** 쿠폰은 3일 전 · 하루 전, 그 밖은 하루 전. 모두 지났으면 그날 아침.
    nonisolated static func fireDates(for date: Date, isCoupon: Bool, now: Date = Date(),
                                      calendar: Calendar = .current) -> [Date] {
        CouponExpiry.fireDates(for: date, leads: isCoupon ? [3, 1] : [1], now: now, calendar: calendar)
    }

    // MARK: - 걸기 · 거두기

    nonisolated private static let identifierPrefix = "imagedate."

    nonisolated private static func key(_ memoId: UUID, _ imageName: String) -> String {
        "\(memoId.uuidString)|\(imageName)"
    }

    private func identifiers(for record: ImageDateRecord) -> [String] {
        (0..<3).map { "\(Self.identifierPrefix)\(Self.key(record.memoId, record.imageName)).\($0)" }
    }

    private func cancel(_ records: [ImageDateRecord]) {
        guard !records.isEmpty else { return }
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: records.flatMap(identifiers(for:)))
    }

    private func cancelAll() {
        expirySignature = nil
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let ours = requests.map(\.identifier).filter {
                $0.hasPrefix(Self.identifierPrefix) || $0.hasPrefix(CouponExpiry.identifierPrefix)
            }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ours)
        }
    }

    /// 날짜가 있는 기록마다 알림을 건다. 같은 이름으로 다시 걸면 덮이므로 몇 번 불러도 같다.
    private func schedule(_ records: [ImageDateRecord], titles: [UUID: String], announcing fresh: [ImageDateRecord]) {
        let dated = records.filter { record in
            guard let date = record.date else { return false }
            return !Self.fireDates(for: date, isCoupon: record.isCoupon).isEmpty
        }
        // 방금 찾은 것은 화면에도 한 줄 알린다(알림 허용과 상관없이).
        if let first = fresh.first(where: { $0.date != nil }), let date = first.date {
            let day = date.formatted(date: .abbreviated, time: .omitted)
            let format = first.isCoupon
                ? NSLocalizedString("쿠폰으로 보여요. %@ 만료 전에 알려 드릴게요", comment: "Toast after reading an image shortcut: it looks like a coupon, a reminder is set before the expiry date. %@ is the date")
                : NSLocalizedString("이미지에서 날짜를 찾았어요. %@ 전에 알려 드릴게요", comment: "Toast after reading an image shortcut: a date was found in the image, a reminder is set before that date. %@ is the date")
            onFound?(String(format: format, day))
        }
        guard !dated.isEmpty else { return }
        // 걸 것이 처음 생겼을 때만 허용을 묻는다. 날짜가 든 그림이 없는 사람에게는 묻지 않는다.
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            let center = UNUserNotificationCenter.current()
            guard granted else {
                print("🔕 [ImageDateReminderCenter.schedule] 알림 허용이 꺼져 있어 걸지 않는다")
                return
            }
            for record in dated {
                guard let date = record.date else { continue }
                let content = UNMutableNotificationContent()
                content.title = record.isCoupon
                    ? NSLocalizedString("쿠폰 만료가 다가와요", comment: "Local notification title: a coupon saved as an image shortcut expires soon")
                    : NSLocalizedString("이미지에 적힌 날짜가 다가와요", comment: "Local notification title: a date written in a saved image shortcut is coming up")
                let name = titles[record.memoId] ?? ""
                let day = date.formatted(date: .long, time: .omitted)
                content.body = name.isEmpty ? day : "\(name) · \(day)"
                content.sound = .default
                let ids = (0..<3).map { "\(Self.identifierPrefix)\(Self.key(record.memoId, record.imageName)).\($0)" }
                center.removePendingNotificationRequests(withIdentifiers: ids)
                for (index, fireDate) in Self.fireDates(for: date, isCoupon: record.isCoupon).enumerated() {
                    let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
                    let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                    center.add(UNNotificationRequest(identifier: ids[index], content: content, trigger: trigger))
                }
            }
            print("🔔 [ImageDateReminderCenter.schedule] 날짜가 든 그림 \(dated.count)개의 알림을 걸었다")
        }
    }

    // MARK: - 기록

    nonisolated static func loadRecords(defaults: UserDefaults = .standard) -> [ImageDateRecord] {
        guard let data = defaults.data(forKey: DefaultsKey.imageDateRecords) else { return [] }
        return (try? JSONDecoder().decode([ImageDateRecord].self, from: data)) ?? []
    }

    nonisolated static func saveRecords(_ records: [ImageDateRecord], defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        defaults.set(data, forKey: DefaultsKey.imageDateRecords)
    }

    // MARK: - UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
#endif
