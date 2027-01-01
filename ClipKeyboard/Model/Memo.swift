//
//  Memo.swift
//  ClipKeyboard
//
//  Created by hyunho lee on 2023/05/15.
//

import Foundation

// MARK: - Clipboard Item Type (자동 분류)
enum ClipboardItemType: String, Codable, CaseIterable {
    case email = "이메일"
    case phone = "전화번호"
    case address = "주소"
    case url = "URL"
    case creditCard = "카드번호"
    case bankAccount = "계좌번호"
    case passportNumber = "여권번호"
    case declarationNumber = "통관번호"
    case postalCode = "우편번호"
    case name = "이름"
    case birthDate = "생년월일"
    case taxID = "세금번호"
    case insuranceNumber = "보험번호"
    case vehiclePlate = "차량번호"
    case ipAddress = "IP주소"
    case membershipNumber = "회원번호"
    case trackingNumber = "송장번호"
    case confirmationCode = "예약번호"
    case medicalRecord = "진료기록번호"
    case employeeID = "사번/학번"
    case image = "이미지"
    case text = "텍스트"
    // v4.0 글로벌 피봇 추가 - 영어 rawValue (신규 국제 결제/세무/크립토 식별자)
    case iban = "IBAN"
    case swift = "SWIFT/BIC"
    case vat = "VAT Number"
    case cryptoWallet = "Crypto Wallet"
    case paypalLink = "PayPal Link"

    /// 남이 보면 곤란한 것인가.
    ///
    /// 생체잠금을 권하는 자리(`PurchaseMoment.sensitiveSaved`)가 이 값 하나를 본다.
    /// ⚠️ 이메일·전화번호·주소는 **일부러 뺐다.** 그건 이 앱이 가장 많이 다루는 것이라
    ///    여기에 넣으면 거의 모든 저장이 "민감" 이 되고, 그러면 이 구분은 아무 뜻이 없어진다.
    ///    남는 것은 새어 나갔을 때 **돈이나 신원이 걸리는** 것들이다.
    var isSensitive: Bool {
        switch self {
        case .creditCard, .bankAccount, .passportNumber, .taxID,
             .insuranceNumber, .medicalRecord, .iban, .swift, .cryptoWallet:
            return true
        default:
            return false
        }
    }

    var icon: String {
        switch self {
        case .email: return "envelope.fill"
        case .phone: return "phone.fill"
        case .address: return "location.fill"
        case .url: return "link"
        case .creditCard: return "creditcard.fill"
        case .bankAccount: return "banknote.fill"
        case .passportNumber: return "person.text.rectangle.fill"
        case .declarationNumber: return "doc.text.fill"
        case .postalCode: return "mappin.circle.fill"
        case .name: return "person.fill"
        case .birthDate: return "calendar"
        case .taxID: return "number.circle.fill"
        case .insuranceNumber: return "cross.case.fill"
        case .vehiclePlate: return "car.fill"
        case .ipAddress: return "network"
        case .membershipNumber: return "star.circle.fill"
        case .trackingNumber: return "shippingbox.fill"
        case .confirmationCode: return "checkmark.seal.fill"
        case .medicalRecord: return "stethoscope"
        case .employeeID: return "person.badge.key.fill"
        case .image: return "photo.fill"
        case .text: return "doc.text"
        case .iban: return "building.columns.fill"
        case .swift: return "globe"
        case .vat: return "doc.badge.gearshape"
        case .cryptoWallet: return "bitcoinsign.circle.fill"
        case .paypalLink: return "dollarsign.circle.fill"
        }
    }

    var color: String {
        switch self {
        case .email: return "blue"
        case .phone: return "green"
        case .address: return "purple"
        case .url: return "orange"
        case .creditCard: return "red"
        case .bankAccount: return "indigo"
        case .passportNumber: return "brown"
        case .declarationNumber: return "cyan"
        case .postalCode: return "teal"
        case .name: return "pink"
        case .birthDate: return "mint"
        case .taxID: return "yellow"
        case .insuranceNumber: return "teal"
        case .vehiclePlate: return "green"
        case .ipAddress: return "purple"
        case .membershipNumber: return "orange"
        case .trackingNumber: return "brown"
        case .confirmationCode: return "indigo"
        case .medicalRecord: return "red"
        case .employeeID: return "cyan"
        case .image: return "pink"
        case .text: return "gray"
        case .iban: return "blue"
        case .swift: return "indigo"
        case .vat: return "orange"
        case .cryptoWallet: return "yellow"
        case .paypalLink: return "blue"
        }
    }

    // 다국어 지원 표시명
    var localizedName: String {
        return NSLocalizedString(self.rawValue, comment: "Clipboard item type")
    }

    // Xcode String Catalog이 문자열을 감지하도록 하는 헬퍼 함수
    static func preloadLocalizedStrings() {
        _ = NSLocalizedString("이메일", comment: "Email")
        _ = NSLocalizedString("전화번호", comment: "Phone Number")
        _ = NSLocalizedString("주소", comment: "Address")
        _ = NSLocalizedString("URL", comment: "URL")
        _ = NSLocalizedString("카드번호", comment: "Card Number")
        _ = NSLocalizedString("계좌번호", comment: "Account Number")
        _ = NSLocalizedString("여권번호", comment: "Passport Number")
        _ = NSLocalizedString("통관번호", comment: "Declaration Number")
        _ = NSLocalizedString("우편번호", comment: "Postal Code")
        _ = NSLocalizedString("이름", comment: "Name")
        _ = NSLocalizedString("생년월일", comment: "Date of Birth")
        _ = NSLocalizedString("세금번호", comment: "Tax ID")
        _ = NSLocalizedString("보험번호", comment: "Insurance Number")
        _ = NSLocalizedString("차량번호", comment: "Vehicle Plate")
        _ = NSLocalizedString("IP주소", comment: "IP Address")
        _ = NSLocalizedString("회원번호", comment: "Membership Number")
        _ = NSLocalizedString("송장번호", comment: "Tracking Number")
        _ = NSLocalizedString("예약번호", comment: "Confirmation Code")
        _ = NSLocalizedString("진료기록번호", comment: "Medical Record Number")
        _ = NSLocalizedString("사번/학번", comment: "Employee/Student ID")
        _ = NSLocalizedString("이미지", comment: "Image")
        _ = NSLocalizedString("텍스트", comment: "Text")
        // v4.0 글로벌 피봇
        _ = NSLocalizedString("IBAN", comment: "IBAN (International Bank Account Number)")
        _ = NSLocalizedString("SWIFT/BIC", comment: "SWIFT/BIC bank code")
        _ = NSLocalizedString("VAT Number", comment: "VAT identification number")
        _ = NSLocalizedString("Crypto Wallet", comment: "Cryptocurrency wallet address")
        _ = NSLocalizedString("PayPal Link", comment: "PayPal.me link")
    }
}

