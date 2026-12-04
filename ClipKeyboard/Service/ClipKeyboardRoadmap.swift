//
//  ClipKeyboardRoadmap.swift
//  ClipKeyboard
//
//  **앞으로 만들 것**의 원본. 설정 ▸ 앞으로 만들 기능(`LeeoRoadmapView`)이 이 목록을 그대로 보여 준다.
//
//  ⚠️ 개발하다 "이건 다음에" 가 생기면 **여기에 한 줄을 더한다.** 코드의 TODO 주석으로만 남기지 않는다.
//     - 새 항목: `.planned`. 손대기 시작하면 `.building`. **내보내면 목록에서 뺀다.**
//       이 화면은 '앞으로 만들 기능' 이라 이미 나온 것이 남으면 안 만든 것처럼 읽힌다(2026-10 사용자).
//       무엇이 언제 나왔는지는 릴리즈 노트(RELEASE_NOTES.md · docs/release-notes/)가 기록한다.
//     - id 는 한 번 정하면 바꾸지 않는다(문구는 바꿔도 된다).
//     - 문구는 사용자 말로 쓴다(내부 이름 · 기술 용어 금지). 번역은 `scripts/i18n.py` 가 한다.
//     - 사용자에게 보일 만한 것만 적는다. 리팩터링 · 시험 · 빌드 설정은 `.sprintcommander/tasks.json` 의 몫이다.
//     규칙: docs/engineering/ROADMAP.md
//

import SwiftUI
import LeeoKit

