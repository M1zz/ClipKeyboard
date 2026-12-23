//
//  CardDetails.swift
//  ClipKeyboard / ClipKeyboardExtension / ClipKeyboardShareExtension
//
//  카드번호와 함께 넣는 값 셋: 유효기간 · CVC · 비밀번호 앞 2자리.
//
//  따로 칸을 만들지 않고 **스택의 이어지는 단계**로 저장한다. 키보드는 이미 한 키를 누를 때마다
//  다음 단계를 넣으므로(카드번호 → 유효기간 → CVC → 앞 2자리), 결제 화면의 칸 순서와 그대로 맞는다.
//  고칠 때는 단계의 모양(MM/YY · 숫자 두 자리)으로 다시 알아본다. 이름을 데이터에 굳히지 않는다.
//
//  ⚠️ CVC 는 **넣고 싶은 사람만** 넣는 칸이다. 넣으면 잠금과 "이 기기에만 두기" 를 켠 채로 시작한다
//     (2026-12 사용자 결정: 서버가 없는 앱이 값을 나눠 두라고 하면 불편하기만 하다).
//     비밀번호 전체는 받지 않는다.
//

import Foundation

enum CardDetails {
    private static func digits(_ raw: String) -> String { raw.filter { $0.isASCII && $0.isNumber } }
    private static func isDigits(_ text: some StringProtocol) -> Bool {
        !text.isEmpty && text.allSatisfy { $0.isASCII && $0.isNumber }
    }

    /// 숫자만 남겨 MM/YY 로. 구분자는 다음 글자가 있을 때만 넣는다(지울 수 있게, `ValueFormat.format` 과 같다).
    static func formatExpiry(_ raw: String) -> String {
        let digits = String(digits(raw).prefix(4))
        guard digits.count > 2 else { return digits }
        return digits.prefix(2) + "/" + digits.dropFirst(2)
    }

    static func formatCVC(_ raw: String) -> String { String(digits(raw).prefix(4)) }

    static func formatPinPrefix(_ raw: String) -> String { String(digits(raw).prefix(2)) }

    /// 카드번호를 네 자리씩 끊는다. 열다섯 자리(아멕스)는 카드에 적힌 대로 4-6-5.
    static func formatNumber(_ raw: String) -> String {
        let digits = Array(digits(raw).prefix(19))
        let breaks: Set<Int> = digits.count == 15 ? [4, 10] : [4, 8, 12, 16]
        return digits.enumerated().map { breaks.contains($0.offset) ? "-\($0.element)" : String($0.element) }.joined()
    }

    static func isNumber(_ text: String) -> Bool { (13...19).contains(digits(text).count) }

    /// 01~12 월 + 두 자리 해.
    static func isExpiry(_ text: String) -> Bool {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0].count == 2, parts[1].count == 2,
              parts.allSatisfy({ isDigits($0) }), let month = Int(parts[0]) else { return false }
        return (1...12).contains(month)
    }

    /// 세 자리, 아멕스는 네 자리.
    static func isCVC(_ text: String) -> Bool { (3...4).contains(text.count) && isDigits(text) }

    static func isPinPrefix(_ text: String) -> Bool { text.count == 2 && isDigits(text) }

    /// 저장할 단계들. 다 적은 것만 담는다(적다 만 "12/" 는 담지 않는다). 결제 화면의 칸 순서다.
    static func steps(expiry: String, cvc: String = "", pinPrefix: String) -> [String] {
        (isExpiry(expiry) ? [expiry] : []) + (isCVC(cvc) ? [cvc] : []) + (isPinPrefix(pinPrefix) ? [pinPrefix] : [])
    }

    /// 이어지는 단계에서 유효기간 · CVC · 앞 2자리를 골라낸다. 나머지 단계는 순서 그대로 남는다.
    ///
    /// ⚠️ CVC 는 **유효기간 바로 다음**에 있을 때만 알아본다. 서너 자리 숫자는 흔해서(동 · 호수, 사번),
    ///    자리를 안 보면 사람이 직접 더한 단계를 CVC 로 옮겨 순서를 바꾼다.
    static func split(_ steps: [String]) -> (expiry: String?, cvc: String?, pinPrefix: String?, rest: [String]) {
        var expiry: String?, cvc: String?, pinPrefix: String?
        var rest: [String] = []
        var followsExpiry = false
        for step in steps {
            let text = step.trimmingCharacters(in: .whitespacesAndNewlines)
            let afterExpiry = followsExpiry
            followsExpiry = false
            if expiry == nil, isExpiry(text) {
                expiry = text
                followsExpiry = true
            } else if afterExpiry, isCVC(text) {
                cvc = text
            } else if pinPrefix == nil, isPinPrefix(text) {
                pinPrefix = text
            } else {
                rest.append(step)
            }
        }
        return (expiry, cvc, pinPrefix, rest)
    }
}