// MARK: - Clipboard Content Type
enum ClipboardContentType: String, Codable {
    case text = "text"
    case image = "image"
    case emoji = "emoji"
    case mixed = "mixed" // 텍스트 + 이미지
}

// MARK: - Smart Clipboard History (자동 분류 클립보드)
struct SmartClipboardHistory: Identifiable, Codable {
    var id = UUID()
    var content: String
    var copiedAt: Date = Date()
    var isTemporary: Bool = true

    // 콘텐츠 타입
    var contentType: ClipboardContentType = .text

    // 이미지 메타데이터
    var imageWidth: Int?
    var imageHeight: Int?
    var imageFormat: String?  // "png", "jpeg", "gif"

    // 자동 분류
    var detectedType: ClipboardItemType = .text
    var confidence: Double = 0.0  // 0.0 ~ 1.0 (인식 신뢰도)

    // 메타데이터
    var sourceApp: String?  // 복사한 앱
    var tags: [String] = []
    var autoSaveOffered: Bool = false  // 자동 저장 제안 했는지

    // 사용자 피드백
    var userCorrectedType: ClipboardItemType?  // 사용자가 수정한 타입

    init(id: UUID = UUID(), content: String, copiedAt: Date = Date(), isTemporary: Bool = true, contentType: ClipboardContentType = .text, detectedType: ClipboardItemType = .text, confidence: Double = 0.0) {
        self.id = id
        self.content = content
        self.copiedAt = copiedAt
        self.isTemporary = isTemporary
        self.contentType = contentType
        self.detectedType = detectedType
        self.confidence = confidence
    }

    // MARK: - 읽기 (그림은 버린다)

    /// ⚠️ **`imageData` 는 읽지 않는다.** 예전 판은 복사한 그림을 base64 글자로 이 줄 안에
    ///    통째로 담았다(한 장에 수백 KB). 그 그림을 쓰는 화면은 없는데, 5.1.8 부터 키보드가 뜰 때
    ///    '최근' 탭을 위해 이 파일을 읽으면서 그림까지 메모리에 올라왔고, 메모리 한도가 빠듯한
    ///    키보드가 iOS 에 조용히 죽었다("키보드가 열리지 않습니다").
    ///    열쇠를 아예 묻지 않으면 디코더는 그 글자를 만들지 않는다. 다음에 저장할 때 파일에서도 빠진다.
    ///    (docs/postmortem/KEYBOARD_CLIPBOARD_IMAGES_5_1_8.md)
    ///
    /// ⚠️ 나머지 칸은 **없어도 읽는다**(`decodeIfPresent`). 칸 하나가 없다고 배열 전체가
    ///    `keyNotFound` 로 실패하면 복사 기록이 통째로 사라진다.
    private enum CodingKeys: String, CodingKey {
        case id, content, copiedAt, isTemporary, contentType
        case imageWidth, imageHeight, imageFormat
        case detectedType, confidence, sourceApp, tags, autoSaveOffered, userCorrectedType
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        content = try c.decodeIfPresent(String.self, forKey: .content) ?? ""
        copiedAt = try c.decodeIfPresent(Date.self, forKey: .copiedAt) ?? Date()
        isTemporary = try c.decodeIfPresent(Bool.self, forKey: .isTemporary) ?? true
        contentType = (try? c.decodeIfPresent(ClipboardContentType.self, forKey: .contentType)) ?? .text
        imageWidth = try? c.decodeIfPresent(Int.self, forKey: .imageWidth)
        imageHeight = try? c.decodeIfPresent(Int.self, forKey: .imageHeight)
        imageFormat = try? c.decodeIfPresent(String.self, forKey: .imageFormat)
        detectedType = (try? c.decodeIfPresent(ClipboardItemType.self, forKey: .detectedType)) ?? .text
        confidence = (try? c.decodeIfPresent(Double.self, forKey: .confidence)) ?? 0
        sourceApp = try? c.decodeIfPresent(String.self, forKey: .sourceApp)
        tags = (try? c.decodeIfPresent([String].self, forKey: .tags)) ?? []
        autoSaveOffered = (try? c.decodeIfPresent(Bool.self, forKey: .autoSaveOffered)) ?? false
        userCorrectedType = try? c.decodeIfPresent(ClipboardItemType.self, forKey: .userCorrectedType)
    }

    // MARK: - 보관 기간

    /// 임시 항목을 남겨 두는 날 수. **지우는 곳(`MemoStore`)과 보여 주는 곳(키보드 '최근' 탭)이
    /// 이 값 하나를 본다.** 둘이 따로 적으면 키보드에는 앱이 이미 지운 날짜가 남는다.
    ///
    /// 7일에서 30일로 늘렸다. 잠깐 쓸 것을 담아 두는 그릇으로 쓰는 사람이 많은데
    /// (사용자 요청: "copy things for a short time, perhaps one week or one month"),
    /// 7일이면 한 주를 넘긴 것이 말없이 사라졌다.
    static let retentionDays = 30

