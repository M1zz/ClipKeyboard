//
//  TicketPhotoParser.swift
//  ClipKeyboard / ClipKeyboardShareExtension
//
//  사진에서 읽은 줄에서 **티켓 한 장**(공연 · 영화 · 경기 · 기차 · 비행기)을 알아본다.
//  순수 함수다(그림도 Vision 도 모른다).
//
//  ⚠️ 티켓이라고 말하려면 티켓을 뜻하는 말, 오늘이나 그 뒤의 날짜, 그리고 좌석이나 예매번호가 있어야 한다.
//  ⚠️ 못 찾은 칸은 비운다. 지어내지 않는다. 저장 전에 사람이 확인하는 화면을 거친다.
//  ⚠️ 타는 사람 · 예매한 사람의 이름은 내놓지 않는다.
//

import Foundation

struct TicketScan: Equatable {
    /// 공연 이름이나 편명. 못 찾으면 빈 글.
    var name = ""
    var date: Date
    /// 시각까지 읽었는가. 아니면 `date` 는 그날 0시다.
    var hasTime = false
    var place = ""
    var seat = ""
    var code = ""

    var isComplete: Bool { hasTime && !place.isEmpty && !seat.isEmpty && !code.isEmpty }

    /// 저장하는 글. 한 번 눌러 통째로 보낼 수 있게 한 줄에 하나씩. 빈 칸은 줄도 없다.
    func text(title: String) -> String {
        let day = date.formatted(date: .long, time: hasTime ? .shortened : .omitted)
        return [title, day, place, seat, code]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }
}

enum TicketPhotoParser {

    /// 단축어 분류. 알림 문구도 이것으로 가른다(`CouponExpiry`).
    static let category = "예약번호"

