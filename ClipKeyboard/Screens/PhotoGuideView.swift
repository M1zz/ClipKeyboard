//
//  PhotoGuideView.swift
//  ClipKeyboard
//
//  "이미지에서 단축어로" 가 무엇을 해 주는지 한 화면에. 설정 ▸ 단축어에서 온다.
//
//  사진을 읽는 길이 여럿(+ 메뉴 · 공유 · 한번에 정리)으로 흩어져 있고, 공유가 무엇을 알아보는지는
//  공유해 보기 전에 알 길이 없었다(2026-12 앱 주인 요청).
//
//  ⚠️ 여기 적는 것은 **지금 되는 것만**이다. 알아보는 종류를 더하거나 빼면
//     (`CardPhotoParser` · `TicketPhotoParser` · `PhotoValueFinder`) `PhotoGuide.kinds` 도 같이 고친다.
//

import SwiftUI
import LeeoKit

// MARK: - 적힌 것

/// 이 화면에 적는 것의 표. 화면과 시험이 같이 읽는다.
enum PhotoGuide {

    struct Item: Identifiable {
        /// 바꾸지 않는다. 시험이 이 값으로 찾는다.
        let id: String
        let systemImage: String
        let title: String
        let detail: String
        var needsPro = false
        /// 이 일을 더 깊이 하는 우리 앱. 줄 안에 한 줄로 선다.
        var more: More?
    }

    struct More {
        let title: String
        let url: String
    }

    /// 사진을 읽는 네 길.
    static var ways: [Item] {
        [
            .init(id: "camera", systemImage: AppSymbol.cameraViewfinder,
                  title: NSLocalizedString("사진 찍어서 만들기", comment: "Add menu: take a photo of some text (an account number, an address) and make a new shortcut from the text in it"),
                  detail: NSLocalizedString("단축어 목록의 + 안에 있어요. 찍은 사진에서 필요한 글자 위를 문지르면 그 부분만 담겨요.",
                                            comment: "Photo guide: where New Snippet from Photo is (under + in the snippet list) and what it does: swipe over the text you need and only that part is saved")),
            .init(id: "library", systemImage: AppSymbol.photoOnRectangleAngled,
                  title: NSLocalizedString("사진 골라서 만들기", comment: "Add menu: pick a photo or screenshot already in the photo library and make a new shortcut from the text in it"),
                  detail: NSLocalizedString("이미 찍어 둔 사진이나 스크린샷으로도 똑같이 만들어요.",
                                            comment: "Photo guide: the same works with a photo or screenshot you already have")),
            .init(id: "share", systemImage: AppSymbol.squareAndArrowUp,
                  title: NSLocalizedString("사진 앱에서 공유하기", comment: "Photo guide: way to start, share a photo from Apple's Photos app"),
                  detail: NSLocalizedString("사진 한 장을 공유하고 ClipKeyboard를 고르면 아래 값들을 알아서 찾아 줘요.",
                                            comment: "Photo guide: share one photo, pick ClipKeyboard, and it finds the values listed below by itself. Keep ClipKeyboard as is."),
                  needsPro: true),
            .init(id: "bulk", systemImage: AppSymbol.docOnClipboard,
                  title: NSLocalizedString("한번에 많은 단축어 정리하기", comment: "Menu: bulk import"),
                  detail: NSLocalizedString("역시 + 안에 있어요. 메모 스크린샷처럼 글이 많은 사진을 읽어 여러 단축어로 나눠 담아요.",
                                            comment: "Photo guide: bulk import, also under +; reads a photo with a lot of text, such as a notes screenshot, and splits it into several snippets")),
        ]
    }