    /// 아직 남겨 둘 때인가. 임시가 아닌 항목은 늘 남는다.
    func isRetained(now: Date = Date()) -> Bool {
        guard isTemporary else { return true }
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -Self.retentionDays, to: now) else {
            return true
        }
        return copiedAt >= cutoff
    }

    /// 키보드 '최근' 탭에 세울 것들. 넣을 글이 있고 보관 기간 안인 것만, 최근 복사 순으로.
    static func keyboardRecents(_ items: [SmartClipboardHistory], now: Date = Date()) -> [SmartClipboardHistory] {
        items
            .filter { $0.contentType == .text && !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .filter { $0.isRetained(now: now) }
            .sorted { $0.copiedAt > $1.copiedAt }
    }
}

// Clipboard History Model (Legacy - 하위 호환성)
struct ClipboardHistory: Identifiable, Codable {
    var id = UUID()
    var content: String
    var copiedAt: Date = Date()
    var isTemporary: Bool = true // 자동으로 30일 후 삭제 (SmartClipboardHistory.retentionDays)

    init(id: UUID = UUID(), content: String, copiedAt: Date = Date(), isTemporary: Bool = true) {
        self.id = id
        self.content = content
        self.copiedAt = copiedAt
        self.isTemporary = isTemporary
    }
}

struct OldMemo: Identifiable, Codable {
    var id = UUID()
    let title: String
    let value: String
    var isChecked: Bool = false
}

// 플레이스홀더 값 모델 - 어느 템플릿에서 추가되었는지 추적
struct PlaceholderValue: Identifiable, Codable {
    var id = UUID()
    var value: String
    var sourceMemoId: UUID  // 이 값을 추가한 메모의 ID
    var sourceMemoTitle: String  // 이 값을 추가한 메모의 제목
    var addedAt: Date = Date()

    init(id: UUID = UUID(), value: String, sourceMemoId: UUID, sourceMemoTitle: String, addedAt: Date = Date()) {
        self.id = id
        self.value = value
        self.sourceMemoId = sourceMemoId
        self.sourceMemoTitle = sourceMemoTitle
        self.addedAt = addedAt
    }
}

// MARK: - 빈칸 값 장부

/// **빈칸 값이 사는 곳 하나.** 앱과 키보드가 같은 열쇠(`placeholder_values_{이름}`) · 같은 형식으로 읽고 쓴다.
///
/// 왜 한 곳인가: 예전에는 열쇠 문자열이 여러 파일에 흩어져 있었고, 키보드는 같은 모양의 타입을
/// 따로 정의해 읽었다. 둘이 어긋나면 한쪽이 쓴 값을 다른 쪽이 못 읽고, 못 읽은 채로 값을 하나
/// 더하면 **그 빈칸의 값이 통째로 덮였다.**
///
/// ⚠️ 값은 App Group 에 있다. 아주 옛날에는 표준 UserDefaults 에 썼으므로 지울 때와 훑을 때는 양쪽을 본다.
enum PlaceholderValueBook {
    static let keyPrefix = "placeholder_values_"

    static func key(for placeholder: String) -> String { keyPrefix + placeholder }

    /// 저장된 값. 아직 없으면 빈 목록, **풀지 못하면 nil**(그 위에 쓰면 안 된다).
    static func stored(_ placeholder: String) -> [PlaceholderValue]? {
        guard let data = AppGroup.defaults?.data(forKey: key(for: placeholder)) else { return [] }
        do {
            return try JSONDecoder().decode([PlaceholderValue].self, from: data)
        } catch {
            // 값은 사용자가 적은 내용(주소 · 계좌)이라 찍지 않는다.
            print("❌ [PlaceholderValueBook.stored] 빈칸 값을 풀지 못했다: \(error.localizedDescription)")
            return nil
        }
    }

    /// 보여 줄 값. 풀지 못했으면 빈 목록이다(보여 주기만 하므로 덮을 일이 없다).
    static func values(_ placeholder: String) -> [PlaceholderValue] {
        stored(placeholder) ?? []
    }

    /// 통째로 쓴다. 고칠 때는 `modify` 를 쓴다.
    @discardableResult
    static func write(_ values: [PlaceholderValue], for placeholder: String) -> Bool {
        guard let defaults = AppGroup.defaults, let data = try? JSONEncoder().encode(values) else { return false }
        defaults.set(data, forKey: key(for: placeholder))
        return true
    }

    /// 읽고, 바꾸고, 쓴다. **풀지 못한 값 위에는 쓰지 않는다.**
    @discardableResult
    static func modify(_ placeholder: String, _ change: (inout [PlaceholderValue]) -> Void) -> Bool {
        guard var values = stored(placeholder) else { return false }
        change(&values)
        return write(values, for: placeholder)
    }

    /// 값을 하나 맨 앞에 올린다. 같은 값이 있으면 끌어올린다(같은 칩이 두 개 보이지 않게).
    @discardableResult
    static func add(_ value: String, for placeholder: String, sourceMemoId: UUID, sourceMemoTitle: String) -> Bool {
        modify(placeholder) { values in
            values.removeAll { $0.value == value }
            values.insert(PlaceholderValue(value: value, sourceMemoId: sourceMemoId, sourceMemoTitle: sourceMemoTitle), at: 0)
        }
    }

    /// 이 빈칸의 값을 없앤다(App Group 과 옛 표준 저장소 둘 다).
    static func remove(_ placeholder: String) {
        let key = key(for: placeholder)
        AppGroup.defaults?.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: key)
    }

    /// 값이 저장돼 있는 빈칸 이름 전부(양쪽 저장소).
    static func storedTokens() -> [String] {
        var tokens: Set<String> = []
        for defaults in [AppGroup.defaults, UserDefaults.standard].compactMap({ $0 }) {
            for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(keyPrefix) {
                tokens.insert(String(key.dropFirst(keyPrefix.count)))
            }
        }
        return tokens.sorted()
    }

    /// 모든 빈칸의 값을 없앤다("전부 지우기").
    static func removeAll() {
        for token in storedTokens() { remove(token) }
    }
}


