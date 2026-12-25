//
//  HelpSettingsView.swift
//  ClipKeyboard
//
//  설정 > 사용법과 문의
//

import SwiftUI
import LeeoKit

/// 사용법과 문의 - 막혔을 때 갈 곳.
///
/// ⚠️ 예전 이름은 "도움말과 문의" 였다. 튜토리얼과 "그거 아세요?" 가 여기 있는 줄 몰라서
///    "설정 어디로 갔어?" 가 나왔다. 배우는 것이 대부분이라 '사용법' 을 앞에 세운다.
///    맨 아래의 처리방침·약관·버전은 예전 "앱 정보" 에서 옮겨 왔다.
/// 예전에는 배우는 길이 셋으로 흩어져 있었다(튜토리얼 다시 하기는 단축어 관리에,
/// 사용 가이드는 도움말에, 활용 사례는 양쪽에).
struct HelpSettingsView: View {

    @Environment(\.appTheme) private var theme
    /// 튜토리얼 다시 하기 확인 - 무엇이 지워지고 무엇이 남는지 먼저 알린다.
    @State private var showTutorialRestartConfirm = false
    /// 마스터(개발자) 모드 - 버전 행을 7번 탭하면 토글. 설정 첫 화면에 개발자 섹션이 열린다.
    @AppStorage(DefaultsKey.masterModeEnabled) private var masterModeEnabled: Bool = false
    @State private var versionTapCount = 0
    @State private var showMasterModeAlert = false

    var body: some View {
        List {
            learnSection
            contactSection
            legalSection
        }
        .settingsCategoryChrome(title: NSLocalizedString("사용법과 문의", comment: "Settings section: how to use the app, tips and contact"))
        .alert(NSLocalizedString("튜토리얼을 다시 할까요?", comment: "Restart tutorial alert title"),
               isPresented: $showTutorialRestartConfirm) {
            Button(NSLocalizedString("다시 하기", comment: "Restart tutorial confirm")) {
                TutorialReset.restartAll()
            }
            Button(NSLocalizedString("취소", comment: "Cancel"), role: .cancel) { }
        } message: {
            Text(NSLocalizedString("준비된 단축어·템플릿·스택을 다시 하나씩 눌러보며 안내해요. 목록의 단축어는 그대로 남아요.", comment: "Restart tutorial alert message"))
        }
        .alert(
            masterModeEnabled
                ? NSLocalizedString("개발자 모드가 켜졌어요", comment: "Master mode enabled alert")
                : NSLocalizedString("개발자 모드가 꺼졌어요", comment: "Master mode disabled alert"),
            isPresented: $showMasterModeAlert
        ) {
            Button(NSLocalizedString("확인", comment: "OK"), role: .cancel) { }
        } message: {
            if masterModeEnabled {
                Text(NSLocalizedString("지원 섹션에 '접수된 피드백' 메뉴가 나타납니다.", comment: "Master mode enabled message"))
            }
        }
    }

    // MARK: - 섹션

