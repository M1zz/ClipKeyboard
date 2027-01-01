//
//  PhotoValueFinder.swift
//  ClipKeyboard / ClipKeyboardShareExtension
//
//  사진에서 읽은 줄과 바코드에서 **다시 쓸 값**을 고른다. 순수 함수다(그림도 Vision 도 모른다).
//  카드 한 장은 `CardPhotoParser` 가 먼저 본다. 여기는 기프티콘과 그 밖의 모든 사진이다.
//
//  ⚠️ 읽은 것은 초안이다. 사람이 고른 것만 저장한다.
//  ⚠️ 주민등록번호가 든 줄은 내놓지 않는다. 한곳에 모아 두면 새었을 때 잃는 것이 너무 크다.
//

import Foundation

/// 사진에서 읽은 바코드나 QR.
struct PhotoCode: Equatable {
    let payload: String
    let isQR: Bool
}

/// 사진에서 찾은 값 하나.
struct PhotoValue: Equatable, Identifiable {
    /// 무엇인가. 화면의 이름표이고, 이름을 안 지었을 때 단축어 이름이 된다.
    let label: String
    let text: String
    /// 새어 나가면 돈이나 신원이 걸리는가.
    let isSensitive: Bool

    var id: String { text }
}

/// 기프티콘 · 교환권 한 장.
struct CouponScan: Equatable {
    var code: String
    var name = ""
    /// 끝나는 날. 못 찾았거나 이미 지났으면 nil.
    var expiry: Date?
}

struct PhotoFindings: Equatable {
    var ticket: TicketScan?
    var coupon: CouponScan?
    /// 모양을 알아본 값.
    var values: [PhotoValue] = []
    /// 그 밖에 적힌 줄들.
    var otherLines: [PhotoValue] = []

    var isEmpty: Bool { ticket == nil && coupon == nil && values.isEmpty && otherLines.isEmpty }
}

enum PhotoValueFinder {

    static func find(lines: [CardPhotoLine], codes: [PhotoCode], now: Date = Date(),
                     calendar: Calendar = .current) -> PhotoFindings {
        let safe = lines.filter { !hasResidentNumber($0.text) }.sorted { $0.y < $1.y }
        let rows = joinedRows(safe).filter { !hasResidentNumber($0) }
        let whole = rows.joined(separator: "\n")

        var values: [PhotoValue] = []
        func add(_ label: String, _ text: String, sensitive: Bool = false) {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            // 바코드와 그 아래 적힌 숫자처럼 띄어쓰기만 다른 것은 같은 값이다.
            guard !trimmed.isEmpty, !values.contains(where: { squeezed($0.text) == squeezed(trimmed) }) else { return }
            values.append(PhotoValue(label: label, text: trimmed, isSensitive: sensitive))
        }

        for code in codes { addCode(code, add) }
        for row in rows { addRow(row, whole: whole, add) }

        // 이름표까지 적힌 같은 줄("비밀번호: abcd")도 다시 내놓지 않는다.
        let taken = values.flatMap { [squeezed($0.text), squeezed($0.label + $0.text)] }
        var others: [PhotoValue] = []
        for line in safe {
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard text.count >= 2, !taken.contains(squeezed(text)), !others.contains(where: { $0.text == text }) else { continue }
            let suggestion = ShortcutSuggester.suggest(for: text)
            others.append(PhotoValue(label: suggestion.title, text: text, isSensitive: suggestion.isSensitive))
        }
        // 티켓을 먼저 본다. 예매 화면의 "선물하기" 단추가 쿠폰을 뜻하는 말로 읽힌다.
        let ticket = TicketPhotoParser.parse(safe, codes: codes, now: now, calendar: calendar)
        return PhotoFindings(ticket: ticket,
                             coupon: ticket == nil ? coupon(lines: safe, whole: whole, codes: codes, now: now, calendar: calendar) : nil,
                             values: values, otherLines: others)
    }

    // MARK: - 기프티콘

