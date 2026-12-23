# 목록을 굴리다 메인 스레드가 멈추지 않는 워치독 (0x8BADF00D)

2026-12-24 · 2026.51.2(빌드 73) · iPhone15,3 iOS 26.0.1 **한 대에서 하루에 7건**

## 확인한 것

- 종료 사유는 "Failed to terminate gracefully after 5.0s". 그 5초 동안 앱이 CPU 를 5초 넘게 썼다. 기다린 것이 아니라 **계속 돌고 있었다.**
- 스택을 dSYM 으로 풀면 `ClipKeyboardList.body` 아래 `allTabScrollView(memos:tab:)` 를 되풀이해 그리는 중이다.

## 의심한 것 (재현하지 못했다)

`trackPageScroll` 이 제목을 접고 펴는 문턱이 하나(44pt)였다. 판정에 쓰는 거리에는 위 여백(`contentInsets.top`)이 들어가는데,
제목을 접으면 그 여백이 줄어 거리도 준다. 문턱 바로 위에서 접으면 거리가 문턱 아래로 떨어져 도로 펴지고, 펴면 다시 접힌다.
`KEYBOARD_LAUNCH_INCOMPLETE_STAGES.md` 에 이미 같은 의심을 적어 두고 확인될 때까지 두었던 자리다.

## 고친 것

문턱을 둘로 갈랐다(`TitleScrollZone`). 44pt 를 넘으면 접고, 4pt 아래로 돌아와야 편다. 사이에서는 지금 모습을 둔다.
여백이 40pt 까지 바뀌어도 판정이 뒤집히지 않는다(`StabilityHardeningTests/testTitleCollapseDoesNotFlipBackWhenInsetChanges`).

보이는 차이: 접힌 제목은 거의 맨 위까지 올라와야 다시 커진다.

⚠️ 이 고리가 그 7건의 원인이라는 증거는 없다. 다음 버전에서 같은 스택이 또 오면 다른 곳을 본다.
