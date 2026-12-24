//
//  CardPhotoParser.swift
//  ClipKeyboard / ClipKeyboardShareExtension
//
//  사진에서 읽은 줄들을 보고 **카드 한 장**으로 알아본다. 순수 함수다(그림도 Vision 도 모른다).
//
//  ⚠️ 카드라고 말하려면 번호의 검사 숫자(Luhn)가 맞아야 한다. 아니면 nil 이고, 사진은 평소대로 그림 단축어가 된다.
//  ⚠️ 읽은 것은 **초안**이다. 저장 전에 사람이 확인하는 화면을 반드시 거친다(글자 인식은 틀릴 수 있다).
//

import Foundation

/// 사진에서 읽은 한 줄과 그 자리. 자리는 0~1, 왼쪽 위가 원점이다.
struct CardPhotoLine: Equatable {
    let text: String
    /// 줄이 시작하는 자리.
    let x: Double
    /// 줄의 세로 가운데.
    let y: Double
    /// 줄의 높이(글자 크기). 기프티콘의 상품 이름을 고를 때 본다.
    var height: Double = 0
}

struct CardPhotoScan: Equatable {
    var number: String
    var expiry = ""
    var cvc = ""
    /// 카드 이름. 못 찾으면 빈 글.
    var name = ""

    /// 유효기간과 CVC 까지 다 읽었다. 더 읽을 까닭이 없다.
    var isComplete: Bool { !expiry.isEmpty && !cvc.isEmpty }
}

enum CardPhotoParser {

    static func parse(_ lines: [CardPhotoLine]) -> CardPhotoScan? {
        let ordered = lines.sorted { $0.y < $1.y }
        // 세로 카드를 먼저 본다. 마지막 네 자리 옆에 회원번호가 붙어 한 줄로 읽히면, 그 줄만으로도
        // 열여섯 자리가 되어 우연히(열에 하나꼴) 검사 숫자가 맞을 수 있다.
        guard let digits = groupedNumber(ordered, glued: false) ?? singleLineNumber(ordered)
                ?? groupedNumber(ordered, glued: true) ?? twoLineNumber(ordered) else { return nil }
        let dates = expiryAndCVC(ordered, isAmex: digits.count == 15)
        return CardPhotoScan(number: CardDetails.formatNumber(digits),
                             expiry: dates.expiry, cvc: dates.cvc, name: cardName(ordered))
    }

    /// 여러 번 읽은 것을 한 장으로 모은다. 번호는 처음 맞은 것을, 빈 칸은 다른 번에서 읽은 것으로 채운다.
    /// 번호를 못 찾은 번도 유효기간과 CVC 는 제대로 읽었을 수 있다.
    static func parse(passes: [[CardPhotoLine]]) -> CardPhotoScan? {
        guard var scan = passes.lazy.compactMap({ parse($0) }).first else { return nil }
        for lines in passes where !scan.isComplete {
            let other = expiryAndCVC(lines.sorted { $0.y < $1.y }, isAmex: scan.number.filter(\.isNumber).count == 15)
            if scan.expiry.isEmpty { scan.expiry = other.expiry }
            if scan.cvc.isEmpty { scan.cvc = other.cvc }
            if scan.name.isEmpty { scan.name = cardName(lines.sorted { $0.y < $1.y }) }
        }
        return scan
    }

