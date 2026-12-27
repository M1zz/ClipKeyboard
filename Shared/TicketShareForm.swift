//
//  TicketShareForm.swift
//  ClipKeyboard / ClipKeyboardShareExtension
//
//  사진에서 읽은 티켓을 저장하기 전에 확인하는 칸들. 글자 인식은 틀릴 수 있어 사진과 나란히 보고 고친다.
//

import SwiftUI

struct TicketShareForm: View {
    @Binding var ticket: TicketScan
    @Binding var keepsPhoto: Bool
    let image: UIImage
    let onNotTicket: () -> Void

    var body: some View {
        Section {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: 200)
                .cornerRadius(8)
                .accessibilityHidden(true)
            DatePicker(NSLocalizedString("날짜", comment: "Date token button"),
                       selection: $ticket.date,
                       displayedComponents: ticket.hasTime ? [.date, .hourAndMinute] : .date)
            field(NSLocalizedString("장소", comment: "Ticket field label: the venue, or the route for a train or flight"), text: $ticket.place)
            field(NSLocalizedString("좌석", comment: "Ticket field label: the seat"), text: $ticket.seat)
            field(NSLocalizedString("예매번호", comment: "Ticket field label: the booking number"), text: $ticket.code)
        } header: {
            Text(NSLocalizedString("사진과 같은지 확인해 주세요", comment: "Share sheet section header: check that the card details read from the photo match the photo"))
        } footer: {
            Text(NSLocalizedString("키보드에서 한 번 누르면 채운 칸이 모두 들어가요. 알림을 켜 두면 하루 전과 그날 아침에 알리고, 지나면 지울지 물어봐요.", comment: "Share sheet footer under the ticket fields: one tap on the keyboard key enters all the filled fields; with notifications on, reminders come the day before and that morning, and after the date the app asks whether to delete it"))
                .font(.body)
        }

        KeepPhotoSection(keepsPhoto: $keepsPhoto)

        Section {
            Button(NSLocalizedString("티켓이 아니에요", comment: "Share sheet button: this photo is not a ticket, go back to the plain photo screen"),
                   action: onNotTicket)
        }
    }

    private func field(_ label: String, text: Binding<String>) -> some View {
        LabeledContent(label) {
            TextField(label, text: text, axis: .vertical)
                .autocorrectionDisabled()
                .multilineTextAlignment(.trailing)
        }
    }
}
