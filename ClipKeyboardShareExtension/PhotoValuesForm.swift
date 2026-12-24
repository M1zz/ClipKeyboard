//
//  PhotoValuesForm.swift
//  ClipKeyboardShareExtension
//
//  사진에서 읽은 기프티콘을 확인하는 칸과, 그 밖의 사진에서 찾은 값을 고르는 칸.
//  고른 것만 저장한다. 아무것도 안 고르면 예전처럼 그림 단축어다.
//

import SwiftUI

/// 확인 화면에서 고치는 중인 기프티콘.
struct CouponShareForm: View {
    @Binding var coupon: CouponScan
    @Binding var keepsPhoto: Bool
    let image: UIImage
    let onNotCoupon: () -> Void

    var body: some View {
        Section {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: 200)
                .cornerRadius(8)
                .accessibilityHidden(true)
            LabeledContent(NSLocalizedString("쿠폰 번호", comment: "Share sheet field label: the number of a gift coupon read from a photo")) {
                TextField(NSLocalizedString("쿠폰 번호", comment: "Share sheet field label: the number of a gift coupon read from a photo"),
                          text: $coupon.code)
                    .font(.body.monospacedDigit())
                    .keyboardType(.asciiCapable)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .multilineTextAlignment(.trailing)
            }
            if let expiry = coupon.expiry {
                LabeledContent(NSLocalizedString("만료일", comment: "Share sheet label: the date a gift coupon expires")) {
                    Text(expiry, format: .dateTime.year().month().day())
                }
            }
        } header: {
            Text(NSLocalizedString("사진과 같은지 확인해 주세요", comment: "Share sheet section header: check that the card details read from the photo match the photo"))
        }

        KeepPhotoSection(keepsPhoto: $keepsPhoto, showsExpiryNote: coupon.expiry != nil)

        Section {
            Button(NSLocalizedString("쿠폰이 아니에요", comment: "Share sheet button: this photo is not a gift coupon, go back to the plain photo screen"),
                   action: onNotCoupon)
        }
    }
}

/// 찾은 값 가운데 담을 것을 고른다.
struct PhotoValuesSection: View {
    let findings: PhotoFindings
    /// 고른 값의 `id`.
    @Binding var picked: Set<String>
    @State private var showsOthers = false

    var body: some View {
        Section {
            ForEach(findings.values) { row($0, showsLabel: true) }
            if !findings.otherLines.isEmpty {
                // 알아본 값이 없으면 접어 둘 까닭이 없다.
                if findings.values.isEmpty {
                    ForEach(findings.otherLines) { row($0, showsLabel: false) }
                } else {
                    DisclosureGroup(NSLocalizedString("적힌 글 모두 보기", comment: "Share sheet: expand to see every line of text read from the photo"),
                                    isExpanded: $showsOthers) {
                        ForEach(findings.otherLines) { row($0, showsLabel: false) }
                    }
                }
            }
        } header: {
            Text(NSLocalizedString("사진에서 찾은 값", comment: "Share sheet section header: values such as phone numbers and links found in the shared photo"))
        } footer: {
            Text(NSLocalizedString("고른 값만 담아요. 여러 개를 고르면 키보드에서 누를 때마다 차례로 들어가요.", comment: "Share sheet footer: only the picked values are saved; when several are picked, each tap on the keyboard key enters the next one"))
                .font(.body)
        }
    }

    private func row(_ value: PhotoValue, showsLabel: Bool) -> some View {
        let isPicked = picked.contains(value.id)
        return Button {
            if isPicked { picked.remove(value.id) } else { picked.insert(value.id) }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    if showsLabel {
                        Text(value.label).foregroundColor(.secondary)
                    }
                    Text(value.text)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                }
                .font(.body)
                Spacer(minLength: 0)
                Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isPicked ? .accentColor : .secondary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isPicked ? [.isButton, .isSelected] : .isButton)
    }
}

/// 값과 함께 그림도 담을지.
struct KeepPhotoSection: View {
    @Binding var keepsPhoto: Bool
    /// 만료일을 읽었다. 그림을 담으면 앱이 그 날짜를 읽어 미리 알린다(`ImageDateReminderCenter`).
    var showsExpiryNote = false

    var body: some View {
        Section {
            Toggle(NSLocalizedString("그림도 함께 담기", comment: "Share sheet toggle: also save the photo itself together with the picked values"),
                   isOn: $keepsPhoto)
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text(NSLocalizedString("그림을 담으면 매장에서 바로 보여 줄 수 있어요. 그림은 잠기지 않아요.", comment: "Share sheet footer: keeping the photo lets the user show it at a store; the photo itself is not locked with Face ID"))
                if showsExpiryNote {
                    Text(NSLocalizedString("그림에 적힌 만료일을 앱이 읽어 미리 알려 줘요.", comment: "Share sheet footer: when the photo is kept, the app reads the expiry date on it and reminds the user beforehand"))
                }
            }
            .font(.body)
        }
    }
}
