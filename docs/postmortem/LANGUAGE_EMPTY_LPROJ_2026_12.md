# 2026-12 영국 영어 기기에서 앱이 한국어로 나왔다

사용자 의견(2026-12-14, 기기 언어 English (UK)):

```
App is shown in Korean. This Send Feedback page is in English though.
But other screens are in Korean.
```

설정 화면이 통째로 한국어였고, `Support the Developer` 줄과 의견 보내기 화면만 영어였다.

## 무엇이 일어났나

1. `ClipKeyboard/AppShortcuts.xcstrings`(Siri 단축어 문구 9줄)에 `en-GB` 번역이 들어 있었다.
   영어와 글자가 똑같은 줄이었고, `i18n/config.json` 에서 en-GB 는 켜져 있지 않았다.
   (`861bc1b4` 에서 "모든 언어 Siri 문구" 를 넣을 때 같이 들어왔다. 맥 앱 카탈로그를 본뜬 것으로 보인다.)
2. Xcode 는 카탈로그에 언어가 하나라도 있으면 그 `.lproj` 폴더를 만든다.
   앱에 `en-GB.lproj/AppShortcuts.strings` 만 든 폴더가 생겼다.
3. iOS 는 **폴더가 있는지만 보고** 언어를 고른다. 영국 영어 기기에서
   `Bundle.main.preferredLocalizations` 는 `["en-GB", "en"]` 이 됐다.
4. `en-GB.lproj` 에는 `Localizable.strings` 가 없다. 표가 없으면 `NSLocalizedString` 은
   **키를 그대로** 돌려준다. 이 저장소의 키는 한국어 원문이다(`sourceLanguage: ko`).
5. LeeoKit 화면은 자기 번들(`LeeoKit_LeeoKit.bundle`)에 en-GB 폴더가 없어 `en` 을 골랐다.
   그래서 그 화면만 영어로 나왔다.

```
old build, preferences ["en-GB"]  → ["en-GB", "en"]  "설정" → "설정"
new build, preferences ["en-GB"]  → ["en"]           "설정" → "Settings"
```

## 왜 몰랐나

- 개발 · 시험 기기는 한국어 아니면 `en-US` 였다. 지역 변형을 고른 기기로 본 적이 없다.
- `i18n.py check` 는 `Localizable.xcstrings` 만 봤다. 단축어 카탈로그는 검사 밖이었다.
- 빠진 글자는 "번역 안 됨" 이 아니라 "한국어가 나옴" 으로 보인다. 개발자 눈엔 정상이다.

## 대책 (세 겹)

| 겹 | 무엇 | 어디 |
| --- | --- | --- |
| 원본 | 아이폰 카탈로그(`*.xcstrings`, `Mac/` 빼고)에 켜지 않은 언어가 있으면 막는다 | `scripts/i18n.py check` (커밋 훅 · predeploy) |
| 빌드 결과 | 앱과 모든 확장의 `.lproj` 마다 Localizable 이 있는지, 지역 변형 기기 언어(en-GB · en-AU · es-MX · pt-PT · zh-HK ...)가 글자 있는 폴더로 가는지 본다 | `ClipKeyboardTests/LocalizationBundleTests.swift` (predeploy 의 전체 시험) |
| 실행 중 | 기기 설정을 따를 때 iOS 가 고른 폴더에 글자가 없으면, 고른 순서에서 글자가 든 다음 폴더(없으면 영어)로 읽는다 | `AppLanguage.textLocalizationFallback` (앱 · 키보드가 뜰 때) |

원본 검사가 놓쳐도(패키지 · Info.plist 문구 · Xcode 가 지역을 더함) 빌드 결과 시험이 잡고,
그것마저 지나 배포되더라도 사용자는 한국어 대신 영어(또는 가까운 언어)를 본다.

## 다음에 언어를 다룰 때

- 언어는 `i18n/config.json` 의 `enabled` 로만 켠다. 카탈로그에 손으로 언어를 더하지 않는다.
- 카탈로그에서 언어를 빼도 **이어 빌드(incremental)** 한 앱에는 옛 `.lproj` 가 남는다(App Intents 가
  `nlu.appintents` 를 계속 채운다). 그래서 `LocalizationBundleTests` 가 이어 빌드에서 떨어질 수 있다.
  그 폴더만 지우거나 Clean Build 하면 된다. 아카이브는 처음부터 빌드하므로 배포본에는 남지 않는다.
- 맥(`Mac/`)은 원본 언어가 영어라 빈 폴더가 생겨도 영어가 나온다. 아이폰은 원본이 한국어라
  같은 실수가 **한국어 노출** 이 된다. 아이폰 쪽이 더 위험하다.