// MARK: - 스택의 한 칸

/// **단축어 스택**의 한 칸. 이름(`key`)과 넣을 글(`value`)을 함께 갖는다.
///
/// 왜 이름이 필요한가: 예전 콤보는 값만 줄지어 들고 있었다(`[String]`). 키보드에서 → 를
/// 누르면 값이 잠깐 스쳐 지나갈 뿐이라, **지금 몇 번째 무엇인지** 알 길이 없었다.
/// 튜토리얼이 "서로 다른 값 두 개가 들어갔죠?" 를 굳이 짚어 주던 이유가 그것이다.
/// 칸마다 이름이 있으면 키보드가 그 이름을 그대로 보여 줄 수 있다.
///
/// ## 남의 단축어를 가리킬 수도 있다
///
/// `reference` 가 있으면 그 단축어를 가리키는 칸이고, 없으면 스택이 자기 것으로 갖는 칸이다.
///
/// ⚠️ **가리키는 칸도 `value` 를 함께 적어 둔다.** 이 저장소는 참조로 묶는 설계를 두 번
///    만들었다가 두 번 다 인라인 값으로 접었다(`combos.data` 의 `referenceId`,
///    그리고 미출시 `childMemoIds`). 가리키던 단축어가 지워지면 칸이 통째로 비어
///    **스택이 조용히 망가지는** 것이 그 이유였다. 마지막으로 본 값을 함께 들고 있으면
///    원본이 사라져도 칸은 제 몫을 한다. 원본이 살아 있으면 그쪽이 이긴다.
struct StackItem: Codable, Equatable, Identifiable, Hashable {
    var id: UUID
    /// 이 칸의 이름. 비어 있으면 화면이 "1단계"처럼 자리로 부른다
    /// (`Memo.displayKey(at:)`). **빈 값을 채워 저장하지 않는다** - 지어낸 이름을
    /// 데이터에 굳히면 나중에 언어를 바꿔도 그 말이 따라오지 않는다.
    var key: String
    /// 이 칸이 넣는 글.
    var value: String
    /// 가리키는 단축어. nil 이면 스택이 자기 것으로 갖는 칸이다.
    var reference: UUID?

    init(id: UUID = UUID(), key: String = "", value: String, reference: UUID? = nil) {
        self.id = id
        self.key = key
        self.value = value
        self.reference = reference
    }

    /// 예전 `comboValues` 한 칸(값만 있던 것)을 옮겨 온다. 이름은 비워 둔다.
    init(legacyValue: String) {
        self.init(key: "", value: legacyValue)
    }

    // ⚠️ 관용적 디코더. `Memo` 와 같은 이유다 - 비옵셔널 키가 없으면 배열 전체가 실패한다.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.key = try c.decodeIfPresent(String.self, forKey: .key) ?? ""
        self.value = try c.decodeIfPresent(String.self, forKey: .value) ?? ""
        self.reference = try c.decodeIfPresent(UUID.self, forKey: .reference)
    }

    enum CodingKeys: String, CodingKey {
        case id, key, value, reference
    }
}

struct Memo: Identifiable, Codable {
    var id = UUID()
    var title: String
    var value: String
    var isChecked: Bool = false
    var lastEdited: Date = Date()
    var isFavorite: Bool = false
    var clipCount: Int = 0
    /// 마지막 "사용" 시점. 편집과 구분하여 히어로 카드/최근 섹션/상대시간 라벨 등에 사용된다.
    /// Optional로 선언해 기존 memos.data와 하위 호환을 유지한다 (없으면 lastEdited 폴백).
    var lastUsedAt: Date?

    // New features
    var category: String = "기본"
    var isSecure: Bool = false
    var templateVariables: [String] = []
    /// 템플릿 여부(계산형) - 본문에 {변수}가 있으면(=templateVariables 비어있지 않으면) 템플릿.
    /// 별도 토글/타입 없이 "변수 있으면 템플릿"으로 자동 판정.
    var isTemplate: Bool { !templateVariables.isEmpty }

    // 템플릿의 플레이스홀더 값들 저장 (예: {이름}: [유미, 주디, 리이오])
    var placeholderValues: [String: [String]] = [:]

    /// **단축어 스택** = 이름과 값을 가진 칸들이 순서대로 늘어선 것. 비어 있지 않으면 스택이다.
    ///
    /// ⚠️ 저장될 때는 `stackItems`(새 키)와 `comboValues`(값만 추린 옛 키)를 **함께** 쓴다.
    ///    구버전 앱과 위젯이 옛 키를 읽기 때문이다. 옛 키를 지우면 되돌아간 사람의 스택이
    ///    통째로 사라진다.
    var stackItems: [StackItem] = []
    /// 스택이 값을 차례로 넣을 때 칸 사이 시간 간격(초).
    var stackInterval: TimeInterval = 2.0
    /// 스택 여부(계산형) - 칸이 하나라도 있으면 스택.
    var isStack: Bool { !stackItems.isEmpty }

    /// 칸들의 값만. 값만 쓰던 자리가 아직 많아 그대로 둔다.
    var stackValues: [String] { stackItems.map(\.value) }

    /// 칸의 **값만** 갈아 끼운다. 이름은 자리대로 따라간다.
    ///
    /// ⚠️ 값을 통째로 새로 넣는 자리가 셋 있다(잠글 때 암호화 · 열 때 복호화 · 편집 저장).
    ///    그 셋이 `stackItems` 를 통째로 새로 만들면 **사용자가 지은 이름이 날아간다.**
    ///    개수가 같으면 자리대로 이름을 물려주고, 늘어난 자리만 이름 없이 시작한다.
    mutating func setStackValues(_ values: [String]) {
        stackItems = values.enumerated().map { index, value in
            var item = stackItems.indices.contains(index) ? stackItems[index] : StackItem(value: value)
            item.value = value
            return item
        }
    }

