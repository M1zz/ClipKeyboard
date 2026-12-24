//
//  ImageDateFinder.swift
//  ClipKeyboard
//
//  이미지에서 읽은 글(OCR)에서 **다가올 날짜**를 찾고, 그 이미지가 쿠폰인지 본다 - 순수 함수.
//
//  어디에 쓰나: 이미지 단축어에 적힌 쿠폰 만료일 · 예약 날짜를 미리 알려 준다(`ImageDateReminderCenter`).
//
//  규칙
//  - 지난 날짜는 버린다. 알려 줄 것이 없다.
//  - "유효기간" · "까지" · "exp" 같은 말 곁의 날짜가 있으면 그것이 만료일이다. 여럿이면 가장 늦은 날.
//    ("2026.12.01 ~ 2026.12.31" 은 뒤의 날이 끝이다)
//  - 그런 말이 없으면 쿠폰은 가장 늦은 날(끝나는 날), 그 밖의 이미지는 가장 가까운 날.
//

import Foundation

struct ImageDateFinding: Equatable {
    /// 찾은 날(그날 0시).
    let date: Date
    /// 쿠폰 · 교환권 · 상품권으로 보이는가.
    let isCoupon: Bool
}

enum ImageDateFinder {

    /// 쿠폰이라고 보는 말. 하나라도 있으면 쿠폰이다.
    static let couponWords: [String] = [
        "쿠폰", "기프티콘", "기프티쇼", "교환권", "상품권", "금액권", "할인권", "이용권", "식사권", "바우처",
        "교환처", "선물하기",
        "coupon", "voucher", "gift card", "giftcard", "e-gift", "gifticon", "promo code",
        "クーポン", "ギフト券", "优惠券", "兑换券", "優惠券", "禮券", "купон"
    ]

    /// 만료일 곁에 서는 말.
    static let expiryWords: [String] = [
        "유효기간", "유효 기간", "만료", "사용기한", "사용 기한", "기한", "까지",
        "exp", "valid", "until", "有效期", "期限", "まで", "действителен"
    ]

    static func isCoupon(_ text: String) -> Bool {
        couponWords.contains { text.localizedCaseInsensitiveContains($0) }
    }

    static func find(in text: String, now: Date = Date(), calendar: Calendar = .current) -> ImageDateFinding? {
        let coupon = isCoupon(text)
        let today = calendar.startOfDay(for: now)
        let upcoming = candidates(in: text, now: now, calendar: calendar).filter { $0.date >= today }
        guard !upcoming.isEmpty else { return nil }
        let marked = upcoming.filter(\.nearExpiryWord)
        let chosen: Date?
        if !marked.isEmpty {
            chosen = marked.map(\.date).max()
        } else if coupon {
            chosen = upcoming.map(\.date).max()
        } else {
            chosen = upcoming.map(\.date).min()
        }
        return chosen.map { ImageDateFinding(date: $0, isCoupon: coupon) }
    }

    // MARK: - 날짜 후보

    struct Candidate: Equatable {
        let date: Date
        let nearExpiryWord: Bool
    }

    private static let monthNames = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]

    /// 글에 적힌 날짜를 모두 찾는다. 터무니없는 해(올해보다 1년 넘게 전, 10년 넘게 뒤)는 버린다.
    static func candidates(in text: String, now: Date = Date(), calendar: Calendar = .current) -> [Candidate] {
        let nowYear = calendar.component(.year, from: now)
        let today = calendar.startOfDay(for: now)
        var found: [Candidate] = []
        // 이미 날짜로 읽은 자리. 짧은 모양이 긴 모양의 일부를 다시 읽지 않게 한다.
        var taken: [NSRange] = []
        let whole = text as NSString

        func add(year: Int, month: Int, day: Int, range: NSRange) {
            guard (nowYear - 1...nowYear + 10).contains(year),
                  let date = calendar.date(from: DateComponents(year: year, month: month, day: day)),
                  // 2월 30일 같은 없는 날은 다른 날로 굴러간다. 그런 것은 버린다.
                  calendar.component(.month, from: date) == month,
                  calendar.component(.day, from: date) == day else { return }
            taken.append(range)
            found.append(Candidate(date: date, nearExpiryWord: isNearExpiryWord(range, in: whole)))
        }

        func scan(_ pattern: String, _ body: (NSTextCheckingResult) -> Void) {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return }
            for match in regex.matches(in: text, range: NSRange(location: 0, length: whole.length)) {
                guard !taken.contains(where: { NSIntersectionRange($0, match.range).length > 0 }) else { continue }
                body(match)
            }
        }
        func number(_ match: NSTextCheckingResult, _ index: Int) -> Int {
            Int(whole.substring(with: match.range(at: index))) ?? 0
        }

        // 2026.12.31 · 2026-12-31 · 2026/12/31 · 2026년 12월 31일
        scan(#"(?<!\d)(20\d{2})\s*[.\-/년]\s*(\d{1,2})\s*[.\-/월]\s*(\d{1,2})(?!\d)"#) {
            add(year: number($0, 1), month: number($0, 2), day: number($0, 3), range: $0.range)
        }
        // Dec 31, 2026 · December 31st 2026
        scan(#"\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(20\d{2})\b"#) {
            let name = whole.substring(with: $0.range(at: 1)).lowercased()
            guard let index = monthNames.firstIndex(of: name) else { return }
            add(year: number($0, 3), month: index + 1, day: number($0, 2), range: $0.range)
        }
        // 31 Dec 2026
        scan(#"\b(\d{1,2})\s+(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?,?\s+(20\d{2})\b"#) {
            let name = whole.substring(with: $0.range(at: 2)).lowercased()
            guard let index = monthNames.firstIndex(of: name) else { return }
            add(year: number($0, 3), month: index + 1, day: number($0, 1), range: $0.range)
        }
        // 12/31/2026 · 31/12/2026 (앞이 12보다 크면 일/월)
        scan(#"(?<!\d)(\d{1,2})[/.\-](\d{1,2})[/.\-](20\d{2})(?!\d)"#) {
            let first = number($0, 1), second = number($0, 2)
            if first > 12 {
                add(year: number($0, 3), month: second, day: first, range: $0.range)
            } else {
                add(year: number($0, 3), month: first, day: second, range: $0.range)
            }
        }
        // 26.12.31 (두 자리 해)
        scan(#"(?<![\d.])(\d{2})[.\-/](\d{1,2})[.\-/](\d{1,2})(?![\d.])"#) {
            add(year: 2000 + number($0, 1), month: number($0, 2), day: number($0, 3), range: $0.range)
        }
        // 12월 31일 (해가 없다. 지났으면 내년)
        scan(#"(?<!\d)(\d{1,2})월\s*(\d{1,2})일"#) {
            let month = number($0, 1), day = number($0, 2)
            guard let thisYear = calendar.date(from: DateComponents(year: nowYear, month: month, day: day)) else { return }
            add(year: thisYear >= today ? nowYear : nowYear + 1, month: month, day: day, range: $0.range)
        }
        return found
    }

    /// 날짜 앞 24자 · 뒤 8자 안에 만료를 뜻하는 말이 있는가.
    private static func isNearExpiryWord(_ range: NSRange, in text: NSString) -> Bool {
        let start = max(0, range.location - 24)
        let end = min(text.length, range.location + range.length + 8)
        let around = text.substring(with: NSRange(location: start, length: end - start))
        return expiryWords.contains { around.localizedCaseInsensitiveContains($0) }
    }
}