    /// 사진에서 알아서 찾아 채우는 것. 공유한 사진도, 앱에서 고른 사진도 같다.
    static var kinds: [Item] {
        [
            .init(id: "card", systemImage: AppSymbol.creditcard,
                  title: NSLocalizedString("신용카드 · 체크카드", comment: "Photo guide: kind of photo, a credit or debit card"),
                  detail: NSLocalizedString("카드번호, 유효기간, CVC를 칸에 채워요. 키보드에서 누를 때마다 차례로 들어가요.",
                                            comment: "Photo guide: from a card photo we fill in number, expiry date and CVC; each tap on the keyboard key enters the next one")),
            .init(id: "coupon", systemImage: AppSymbol.giftcard,
                  title: NSLocalizedString("쿠폰 · 기프티콘", comment: "Photo guide: kind of photo, a coupon or mobile gift voucher"),
                  detail: NSLocalizedString("쿠폰 번호, 상품 이름, 만료일을 찾아요. 알림을 켜 두면 만료 3일 전과 하루 전에 알려요.",
                                            comment: "Photo guide: from a coupon photo we find the code, product name and expiry date; with notifications on, reminders come 3 days and 1 day before")),
            .init(id: "ticket", systemImage: AppSymbol.ticket,
                  title: NSLocalizedString("공연 · 기차 · 비행기 티켓", comment: "Photo guide: kind of photo, a ticket for a show, movie, game, train or flight"),
                  detail: NSLocalizedString("날짜, 장소, 좌석, 예매번호를 찾아요. 알림을 켜 두면 하루 전과 그날 아침에 알려요.",
                                            comment: "Photo guide: from a ticket photo we find date, venue or route, seat and booking number; with notifications on, reminders come the day before and that morning")),
            .init(id: "account", systemImage: AppSymbol.buildingColumns,
                  title: NSLocalizedString("통장", comment: "Photo guide: kind of photo, a bankbook or a slip with bank account details"),
                  detail: NSLocalizedString("은행, 계좌번호, 예금주를 한 줄로 담아요.",
                                            comment: "Photo guide: bank name, account number and account holder are saved as one line")),
            .init(id: "wifi", systemImage: AppSymbol.wifi,
                  title: NSLocalizedString("와이파이 안내", comment: "Photo guide: kind of photo, a Wi-Fi sign at a cafe or hotel"),
                  detail: NSLocalizedString("QR 코드에 든 비밀번호도, 글로 적힌 비밀번호도 찾아요.",
                                            comment: "Photo guide: finds the Wi-Fi password whether it is inside a QR code or written as text"),
                  more: .init(title: NSLocalizedString("와이파이에 바로 연결하고 QR 안내판까지 만들려면 마이파이",
                                                       comment: "Photo guide link under the Wi-Fi row, opens the App Store page of our other app: to connect to the Wi-Fi right away and make a QR sign, get MyFi. The app is called 마이파이 in Korean and MyFi in every other language"),
                              url: Constants.myFiAppStoreURL)),
            .init(id: "contact", systemImage: AppSymbol.personTextRectangle,
                  title: NSLocalizedString("명함", comment: "Photo guide: kind of photo, a business card"),
                  detail: NSLocalizedString("전화번호, 이메일, 링크, 주소를 찾아요.",
                                            comment: "Photo guide: finds phone number, email, link and address")),
            .init(id: "code", systemImage: AppSymbol.barcode,
                  title: NSLocalizedString("그 밖의 번호", comment: "Photo guide: any other numbers and codes"),
                  detail: NSLocalizedString("송장번호, 예약번호, 바코드, QR 코드를 찾아요.",
                                            comment: "Photo guide: finds tracking numbers, booking numbers, barcodes and QR codes")),
        ]
    }

    /// 믿고 쓰기 전에 알아야 할 것.
    static var notes: [Item] {
        [
            .init(id: "onDevice", systemImage: AppSymbol.lockShield,
                  title: NSLocalizedString("이 기기 안에서 읽어요", comment: "Photo guide note title: photos are read on this device"),
                  detail: NSLocalizedString("글자를 읽으려고 사진을 밖으로 보내지 않아요. 공유한 사진의 카드번호, 계좌번호, 비밀번호는 Face ID로 잠가 담을 수 있어요.",
                                            comment: "Photo guide note: the photo is not sent anywhere to read its text; card numbers, account numbers and passwords from a shared photo can be saved locked with Face ID")),
            .init(id: "residentNumber", systemImage: AppSymbol.eyeSlash,
                  title: NSLocalizedString("주민등록번호는 찾아 주지 않아요", comment: "Photo guide note title: Korean resident registration numbers are never offered for saving"),
                  detail: NSLocalizedString("공유한 사진에 있어도 고를 값으로 내놓지 않아요.",
                                            comment: "Photo guide note: even if the shared photo contains a resident registration number, it is not offered as a value to pick")),
            .init(id: "check", systemImage: AppSymbol.textViewfinder,
                  title: NSLocalizedString("한국어와 영어 글자를 읽어요", comment: "Photo guide note title: text recognition reads Korean and English"),
                  detail: NSLocalizedString("흐리거나 작은 글자는 틀리게 읽을 수 있어요. 담기 전에 한 번 확인해 주세요.",
                                            comment: "Photo guide note: blurry or small text can be misread, so check before saving")),
        ]
    }
}

// MARK: - 화면

struct PhotoGuideView: View {
    @Environment(\.appTheme) private var theme

    #if os(iOS)
    @State private var photoSource: PhotoTextSource?
    @State private var isRecognizing = false
    @State private var savedName: String?
    /// 사진에서 고른 글. 값이 서면 새 단축어 화면이 뜬다.
    @State private var picked: PickedText?

    private struct PickedText: Identifiable {
        let id = UUID()
        let text: String
    }
    #endif