    /// 화면이 부를 이름. 이름을 안 지은 칸은 **자리로 부른다**(1단계, 2단계).
    ///
    /// ⚠️ 이 말은 그릴 때 만든다. 옛 콤보를 옮기며 "1단계" 를 **데이터에 적어 두면**
    ///    영어로 바꾼 사람에게도 한국어가 그대로 남는다. 빈 이름은 빈 채로 두고,
    ///    보여 줄 때만 자리 이름을 붙인다.
    func displayKey(at index: Int) -> String {
        guard stackItems.indices.contains(index) else { return "" }
        let key = stackItems[index].key.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty { return key }
        return String(format: NSLocalizedString("%d단계", comment: "Stack item fallback name by position"),
                      index + 1)
    }
    /// (레거시) 콤보=자식 메모 참조. 마이그레이션 디코드용으로만 보관. 신규 로직 미사용.
    var childMemoIds: [UUID] = []


    // 자동 분류 관련 (Phase 1 추가)
    var autoDetectedType: ClipboardItemType?

    // 이미지 지원
    var imageFileName: String? // 단일 이미지 (하위 호환성)
    var imageFileNames: [String] = [] // 다중 이미지 지원
    var contentType: ClipboardContentType = .text // 콘텐츠 타입
    /// 붙인 동영상(App Group `Videos/` 안의 파일 이름). 있으면 이 단축어는 **동영상이 값**이다.
    ///
    /// ⚠️ `contentType` 에 새 갈래를 더하지 않고 칸을 따로 둔다. 옛 판 · 다른 기기는 이 칸을
    ///    모르고 지나가 그냥 글 단축어로 읽는다(새 갈래 글자는 옛 디코더에 따라 던질 수 있다).
    ///    파일에 없으면 nil (하위 호환). `VideoStore` 참고.
    var videoFileName: String?

    /// 동영상 단축어인가.
    var isVideo: Bool { !(videoFileName ?? "").isEmpty }

    /// "어디서 / 언제 쓰나요?" 컨텍스트 힌트.
    /// ADHD·건망증 사용자가 나중에 이 메모를 왜 저장했는지 떠올릴 수 있도록 돕는다.
    /// 값이 있으면 카드 내용 힌트(자동 요약 대신)로도 쓰인다.
    /// Optional이라 기존 데이터와 완전 하위 호환 (없으면 nil).
    var hint: String?
    /// 힌트를 키보드에서도 표시할지 - ON이면 키보드 셀의 "표시할 이름"이 잠시 힌트로
    /// 바뀌었다 돌아온다(동기화). hint가 비어있으면 무의미. 기본 ON.
    var hintShownOnKeyboard: Bool = true
    /// **쓰면 지우기.** 켜 두면 한 번 쓸 때마다 본문의 윗줄 하나가 들어가고 그 줄은 지워진다.
    /// 마지막 줄까지 쓰면 본문이 비고 "다 씀" 으로 남는다(되살릴 수 있게). 교환 코드 · 초대 코드처럼 한 사람에게 하나씩만
    /// 줘야 하는 것을 위한 것이다(같은 코드를 두 사람에게 보내는 실수를 막는다).
    /// 지우는 일은 `MemoStore.incrementClipCount` 한 곳이 한다. 파일에 없으면 false (하위 호환).
    var consumesOnUse: Bool = false
    /// 쓰면 지우기로 **이미 나간 줄들**. 먼저 나간 것부터 줄바꿈으로 잇는다. 편집 화면에서 줄마다 되살린다.
    /// 잠근 단축어면 본문처럼 암호문이다. 파일에 없으면 nil (하위 호환). 사용자 요청(2026-11, 중국어).
    var usedLines: String?
    /// 카드에 보일 아이콘. `SnippetIcon(raw:)` 로 읽는다(심볼 이름 · `emoji:` · `image:`).
    /// 파일에 없으면 nil (하위 호환). 키보드는 아직 그리지 않는다.
    var icon: String?
    /// **이 기기에만 두기.** 켜 두면 iCloud 백업과 다른 기기 동기화에 싣지 않는다
    /// (`MemoSyncCore.uploadable` · `CloudKitBackupService`). 이미 올라가 있던 사본은 지워진다.
    /// 카드번호처럼 새면 곤란한 것을 위한 것이다(2026-12 사용자 요청).
    /// ⚠️ 켰을 때만 파일에 적는다. 늘 적으면 모든 단축어의 동기화 지문이 바뀌어 전부 다시 올라간다.
    var deviceOnly: Bool = false
    /// **만료일.** 기프티콘을 쓸 수 있는 마지막 날(그날까지 쓴다). 지나면 넣지도 복사하지도 않고, 지울지 묻는다.
    /// 만료 전에 알린다(`CouponExpiry`). 파일에 없으면 nil. ⚠️ 있을 때만 적는다(`deviceOnly` 와 같은 이유).
    var expiresAt: Date?

    init(id: UUID = UUID(), title: String, value: String, isChecked: Bool = false, lastEdited: Date = Date(), isFavorite: Bool = false, category: String = "기본", isSecure: Bool = false, templateVariables: [String] = [], placeholderValues: [String: [String]] = [:], stackValues: [String] = [], stackInterval: TimeInterval = 2.0, autoDetectedType: ClipboardItemType? = nil, imageFileName: String? = nil, imageFileNames: [String] = [], contentType: ClipboardContentType = .text, lastUsedAt: Date? = nil, hint: String? = nil, hintShownOnKeyboard: Bool = true, consumesOnUse: Bool = false) {
        self.id = id
        self.title = title
        self.value = value
        self.isChecked = isChecked
        self.lastEdited = lastEdited
        self.isFavorite = isFavorite
        self.category = category
        self.isSecure = isSecure
        self.templateVariables = templateVariables
        self.placeholderValues = placeholderValues
        self.stackItems = stackValues.map { StackItem(legacyValue: $0) }
        self.stackInterval = stackInterval
        self.autoDetectedType = autoDetectedType
        self.imageFileName = imageFileName
        self.imageFileNames = imageFileNames
        self.contentType = contentType
        self.lastUsedAt = lastUsedAt
        self.hint = hint
        self.hintShownOnKeyboard = hintShownOnKeyboard
        self.consumesOnUse = consumesOnUse
    }