    static func parse(_ lines: [CardPhotoLine], codes: [PhotoCode] = [], now: Date = Date(),
                      calendar: Calendar = .current) -> TicketScan? {
        let page = Page(lines)
        guard matches(ticketWords, page.whole), let day = day(page, now: now, calendar: calendar) else { return nil }
        let seat = seat(page)
        let code = code(page, codes: codes)
        guard !seat.isEmpty || !code.isEmpty else { return nil }

        var scan = TicketScan(date: calendar.startOfDay(for: day.date), seat: seat, code: code)
        if let time = time(page, dayRow: day.row),
           let moment = calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: scan.date) {
            scan.date = moment
            scan.hasTime = true
        }
        scan.place = place(page)
        scan.name = name(page, taken: [scan.place, seat, code])
        return scan
    }

    // MARK: - 말

    private static let ticketWords = #"(?i)티켓|예매|입장권|관람|승차권|탑승권|항공권|좌석|호차|boarding\s?pass|e-?ticket|\btickets?\b|\badmit\b|\bflight\b|\bseat\b"#
    /// 표를 산 날이나 취소 기한. 가는 날이 아니다.
    private static let notTheDay = #"(?i)예매\s?일|예약\s?일|구매|결제|취소|환불|발권|발행|까지|booked|issued|purchase|paid|cancel|refund|order date"#

    private enum Label: CaseIterable {
        case date, time, place, seat, car, section, row, code, name, from, to, other

        var pattern: String {
            switch self {
            case .date: return #"(?:관람|공연|경기|상영|이용|행사|출발|탑승|승차|여행)?\s?(?:일시|일자|날짜)|(?:관람|공연|경기|출발|탑승|승차|여행)일|(?:departure |show |event )?date|when"#
            case .time: return #"(?:관람|공연|경기|상영|시작|출발|탑승|승차)?\s?(?:시간|시각)|(?:boarding |departure |show |start )?time|departs?|departure|boarding|starts?"#
            case .place: return #"(?:공연|관람|행사|경기)?\s?장소|공연장|경기장|극장|영화관|상영관|venue|place|location|where|theat(?:er|re)"#
            case .seat: return #"좌석\s?(?:번호|정보)?|seats?(?: (?:no\.?|number))?"#
            case .car: return #"호차(?:\s?번호)?|car|coach"#
            case .section: return #"section|sec\.?|block"#
            case .row: return #"row"#
            case .code: return #"(?:예매|예약|발권|승차권|티켓|주문)\s?(?:번호|코드)|(?:booking|reservation|confirmation|ticket|order)\s?(?:ref(?:erence)?|no\.?|number|code|#)|pnr|record locator|confirmation"#
            case .name: return #"(?:공연|작품|영화|경기|상품|행사|이벤트)\s?(?:명|이름|제목)|제목|event|title|movie|편명|열차\s?(?:번호|편)?|flight(?:\s?(?:no\.?|number))?|train(?:\s?(?:no\.?|number))?"#
            case .from: return #"출발\s?(?:지|역|공항)?|from"#
            case .to: return #"도착\s?(?:지|역|공항)?|to"#
            case .other: return #"게이트|탑승구|gate|등급|class|zone|group|이름|승객|예매자|관람인원|매수|인원|passenger|name|가격|금액|price|도착시간|arrival|arrives?"#
            }
        }
    }

    // MARK: - 자리로 읽기

    /// 읽은 줄들과, 이름표 곁의 값을 찾는 법. 값은 이름표 뒤 · 오른쪽 · 바로 아래에 있다.
    private struct Page {
        let lines: [CardPhotoLine]
        let rows: [String]
        let whole: String

        init(_ lines: [CardPhotoLine]) {
            self.lines = lines.sorted { $0.y < $1.y }
            rows = PhotoValueFinder.joinedRows(self.lines)
            whole = rows.joined(separator: "\n")
        }

        func value(_ label: Label, where accepts: (String) -> Bool = { _ in true }) -> String? {
            for line in lines {
                let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
                // "좌석: 12열 7번" · "Seat 12A"
                if let rest = first("(?i)^(?:\(label.pattern))(?:\\s*[:：|]\\s*|\\s+)(\\S.*)$", text, 1), !isLabel(rest), accepts(rest) { return rest }
                guard first("(?i)^(\(label.pattern))\\s*[:：|]?$", text, 1) != nil else { continue }
                let right = lines.filter { $0 != line && abs($0.y - line.y) < 0.012 && $0.x > line.x }.min { $0.x < $1.x }
                if let right, !isLabel(right.text), accepts(right.text) { return right.text.trimmingCharacters(in: .whitespaces) }
                let below = lines.filter { $0.y > line.y + 0.005 && $0.y - line.y < 0.09 && abs($0.x - line.x) < 0.09 }.min { $0.y < $1.y }
                if let below, !isLabel(below.text), accepts(below.text) { return below.text.trimmingCharacters(in: .whitespaces) }
            }
            return nil
        }

        private func isLabel(_ text: String) -> Bool {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return Label.allCases.contains { first("(?i)^(\($0.pattern))\\s*[:：|]?$", trimmed, 1) != nil }
        }
    }

    // MARK: - 날짜와 시각

    private static func day(_ page: Page, now: Date, calendar: Calendar) -> (date: Date, row: String)? {
        if let labelled = page.value(.date, where: { firstDay(in: $0, now: now, calendar: calendar) != nil }),
           let date = firstDay(in: labelled, now: now, calendar: calendar) {
            return (date, labelled)
        }
        let found = page.rows.filter { !matches(notTheDay, $0) }.compactMap { row in
            firstDay(in: row, now: now, calendar: calendar).map { (date: $0, row: row) }
        }
        // 공연 기간("1.10 ~ 2.20")보다 하루만 적힌 줄이 가는 날이다.
        let single = found.filter { !matches(#"[~∼]"#, $0.row) || matches(#"\d{1,2}\s*:\s*\d{2}"#, $0.row) }
        return (single.isEmpty ? found : single).min { $0.date < $1.date }
    }

    private static let months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

    /// 줄에 적힌 오늘이나 그 뒤의 첫날. 탑승권의 "15JAN" 과 "1/15(금)" 처럼 해가 없는 모양도 읽는다.
    private static func firstDay(in row: String, now: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: now)
        if let known = ImageDateFinder.candidates(in: row, now: now, calendar: calendar).map(\.date).filter({ $0 >= today }).min() { return known }
        let month = "(\(months.joined(separator: "|")))[A-Za-z]*"
        if let g = groups("(?i)(?<![0-9A-Za-z])(\\d{1,2})\\s?\(month)\\.?,?\\s?(\\d{4}|\\d{2}(?![\\d:]))?", row), let m = months.firstIndex(of: g[1].uppercased()) {
            return date(year: g[2], month: m + 1, day: g[0], today: today, calendar: calendar)
        }
        if let g = groups("(?i)(?<![A-Za-z])\(month)\\.?\\s?(\\d{1,2})(?![\\d:])", row), let m = months.firstIndex(of: g[0].uppercased()) {
            return date(year: "", month: m + 1, day: g[1], today: today, calendar: calendar)
        }
        if let g = groups(#"(?<![\d./])(\d{1,2})\s?[./]\s?(\d{1,2})\s?\(?[월화수목금토일]\)"#, row), let m = Int(g[0]) {
            return date(year: "", month: m, day: g[1], today: today, calendar: calendar)
        }
        return nil
    }

    private static func date(year: String, month: Int, day: String, today: Date, calendar: Calendar) -> Date? {
        guard let day = Int(day), (1...12).contains(month), (1...31).contains(day) else { return nil }
        func make(_ year: Int) -> Date? {
            calendar.date(from: DateComponents(year: year, month: month, day: day))
                .flatMap { calendar.component(.day, from: $0) == day ? $0 : nil }
        }
        if let written = Int(year) { return make(written < 100 ? 2000 + written : written).flatMap { $0 >= today ? $0 : nil } }
        let thisYear = calendar.component(.year, from: today)
        guard let near = make(thisYear), near >= today else { return make(thisYear + 1) }
        return near
    }

    private static func time(_ page: Page, dayRow: String) -> (hour: Int, minute: Int)? {
        if let sameRow = clock(in: dayRow) { return sameRow }
        if let labelled = page.value(.time, where: { clock(in: $0) != nil }) { return clock(in: labelled) }
        return page.rows.lazy.filter { !matches(notTheDay, $0) }.compactMap(clock).first
    }

    /// "19:30" · "오후 7시 30분" · "7:30 PM"
    private static func clock(in text: String) -> (hour: Int, minute: Int)? {
        guard let g = groups(#"(?i)(오전|오후|am|pm)?\s*(?<!\d)(\d{1,2})\s*(?::\s*(\d{2})(?!\d)|시(?!간)\s*(?:(\d{1,2})\s*분)?)\s*(am|pm)?"#, text),
              var hour = Int(g[1]) else { return nil }
        let minute = Int(g[2]) ?? Int(g[3]) ?? 0
        let half = (g[0] + g[4]).lowercased()
        if half == "오후" || half == "pm", hour < 12 { hour += 12 }
        if half == "오전" || half == "am", hour == 12 { hour = 0 }
        return (0..<24).contains(hour) && (0..<60).contains(minute) ? (hour, minute) : nil
    }

    // MARK: - 장소 · 좌석 · 번호

    private static func place(_ page: Page) -> String {
        if let route = groups(#"([가-힣]{2,8}|[A-Z]{3}|[A-Z][A-Za-z]+(?: [A-Z][A-Za-z]+)?)\s*(?:→|▶|➔|➜|>|->|►)\s*([가-힣]{2,8}|[A-Z]{3}|[A-Z][A-Za-z]+(?: [A-Z][A-Za-z]+)?)"#, page.whole) {
            return "\(route[0]) → \(route[1])"
        }
        // 역이나 공항 이름만. 시각이나 날짜가 붙어 읽히면 걷는다.
        let isStop: (String) -> Bool = { matches(#"^[가-힣A-Za-z]"#, $0) && !matches(#"\d{1,2}\s*월"#, $0) }
        if let from = page.value(.from, where: isStop), let to = page.value(.to, where: isStop) {
            return "\(withoutClock(from)) → \(withoutClock(to))"
        }
        if let labelled = page.value(.place, where: { $0.contains(where: \.isLetter) }) { return labelled }
        let hall = #"(?i)아트홀|콘서트홀|극장|아트센터|체육관|돔|경기장|스타디움|야구장|공연장|문화회관|예술의전당|아레나|CGV|메가박스|롯데시네마|\barena\b|\bhall\b|\btheat(?:er|re)\b|\bstadium\b|\bcinemas?\b"#
        return page.rows.first { matches(hall, $0) && $0.count <= 40 && !matches(#"\d{1,2}\s*:\s*\d{2}"#, $0) } ?? ""
    }

    private static func withoutClock(_ text: String) -> String {
        text.replacingOccurrences(of: #"\s*\(?\d{1,2}\s*:\s*\d{2}\)?\s*"#, with: "", options: .regularExpression)
    }

    private static func seat(_ page: Page) -> String {
        let hasDigit: (String) -> Bool = { $0.contains(where: \.isNumber) && $0.count <= 40 && !matches(#"\d+\s*(?:매|원|석$)"#, $0) }
        // "5호차 7A" · "1층 B구역 12열 7번" · "G열 12번"
        for pattern in [#"\d{1,2}\s?호차\s*\d{1,2}\s?[A-F]"#,
                        #"(?:(?!좌석)[0-9A-Z가-힣]{1,8}\s?(?:층|구역|블록|블럭|석)[ ,]*)*[0-9A-Z가-힣]{1,3}\s?(?:열|행)\s*\d{1,3}\s?번"#] {
            var seats: [String] = []
            for hit in all(pattern, page.whole).map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }) where !seats.contains(hit) {
                seats.append(hit)
            }
            // 여러 장이면 모두 적는다.
            if !seats.isEmpty { return seats.joined(separator: ", ") }
        }
        // "Section B  Row 12  Seat 7" 처럼 한 줄에 이어 적힌 영어 좌석
        if let g = groups(#"(?i)(?:\b(?:section|sec\.?|block)\s*:?\s*([0-9A-Z]{1,6})[\s,·/|]+)?\brow\s*:?\s*([0-9A-Z]{1,4})[\s,·/|]+seats?\s*:?\s*(\d{1,3}[A-Z]?(?:\s*[-,&]\s*\d{1,3}(?![\d:]))*)"#, page.whole) {
            return [g[0].isEmpty ? nil : "Section \(g[0])", "Row \(g[1])", "Seat \(g[2])"].compactMap { $0 }.joined(separator: ", ")
        }
        guard let seat = page.value(.seat, where: hasDigit) else { return "" }
        if let car = page.value(.car, where: hasDigit) { return "\(car.contains("호차") ? car : car + "호차") \(seat)" }
        let section = page.value(.section, where: { $0.count <= 6 }), row = page.value(.row, where: { $0.count <= 4 })
        return [section.map { "Section \($0)" }, row.map { "Row \($0)" }, section == nil && row == nil ? seat : "Seat \(seat)"]
            .compactMap { $0 }.joined(separator: ", ")
    }

    private static func code(_ page: Page, codes: [PhotoCode]) -> String {
        let labelled = page.value(.code, where: { matches(#"^[A-Za-z0-9][A-Za-z0-9 \-]{4,24}$"#, $0) && ($0.contains(where: \.isNumber) || $0 == $0.uppercased()) })
        // QR 은 긴 암호문이나 주소일 때가 많다. 사람이 읽는 번호가 아니면 쓰지 않는다.
        return labelled ?? codes.first { !$0.isQR && matches(#"^[A-Za-z0-9\-]{6,20}$"#, $0.payload) }?.payload ?? ""
    }

    // MARK: - 이름

    private static func name(_ page: Page, taken: [String]) -> String {
        if let labelled = page.value(.name, where: { $0.count >= 2 }) { return labelled }
        if matches(#"(?i)탑승권|항공권|boarding|flight"#, page.whole),
           let flight = first(#"\b((?:[A-Z]{2}|[A-Z]\d|\d[A-Z])\s?\d{2,4})\b"#, page.whole, 1) { return flight }
        if let train = first(#"((?:KTX|SRT|ITX|무궁화|새마을|누리로)(?:-[가-힣]+)?\s*\d{0,4})"#, page.whole, 1) {
            return train.trimmingCharacters(in: .whitespaces)
        }
        // 남은 것 가운데 가장 큰 글자. 안내 문구와 이름표는 뺀다.
        let noise = #"(?i)\d{5,}|선물|공유|닫기|\d\s*[./:년월]\s*\d|\d\s?(?:열|번|층|호차|매|원)|티켓|예매|입장권|승차권|탑승권|관람|좌석|장소|일시|번호|취소|확인|내역|고객|문의|님$|ticket|boarding|admit|pass\b|seat|gate|venue|section|row\b|www|http"#
        let candidates = page.lines.filter { line in
            let text = line.text.trimmingCharacters(in: .whitespaces)
            return (2...40).contains(text.count) && text.contains(where: \.isLetter) && !matches(noise, text)
                && !taken.contains { !$0.isEmpty && ($0.contains(text) || text.contains($0)) }
        }
        guard let tallest = candidates.map(\.height).max() else { return "" }
        return candidates.first { $0.height >= tallest * 0.95 }?.text.trimmingCharacters(in: .whitespaces) ?? ""
    }

    // MARK: - 거들기

    private static func matches(_ pattern: String, _ text: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    private static func first(_ pattern: String, _ text: String, _ group: Int) -> String? {
        guard let found = groups(pattern, text), found.count >= group else { return nil }
        return found[group - 1].trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func all(_ pattern: String, _ text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { Range($0.range, in: text).map { String(text[$0]) } }
    }

    /// 첫 맞음의 묶음들. 안 맞은 묶음은 빈 글.
    private static func groups(_ pattern: String, _ text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (1..<match.numberOfRanges).map { Range(match.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
    }
}