extension ClipKeyboardSpec {
    static var roadmap: [LeeoRoadmapItem] {[
        // MARK: 만들고 있어요
        .init(id: "a11y.contrast", status: .building,
              title: NSLocalizedString("보기 편한 색과 대비", comment: "Roadmap item: better colors and contrast"),
              detail: NSLocalizedString("대비를 높이거나 색을 구별하기 어려워도 내용을 알아볼 수 있어요.", comment: "Roadmap item detail: colors and contrast")),
        .init(id: "keyboard.fieldfit", status: .building,
              title: NSLocalizedString("필요한 칸에서 맞는 단축어 먼저", comment: "Roadmap item: suggest the matching shortcut in card number, email, address fields"),
              detail: NSLocalizedString("카드번호·이메일·주소 칸에 들어가면 그 단축어를 맨 앞에 보여 줘요.", comment: "Roadmap item detail: field-aware shortcut suggestions")),
        .init(id: "keyboard.typed", status: .building,
              title: NSLocalizedString("치면 떠오르는 단축어", comment: "Roadmap item: shortcut suggestions above the keys while typing its name"),
              detail: NSLocalizedString("단축어 이름이나 아이폰 텍스트 대치를 치면 자판 위에 띄워요. 누르면 바로 들어가요.", comment: "Roadmap item detail: typed-name shortcut suggestions")),
        .init(id: "keyboard.hanzi", status: .building,
              title: NSLocalizedString("중국어 한자 입력", comment: "Roadmap item: typing Chinese characters with Pinyin or Zhuyin on the typing keyboard"),
              detail: NSLocalizedString("병음이나 주음을 치면 자판 위에 한자 후보가 떠요. 긴 문장도 한 번에 바꿔요.", comment: "Roadmap item detail: Pinyin and Zhuyin are the Chinese input methods; candidates appear above the keys")),

        .init(id: "snippet.video", status: .building,
              title: NSLocalizedString("동영상 단축어", comment: "Roadmap item: save a video as a shortcut and copy it from the keyboard"),
              detail: NSLocalizedString("자주 보내는 동영상을 담아 두고 키보드에서 누르면 복사돼요. 대화창에 붙여넣어 보내요.", comment: "Roadmap item detail: video shortcuts are copied, then pasted into the chat")),

        .init(id: "image.dates", status: .building,
              title: NSLocalizedString("쿠폰 만료 미리 알림", comment: "Roadmap item: reminders before the expiry date read from coupon images saved as shortcuts"),
              detail: NSLocalizedString("이미지 단축어에 적힌 쿠폰 만료일이나 날짜를 읽어, 그날이 오기 전에 알려요.", comment: "Roadmap item detail: dates are read from image shortcuts on device and a reminder is sent before that date")),
        .init(id: "clipboard.suggest", status: .building,
              title: NSLocalizedString("복사한 글에 맞는 단축어 제안", comment: "Roadmap item: when making a shortcut from copied text, the app suggests a fitting name and a cleaned-up value"),
              detail: NSLocalizedString("복사한 글이 이메일인지 링크인지 계좌인지 보고 이름을 지어 주고, 값도 쓰기 좋게 다듬어요.", comment: "Roadmap item detail: recognizes email, link, bank account in copied text, names the shortcut and cleans the value")),

        // MARK: 다음에 만들어요
        .init(id: "snippet.video.sync", status: .planned,
              title: NSLocalizedString("다른 기기에서도 동영상 단축어", comment: "Roadmap item: sync video shortcuts' video files through iCloud"),
              detail: NSLocalizedString("지금은 동영상이 만든 기기에만 있어요. iCloud로 다른 기기에도 옮겨요.", comment: "Roadmap item detail: video files currently stay on the device that made them")),
        .init(id: "keyboard.fieldfit.typing", status: .planned,
              title: NSLocalizedString("글자를 칠 때도 맞는 단축어", comment: "Roadmap item: field-aware suggestions also while typing on the letter keys"),
              detail: NSLocalizedString("자판으로 치는 중에도 카드번호 칸이면 카드 단축어를 위에 띄워요.", comment: "Roadmap item detail: field-aware suggestions above the letter keys")),
        .init(id: "keyboard.autocorrect", status: .planned,
              title: NSLocalizedString("자동 고침과 낱말 추천", comment: "Roadmap item: autocorrect and word suggestions"),
              detail: NSLocalizedString("틀린 글자를 고쳐 주고, 칠 낱말을 미리 보여 줘요.", comment: "Roadmap item detail: autocorrect and suggestions")),
        .init(id: "keyboard.typo.learn", status: .planned,
              title: NSLocalizedString("내 손에 맞춰 덜 틀리는 자판", comment: "Roadmap item: the typing keyboard learns the user's touch habits so fewer wrong keys are hit"),
              detail: NSLocalizedString("자주 지우고 다시 치는 키를 기억해, 쓸수록 덜 틀리게 눌려요.", comment: "Roadmap item detail: learns from keys the user often deletes and retypes")),
        .init(id: "keyboard.phrases", status: .planned,
              title: NSLocalizedString("자주 쓰는 말 이어서 추천", comment: "Roadmap item: suggests the phrase the user usually types next"),
              detail: NSLocalizedString("내가 자주 이어 쓰는 말을 기억해 자판 위에 띄워요. 기억한 것은 이 기기 밖으로 나가지 않아요.", comment: "Roadmap item detail: learned phrases are suggested above the keys and never leave the device")),
        .init(id: "keyboard.kanji", status: .planned,
              title: NSLocalizedString("일본어 한자 변환", comment: "Roadmap item: Japanese kana to kanji conversion on the typing keyboard"),
              detail: NSLocalizedString("가나를 치면 한자 후보를 보여 줘요.", comment: "Roadmap item detail: kana to kanji conversion candidates")),
        .init(id: "sync.stable", status: .planned,
              title: NSLocalizedString("기기 간 동기화 정식판", comment: "Roadmap item: stable cross-device sync"),
              detail: NSLocalizedString("지금은 베타예요. 더 안정되게 다듬어 정식으로 열어요.", comment: "Roadmap item detail: stable sync")),
        .init(id: "sync.conflict", status: .planned,
              title: NSLocalizedString("동기화가 엇갈릴 때 고르는 화면", comment: "Roadmap item: sync conflict picker"),
              detail: NSLocalizedString("두 기기에서 같은 단축어를 고쳤을 때 어느 쪽을 남길지 직접 골라요.", comment: "Roadmap item detail: sync conflict picker")),
        .init(id: "link.preview", status: .planned,
              title: NSLocalizedString("링크 단축어 미리보기", comment: "Roadmap item: link previews"),
              detail: NSLocalizedString("저장한 링크의 제목과 그림을 목록에서 바로 보여 줘요.", comment: "Roadmap item detail: link previews")),
        .init(id: "siri-ai", status: .planned,
              title: NSLocalizedString("앱 이름 없이 Siri에게", comment: "Roadmap item: siri-ai"),
              detail: NSLocalizedString("Siri에게 앱 이름을 말하지 않아도 단축어를 찾아 바로 복사해요.", comment: "Roadmap item detail: siri-ai")),
        .init(id: "a11y.voiceover", status: .building,
              title: NSLocalizedString("VoiceOver로 더 편하게", comment: "Roadmap item: better VoiceOver support"),
              detail: NSLocalizedString("화면 읽기 기능이 단추와 내용을 빠짐없이, 알맞은 순서로 읽어 줘요.", comment: "Roadmap item detail: better VoiceOver support")),
        .init(id: "a11y.largetext", status: .building,
              title: NSLocalizedString("큰 글씨에 맞춘 화면", comment: "Roadmap item: layouts that fit large text sizes"),
              detail: NSLocalizedString("글자 크기를 키워도 잘리지 않고 보기 좋게 다시 배치돼요.", comment: "Roadmap item detail: large text layouts")),

    ]}
}

// MARK: - 화면

/// 설정 ▸ 앞으로 만들 기능. "이런 기능이 있으면 좋겠어요" 는 기능 제안으로 시작하는 피드백 창을 연다.
struct RoadmapScreen: View {
    @Environment(\.appTheme) private var theme
    @State private var showFeedback = false

    var body: some View {
        LeeoRoadmapView<ClipKeyboardSpec>(onSuggest: { showFeedback = true })
            .leeoStyle(theme.leeoStyle)
            .sheet(isPresented: $showFeedback) {
                NavigationStack {
                    FeedbackView(origin: .settings, initialType: .feature)
                }
            }
    }
}
