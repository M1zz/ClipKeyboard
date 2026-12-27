//
//  CouponExpiry.swift
//  ClipKeyboard / ClipKeyboardShareExtension
//
//  만료일이 있는 단축어(기프티콘)의 **만료 전 알림.** 3일 전과 하루 전 아침 9시.
//  공유 확장은 저장하는 순간 바로 건다. 앱을 열지 않아도 울려야 한다.
//  앱은 열릴 때마다 같은 이름으로 다시 맞춘다(만료일을 고쳤거나 지운 것까지, `ImageDateReminderCenter`).
//

import Foundation
import UserNotifications

enum CouponExpiry {

    static let identifierPrefix = "expiry."
    /// 알리는 시각(아침 9시).
    static let fireHour = 9

    /// 알릴 시각들 - **순수 함수.** `leads` 는 며칠 전인지. 모두 지났으면 그날 아침, 그것도 지났으면 없다.
    static func fireDates(for date: Date, leads: [Int] = [3, 1], now: Date = Date(), calendar: Calendar = .current) -> [Date] {
        func morning(daysBefore: Int) -> Date? {
            guard let day = calendar.date(byAdding: .day, value: -daysBefore, to: calendar.startOfDay(for: date)) else { return nil }
            return calendar.date(bySettingHour: fireHour, minute: 0, second: 0, of: day)
        }
        let planned = leads.compactMap(morning(daysBefore:)).filter { $0 > now }
        if !planned.isEmpty { return planned }
        if let sameDay = morning(daysBefore: 0), sameDay > now { return [sameDay] }
        return []
    }

    /// `isTicket` 이면 티켓의 가는 날이다. 하루 전과 그날 아침에 알린다. 3일 전은 이르다.
    static func requests(id: String, title: String, expiry: Date, isTicket: Bool = false, now: Date = Date()) -> [UNNotificationRequest] {
        let content = UNMutableNotificationContent()
        content.title = isTicket
            ? NSLocalizedString("가는 날이 다가와요", comment: "Local notification title: the day of a saved ticket (concert, movie, train, flight) is tomorrow or today")
            : NSLocalizedString("쿠폰 만료가 다가와요", comment: "Local notification title: a coupon saved as an image shortcut expires soon")
        let hasTime = expiry != Calendar.current.startOfDay(for: expiry)
        let day = expiry.formatted(date: .long, time: isTicket && hasTime ? .shortened : .omitted)
        content.body = title.isEmpty ? day : "\(title) · \(day)"
        content.sound = .default
        return fireDates(for: expiry, leads: isTicket ? [1, 0] : [3, 1], now: now).enumerated().map { index, fireDate in
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            return UNNotificationRequest(identifier: "\(identifierPrefix)\(id).\(index)", content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
        }
    }

    /// 알림을 건다. 알림을 허용하지 않았으면 조용히 실패한다. 허용은 앱이 묻는다.
    static func schedule(id: String, title: String, expiry: Date, isTicket: Bool = false) async {
        for request in requests(id: id, title: title, expiry: expiry, isTicket: isTicket) {
            try? await UNUserNotificationCenter.current().add(request)
        }
    }
}
