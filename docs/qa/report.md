# 클립키보드 QA 보고서

- 날짜: 2026-12-13
- 검사한 커밋: b22ce3d1
- 판정: **사람이 봐야 함** (확인된 앱 버그는 0건이지만 검사를 다 하지 못했다. 이 Mac 이 크게 과부하라 도중에 멈췄다)

## 막힘

검사 도중 이 Mac 이 응답하지 못할 만큼 느려졌다(부하 평균 약 930, 멈춘 프로세스 60개 넘음, 디스크 98% 참).
다른 세션의 시험(서로나침반 `xcodebuild test`, 20:44 시작)이 다른 시뮬레이터를 하나 더 띄워 함께 돌고 있었고,
두 시뮬레이터의 SpringBoard 가 CPU 를 150% 넘게 썼다. `simctl` 과 `top` 도 60초 안에 끝나지 않았다.
QA 시험은 `testKeyboardPreviewInsertsShortcut` 에서 앱을 다시 켜다 멈춰 40분 제한에 걸렸다(앱 탓이 아니다).
더 돌리면 Mac 을 더 무겁게 할 뿐이라 거기서 멈췄다. 다른 세션의 시뮬레이터와 시험은 건드리지 않았다.

## 버그

확인된 앱 버그 없음.

가려 볼 것 1건(버그로 단정하지 않음):

1. **다른 곳에서 복사한 글이 임시함에 들어오지 않는다** (한국어)
   - 한 일: 시험 쪽에서 클립보드에 `qa…@example.com` 을 넣고 앱을 새로 켠 뒤 임시함 탭을 열었다.
   - 기대: 스토어 설명 "스마트 클립보드: 복사한 것이 자동으로 분류됩니다" 대로 그 이메일이 임시함에 이메일로 들어온다.
   - 실제: 임시함에는 앱 안에서 카드를 눌러 복사한 글만 있고, 바깥에서 복사한 이메일은 없다. 붙여넣기 허용을 묻는 창도 뜨지 않았다.
   - 스크린샷: `docs/qa/shots/inbox-external-copy-missing.jpg`
   - 가를 점: 바깥에서 복사한 것을 키보드를 쓸 때만 걷어 가는 설계라면 버그가 아니다. 그렇다면 스토어 문구가 실제보다 넓게 약속한다.
     실기기에서 사파리 등에서 복사한 뒤 클립키보드 키보드를 열고 임시함을 보면 가려진다.

## 확인한 것

| 영역 | 통과 | 내용 |
| --- | --- | --- |
| 데이터 저장 | 3 | 새로 만든 단축어 · 이름을 고친 단축어 · 지운 단축어가 앱을 강제로 끄고 다시 켠 뒤에도 그대로다(옛 이름은 사라지고, 지운 것은 돌아오지 않는다) |
| 핵심 기능 | 0 | 위 저장 시험이 "단축어 만들기 · 고치기 · 지우기" 길을 함께 지난다 |
| 다국어 | 0 | 돌리지 못함 |
| 버튼 | 0 | 돌리지 못함 |

앞선 QA 세션의 실패 2건은 **시험이 틀린 것**이라 시험을 고쳤다(다시 돌리지는 못함):
- 설정 저장 시험: 목록 판에서 아래 탭이 `목록 · 임시함 · 설정` 셋인데 두 번째(임시함)를 설정으로 알고 눌렀다. 이제 톱니 아이콘으로 찾는다.
- 키보드 판 시험: 목록 판의 키보드 단추를 눌러도 판이 바뀌지 않았고, 시험은 목록의 카드를 키로 잘못 알고 눌렀다. 이제 키보드 판으로 켜서 본다.
  (목록 판의 키보드 단추를 눌러도 화면이 그대로였던 것 자체는 버튼 시험에서 다시 볼 것)

## 사람이 볼 것

- 다른 앱(카카오톡 · 메일 · 사파리) 안에서 클립키보드 키보드로 단축어 넣기: 시뮬레이터 시험으로는 다른 앱의 키보드를 못 다룬다
- 보안 단축어의 Face ID 잠금 · 풀기: 실물 Face ID
- 문자 인식(카드 · 서류 찍기): 카메라
- iCloud 백업 · 다른 기기에서 되살리기: 실제 iCloud 계정
- Pro 결제 · 구독 · 선물: 실제 결제
- 위 "바깥에서 복사한 글" 이 임시함에 들어오는 조건

## 못 한 것

과부하로 멈춰 아래는 돌리지 못했다. 시험은 써 두었다(`ClipKeyboardUITests/QA/`).

- 핵심 기능: 카드를 한 번 눌러 복사(`testTapCopiesBody`), 템플릿 빈칸 채우기(`testTemplateFillsPlaceholder`),
  템플릿에 넣은 값이 다시 켠 뒤 남는지(`testTemplateValueRememberedAfterRelaunch`), 키보드 판에서 키로 넣기(`testKeyboardPreviewInsertsShortcut`)
- 스택(값 여러 개를 순서대로): 만드는 길을 찾지 못해 시험을 쓰지 않았다
- 설정 저장: 켜고 끄기가 다시 켠 뒤 남는지(`testSettingToggleSurvivesRelaunch`)
- 다국어 ko · en-US · ar: `QALocaleTests` (첫 화면 · + 메뉴 · 새 단축어 · 키보드 판 · 임시함 · 설정과 그 갈래를 돌며 다른 언어 글 · 키 이름을 잡고 스크린샷을 남긴다)
- 나머지 언어(en-GB · zh-Hans · zh-Hant · ru · ja · es-MX · de-DE · th · vi · fr-FR · it · pt-BR · cs · da · el · fi · id · nb · nl · pl · sv · tr): 이번 범위 밖
- 버튼: `QAButtonTests` (설정 갈래마다 안의 단추, 첫 화면 + 메뉴 항목, 카드 길게 누르기 메뉴 항목)

다시 돌릴 때(한 번에 하나, Mac 이 한가할 때):

```
xcodebuild test -workspace ClipKeyboard.xcworkspace -scheme ClipKeyboardUITests \
  -destination 'id=<부팅된 iPhone>' -parallel-testing-enabled NO \
  -only-testing:ClipKeyboardUITests/QACoreTests -only-testing:ClipKeyboardUITests/QALocaleTests \
  -only-testing:ClipKeyboardUITests/QAButtonTests
```

화면 계층과 스크린샷은 `/tmp/ckqa/` 에 남는다(다국어 검사 결과는 `locale-<언어>-hits.txt`, 버튼 기록은 `buttons-*.txt`).