    /// 쿠폰을 뜻하는 말이 있고 번호도 읽혔을 때만 쿠폰이다. 물건 포장의 바코드와 유통기한을 쿠폰이라 하지 않는다.
    private static func coupon(lines: [CardPhotoLine], whole: String, codes: [PhotoCode],
                               now: Date, calendar: Calendar) -> CouponScan? {
        guard ImageDateFinder.isCoupon(whole) else { return nil }
        let printed = first(#"(?i)(?:쿠폰|교환권|상품권|바코드|핀|pin|coupon|voucher|promo)\s*(?:번호|코드|number|code|no\.?)\s*[:：]?\s*([A-Z0-9][A-Z0-9 \-]{4,24}[A-Z0-9])"#, whole, 1)
            ?? first(#"(?<![\d\-])\d{4}(?:[ \-]?\d{4}){2,3}(?![\d\-])"#, whole, 0)
        let barcode = codes.first { !$0.isQR }?.payload ?? codes.first { matches(#"^[A-Za-z0-9\-]{6,30}$"#, $0.payload) }?.payload
        // 바코드가 있으면 그것이 맞다. 글자 인식은 틀릴 수 있다.
        guard let code = barcode ?? printed.map({ $0.replacingOccurrences(of: " ", with: "") }) else { return nil }
        return CouponScan(code: code, name: couponName(lines),
                          expiry: ImageDateFinder.find(in: whole, now: now, calendar: calendar)?.date)
    }

    /// 상품 이름. 이름표가 있으면 그것, 없으면 안내 문구가 아닌 줄 가운데 **가장 큰 글자**다.
    private static func couponName(_ lines: [CardPhotoLine]) -> String {
        for line in lines {
            if let name = first(#"^\s*(?:상품명|상품|product|item)\s*[:：]\s*(\S.{1,30})$"#, line.text, 1) { return name }
        }
        let noise = #"(?i)\d{4,}|\d\s*[./년월]\s*\d|유효|기간|기한|까지|번호|교환처|사용처|고객|센터|문의|바코드|선물하기|kakao|www|http|쿠폰|교환권|상품권|기프티|coupon|voucher|valid|expir"#
        let candidates = lines.filter { line in
            let text = line.text.trimmingCharacters(in: .whitespaces)
            return (2...30).contains(text.count) && text.contains(where: \.isLetter) && !matches(noise, text)
        }
        // 크기가 같으면 위의 것. 5% 안쪽 차이는 같은 크기로 본다.
        guard let tallest = candidates.map(\.height).max() else { return "" }
        return candidates.first { $0.height >= tallest * 0.95 }?.text.trimmingCharacters(in: .whitespaces) ?? ""
    }

    // MARK: - 바코드 · QR

    private static func addCode(_ code: PhotoCode, _ add: (String, String, Bool) -> Void) {
        if let wifi = wifi(code.payload) {
            add(wifi.name.isEmpty ? passwordLabel : wifi.name, wifi.password, true)
            return
        }
        let suggestion = ShortcutSuggester.suggest(for: code.payload)
        let label = suggestion.kind == .text || suggestion.kind == .datedText
            ? (code.isQR ? "QR" : NSLocalizedString("바코드", comment: "Label for a value read from a barcode in a photo"))
            : suggestion.title
        add(label, suggestion.kind == .url ? suggestion.value : code.payload, suggestion.isSensitive)
    }

    /// 와이파이 QR(`WIFI:T:WPA;S:이름;P:비밀번호;;`). 비밀번호가 없는 공개 와이파이는 nil.
    static func wifi(_ payload: String) -> (name: String, password: String)? {
        guard payload.uppercased().hasPrefix("WIFI:") else { return nil }
        var fields: [Character: String] = [:]
        var part = "", escaped = false
        func close() {
            if part.count >= 2, part.dropFirst().first == ":", let key = part.uppercased().first {
                fields[key] = String(part.dropFirst(2))
            }
            part = ""
        }
        for character in payload.dropFirst(5) {
            // 이름 · 비밀번호에 든 `;` 와 `:` 는 앞에 `\` 가 붙어 온다.
            if escaped { part.append(character); escaped = false }
            else if character == "\\" { escaped = true }
            else if character == ";" { close() }
            else { part.append(character) }
        }
        close()
        guard let password = fields["P"], !password.isEmpty else { return nil }
        return (fields["S"] ?? "", password)
    }

    // MARK: - 적힌 글

    private static var passwordLabel: String { NSLocalizedString("비밀번호", comment: "Password") }

    /// 한 줄에서 찾는 값. 구체적인 모양부터 보고, 한 줄에서 하나만 고른다(메일 · 링크는 여럿일 수 있다).
    private static func addRow(_ row: String, whole: String, _ add: (String, String, Bool) -> Void) {
        if let password = first(#"(?i)(?:비밀번호|비번|패스워드|password|passwd|\bpw)\s*[:：]?\s*([\x21-\x7E]{4,63})\s*$"#, row, 1) {
            add(passwordLabel, password, true)
            return
        }
        for link in all(#"(?i)https?://[^\s]+"#, row) {
            let suggestion = ShortcutSuggester.suggest(for: link)
            add(suggestion.title, suggestion.value, false)
        }
        for mail in all(#"[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}"#, row) {
            add(NSLocalizedString("이메일", comment: "Email"), mail, false)
        }
        // 전화번호를 계좌보다 먼저 본다. 010 으로 시작하는 열한 자리는 계좌가 아니다.
        let phones = all(#"(?<![\d\-])(?:01[016789][ .\-]?\d{3,4}[ .\-]?\d{4}|0(?:2|[3-6]\d)[ .)\-]{1,2}\d{3,4}[ .\-]\d{4}|1[5-9]\d{2}-\d{4}|\+\d{1,3}[ \-]?\d[\d \-]{7,14}\d)(?![\d\-])"#, row)
        for phone in phones { add(NSLocalizedString("전화번호", comment: "Phone Number"), phone, false) }
        guard phones.isEmpty else { return }
        if let account = account(row, whole: whole) {
            add(account.label, account.text, true)
            return
        }
        // 예약번호 · 송장번호 · 회원번호 · 등록번호처럼 이름표가 붙은 번호. 이름표가 곧 이름이다.
        if let regex = try? NSRegularExpression(pattern: #"([가-힣A-Za-z]{0,12}\s?(?:번호|코드|(?i:number|code|no\.)))\s*[:：]?\s*([A-Z0-9][A-Z0-9\-]{4,23})(?![A-Za-z0-9])"#),
           let match = regex.firstMatch(in: row, range: NSRange(row.startIndex..., in: row)),
           let label = Range(match.range(at: 1), in: row), let value = Range(match.range(at: 2), in: row),
           row[value].contains(where: \.isNumber) {
            let sensitive = matches(#"(?i)여권|면허|카드|보험|passport|licen[cs]e|card|insurance"#, String(row[label]))
            add(row[label].trimmingCharacters(in: .whitespaces), String(row[value]), sensitive)
            return
        }
        let suggestion = ShortcutSuggester.suggest(for: row)
        if suggestion.kind == .address || suggestion.kind == .iban || suggestion.kind == .creditCard {
            add(suggestion.title, suggestion.value, suggestion.isSensitive)
        }
    }

    /// 계좌번호. 은행이나 계좌를 말하는 사진에서만 본다. "은행 번호 예금주" 한 줄로 만든다.
    private static func account(_ row: String, whole: String) -> (label: String, text: String)? {
        guard matches(#"(?i)은행|뱅크|금고|계좌|예금주|\baccount\b"#, whole),
              let number = all(#"(?<![\d\-])\d[\d\-]{8,18}\d(?![\d\-])"#, row).first(where: { hit in
                  (10...14).contains(hit.filter(\.isNumber).count) && !matches(#"^20\d{2}-\d{2}-\d{2}"#, hit)
              }),
              // 이름표가 다른 번호라고 말하면(사업자등록번호 · 주문번호) 계좌가 아니다.
              !matches(#"(?:등록|주문|승인|송장|예약|회원|고객)\s?번호"#, row) else { return nil }
        // "우리" · "하나" 는 흔한 말이다. 뒤에 은행이 붙었을 때만 은행 이름으로 본다.
        let bank = ShortcutSuggester.bankNames.first { name in
            let isWhole = ["뱅크", "금고", "우체국"].contains { name.hasSuffix($0) }
            return whole.localizedCaseInsensitiveContains(isWhole ? name : name + "은행")
        }
        let holder = first(#"예금주\s*(?:명)?\s*[:：]?\s*([가-힣]{2,5})"#, whole, 1)
            ?? first(#"(?<![가-힣])([가-힣]{2,4})\s?님"#, whole, 1)
        let name = NSLocalizedString("계좌번호", comment: "Account Number")
        return (bank.map { "\($0) \(name)" } ?? name,
                [bank, number, holder].compactMap { $0 }.joined(separator: " "))
    }

    // MARK: - 거들기

    /// 번호 앞의 글자 하나를 빠뜨리고 읽었으면 되살린다("2701234567" → "T2701234567").
    ///
    /// 글자 인식의 첫째 답이 번호 머리의 글자를 빠뜨리고 둘째 · 셋째 답에는 있는 일이 있다(2027-01 실측).
    /// 나머지가 똑같고 여섯 자리 넘는 숫자 바로 앞에 대문자 하나만 더 있을 때만 그쪽을 쓴다.
    /// 숫자나 세로줄과 헷갈리는 I · L · O 는 잘못 더해진 것일 수 있어 믿지 않는다.
    static func restoringDroppedLetter(_ best: String, others: [String]) -> String {
        others.first { other in
            guard other.count == best.count + 1,
                  let hit = other.range(of: #"(?<![A-Za-z0-9])[A-HJKMNP-Z](?=\d{6})"#, options: .regularExpression) else { return false }
            return other.replacingCharacters(in: hit, with: "") == best
        } ?? best
    }

    /// 높이가 같은 토막을 한 줄로 잇는다. 표에서는 이름표와 값이 따로 읽힌다("송장번호"   "1234").
    static func joinedRows(_ lines: [CardPhotoLine]) -> [String] {
        var rows: [[CardPhotoLine]] = []
        for line in lines {
            if let last = rows.last?.first, abs(last.y - line.y) < 0.012 {
                rows[rows.count - 1].append(line)
            } else {
                rows.append([line])
            }
        }
        return rows.map { $0.sorted { $0.x < $1.x }.map(\.text).joined(separator: " ") }
    }

    private static func hasResidentNumber(_ text: String) -> Bool {
        matches(#"(?<!\d)\d{2}(?:0[1-9]|1[0-2])(?:0[1-9]|[12]\d|3[01])\s*-\s*[1-8*]"#, text)
    }

    private static func squeezed(_ text: String) -> String {
        text.filter { !$0.isWhitespace && !"-:：".contains($0) }.lowercased()
    }

    private static func matches(_ pattern: String, _ text: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    private static func all(_ pattern: String, _ text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
            .compactMap { Range($0.range, in: text).map { String(text[$0]) } }
    }

    private static func first(_ pattern: String, _ text: String, _ group: Int) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .anchorsMatchLines),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: group), in: text) else { return nil }
        return String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
