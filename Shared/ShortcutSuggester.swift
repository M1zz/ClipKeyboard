//
//  ShortcutSuggester.swift
//  ClipKeyboard / ClipKeyboardExtension / ClipKeyboardShareExtension / ClipKeyboardActionExtension
//
//  복사하거나 공유한 글을 보고 **단축어로 쓰기 좋은 모습**을 제안한다 - 순수 함수.
//
//  하는 일
//  - 이름: 글의 모양에서 고른다(이메일은 도메인, 링크는 사이트, 계좌는 은행 이름을 붙인다).
//  - 값: 쓸 때 걸리적거리는 것을 걷는다(앞뒤 공백 · `mailto:` · `tel:` · 링크의 추적 꼬리표).
//  - 빈칸: 오늘 날짜가 든 글이면 그 자리를 `{날짜}` 로 바꿔, 내일 써도 맞는 글이 되게 한다.
//
//  ⚠️ 공유 · 동작 확장은 메인 앱의 `ClipboardClassificationService` 를 못 쓴다(타겟이 다르다).
//     그래서 여기는 Foundation 만 쓰고, 앱 · 키보드 · 공유 확장 · 동작 확장이 **같은 파일**을 컴파일한다.
//     앱에서는 분류기가 더 많은 종류를 안다. 여기가 `.text` 라고 답하면 앱은 분류기의 이름을 쓴다
//     (`ClipKeyboardListViewModel.clipboardSuggestion`).
//
//  ⚠️ 확신 없이 "계좌번호" 라 부르지 않는다. 숫자 10~14자리만으로는 주문번호와 구별이 안 된다
//     (1점 리뷰 "Scam", `FreshClipboardPresentation` 머리말). 은행 이름이나 "계좌" 라는 말이
//     같이 있을 때만 계좌로 본다.
//

import Foundation

nonisolated struct ShortcutSuggestion: Equatable {

    enum Kind: String {
        case email, phone, url, bankAccount, creditCard, iban, address
        /// 아이디와 비밀번호. 한 키가 차례로 넣는다(`steps`).
        case login
        /// 이름 · 전화번호(· 이메일). 한 키가 차례로 넣는다.
        case contact
        /// 오늘 날짜가 든 글. 그 자리를 `{날짜}` 빈칸으로 바꿨다.
        case datedText
        case text
    }

    let kind: Kind
    /// 제안하는 이름.
    let title: String
    /// 다듬은 값. 저장할 때 이것을 쓴다.
    let value: String
    /// 저장할 분류. 종류를 아는 것은 그 이름(`ClipboardItemType.rawValue`), 모르면 "기본".
    let category: String
    /// 새어 나가면 돈이나 신원이 걸리는가.
    let isSensitive: Bool
    /// 차례로 넣을 값들(스택). 로그인이면 [아이디, 비밀번호], 카드 묶음이면 [번호, 유효기간, CVC],
    /// 연락처면 [이름, 전화번호, 이메일]. 한 값짜리 모양은 비어 있다.
    var steps: [String] = []
}