    init(from oldMemo: OldMemo) {
        self.id = oldMemo.id
        self.title = oldMemo.title
        self.value = oldMemo.value
        self.isChecked = oldMemo.isChecked
        // ⚠️ 지금 시각을 넣지 않는다. 옛 형식으로 읽는 것은 대개 **못 푼 칸을 제목 · 본문만 건진** 경우다.
        //    지금 시각이면 동기화가 이 쪼그라든 사본을 가장 최신으로 보고 올려, 다른 기기의 온전한 단축어
        //    (즐겨찾기 · 잠금 · 카테고리 · 그림)를 덮는다. 아주 옛날로 두어 어떤 사본과 겨뤄도 지게 한다.
        self.lastEdited = .distantPast
        self.isFavorite = false
    }

    /// 관용적 디코더 - 모든 필드를 `decodeIfPresent` + 기본값으로 읽는다.
    /// ⚠️ 매우 중요(하위호환): 합성 Codable은 CodingKeys의 비옵셔널 키가 JSON에
    /// 없으면 `keyNotFound`를 던져 **[Memo] 배열 전체 디코딩이 실패**한다. 그러면
    /// load 폴백이 OldMemo(title/value만)로 떨어져 카테고리·즐겨찾기·콤보 등이
    /// 통째로 사라진다. 신규 키(childMemoIds, comboValues, comboInterval 등)가
    /// 없던 구버전 memos.data도 안전하게 디코딩되도록 누락 키를 모두 허용한다.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        self.value = try c.decodeIfPresent(String.self, forKey: .value) ?? ""
        self.isChecked = try c.decodeIfPresent(Bool.self, forKey: .isChecked) ?? false
        self.lastEdited = try c.decodeIfPresent(Date.self, forKey: .lastEdited) ?? Date()
        self.isFavorite = try c.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        self.clipCount = try c.decodeIfPresent(Int.self, forKey: .clipCount) ?? 0
        self.lastUsedAt = try c.decodeIfPresent(Date.self, forKey: .lastUsedAt)
        self.category = try c.decodeIfPresent(String.self, forKey: .category) ?? "기본"
        self.isSecure = try c.decodeIfPresent(Bool.self, forKey: .isSecure) ?? false
        self.templateVariables = try c.decodeIfPresent([String].self, forKey: .templateVariables) ?? []
        self.placeholderValues = try c.decodeIfPresent([String: [String]].self, forKey: .placeholderValues) ?? [:]
        // 스택 칸. 새 키가 있으면 그것이 진짜다. 없으면 **옛 콤보를 그 자리에서 옮긴다**
        // (값만 있던 것 → 이름 없는 칸). 따로 마이그레이션을 돌리지 않는 이유는,
        // 읽는 순간 옮기면 옛 파일도 새 파일도 같은 길로 들어오기 때문이다.
        if let items = try c.decodeIfPresent([StackItem].self, forKey: .stackItems), !items.isEmpty {
            self.stackItems = items
        } else {
            let legacy = try c.decodeIfPresent([String].self, forKey: .comboValues) ?? []
            self.stackItems = legacy.map { StackItem(legacyValue: $0) }
        }
        self.stackInterval = try c.decodeIfPresent(TimeInterval.self, forKey: .comboInterval) ?? 2.0
        self.childMemoIds = try c.decodeIfPresent([UUID].self, forKey: .childMemoIds) ?? []
        // ⚠️ 종류 두 칸은 **모르는 값이어도 던지지 않는다.** 던지면 `[Memo]` 전체가 실패한다.
        //    종류 이름은 실제로 지워진 적이 있다("주민등록번호" · "사업자등록번호", 2026-02). 그 값이 남은
        //    단축어 하나 때문에 목록 전체가 옛 형식 폴백으로 떨어지고, 옛 백업은 복원이 막혔다.
        //    복사 기록(`SmartClipboardHistory.init(from:)`)이 5.1.8 부터 읽는 방식과 같다.
        self.autoDetectedType = (try? c.decodeIfPresent(ClipboardItemType.self, forKey: .autoDetectedType)) ?? nil
        self.imageFileName = try c.decodeIfPresent(String.self, forKey: .imageFileName)
        self.imageFileNames = try c.decodeIfPresent([String].self, forKey: .imageFileNames) ?? []
        self.contentType = (try? c.decodeIfPresent(ClipboardContentType.self, forKey: .contentType)) ?? .text
        self.hint = try c.decodeIfPresent(String.self, forKey: .hint)
        self.hintShownOnKeyboard = try c.decodeIfPresent(Bool.self, forKey: .hintShownOnKeyboard) ?? true
        self.consumesOnUse = try c.decodeIfPresent(Bool.self, forKey: .consumesOnUse) ?? false
        self.icon = try c.decodeIfPresent(String.self, forKey: .icon)
        self.usedLines = try c.decodeIfPresent(String.self, forKey: .usedLines)
        self.videoFileName = try? c.decodeIfPresent(String.self, forKey: .videoFileName)
        self.deviceOnly = (try? c.decodeIfPresent(Bool.self, forKey: .deviceOnly)) ?? false
        self.expiresAt = (try? c.decodeIfPresent(Date.self, forKey: .expiresAt)) ?? nil
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case value
        case isChecked
        case lastEdited = "lastEdited"
        case isFavorite = "isFavorite"
        case clipCount
        case category
        case isSecure
        case templateVariables
        case placeholderValues
        // ⚠️ **파일에 적히는 글자는 옛 이름 그대로 둔다.** 코드에서는 스택이라 부르지만
        //    이 글자를 바꾸면 쓰던 사람의 파일을 못 읽고, 되돌아간 앱과 위젯도 못 읽는다.
        //    이름은 코드의 것이고, 글자는 데이터의 것이다.
        case comboValues
        case stackItems
        case childMemoIds
        case comboInterval
        case autoDetectedType
        case imageFileName
        case imageFileNames
        case contentType
        case lastUsedAt
        case hint
        case hintShownOnKeyboard
        case consumesOnUse
        case icon
        case usedLines
        case videoFileName
        case deviceOnly
        case expiresAt
    }

    /// ⚠️ 하위호환(다운그레이드 안전): 구버전(4.3.0 이하)의 **합성** Codable 디코더는
    /// `isTemplate`/`isCombo`/`currentComboIndex`(비옵셔널) 키가 JSON에 없으면 keyNotFound를
    /// 던져 `[Memo]` 디코딩이 통째로 실패하고, OldMemo(title/value만) 폴백으로 카테고리·
    /// 즐겨찾기·콤보가 전멸한다. 4.3.1에서 이 키들을 stored→계산형으로 바꾸며 인코딩에서
    /// 누락시킨 것이 원인. 계산형 값을 레거시 키로도 함께 써서 구버전이 안전하게 읽게 한다.
    /// (attachedTemplateId는 Optional이라 구버전이 누락을 허용 → 생략.)
    private enum LegacyCompatKeys: String, CodingKey {
        case isTemplate
        case isStack
        case currentComboIndex
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(value, forKey: .value)
        try c.encode(isChecked, forKey: .isChecked)
        try c.encode(lastEdited, forKey: .lastEdited)
        try c.encode(isFavorite, forKey: .isFavorite)
        try c.encode(clipCount, forKey: .clipCount)
        try c.encode(category, forKey: .category)
        try c.encode(isSecure, forKey: .isSecure)
        try c.encode(templateVariables, forKey: .templateVariables)
        try c.encode(placeholderValues, forKey: .placeholderValues)
        // ⚠️ **둘 다 쓴다.** 새 키는 이름까지 담고, 옛 키는 값만 담는다.
        //    되돌아간 앱과 위젯이 옛 키를 읽으므로, 빼면 그 사람들의 스택이 사라진다.
        try c.encode(stackItems, forKey: .stackItems)
        try c.encode(stackValues, forKey: .comboValues)
        try c.encode(childMemoIds, forKey: .childMemoIds)
        try c.encode(stackInterval, forKey: .comboInterval)
        try c.encodeIfPresent(autoDetectedType, forKey: .autoDetectedType)
        try c.encodeIfPresent(imageFileName, forKey: .imageFileName)
        try c.encode(imageFileNames, forKey: .imageFileNames)
        try c.encode(contentType, forKey: .contentType)
        try c.encodeIfPresent(lastUsedAt, forKey: .lastUsedAt)
        try c.encodeIfPresent(hint, forKey: .hint)
        try c.encode(hintShownOnKeyboard, forKey: .hintShownOnKeyboard)
        try c.encode(consumesOnUse, forKey: .consumesOnUse)
        try c.encodeIfPresent(icon, forKey: .icon)
        try c.encodeIfPresent(usedLines, forKey: .usedLines)
        try c.encodeIfPresent(videoFileName, forKey: .videoFileName)
        if deviceOnly { try c.encode(true, forKey: .deviceOnly) }
        try c.encodeIfPresent(expiresAt, forKey: .expiresAt)

        // 레거시 키도 함께 기록 - 구버전 디코더가 필수로 요구하는 키.
        var legacy = encoder.container(keyedBy: LegacyCompatKeys.self)
        try legacy.encode(isTemplate, forKey: .isTemplate)
        try legacy.encode(isStack, forKey: .isStack)   // 글자는 옛 이름, 값은 지금 것
        try legacy.encode(0, forKey: .currentComboIndex)
    }
}

