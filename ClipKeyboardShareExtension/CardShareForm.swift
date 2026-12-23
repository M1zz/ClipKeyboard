//
//  CardShareForm.swift
//  ClipKeyboardShareExtension
//
//  사진에서 읽은 카드를 **저장하기 전에 확인하는** 칸들. 글자 인식은 틀릴 수 있어 사진과 나란히 보고 고친다.
//
//  ⚠️ 여기서 저장하는 것은 적힌 값뿐이다. 카드 사진은 어디에도 남기지 않는다.
//

import SwiftUI

/// 확인 화면에서 고치는 중인 카드.
struct CardShareDraft: Equatable {
    var number: String
    var expiry: String
    var cvc: String

    init(_ scan: CardPhotoScan) {
        number = scan.number
        expiry = scan.expiry
        cvc = scan.cvc
    }

    /// 유효기간과 CVC 는 비워도 된다. 적다 만 것은 저장할 수 없다(말없이 빠지지 않게).
    var canSave: Bool {
        CardDetails.isNumber(number)
            && (expiry.isEmpty || CardDetails.isExpiry(expiry))
            && (cvc.isEmpty || CardDetails.isCVC(cvc))
    }

    /// 키보드에서 차례로 들어갈 값. 번호뿐이면 스택이 아니다.
    var steps: [String] {
        let details = CardDetails.steps(expiry: expiry, cvc: cvc, pinPrefix: "")
        return details.isEmpty ? [] : [number] + details
    }
}

struct CardShareForm: View {
    @Binding var draft: CardShareDraft
    let image: UIImage
    let onUseAsPhoto: () -> Void

    var body: some View {
        Section {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: 200)
                .cornerRadius(8)
                .accessibilityHidden(true)
            field(NSLocalizedString("카드번호", comment: "Card Number"), text: $draft.number,
                  prompt: "0000-0000-0000-0000", format: CardDetails.formatNumber)
            field(NSLocalizedString("유효기간", comment: "Card expiry date field label"), text: $draft.expiry,
                  prompt: "MM/YY", format: CardDetails.formatExpiry)
            field(NSLocalizedString("CVC (선택)", comment: "Optional field label: the card's 3 or 4 digit security code. Keep CVC as is."),
                  text: $draft.cvc, prompt: "000", format: CardDetails.formatCVC)
        } header: {
            Text(NSLocalizedString("사진과 같은지 확인해 주세요", comment: "Share sheet section header: check that the card details read from the photo match the photo"))
        } footer: {
            Text(NSLocalizedString("키보드에서 누를 때마다 채운 칸이 차례로 들어가요. 카드 사진은 저장하지 않아요.", comment: "Share sheet footer under the card fields: each tap on the keyboard key enters the next filled field; the card photo itself is not saved"))
                .font(.body)
        }

        Section {
            Button(NSLocalizedString("카드가 아니에요. 사진으로 담기", comment: "Share sheet button: this is not a card, save the photo itself as an image snippet instead"),
                   action: onUseAsPhoto)
        }
    }

    private func field(_ label: String, text: Binding<String>, prompt: String,
                       format: @escaping (String) -> String) -> some View {
        LabeledContent(label) {
            TextField(label, text: text, prompt: Text(verbatim: prompt))
                .font(.body.monospacedDigit())
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .onChange(of: text.wrappedValue) { _, new in
                    let formatted = format(new)
                    if formatted != new { text.wrappedValue = formatted }
                }
        }
    }
}

/// 새면 곤란한 값을 어떻게 둘지. 켜진 채로 시작하고, 사람이 끌 수 있다.
struct ProtectionSection: View {
    @Binding var protection: SharedSnippetRecord.Protection
    /// 잠금을 쓸 수 있는가(Pro).
    let lockAvailable: Bool

    var body: some View {
        Section {
            if lockAvailable {
                Toggle(NSLocalizedString("Face ID로 보호", comment: "Face ID protection description"), isOn: $protection.locked)
            }
            Toggle(NSLocalizedString("이 기기에만 두기", comment: "Toggle on the snippet editor: keep this snippet only on this device, out of iCloud backup and sync"),
                   isOn: $protection.deviceOnly)
        } footer: {
            Text(NSLocalizedString("앱의 iCloud 백업과 다른 기기에 싣지 않아요", comment: "Toggle description: this snippet is left out of the app's iCloud backup and is not synced to the user's other devices"))
                .font(.body)
        }
    }
}