nonisolated enum ShortcutSuggester {

    /// 이름으로 쓰는 첫 줄의 최대 길이.
    static let titleLimit = 20

    static func suggest(for raw: String, now: Date = Date(), calendar: Calendar = .current) -> ShortcutSuggestion {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // 구체적인 모양부터 본다. 로그인은 여러 줄의 짜임이라 한 줄짜리 모양보다 먼저 본다.
        if let hit = login(text) { return hit }
        if let hit = cardSet(text) { return hit }
        if let hit = contact(text) { return hit }
        if let hit = email(text) { return hit }
        if let hit = url(text) { return hit }
        if let hit = iban(text) { return hit }
        if let hit = creditCard(text) { return hit }
        if let hit = bankAccount(text) { return hit }
        if let hit = phone(text) { return hit }
        if let hit = address(text) { return hit }
        if let hit = datedText(text, now: now, calendar: calendar) { return hit }
        return ShortcutSuggestion(kind: .text, title: firstLineTitle(text), value: text,
                                  category: "기본", isSensitive: false)
    }

    // MARK: - 종류별

    /// 아이디 · 비밀번호로 읽는 머리말. 뒤에 `:` · `=` 나 빈칸이 와야 한다("idaho" 는 아니다).
    private static let idLabel = #"^(아이디|계정|id|user ?name|user|login|이메일|e-?mail)\s*([:：=]\s*|\s+)(\S.*)$"#
    private static let passwordLabel = #"^(비밀번호|비번|패스워드|암호|pw|pwd|pass ?word|pass)\s*([:：=]\s*|\s+)(\S.*)$"#

    /// 로그인 정보. 둘 중 하나면 알아본다.
    /// - 머리말이 붙은 줄: `아이디: leeo` / `PW: abc123` (순서는 상관없다)
    /// - 머리말 없이 두 줄: 첫 줄이 이메일이거나 영문이 든 아이디, 둘째 줄이 빈칸 없는 비밀번호
    ///   (글자와 숫자가 섞였다). "홍길동 / 010-1234-5678" 같은 두 줄을 로그인으로 오해하지 않으려는 문턱이다.
    /// 그 위에 짧은 한 줄이 더 있으면 서비스 이름으로 보고 키 이름으로 쓴다.
    private static func login(_ text: String) -> ShortcutSuggestion? {
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard (2...3).contains(lines.count) else { return nil }

        func labeled(_ pattern: String, _ line: String) -> String? {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
                  let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
                  let range = Range(match.range(at: 3), in: line) else { return nil }
            return String(line[range]).trimmingCharacters(in: .whitespaces)
        }

        var id: String?, password: String?, rest: [String] = []
        for line in lines {
            if id == nil, let value = labeled(idLabel, line) { id = value }
            else if password == nil, let value = labeled(passwordLabel, line) { password = value }
            else { rest.append(line) }
        }
        var service: String?
        if let id, let password, rest.count <= 1 {
            service = rest.first
            return makeLogin(text, service: service, id: id, password: password)
        }

        // 머리말 없는 두 줄
        let pair = Array(lines.suffix(2))
        service = lines.count == 3 ? lines[0] : nil
        let candidateID = pair[0], candidatePassword = pair[1]
        let isEmail = matches(#"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#, candidateID)
        let idLooksLikeID = isEmail || matches(#"^[A-Za-z0-9._\-]{3,40}$"#, candidateID) && candidateID.contains(where: \.isLetter)
        // 비밀번호는 자판에 있는 영문 · 숫자 · 기호뿐이다. "a@b.com / 안녕하세요" 는 로그인이 아니다.
        let passwordLooksSecret = matches(#"^[\x21-\x7E]{4,64}$"#, candidatePassword)
            && !candidatePassword.contains("://")
            && (isEmail || candidatePassword.contains(where: \.isLetter) && candidatePassword.contains(where: \.isNumber))
        guard idLooksLikeID, passwordLooksSecret else { return nil }
        if let name = service, name.count > titleLimit { return nil }
        return makeLogin(text, service: service, id: candidateID, password: candidatePassword)
    }

    /// ⚠️ `value` 는 받은 글 **그대로** 둔다. 한 번 눌러 저장 · 공유 확장은 `value` 하나만 저장하므로,
    ///    아이디만 넣어 두면 비밀번호가 말없이 사라진다. 나눠 쓰는 곳(새 단축어 · 일괄 추가)은 `steps` 를 본다.
    /// 줄 머리의 이름표(`카드번호:` · `CVC` · `이름:` …)를 뗀 값.
    private static func strippedLabel(_ line: String, _ labels: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: "^(\(labels))\\s*([:：=]\\s*|\\s+)(\\S.*)$", options: .caseInsensitive),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
              let range = Range(match.range(at: 3), in: line) else { return nil }
        return String(line[range]).trimmingCharacters(in: .whitespaces)
    }

    /// 카드 묶음: 카드번호 + 유효기간(+ CVC). 결제 칸을 차례로 채운다.
    /// 번호 한 줄뿐이면 아래 `creditCard` 가 본다. 그 위 짧은 한 줄은 카드 이름(키 이름)이다.
    private static func cardSet(_ text: String) -> ShortcutSuggestion? {
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard (2...4).contains(lines.count) else { return nil }
        var number: String?, expiry: String?, cvc: String?, rest: [String] = []
        for line in lines {
            let bare = strippedLabel(line, "카드번호|카드|card ?number|card|번호|no\\.?") ?? line
            if number == nil, matches(#"^[\d \-]+$"#, bare),
               (13...19).contains(bare.filter(\.isNumber).count), passesLuhn(bare.filter(\.isNumber)) {
                number = bare
            } else if expiry == nil,
                      let value = strippedLabel(line, "유효기간|만료|exp(iry|iration)?( date)?|valid( thru)?|mm/yy") ?? Optional(line),
                      matches(#"^(0[1-9]|1[0-2])\s*/\s*(\d{2}|\d{4})$"#, value) {
                expiry = value
            } else if cvc == nil, let value = strippedLabel(line, "cvc2?|cvv2?|보안코드|security code"),
                      matches(#"^\d{3,4}$"#, value) {
                cvc = value
            } else {
                rest.append(line)
            }
        }
        // 이름표 없는 3~4자리 숫자 한 줄은 번호 · 기간이 있을 때만 CVC 로 본다.
        if cvc == nil, number != nil, expiry != nil, let index = rest.firstIndex(where: { matches(#"^\d{3,4}$"#, $0) }) {
            cvc = rest.remove(at: index)
        }
        guard let number, let expiry, rest.count <= 1 else { return nil }
        let name = NSLocalizedString("카드번호", comment: "Card Number")
        let title = rest.first.map(firstLineTitle) ?? name
        return ShortcutSuggestion(kind: .creditCard, title: title, value: text, category: "카드번호",
                                  isSensitive: true, steps: [number, expiry] + (cvc.map { [$0] } ?? []))
    }

    /// 연락처: 이름 한 줄 + 전화번호(+ 이메일). 이름은 숫자가 없는 짧은 줄이다.
    private static func contact(_ text: String) -> ShortcutSuggestion? {
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard (2...3).contains(lines.count) else { return nil }
        var name: String?, phoneNumber: String?, mail: String?
        for line in lines {
            let bare = strippedLabel(line, "이름|성명|name|전화번호|전화|휴대폰|핸드폰|연락처|phone|mobile|tel|이메일|메일|e-?mail") ?? line
            if phoneNumber == nil, let hit = phone(bare) {
                phoneNumber = hit.value
            } else if mail == nil, let hit = email(bare) {
                mail = hit.value
            } else if name == nil, (1...20).contains(bare.count), !bare.contains(where: \.isNumber),
                      !bare.contains("@"), !bare.contains("://") {
                name = bare
            } else {
                return nil
            }
        }
        guard let name, let phoneNumber else { return nil }
        return ShortcutSuggestion(kind: .contact, title: name, value: text, category: "기본",
                                  isSensitive: false, steps: [name, phoneNumber] + (mail.map { [$0] } ?? []))
    }

    private static func makeLogin(_ text: String, service: String?, id: String, password: String) -> ShortcutSuggestion {
        let title: String
        if let service, !service.isEmpty {
            title = firstLineTitle(service)
        } else if id.contains("@"), let domain = id.split(separator: "@").last {
            title = joined(NSLocalizedString("로그인", comment: "Suggested title for an ID and password shortcut"), siteName(String(domain)))
        } else {
            title = NSLocalizedString("로그인", comment: "Suggested title for an ID and password shortcut")
        }
        return ShortcutSuggestion(kind: .login, title: title, value: text, category: "기본",
                                  isSensitive: true, steps: [id, password])
    }

    private static func email(_ text: String) -> ShortcutSuggestion? {
        var value = text
        if value.lowercased().hasPrefix("mailto:") { value = String(value.dropFirst(7)) }
        guard matches(#"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#, value) else { return nil }
        let domain = value.split(separator: "@").last.map(String.init)?.lowercased() ?? ""
        let name = NSLocalizedString("이메일", comment: "Email")
        return ShortcutSuggestion(kind: .email, title: joined(name, domain), value: value,
                                  category: "이메일", isSensitive: false)
    }

    /// 링크에 붙어 다니는 추적 꼬리표. 지워도 같은 곳으로 간다.
    static let trackingParameters: Set<String> = [
        "fbclid", "gclid", "igshid", "igsh", "si", "mc_cid", "mc_eid", "ref_src", "ref_url", "spm", "share_id"
    ]

    private static func url(_ text: String) -> ShortcutSuggestion? {
        guard !text.contains(where: { $0.isWhitespace }),
              matches(#"^https?://[^\s]+$"#, text.lowercased()),
              var components = URLComponents(string: text),
              let host = components.host, !host.isEmpty else { return nil }
        if let items = components.queryItems {
            let kept = items.filter { item in
                let name = item.name.lowercased()
                return !name.hasPrefix("utm_") && !trackingParameters.contains(name)
            }
            if kept.count != items.count { components.queryItems = kept.isEmpty ? nil : kept }
        }
        let cleaned = components.string ?? text
        return ShortcutSuggestion(kind: .url, title: siteName(host), value: cleaned,
                                  category: "URL", isSensitive: false)
    }

    /// `www.` · `m.` 을 뗀 사이트 이름.
    static func siteName(_ host: String) -> String {
        var name = host.lowercased()
        for prefix in ["www.", "m.", "mobile."] where name.hasPrefix(prefix) {
            name = String(name.dropFirst(prefix.count))
        }
        return name
    }

    private static func iban(_ text: String) -> ShortcutSuggestion? {
        let compact = text.replacingOccurrences(of: " ", with: "").uppercased()
        guard matches(#"^[A-Z]{2}\d{2}[A-Z0-9]{10,30}$"#, compact) else { return nil }
        return ShortcutSuggestion(kind: .iban, title: "IBAN", value: text, category: "IBAN", isSensitive: true)
    }

    private static func creditCard(_ text: String) -> ShortcutSuggestion? {
        guard matches(#"^[\d \-]+$"#, text) else { return nil }
        let digits = text.filter(\.isNumber)
        guard (13...19).contains(digits.count), passesLuhn(digits) else { return nil }
        return ShortcutSuggestion(kind: .creditCard,
                                  title: NSLocalizedString("카드번호", comment: "Card Number"),
                                  value: text, category: "카드번호", isSensitive: true)
    }

    /// 글에 적힌 은행 이름. 이름 그대로 제목에 붙인다(글에서 온 말이라 번역하지 않는다).
    static let bankNames: [String] = [
        "카카오뱅크", "토스뱅크", "케이뱅크", "새마을금고", "우체국", "국민", "신한", "우리", "하나", "농협", "기업",
        "수협", "신협", "산업", "부산", "대구", "경남", "광주", "전북", "제주", "씨티", "SC제일", "KB", "NH", "IBK"
    ]

    private static func bankAccount(_ text: String) -> ShortcutSuggestion? {
        // 한두 줄짜리만. 긴 글 속의 숫자는 계좌라고 하지 않는다.
        guard text.count <= 60, text.components(separatedBy: .newlines).count <= 2,
              let numberRange = text.range(of: #"\d[\d\-]{8,18}\d"#, options: .regularExpression) else { return nil }
        let digits = text[numberRange].filter(\.isNumber)
        guard (10...14).contains(digits.count) else { return nil }
        let bank = bankNames.first { text.localizedCaseInsensitiveContains($0) }
        let saysAccount = text.contains("계좌") || text.localizedCaseInsensitiveContains("account")
        guard bank != nil || saysAccount else { return nil }
        let name = NSLocalizedString("계좌번호", comment: "Account Number")
        return ShortcutSuggestion(kind: .bankAccount, title: bank.map { "\($0) \(name)" } ?? name,
                                  value: text, category: "계좌번호", isSensitive: true)
    }

    private static func phone(_ text: String) -> ShortcutSuggestion? {
        var value = text
        if value.lowercased().hasPrefix("tel:") { value = String(value.dropFirst(4)) }
        guard matches(#"^\+?[\d\-\s().]{9,20}$"#, value) else { return nil }
        let digits = value.filter(\.isNumber)
        let isKoreanMobile = matches(#"^01[016789]\d{7,8}$"#, digits)
        let isKoreanLandline = matches(#"^0(2|[3-6]\d)\d{7,8}$"#, digits)
        let isInternational = value.hasPrefix("+") && (10...15).contains(digits.count)
        guard isKoreanMobile || isKoreanLandline || isInternational else { return nil }
        let name = NSLocalizedString("전화번호", comment: "Phone Number")
        // 휴대폰은 대개 내 것이다. 지역 번호는 가게 · 회사일 때가 많아 '내' 를 붙이지 않는다.
        let title = isKoreanMobile || isInternational
            ? String(format: NSLocalizedString("내 %@", comment: "Suggested memo title: My <type>"), name)
            : name
        return ShortcutSuggestion(kind: .phone, title: title, value: value,
                                  category: "전화번호", isSensitive: false)
    }

    /// 우편 주소로 보이는 글인가. 제안과 임시함 분류(`ClipboardClassificationService`)가 함께 쓴다.
    ///
    /// 시 · 도로 시작하는 한국 주소와 번지로 시작하는 영어 주소만 본다. 긴 글 속의 주소는 주소라고 하지 않는다.
    static func looksLikeAddress(_ text: String) -> Bool {
        guard text.count <= 120, text.components(separatedBy: .newlines).count <= 3 else { return false }
        let korean = #"((서울|부산|대구|인천|광주|대전|울산|경기|강원|충북|충남|전북|전남|경북|경남|제주)\s|(특별시|광역시|특별자치시|[가-힣]+도|[가-힣]+시)\s?)[가-힣]+(구|군|시)\s?[가-힣0-9]+(로|길|동|읍|면)\s?\d"#
        let english = #"\d+\s+[A-Za-z0-9 .]+\s(Street|St\.?|Avenue|Ave\.?|Road|Rd\.?|Boulevard|Blvd\.?|Drive|Dr\.?|Lane|Ln\.?|Parkway|Pkwy\.?)\b"#
        return matches(korean, text) || matches(english, text)
    }

    private static func address(_ text: String) -> ShortcutSuggestion? {
        guard looksLikeAddress(text) else { return nil }
        let name = NSLocalizedString("주소", comment: "Address")
        return ShortcutSuggestion(kind: .address,
                                  title: String(format: NSLocalizedString("내 %@", comment: "Suggested memo title: My <type>"), name),
                                  value: text, category: "주소", isSensitive: false)
    }

    /// 오늘 날짜가 든 글이면 그 자리를 `{날짜}` 로 바꾼다. 날짜만 있는 글은 건드리지 않는다.
    private static func datedText(_ text: String, now: Date, calendar: Calendar) -> ShortcutSuggestion? {
        let parts = calendar.dateComponents([.year, .month, .day], from: now)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        let mm = String(format: "%02d", month), dd = String(format: "%02d", day)
        // 긴 모양부터. 짧은 것이 먼저 걸리면 긴 것의 일부만 바뀐다.
        let spellings = [
            "\(year)년 \(month)월 \(day)일", "\(year)-\(mm)-\(dd)", "\(year).\(mm).\(dd)", "\(year)/\(mm)/\(dd)",
            "\(year). \(month). \(day).", "\(month)월 \(day)일"
        ]
        guard let found = spellings.first(where: { text.contains($0) }) else { return nil }
        let rest = text.replacingOccurrences(of: found, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        // 날짜 말고도 글이 있어야 틀이다.
        guard rest.count >= 5 else { return nil }
        let token = NSLocalizedString("{날짜}", comment: "Date token variable")
        let value = text.replacingOccurrences(of: found, with: token)
        return ShortcutSuggestion(kind: .datedText, title: firstLineTitle(rest), value: value,
                                  category: "기본", isSensitive: false)
    }

    // MARK: - 공유로 받은 것 합치기

    /// 받은 글과 링크를 값 하나로 합친다.
    ///
    /// ⚠️ 예전에는 한 변수에 차례로 덮어써서, 글과 링크를 같이 넘기는 앱에서는 **늦게 온 쪽만** 남았다
    ///    (콜백 순서는 정해져 있지 않다).
    /// - 글이 링크를 이미 담고 있으면 글.
    /// - 글이 짧은 한 줄이면 그건 페이지 제목이다. 값은 링크, 제목은 따로 돌려준다.
    /// - 그 밖에는 글 아래에 링크를 붙인다.
    static func combineShared(texts: [String], urls: [String]) -> (value: String, title: String?) {
        let text = texts.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }.joined(separator: "\n")
        let links = urls.filter { !$0.isEmpty && !text.contains($0) }
        guard !links.isEmpty else { return (text, nil) }
        let link = links.joined(separator: "\n")
        guard !text.isEmpty else { return (link, nil) }
        if !text.contains("\n") && text.count <= 80 { return (link, text) }
        return (text + "\n" + link, nil)
    }

    // MARK: - 거들기

    /// 첫 줄을 이름으로. 길면 자르고 말줄임표를 붙인다.
    static func firstLineTitle(_ text: String) -> String {
        let firstLine = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? ""
        guard !firstLine.isEmpty else {
            return NSLocalizedString("단축어", comment: "Default snippet title")
        }
        return firstLine.count <= titleLimit ? firstLine : String(firstLine.prefix(titleLimit - 1)) + "…"
    }

    private static func joined(_ name: String, _ detail: String) -> String {
        detail.isEmpty ? name : "\(name) · \(detail)"
    }

    private static func matches(_ pattern: String, _ text: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    static func passesLuhn(_ digits: String) -> Bool {
        var sum = 0
        for (index, character) in digits.reversed().enumerated() {
            guard var digit = character.wholeNumberValue else { return false }
            if index % 2 == 1 {
                digit *= 2
                if digit > 9 { digit -= 9 }
            }
            sum += digit
        }
        return sum > 0 && sum % 10 == 0
    }
}
