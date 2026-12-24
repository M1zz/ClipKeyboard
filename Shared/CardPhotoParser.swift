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
}

enum CardPhotoParser {

    static func parse(_ lines: [CardPhotoLine]) -> CardPhotoScan? {
        let ordered = lines.sorted { $0.y < $1.y }
        // 세로 카드를 먼저 본다. 마지막 네 자리 옆에 회원번호가 붙어 한 줄로 읽히면, 그 줄만으로도
        // 열여섯 자리가 되어 우연히(열에 하나꼴) 검사 숫자가 맞을 수 있다.
        guard let digits = groupedNumber(ordered) ?? singleLineNumber(ordered) else { return nil }
        let dates = expiryAndCVC(ordered)
        return CardPhotoScan(number: CardDetails.formatNumber(digits),
                             expiry: dates.expiry, cvc: dates.cvc, name: cardName(ordered))
    }

    // MARK: - 번호

    /// 한 줄에 다 적힌 번호.
    private static func singleLineNumber(_ lines: [CardPhotoLine]) -> String? {
        for line in lines {
            for pattern in [#"(?<!\d)\d{4}([ \-]?\d{4}){3}([ \-]?\d{1,3})?(?!\d)"#, #"(?<!\d)\d{4}[ \-]?\d{6}[ \-]?\d{4,5}(?!\d)"#] {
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
    private static func groupedNumber(_ lines: [CardPhotoLine]) -> String? {
        let heads = lines.compactMap { line in
            matches(#"^\s*(\d{4})(?!\d)"#, line.text).first.map { (digits: $0[1], line: line) }
        }
        guard heads.count >= 4 else { return nil }
        for head in heads {
            let column = heads.filter { abs($0.line.x - head.line.x) < 0.05 }
            if let hit = fourInARow(column.map { ($0.digits, $0.line.y) }) { return hit }
            let row = heads.filter { abs($0.line.y - head.line.y) < 0.03 }.sorted { $0.line.x < $1.line.x }
            if let hit = fourInARow(row.map { ($0.digits, $0.line.x) }) { return hit }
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
    private static func expiryAndCVC(_ lines: [CardPhotoLine]) -> (expiry: String, cvc: String) {
        var expiry = "", latest = 0, besideExpiry = "", labeled = ""
        var alone: [String] = []
        for line in lines {
            for hit in matches(#"(?<![\d/])(0[1-9]|1[0-2])\s*/\s*(20\d{2}|\d{2})(?:(?![\d/])(?:\s+(\d{3,4})(?!\d))?|(\d{3})(?!\d))"#, line.text) {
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
               let hit = matches(#"(?i)(?:\b(?:CVC|CVV|CID)2?|보안\s?코드)\D{0,3}(\d{3,4})(?!\d)"#, line.text).first {
                labeled = hit[1]
            }
            if let hit = matches(#"^\s*(\d{3})\s*$"#, line.text).first { alone.append(hit[1]) }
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