    /// 스스로 알아보는 길.
    private var learnSection: some View {
        Section {
            FoldLink(destination: TutorialView()) {
                Label(NSLocalizedString("사용 가이드", comment: "User guide"),
                      systemImage: AppSymbol.bookClosed)
            }
            // 한 번 배우고 끝이 아니다 - 몇 달 만에 열어 본 사람은 템플릿이 뭐였는지
            // 기억하지 못한다. 그때 다시 볼 길이 없으면 "예전엔 됐는데"로 끝난다.
            Button {
                HapticManager.shared.light()
                showTutorialRestartConfirm = true
            } label: {
                Label(NSLocalizedString("튜토리얼 다시 하기", comment: "Restart the tutorial"),
                      systemImage: "graduationcap")
                    .foregroundColor(theme.text)
            }
            // 띄엄띄엄 오는 안내에는 반드시 다시 볼 자리가 있어야 한다 - 정작 필요해진 날
            // ("그때 잠글 수 있다고 하지 않았나?") 찾을 길이 없으면 안 알려 준 것과 같다.
            FoldLink(destination: DidYouKnowListView()) {
                Label(NSLocalizedString("그거 아세요?", comment: "Did you know header"),
                      systemImage: "lightbulb")
            }
            FoldLink(destination: AccessibilityGuideView()) {
                Label(NSLocalizedString("손쉬운 사용", comment: "Accessibility guide settings entry"),
                      systemImage: AppSymbol.figureWalkCircle)
            }
            // 다른 앱의 공유 창에서 클립키보드를 맨 앞에 두는 법 (LeeoKit). 맥에서는 서지 않는다.
            LeeoShareFavoriteRow()
                .leeoStyle(theme.leeoStyle)
            // 업데이트 직후 1회 뜨는 WhatsNew 와 달리 언제든 다시 볼 수 있는 기록.
            FoldLink(destination: ChangelogView()) {
                Label(NSLocalizedString("변경사항", comment: "Changelog settings entry"),
                      systemImage: AppSymbol.clockArrowCirclepath)
            }
        }
    }

    /// 만든 사람에게 닿는 길.
    ///
    /// ⚠️ 피드백 보내기·리뷰 남기기는 여기 두지 않는다. 설정 첫 화면에 있다
    ///    (`SettingView.feedbackSection`). 같은 곳으로 가는 문이 둘이면 다른 화면인 줄 안다.
    private var contactSection: some View {
        Section {
            // 개발자 문의: 인스타그램 DM (이메일 문의는 설정 첫 화면의 피드백 보내기에서 처리)
            Link(destination: URL(string: "https://instagram.com/lee25_ios")!) {
                Label(NSLocalizedString("인스타그램 DM (@lee25_ios)", comment: "Instagram DM contact entry"),
                      systemImage: AppSymbol.paperplaneFill)
            }
        }
    }

    // MARK: - 약관과 버전

    /// 인앱결제가 있는 앱은 약관·처리방침을 앱 안에서 볼 수 있어야 한다(심사 대비).
    /// 처리방침 주소는 App Store Connect 에 등록한 것과 같아야 한다.
    private var legalSection: some View {
        Section {
            // 내 데이터는 어디에 - 사용 기록 보내기를 끄는 스위치가 여기 있다 (LeeoKit).
            FoldLink(destination: LeeoDataPromiseView<ClipKeyboardSpec>()) {
                Label(LeeoDataPromiseText.entry, systemImage: AppSymbol.lockShield)
            }
            if let url = URL(string: Constants.inAppWebURL(Constants.privacyPolicyURL)) {
                Link(destination: url) {
                    Label(NSLocalizedString("개인정보 처리방침", comment: "Privacy policy settings entry"),
                          systemImage: AppSymbol.lockShield)
                }
            }
            if let url = URL(string: Constants.inAppWebURL(Constants.termsOfUseURL)) {
                Link(destination: url) {
                    Label(NSLocalizedString("이용약관", comment: "Terms of use settings entry"),
                          systemImage: AppSymbol.docText)
                }
            }
            HStack {
                Text(NSLocalizedString("버전", comment: "Version label"))
                    .foregroundColor(theme.textMuted)
                Spacer()
                Text(appVersion).foregroundColor(.primary)
            }
            .contentShape(Rectangle())
            .onTapGesture { handleVersionTap() }
        }
    }

    // MARK: - 버전

    /// 버전 행 7번 탭 → 마스터(개발자) 모드 토글.
    private func handleVersionTap() {
        versionTapCount += 1
        guard versionTapCount >= 7 else { return }
        versionTapCount = 0
        masterModeEnabled.toggle()
        HapticManager.shared.light()
        showMasterModeAlert = true
    }

    // 앱 버전 정보를 Info.plist에서 자동으로 가져오기
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
    }
}