    var body: some View {
        List {
            section(NSLocalizedString("시작하는 곳", comment: "Photo guide section: where to start"), PhotoGuide.ways)
            section(NSLocalizedString("Pro가 알아서 채워 주는 것", comment: "Photo guide section: what the Pro plan recognizes in a photo and fills in by itself, whether the photo was shared or picked in the app. Keep Pro as is"), PhotoGuide.kinds)
            section(NSLocalizedString("알아 두세요", comment: "Photo guide section: good to know"), PhotoGuide.notes)
        }
        .settingsCategoryChrome(title: NSLocalizedString("이미지에서 단축어로", comment: "Photo guide title and settings row: turning the text in an image into a snippet"))
        #if os(iOS)
        .safeAreaInset(edge: .bottom) { tryButton }
        .photoSnippetMaker(source: $photoSource, isRecognizing: $isRecognizing,
                           onText: { open($0) },
                           onSaved: { name in
                               // 여기서 알렸다. 목록으로 돌아가 또 알리지 않는다.
                               AppGroup.defaults?.removeObject(forKey: DefaultsKey.sharedShortcutPendingTitle)
                               savedName = name
                           })
        .alert(String(format: NSLocalizedString("'%@' 단축어로 저장했어요", comment: "Saved clipboard as memo toast"), savedName ?? ""),
               isPresented: Binding(get: { savedName != nil }, set: { if !$0 { savedName = nil } })) {
            Button(NSLocalizedString("확인", comment: "Confirm")) {}
        }
        .sheet(item: $picked) { picked in
            NavigationStack {
                MemoAdd(insertedKeyword: ClipKeyboardListViewModel.suggestedTitle(forText: picked.text),
                        insertedValue: picked.text, insertedCategory: "텍스트")
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(NSLocalizedString("취소", comment: "Cancel")) { self.picked = nil }
                        }
                    }
            }
        }
        #endif
    }

    private func section(_ title: String, _ items: [PhotoGuide.Item]) -> some View {
        Section {
            ForEach(items) { row($0) }
        } header: {
            Text(title).font(.body)
        }
    }

    private func row(_ item: PhotoGuide.Item) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(item.title)
                        .font(.body.weight(.semibold))
                        .foregroundColor(theme.text)
                    if item.needsPro {
                        Text(verbatim: "Pro")
                            .font(.body.weight(.semibold))
                            .foregroundColor(.accentColor)
                    }
                }
                Text(item.detail)
                    .font(.body)
                    .foregroundColor(theme.textMuted)
                if let more = item.more, let url = URL(string: more.url) {
                    Link(destination: url) {
                        Text("\(more.title) \(Image(systemName: AppSymbol.arrowUpForwardApp))")
                            .font(.body.weight(.semibold))
                            .multilineTextAlignment(.leading)
                    }
                    .buttonStyle(.borderless)   // 줄 전체가 아니라 이 글만 눌린다
                    .padding(.top, 4)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: item.systemImage)
        }
        .padding(.vertical, 4)
        // 링크가 든 줄은 합치지 않는다. 합치면 VoiceOver 로 링크만 따로 고를 수 없다.
        .accessibilityElement(children: item.more == nil ? .combine : .contain)
    }

    #if os(iOS)
    // MARK: - 바로 해 보기

    private var tryButton: some View {
        Menu {
            if PhotoTextSource.preferred == .camera {
                Button { photoSource = .camera } label: {
                    Label(NSLocalizedString("사진 찍어서 만들기", comment: "Add menu: take a photo of some text (an account number, an address) and make a new shortcut from the text in it"),
                          systemImage: AppSymbol.cameraViewfinder)
                }
            }
            Button { photoSource = .library } label: {
                Label(NSLocalizedString("사진 골라서 만들기", comment: "Add menu: pick a photo or screenshot already in the photo library and make a new shortcut from the text in it"),
                      systemImage: AppSymbol.photoOnRectangleAngled)
            }
        } label: {
            Group {
                if isRecognizing {
                    ProgressView().tint(Color.accentForeground)
                } else {
                    Text(NSLocalizedString("사진으로 만들기", comment: "Photo guide button: make a snippet from a photo; opens a menu to take or pick one"))
                }
            }
            .font(.headline)
            .foregroundStyle(Color.accentForeground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: theme.radiusMd, style: .continuous))
        }
        .disabled(isRecognizing)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(theme.bg.opacity(0.94))
    }

    /// ⚠️ 고르는 시트가 닫히는 중에 다음 시트를 띄우면 삼켜진다. 닫힘을 기다렸다 연다.
    private func open(_ text: String) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { picked = PickedText(text: text) }
    }
    #endif
}