// MARK: - Combo System (Phase 2)

// Combo Item Type - 어떤 종류의 항목인지
enum ComboItemType: String, Codable {
    // ⚠️ rawValue는 저장 데이터에 직렬화됨 - 용어가 바뀌어도 절대 변경 금지("메모" 유지).
    case memo = "메모"
    case clipboardHistory = "클립보드"
    case template = "템플릿"

    // 다국어 지원 표시명 - rawValue와 분리(용어 개편: 저장 항목은 '단축어').
    var localizedName: String {
        switch self {
        case .memo: return NSLocalizedString("단축어", comment: "Snippet (saved key-value item) display name")
        case .clipboardHistory: return NSLocalizedString("클립보드", comment: "Clipboard")
        case .template: return NSLocalizedString("템플릿", comment: "Template")
        }
    }
}

// Combo에 포함되는 개별 항목
struct ComboItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var type: ComboItemType
    var referenceId: UUID  // 메모 또는 클립보드 항목의 ID
    var order: Int  // 실행 순서

    // 표시용 정보 (캐시)
    var displayTitle: String?  // 항목의 제목/미리보기
    var displayValue: String?  // 항목의 실제 값 (미리보기용)

    init(id: UUID = UUID(), type: ComboItemType, referenceId: UUID, order: Int, displayTitle: String? = nil, displayValue: String? = nil) {
        self.id = id
        self.type = type
        self.referenceId = referenceId
        self.order = order
        self.displayTitle = displayTitle
        self.displayValue = displayValue
    }
}

// Combo - 여러 메모를 순서대로 자동 입력하는 시스템
struct Combo: Identifiable, Codable {
    var id = UUID()
    var title: String
    var items: [ComboItem]  // 순서대로 실행될 항목들
    var interval: TimeInterval = 2.0  // 각 항목 사이의 시간 간격 (초)
    var createdAt: Date = Date()
    var lastUsed: Date?
    var category: String = "텍스트"
    var useCount: Int = 0
    var isFavorite: Bool = false

