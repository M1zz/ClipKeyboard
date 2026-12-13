# docs

이 폴더는 두 가지를 겸합니다. **밖으로 나가는 웹 페이지**와 **안에서 보는 글**입니다.
그래서 규칙이 하나 있습니다.

## ⚠️ 루트에 있는 것은 옮기지 않는다

이 폴더는 GitHub Pages 의 소스입니다. 루트의 파일은 그대로 주소가 됩니다.
`docs/tutorial.html` 은 `m1zz.github.io/ClipKeyboard/tutorial.html` 이고, 그 주소는
앱 안과 App Store 에 이미 적혀 있습니다. 옮기면 조용히 깨집니다.

| 루트에 남는 것 | 주소 |
| --- | --- |
| `index.html` | 소개 페이지 (영어). **만든 파일이다** (`docs/site/` 의 글을 DeployBar `sitegen` 이 페이지로) |
| `tutorial.html` | 사용 가이드 (앱 안에서 연다) |
| `privacy.html` · `terms.html` | 개인정보 처리방침 · 이용약관 (App Store 에 등록된 주소) |
| `accessibility.html` | 접근성 안내 |
| `screens.html` · `media/screens/` | 화면 지도 (기능별 위계와 캡처, 만드는 사람용) |
| `acquisition.html` | 유입 경로 지도 (앱에 닿는 길 전부와 재는 법, 소개 페이지에서 링크 없음) |
| `favicon.png` · `app-icon.png` · `media/` | 위 페이지가 쓰는 자산 |
| `<언어>/index.html` | 언어별 소개 (App Store 언어별 마케팅 URL). **만든 파일이다** (`sitegen`). `en/index.html` 만은 루트로 넘기는 페이지 |
| `<언어>/privacy.html` · `tutorial.html` | 언어별 개인정보 처리방침 · 사용 가이드. **만든 파일이다** (`i18n/build.mjs`) |
| `guides/` · `sitemap.xml` | 검색으로 들어오는 길: "○○ 하는 법" 글(영어 · 스페인어 · 한국어)과 사이트맵. **만든 파일이다** (원본은 `guides/build.py` 의 GUIDES, `python3 docs/guides/build.py`) |

언어 폴더(`ko/` `en/` `ja/` …)는 손으로 고치지 않습니다.

- 소개 페이지(`index.html` · `<언어>/index.html`)의 원본은 `site/` 입니다(`site.json` 과 언어마다 `<언어>.json`, 체험 `demo.js` · `demo.css`).
  고쳤으면 `python3 ~/Documents/workspace/Auto/DeployBar/scripts/sitegen/sitegen.py .` 을 다시 돌려 함께 커밋합니다.
  `sitegen.css` · `img/` · `demo.*` 도 그때 만들어집니다.
- 개인정보 처리방침 · 사용 가이드는 루트의 `privacy.html` · `tutorial.html` 이 원본이고(루트 사전에 없는 언어의 글은
  `i18n/<언어>/*.json`), `node docs/i18n/build.mjs` 가 언어마다 고정된 페이지를 만듭니다. 루트 주소는 x-default 로 그대로 둡니다.

새 글은 아래 폴더 중 하나에 넣습니다. 웹으로 나갈 페이지가 아니라면 루트에 두지 않습니다.

## 폴더

### [release-notes/](release-notes/)

버전마다 하나씩. 앱 스토어 "이번 버전의 새로운 기능" 칸에 그대로 붙여 넣을 문안과
그 버전의 심사·배포 메모입니다. 파일 이름은 버전뿐입니다(`5.0.2.md`, 맥은 `5.0.2-macos.md`).
문안은 **특수기호를 쓰지 않은 평문**으로 씁니다. 쓰는 규칙은 [그 폴더의 README](release-notes/README.md).

`HISTORY.md` 는 저장소용 누적 기록입니다(예전 루트의 `RELEASE_NOTES.md`).

### [postmortem/](postmortem/)

죽거나 멈춘 기록. **무엇이 원인이었고 무엇을 못 밝혔는지**까지 적습니다.
같은 함정을 다시 밟지 않으려고 두는 글이라, 여기 적힌 규칙은 대개
`scripts/` 의 검사 스크립트와 짝을 이룹니다.

- `LAUNCH_WATCHDOG_4_4_6.md` - 런치 중 워치독. `CKContainer(identifier:)` 가 메인에서 기다렸다
- `HANG_PASTEBOARD_5_0_1.md` - 1.28초 멈춤. 클립보드를 메인에서 읽고 있었다 (원인 미확정)
- `OFF_MAIN_PUBLISH_5_0_6.md` - 배경 발행 경고. 경고가 가리킨 줄은 범인이 아니었다
- `KEYBOARD_SYSTEM_CHROME_5_0_6.md` - iOS 26 이 우리 뷰 밖에 그리는 지구본 줄. 높이·배경색이 어긋났다
- `CRASH_REPORT_SCHEMA.md` - 앱이 모으는 크래시 기록의 형식

### [engineering/](engineering/)

개발하며 알아낸 것과 설정 절차.

- `RELEASE_PROCESS.md` - 올리는 절차
- `XCODE_CLOUD.md` · `SHARED_SETUP.md` - 빌드와 저장소 설정
- `TESTING_GUIDE.md` · `TEST_RESULTS.md` - 시험
- `CONTROL_CENTER_APP_LAUNCH.md` · `FEEDBACK_CLOUDKIT.md` · `USAGE_STATS_HUB.md` - 기능별 기록
- `SECURITY_NOTES.md` · `SEEDING-GUIDE.md` · `usage-spec.json` · `data-model-uml.html`

### [design/](design/)

디자인 가이드와 시스템 정리. 화면을 손보기 전에 `DESIGN_GUIDE.md` 를 먼저 봅니다.

### [product/](product/)

기획과 점검. 명세(`FEATURE_SPEC.md` · `FUNCTIONAL_SPEC.md`), 접기 기준(`KILL_CRITERIA.md`),
심사 답변(`APP_PRIVACY_ANSWERS.md`), 체크리스트들. `qa-4.4.5.html` 도 여기 있습니다.

`process/` 는 문제 정의부터 솔루션까지 설계 과정을 남기는 자리입니다(`design-canvas.html`).
FeedbackHubViewer 가 이 폴더를 지켜보다가 "설계" 칸에서 엽니다.

### [marketing/](marketing/)

알리는 글. ASO, Apple 피처링 제출 문안, 블로그와 커뮤니티 글, 스크린샷(`screenshots/`).

## 코드에서 문서를 가리킬 때

저장소 루트 기준 경로로 적습니다. 주석에서든 스크립트에서든 같습니다.

```swift
//  기록: docs/postmortem/HANG_PASTEBOARD_5_0_1.md
```