    /// 번호는 못 맞췄지만 카드 같다(유효기간이 있거나 네 자리로 시작하는 줄이 둘 이상). 더 읽어 볼 만하다.
    static func looksLikeCard(_ lines: [CardPhotoLine]) -> Bool {
        !expiryAndCVC(lines).expiry.isEmpty
            || lines.filter { !matches(#"^\s*\d{4}(?!\d)"#, $0.text).isEmpty }.count >= 2
    }

    // MARK: - 번호

    /// 한 줄에 다 적힌 번호.
    private static func singleLineNumber(_ lines: [CardPhotoLine]) -> String? {
        for line in lines {
            // 열여섯 자리를 먼저 본다. 뒤에 이어진 날짜("… 1111 12/28")를 번호로 삼키지 않는다.
            for pattern in [#"(?<!\d)\d{4}([ \-]?\d{4}){3}(?!\d)"#, #"(?<!\d)\d{4}([ \-]?\d{4}){3}[ \-]?\d{1,3}(?!\d)"#, #"(?<!\d)\d{4}[ \-]?\d{6}[ \-]?\d{4,5}(?!\d)"#] {
                if let hit = matches(pattern, line.text).first?[0] {
                    let digits = hit.filter(\.isNumber)
                    if ShortcutSuggester.passesLuhn(digits) { return digits }
                }
            }
        }
        return nil
    }

    /// 네 자리씩 나뉜 번호. 세로 카드는 네 줄(왼쪽 끝이 같다), 가로 카드는 네 토막(높이가 같다)이다.
    /// 줄 **머리**의 네 자리만 본다. 뒤에 붙은 다른 번호는 버린다.
    /// `glued` 면 옆 글자가 빈칸 없이 붙은 줄("1111" + 회원번호 · 유효기간)의 머리도 본다.
    private static func groupedNumber(_ lines: [CardPhotoLine], glued: Bool) -> String? {
        let pattern = glued ? #"^\s*(\d{4})"# : #"^\s*(\d{4})(?!\d)"#
        let heads = lines.compactMap { line in
            matches(pattern, line.text).first.map { (digits: $0[1], line: line) }
        }
        guard heads.count >= 4 else { return nil }
        for head in heads {
            let column = heads.filter { abs($0.line.x - head.line.x) < 0.05 }
            if let hit = fourInARow(column.map { ($0.digits, $0.line.y) }) { return hit }
            let row = heads.filter { abs($0.line.y - head.line.y) < 0.05 }.sorted { $0.line.x < $1.line.x }
            if let hit = fourInARow(row.map { ($0.digits, $0.line.x) }) { return hit }
        }
        return nil
    }

    /// 여덟 자리씩 두 줄로 나뉜 번호. 두 줄은 우연히 맞기 쉬워 유효기간까지 있을 때만 카드로 본다.
    private static func twoLineNumber(_ lines: [CardPhotoLine]) -> String? {
        let halves = lines.compactMap { line in
            matches(#"^\s*(\d{4})[ \-]?(\d{4})\s*$"#, line.text).first.map { (digits: $0[1] + $0[2], line: line) }
        }
        for (upper, lower) in zip(halves, halves.dropFirst())
        where abs(upper.line.x - lower.line.x) < 0.05 && lower.line.y - upper.line.y < 0.15 {
            let digits = upper.digits + lower.digits
            if ShortcutSuggester.passesLuhn(digits), !expiryAndCVC(lines).expiry.isEmpty { return digits }
        }
        return nil
    }

    /// 고르게 떨어져 있는 이웃 넷을 이어 검사 숫자가 맞는 것을 찾는다.
    private static func fourInARow(_ groups: [(digits: String, position: Double)]) -> String? {
        guard groups.count >= 4 else { return nil }
        for start in 0...(groups.count - 4) {
            let window = groups[start..<(start + 4)]
            let gaps = zip(window.dropFirst(), window).map { $0.position - $1.position }
            guard let small = gaps.min(), let large = gaps.max(), small > 0, large < small * 2 else { continue }
            let digits = window.map(\.digits).joined()
            if ShortcutSuggester.passesLuhn(digits) { return digits }
        }
        return nil
    }

    // MARK: - 유효기간 · CVC

    /// 유효기간은 여럿이면 가장 늦은 것이다("VALID FROM" 과 "THRU" 가 같이 적힌 카드가 있다).
    /// CVC 는 이름표가 붙은 것, 유효기간 바로 뒤에 붙은 것, 홀로 선 세 자리 순서로 본다.
    private static func expiryAndCVC(_ lines: [CardPhotoLine], isAmex: Bool = false) -> (expiry: String, cvc: String) {
        // 번호 네 자리에 유효기간이 붙어 읽힌 줄("111112/28")을 먼저 뗀다.
        let lines = lines.map { line in
            CardPhotoLine(text: line.text.replacingOccurrences(of: #"^(\s*\d{4})(?=(0[1-9]|1[0-2])\s*/)"#, with: "$1 ", options: .regularExpression),
                          x: line.x, y: line.y, height: line.height)
        }
        var expiry = "", latest = 0, besideExpiry = "", labeled = ""
        var alone: [String] = []
        for line in lines {
            for hit in matches(#"(?<![\d/])(0[1-9]|1[0-2])\s*/\s*(20\d{2}|\d{2})(?:(?![\d/])(?:[\s\-.,:|]+(\d{3,4})(?!\d))?|(\d{3})(?!\d))"#, line.text) {
                let year = String(hit[2].suffix(2))
                let order = (Int(year) ?? 0) * 12 + (Int(hit[1]) ?? 0)
                if order > latest {
                    latest = order
                    expiry = "\(hit[1])/\(year)"
                }
                // CVC 가 유효기간에 붙어 읽히기도 한다("12/28123").
                if besideExpiry.isEmpty { besideExpiry = hit[3].isEmpty ? hit[4] : hit[3] }
            }
            if labeled.isEmpty,
               let hit = matches(#"(?i)(?:\b(?:CVC|CVV|CID|CVE|CVO|CW)2?|SECURITY\s?CODE|보안\s?코드)\D{0,3}(\d{3,4})(?!\d)"#, line.text).first {
                labeled = hit[1]
            }
            // 아멕스의 보안 코드는 네 자리다.
            if let hit = matches(isAmex ? #"^\s*(\d{4})\s*$"# : #"^\s*(\d{3})\s*$"#, line.text).first { alone.append(hit[1]) }
        }
        // 줄표로 적은 유효기간("GOOD THRU 06-29"). 전화번호나 날짜와 헷갈려서 이름표가 있거나 홀로 선 줄만 본다.
        if expiry.isEmpty {
            for line in lines {
                guard let hit = matches(#"(?i)(?:^|thru|exp\w*|valid|date|유효\s?기간|만료일?)[^\d]{0,8}(0[1-9]|1[0-2])\s*[\-.]\s*(20\d{2}|\d{2})\s*(?:$|[^\d\-.\s])"#, line.text).first,
                      let year = Int(hit[2].suffix(2)), (24...45).contains(year) else { continue }
                expiry = "\(hit[1])/\(hit[2].suffix(2))"
                break
            }
        }
        // 빗금이 사라지거나 1 로 읽힌 것("1228 123" · "12128 123"). 뒤에 CVC 가 붙어 있고 연도가 그럴듯할 때만 믿는다.
        if expiry.isEmpty {
            for line in lines {
                guard let hit = matches(#"(?<!\d)(0[1-9]|1[0-2])[1lI|.\- ]?(\d{2})\s+(\d{3})\s*$"#, line.text).last,
                      let year = Int(hit[2]), (24...45).contains(year) else { continue }
                expiry = "\(hit[1])/\(hit[2])"
                besideExpiry = hit[3]
                break
            }
        }
        // 홀로 선 세 자리가 여럿이면 어느 것인지 모른다. 모르면 비워 둔다.
        let guess = alone.count == 1 ? alone[0] : ""
        return (expiry, [labeled, besideExpiry, guess].first { !$0.isEmpty } ?? "")
    }

    // MARK: - 이름

    /// 카드 이름으로 볼 첫 줄. "카드" 나 "card" 가 든 짧은 줄이고, 안내 문구는 아니다.
    private static func cardName(_ lines: [CardPhotoLine]) -> String {
        let line = lines.first { line in
            line.text.count <= 40
                && !matches(#"(?i)카드|\bcard\b"#, line.text).isEmpty
                && matches(#"(?i)\d{3,}|고객|분실|센터|서비스|www|service|customer|holder|member|valid"#, line.text).isEmpty
        }
        return line?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    /// 맞은 것마다 [전체, 묶음1, 묶음2 …]. 비어 있는 묶음은 빈 글이다.
    private static func matches(_ pattern: String, _ text: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { match in
            (0..<match.numberOfRanges).map { Range(match.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
        }
    }
}