    init(id: UUID = UUID(), title: String, items: [ComboItem] = [], interval: TimeInterval = 2.0, createdAt: Date = Date(), lastUsed: Date? = nil, category: String = "텍스트", useCount: Int = 0, isFavorite: Bool = false) {
        self.id = id
        self.title = title
        self.items = items.sorted(by: { $0.order < $1.order })
        self.interval = interval
        self.createdAt = createdAt
        self.lastUsed = lastUsed
        self.category = category
        self.useCount = useCount
        self.isFavorite = isFavorite
    }

    // 항목을 순서대로 정렬
    mutating func sortItems() {
        items.sort(by: { $0.order < $1.order })
    }
}

// MARK: - 쓰면 지우기 (한 줄씩 나가는 본문)

/// 한 번 쓸 때마다 한 줄씩 나가는 본문을 다루는 순수 함수. 지우는 곳(`MemoStore.incrementClipCount`)과
/// 넣는 곳(키보드 · 앱 목록 · Siri · 길게 눌러 복사)이 **같은 규칙**으로 첫 줄을 고르도록 한 곳에 둔다.
enum ConsumableLines {
    /// 비어 있지 않은 줄들. 줄마다 앞뒤 공백을 걷는다(코드 뒤에 붙은 공백이 함께 나가지 않게).
    static func lines(in text: String) -> [String] {
        text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// 이번에 나갈 줄. 줄이 하나도 없으면 nil.
    static func next(in text: String) -> String? { lines(in: text).first }

    /// 첫 줄을 뺀 나머지 본문. 남은 줄이 없으면 nil.
    static func remainder(after text: String) -> String? {
        let rest = lines(in: text).dropFirst()
        return rest.isEmpty ? nil : rest.joined(separator: "\n")
    }

    /// 한 번 쓴 뒤: 첫 줄을 본문에서 빼서 쓴 줄 끝에 붙인다. 다 쓰면 본문은 빈 글이다(단축어는 남는다).
    static func consuming(value: String, used: String?) -> (value: String, used: String?) {
        let all = lines(in: value)
        guard let first = all.first else { return (value, used) }
        return (all.dropFirst().joined(separator: "\n"), join(lines(in: used ?? "") + [first]))
    }

    /// 쓴 줄 하나를 되살린다. 잘못 쓴 것이니 **다음에 나갈 줄**(맨 위)로 돌아간다.
    static func restoring(at index: Int, value: String, used: String?) -> (value: String, used: String?) {
        var usedList = lines(in: used ?? "")
        guard usedList.indices.contains(index) else { return (value, used) }
        let line = usedList.remove(at: index)
        return (([line] + lines(in: value)).joined(separator: "\n"), join(usedList))
    }

    /// 쓴 줄을 모두 되살린다. 처음 넣었던 차례대로(먼저 쓴 것이 맨 위).
    static func restoringAll(value: String, used: String?) -> (value: String, used: String?) {
        ((lines(in: used ?? "") + lines(in: value)).joined(separator: "\n"), nil)
    }

    private static func join(_ list: [String]) -> String? {
        list.isEmpty ? nil : list.joined(separator: "\n")
    }
}


extension Memo {
    /// 쓰면 지우기가 실제로 작동하는 단축어인가. 스택은 칸이 곧 순서라 여기 끼지 않는다.
    var isConsumable: Bool { consumesOnUse && !isStack }

    /// 남은 줄 수. 쓰면 지우기가 아니면 nil(카드에 개수를 보이지 않는다).
    /// 잠근 단축어는 풀어서 센다. 열쇠가 아직 없으면 모른다(nil).
    var remainingUses: Int? {
        guard isConsumable else { return nil }
        let plain = SecureMemoCrypto.isEncrypted(value) ? SecureMemoCrypto.decrypt(value) : value
        return plain.map { ConsumableLines.lines(in: $0).count }
    }

    /// 글도 함께 담은 그림이라, 키보드에서 누르면 글은 바로 들어가고 그림은 클립보드에 얹힌다.
    /// 잠근 글과 빈칸이 남은 틀은 아니다. 그 길은 인증도 빈칸 채우기도 거치지 않는다.
    var entersTextWithImage: Bool {
        contentType == .mixed && !isSecure && !isTemplate && !value.isEmpty
    }

    /// 쓰면 지우기를 마지막 줄까지 다 썼다. 넣을 것이 없으니 누르면 아무것도 넣지 않는다.
    /// 단축어는 남아 있어 편집 화면에서 쓴 줄을 되살릴 수 있다.
    var isUsedUp: Bool {
        guard isConsumable else { return false }
        // 잠근 것도 다 쓰면 본문을 평문 빈 글로 둔다(`MemoStore.consumed`). 그래서 풀지 않고 안다.
        if SecureMemoCrypto.isEncrypted(value) { return false }
        return ConsumableLines.lines(in: value).isEmpty
    }

    /// 만료일이 지났다. 만료일 **그날까지는** 쓸 수 있다.
    var isExpired: Bool { isExpired(now: Date()) }

    func isExpired(now: Date, calendar: Calendar = .current) -> Bool {
        guard let expiresAt else { return false }
        return calendar.startOfDay(for: now) > calendar.startOfDay(for: expiresAt)
    }

    /// 지금은 쓸 수 없다(다 썼거나 기간이 지났다). 값을 내주는 길은 모두 이것을 먼저 본다.
    var isUnusable: Bool { isUsedUp || isExpired }

    /// 이번에 넣을 글. 쓰면 지우기면 첫 줄, 아니면 본문 전체.
    /// - Parameter plain: 잠근 단축어를 푼 값. 넘기지 않으면 저장된 본문을 쓴다.
    func textToUse(plain: String? = nil) -> String {
        let source = plain ?? value
        guard isConsumable else { return source }
        return ConsumableLines.next(in: source) ?? source
    }
}
