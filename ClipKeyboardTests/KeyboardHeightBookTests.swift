//
//  KeyboardHeightBookTests.swift
//  ClipKeyboardTests
//
//  우리 키보드가 시스템 키보드와 같은 높이로 서는지 지킨다.
//
//  이 화면은 눈으로만 확인되는 종류라 시험이 특히 중요하다. 잘못된 높이는 크래시가 아니라
//  **위화감**으로 나타나서, 빌드가 초록이어도 아무도 모른 채 배포된다. 실제로 254 라는
//  고정값이 그렇게 오래 남아 있었다.
//
//  여기서 지키는 약속.
//   ① 가로와 세로가 따로 기록된다 (한 칸을 나눠 쓰면 돌아갈 때마다 어긋난다)
//   ② 어림값이 말이 되는 범위에 있고, 가로가 세로보다 낮다
//   ③ 믿을 수 없는 측정은 **안 적는다** (틀린 값이 굳는 것이 어림값보다 나쁘다)
//

import XCTest
import UIKit
@testable import ClipKeyboard

final class KeyboardHeightBookTests: XCTestCase {

    /// 바닥(아이폰 세로 43%)에 걸리지 않는 화면. 아이폰 세로는 시스템 키보드가 39~41% 라 늘 바닥에 닿아,
    /// 머리 줄 · 넉넉하게 · 조작 키 같은 계산은 여기서 본다(아이패드 세로).
    static let uncappedScreen = CGSize(width: 834, height: 1194)

    /// 시험이 쓴 값을 남기지 않는다. App Group 은 키보드도 읽는 진짜 저장소다.
    override func tearDown() {
        AppGroup.defaults?.removeObject(forKey: DefaultsKey.systemKeyboardHeights)
        AppGroup.defaults?.removeObject(forKey: DefaultsKey.keyboardHeightPreset)
        AppGroup.defaults?.removeObject(forKey: DefaultsKey.ownKeyboardHeights)
        super.tearDown()
    }

    // MARK: - ① 화면키

    func test_가로와_세로는_다른_칸에_적힌다() {
        let portrait = CGSize(width: 390, height: 844)
        let landscape = CGSize(width: 844, height: 390)

        XCTAssertNotEqual(KeyboardHeightBook.key(for: portrait),
                          KeyboardHeightBook.key(for: landscape),
                          "한 칸을 나눠 쓰면 회전할 때마다 서로의 값을 덮어쓴다")
        XCTAssertTrue(KeyboardHeightBook.key(for: portrait).hasSuffix("-P"))
        XCTAssertTrue(KeyboardHeightBook.key(for: landscape).hasSuffix("-L"))
    }

    func test_같은_기기는_같은_이름으로_묶인다() {
        // 짧은 변·긴 변으로 적으므로 기기 부분은 방향과 무관하게 같다.
        let portrait = KeyboardHeightBook.key(for: CGSize(width: 390, height: 844))
        let landscape = KeyboardHeightBook.key(for: CGSize(width: 844, height: 390))
        XCTAssertEqual(portrait.dropLast(2), landscape.dropLast(2))
    }

    // MARK: - ② 어림값

    func test_어림값이_말이_되는_범위에_있다() {
        let devices: [(name: String, size: CGSize)] = [
            ("iPhone SE", CGSize(width: 375, height: 667)),
            ("iPhone 13 mini", CGSize(width: 375, height: 812)),
            ("iPhone 15", CGSize(width: 393, height: 852)),
            ("iPhone 17 Pro", CGSize(width: 402, height: 874)),
            ("iPhone Pro Max", CGSize(width: 430, height: 932))
        ]
        for device in devices {
            let height = KeyboardHeightBook.fallbackHeight(for: device.size)
            // 화면의 4분의 1보다 낮으면 못 쓰고, 절반을 넘으면 화면을 잡아먹는다.
            // 5.0.6 에서 0.36 을 쓰다 짜부라졌다. 어느 기기의 실측 비율(0.37~0.41)보다도 낮았다.
            XCTAssertGreaterThan(height, device.size.height * 0.34, "\(device.name) 너무 낮다")
            XCTAssertLessThan(height, device.size.height * 0.45, "\(device.name) 너무 높다")
        }
    }

    func test_가로가_세로보다_낮다() {
        let portrait = KeyboardHeightBook.fallbackHeight(for: CGSize(width: 393, height: 852))
        let landscape = KeyboardHeightBook.fallbackHeight(for: CGSize(width: 852, height: 393))
        XCTAssertLessThan(landscape, portrait,
                          "가로에서 시스템 키보드는 훨씬 낮다. 세로 높이를 그대로 쓰면 화면을 덮는다")
    }

    func test_아이패드는_따로_잡는다() {
        let pad = KeyboardHeightBook.fallbackHeight(for: CGSize(width: 834, height: 1194))
        // 아이폰 비율(0.39)을 그대로 쓰면 465pt 로 지나치게 높아진다.
        XCTAssertLessThan(pad, 1194 * 0.36)
        XCTAssertGreaterThan(pad, 260)
    }

    func test_큰_화면에서도_울타리를_넘지_않는다() {
        let huge = KeyboardHeightBook.fallbackHeight(for: CGSize(width: 1024, height: 1366))
        XCTAssertLessThanOrEqual(huge, 420, "새 기기가 나와도 말이 되는 범위에 머물러야 한다")
    }

    // MARK: - 잰 값이 어림값을 이긴다

    func test_잰_값이_있으면_그것을_쓴다() {
        let size = CGSize(width: 393, height: 852)
        XCTAssertNil(KeyboardHeightBook.measuredHeight(for: size))

        KeyboardHeightBook.record(height: 301, for: size)

        XCTAssertEqual(KeyboardHeightBook.measuredHeight(for: size), 301)
        XCTAssertEqual(KeyboardHeightBook.totalHeight(for: size), 301,
                       "잰 값이 있는데 어림값을 쓰면 잰 의미가 없다")
    }

    func test_한_방향을_재도_다른_방향은_어림값을_쓴다() {
        let portrait = CGSize(width: 393, height: 852)
        let landscape = CGSize(width: 852, height: 393)
        KeyboardHeightBook.record(height: 301, for: portrait)

        XCTAssertEqual(KeyboardHeightBook.totalHeight(for: portrait), 301)
        XCTAssertNil(KeyboardHeightBook.measuredHeight(for: landscape),
                     "세로를 쟀다고 가로까지 안 것은 아니다")
    }

    // MARK: - ④ 시스템이 우리 뷰 밖에 그리는 몫은 빼고 요구한다

    /// iOS 26 은 지구본·받아쓰기 줄을 **우리 뷰 바깥에** 직접 그린다.
    /// 전체 높이를 그대로 요구하면 딱 그 줄만큼 키보드가 더 높아진다.
    /// 실제로 5.0.6 에서 키보드가 시스템 키보드보다 89pt 높게 섰다.
    func test_격자가_받는_몫은_시스템_키보드의_키_자리와_같다() {
        let size = Self.uncappedScreen
        KeyboardHeightBook.record(height: 336, for: size)

        let chrome = KeyboardHeightBook.systemChrome(for: size)
        let metrics = KeyboardHeightBook.ContentMetrics()
        let panel = KeyboardHeightBook.height(for: size, content: metrics)

        XCTAssertEqual(panel - metrics.headerHeight, 336 - chrome, accuracy: 0.01,
                       "머리 줄을 뺀 나머지가 시스템 키보드의 키 자리와 같아야 한다")
    }

    /// 5.0.6 에서 판이 짜부라진 이유. 시스템 키보드와 **똑같이** 세우면, 시스템에는 없는
    /// 카테고리 줄을 우리가 그리는 만큼 격자가 굶는다. 머리 줄은 그 위에 얹어야 한다.
    func test_시스템_키보드보다_머리_줄만큼_높다() {
        let size = Self.uncappedScreen
        KeyboardHeightBook.record(height: 336, for: size)

        let metrics = KeyboardHeightBook.ContentMetrics()
        let total = KeyboardHeightBook.height(for: size, content: metrics)
            + KeyboardHeightBook.systemChrome(for: size)

        XCTAssertEqual(total, 336 + metrics.headerHeight, accuracy: 0.01,
                       "시스템에 없는 줄을 그리는 만큼은 더 필요하다")
        XCTAssertGreaterThan(total, KeyboardHeightBook.totalHeight(for: size))
    }

    /// 시스템이 그려 주지 않는 OS 에서는 뺄 것이 없다. 머리 줄은 그래도 얹는다.
    func test_시스템이_안_그리면_전체_위에_머리_줄만_얹는다() {
        guard !KeyboardHeightBook.systemDrawsKeyboardChrome else { return }
        let size = CGSize(width: 393, height: 852)
        KeyboardHeightBook.record(height: 311, for: size)

        let metrics = KeyboardHeightBook.ContentMetrics()
        XCTAssertEqual(KeyboardHeightBook.height(for: size, content: metrics),
                       311 + metrics.headerHeight, accuracy: 0.01)
    }

    func test_세로가_가로보다_시스템_몫이_크다() {
        let portrait = CGSize(width: 393, height: 852)
        let landscape = CGSize(width: 852, height: 393)
        guard KeyboardHeightBook.systemDrawsKeyboardChrome else { return }

        XCTAssertGreaterThan(KeyboardHeightBook.systemChrome(for: portrait),
                             KeyboardHeightBook.systemChrome(for: landscape),
                             "가로에서는 홈 인디케이터 자리가 줄어든다")
    }

    // MARK: - 버튼 여섯은 보인다

    /// 아이폰 세로에서는 표준 · 넉넉하게를 골랐을 때 키보드 전체가 화면의 43% 아래로 내려가지 않는다
    /// (2026-10-31 사용자 결정: 4줄 언어 43%, 5줄 언어 46%).
    ///
    /// ⚠️ 가장 낮은 높이(`.compact`, 시스템과 같게)는 뺀다. 2026-11 에 그 바닥을 일부러 풀었다
    ///    (사용자: 제일 낮은 것으로 해도 높다). 그쪽은 `testCompactMatchesSystemKeyboardOnPortraitPhone` 이 지킨다.
    func test_아이폰_세로에서_키보드_전체는_화면의_43퍼센트_아래로_내려가지_않는다() {
        var slim = KeyboardHeightBook.ContentMetrics()
        slim.buttonHeight = 1
        for size in [CGSize(width: 320, height: 568), CGSize(width: 375, height: 667),
                     CGSize(width: 393, height: 852), CGSize(width: 440, height: 956)] {
            AppGroup.defaults?.removeObject(forKey: DefaultsKey.systemKeyboardHeights)
            for preset in KeyboardHeightPreset.allCases where preset != .compact {
                let total = KeyboardHeightBook.height(for: size, content: slim, preset: preset)
                    + KeyboardHeightBook.systemChrome(for: size)
                XCTAssertGreaterThanOrEqual(total, size.height * 0.43 - 0.5, "\(size) \(preset)")
            }
        }
    }

    /// 키를 크게 쓰는 사람의 격자가 그만큼 잘리면 안 된다. 바닥은 **설정을 따라** 움직인다.
    func test_키를_크게_쓰면_바닥도_함께_올라간다() {
        var small = KeyboardHeightBook.ContentMetrics()
        small.buttonHeight = 44
        var large = KeyboardHeightBook.ContentMetrics()
        large.buttonHeight = 72

        XCTAssertGreaterThan(large.floorHeight, small.floorHeight)
    }

    /// 한 칸씩 쓰면 여섯을 세로로 쌓아야 하지만, 여섯 줄을 그대로 주면 화면 절반을 넘는다.
    func test_한_칸_배치에서도_줄_수에_울타리가_있다() {
        var single = KeyboardHeightBook.ContentMetrics()
        single.columns = 1
        // 네 줄까지만 센다: 38 + 24 + (4 × 44 + 3 × 10) = 268
        XCTAssertEqual(single.floorHeight, 268, accuracy: 0.01)
    }

    /// 세 칸이면 두 줄에 여섯이 다 선다. 굳이 더 높일 이유가 없다.
    func test_칸이_많으면_바닥이_낮아진다() {
        var wide = KeyboardHeightBook.ContentMetrics()
        wide.columns = 3
        XCTAssertLessThan(wide.floorHeight, KeyboardHeightBook.ContentMetrics().floorHeight)
    }

    // MARK: - 울타리

    /// 울타리: 상수가 빗나가도 **쓸 수 없는 키보드**가 되지는 않는다.
    func test_아주_낮은_화면에서도_판이_최소치_아래로_내려가지_않는다() {
        let tiny = CGSize(width: 320, height: 480)
        XCTAssertGreaterThanOrEqual(KeyboardHeightBook.height(for: tiny),
                                    KeyboardHeightBook.minimumContentHeight)
    }

    /// 키보드가 화면을 덮으면 무엇에 입력하고 있는지가 안 보인다.
    /// 특히 가로에서는 바닥(버튼 여섯)을 그대로 쓰면 본문이 사라진다.
    func test_가로에서_바닥이_화면을_덮지_않는다() {
        let landscape = CGSize(width: 852, height: 393)
        let panel = KeyboardHeightBook.height(for: landscape)
        let total = panel + KeyboardHeightBook.systemChrome(for: landscape)

        XCTAssertLessThan(total, 393 * 0.65, "가로에서 키보드가 화면의 3분의 2를 넘으면 못 쓴다")
    }

    func test_어떤_설정으로도_울타리를_넘지_않는다() {
        let size = CGSize(width: 393, height: 852)
        var greedy = KeyboardHeightBook.ContentMetrics()
        greedy.columns = 1
        greedy.buttonHeight = 100
        greedy.minimumVisibleButtons = 12

        XCTAssertLessThanOrEqual(KeyboardHeightBook.height(for: size, content: greedy),
                                 KeyboardHeightBook.maximumContentHeight(for: size))
    }

    // MARK: - ③ 믿을 수 없는 측정은 안 적는다

    func test_하드웨어_키보드의_단축바는_무시한다() {
        let screen = CGSize(width: 393, height: 852)
        // 하드웨어 키보드가 붙으면 화면에는 단축 바만 뜬다(55pt 안팎).
        KeyboardHeightBook.consider(frame: CGRect(x: 0, y: 797, width: 393, height: 55),
                                    screen: screen)

        XCTAssertNil(KeyboardHeightBook.measuredHeight(for: screen),
                     "이 값을 적으면 키보드가 손가락 두 마디만 해진다")
    }

    func test_아이패드의_떠있는_키보드는_무시한다() {
        let screen = CGSize(width: 834, height: 1194)
        // floating 키보드는 화면 너비를 다 쓰지 않는다.
        KeyboardHeightBook.consider(frame: CGRect(x: 40, y: 800, width: 320, height: 280),
                                    screen: screen)

        XCTAssertNil(KeyboardHeightBook.measuredHeight(for: screen))
    }

    func test_화면을_거의_덮는_값도_무시한다() {
        let screen = CGSize(width: 393, height: 852)
        KeyboardHeightBook.consider(frame: CGRect(x: 0, y: 0, width: 393, height: 700),
                                    screen: screen)

        XCTAssertNil(KeyboardHeightBook.measuredHeight(for: screen),
                     "화면 대부분을 덮는 값은 키보드 높이가 아니다")
    }

    func test_그럴듯한_측정은_적는다() {
        let screen = CGSize(width: 393, height: 852)
        KeyboardHeightBook.consider(frame: CGRect(x: 0, y: 551, width: 393, height: 301),
                                    screen: screen)

        XCTAssertEqual(KeyboardHeightBook.measuredHeight(for: screen), 301)
    }

    /// 앱에서 올라온 키보드가 우리 키보드면 적지 않는다. 적으면 띄울 때마다 머리 줄만큼 불어난다.
    func test_우리_키보드의_높이는_시스템_높이로_적지_않는다() {
        let screen = CGSize(width: 393, height: 852)
        KeyboardHeightBook.record(height: 301, for: screen)
        let ours = KeyboardHeightBook.currentHeight(for: screen) + KeyboardHeightBook.systemChrome(for: screen)

        KeyboardHeightBook.consider(frame: CGRect(x: 0, y: 852 - ours, width: 393, height: ours), screen: screen)

        XCTAssertEqual(KeyboardHeightBook.measuredHeight(for: screen), 301)
    }

    /// 다른 키보드가 있든 없든 같은 높이: 우리 키보드만 쓰는 사람이 키보드를 여러 번 띄워도 높이가 그대로다.
    func test_우리_키보드만_써도_띄울_때마다_높아지지_않는다() {
        let screen = CGSize(width: 393, height: 852)
        KeyboardHeightBook.record(height: 301, for: screen)
        let first = KeyboardHeightBook.currentHeight(for: screen)
        for _ in 0..<5 {
            let ours = KeyboardHeightBook.currentHeight(for: screen) + KeyboardHeightBook.systemChrome(for: screen)
            KeyboardHeightBook.consider(frame: CGRect(x: 0, y: 852 - ours, width: 393, height: ours), screen: screen)
        }
        XCTAssertEqual(KeyboardHeightBook.currentHeight(for: screen), first)
    }

    /// 사용자(2026-12): "자판과 클립보드를 번갈아 누르면 돌아올 때마다 높이가 계속 낮아진다."
    /// 자판은 띠가 비면 키보드를 낮춘다. 앱이 그 접힌 높이를 시스템 높이로 적으면 판이 오갈 때마다 낮아진다.
    /// 익스텐션이 하는 그대로(`KeyboardViewController.noteOwnHeights`) 접힌 높이를 알리고 앱이 받는다.
    func test_자판_띠가_접힌_높이는_시스템_높이로_적지_않는다() {
        let screen = CGSize(width: 393, height: 852)
        for preset in KeyboardHeightPreset.allCases {
            AppGroup.defaults?.set(preset.rawValue, forKey: DefaultsKey.keyboardHeightPreset)
            KeyboardHeightBook.record(height: 336, for: screen)
            let first = KeyboardHeightBook.currentHeight(for: screen)
            let chrome = KeyboardHeightBook.systemChrome(for: screen)

            for _ in 0..<6 {
                let full = KeyboardHeightBook.currentHeight(for: screen)
                let strip = NativeKeyMetrics(size: CGSize(width: 393, height: full), rowCount: 4, columns: 10).stripHeight
                let folded = full - (strip - NativeKeyMetrics.foldedStripHeight).rounded()
                KeyboardHeightBook.noteOwnHeights(full: full, shown: [folded], for: screen)
                // 자판으로 가면 접힌 높이, 단축어 판으로 돌아오면 다 편 높이가 앱에 온다.
                for panel in [folded, full] {
                    let total = panel + chrome
                    KeyboardHeightBook.consider(frame: CGRect(x: 0, y: 852 - total, width: 393, height: total), screen: screen)
                }
            }

            XCTAssertEqual(KeyboardHeightBook.measuredHeight(for: screen), 336, "\(preset.rawValue): 장부가 바뀌었다")
            XCTAssertEqual(KeyboardHeightBook.currentHeight(for: screen), first, "\(preset.rawValue): 판이 낮아졌다")
        }
    }

    /// 다 편 높이가 바뀌면(설정을 바꾸면) 예전에 적어 둔 우리 높이는 버린다.
    /// 남겨 두면 우연히 같은 진짜 시스템 높이를 못 적는다.
    func test_판_높이가_바뀌면_예전_우리_높이는_잊는다() {
        let screen = CGSize(width: 393, height: 852)
        KeyboardHeightBook.noteOwnHeights(full: 289, shown: [216], for: screen)
        KeyboardHeightBook.noteOwnHeights(full: 251, shown: [190], for: screen)

        XCTAssertEqual(KeyboardHeightBook.ownHeights(for: screen), [251, 190])
    }

    /// 예전 앱이 부풀려 적어 둔 값은 읽을 때 버리고 어림값으로 돌아간다.
    func test_부풀려_적힌_옛_값은_쓰지_않는다() {
        let screen = CGSize(width: 393, height: 852)
        KeyboardHeightBook.record(height: 480, for: screen)

        XCTAssertNil(KeyboardHeightBook.measuredHeight(for: screen))
        XCTAssertEqual(KeyboardHeightBook.totalHeight(for: screen), KeyboardHeightBook.fallbackHeight(for: screen))
    }

    /// 키보드 전체(우리 판 + 시스템이 그리는 아래 띠)는 어떤 설정 · 어떤 장부로도 세로 화면의 55% 를 넘지 않는다.
    func test_키보드_전체는_세로_화면의_55퍼센트를_넘지_않는다() {
        var greedy = KeyboardHeightBook.ContentMetrics()
        greedy.columns = 1
        greedy.buttonHeight = 100
        greedy.controlKeySize = KeyboardHeightBook.maximumControlKeySize
        for size in [CGSize(width: 375, height: 667), CGSize(width: 393, height: 852), CGSize(width: 440, height: 956)] {
            for stored in [0.0, Double(size.height * 0.44)] {
                AppGroup.defaults?.removeObject(forKey: DefaultsKey.systemKeyboardHeights)
                if stored > 0 { KeyboardHeightBook.record(height: CGFloat(stored), for: size) }
                for preset in KeyboardHeightPreset.allCases {
                    let total = KeyboardHeightBook.height(for: size, content: greedy, preset: preset)
                        + KeyboardHeightBook.systemChrome(for: size)
                    XCTAssertLessThanOrEqual(total, size.height * 0.55 + 0.5, "\(size) \(preset) \(stored)")
                }
            }
        }
    }

    // MARK: - ⑥ 사용자가 고른 높이

    /// 이 설정이 생긴 이유. 리뷰: "keyboard size is too big, make it the same size as normal keyboard".
    /// `.compact` 은 그 말을 그대로 지킨다. 한 줄이라도 어긋나면 전환할 때 눈에 보인다.
    func test_시스템과_같게를_고르면_높이가_정확히_같다() {
        let size = Self.uncappedScreen  // 아이폰 세로는 높이 바닥이 먼저다
        KeyboardHeightBook.record(height: 336, for: size)

        let total = KeyboardHeightBook.height(for: size,
                                              content: KeyboardHeightBook.ContentMetrics(),
                                              preset: .compact)
            + KeyboardHeightBook.systemChrome(for: size)

        XCTAssertEqual(total, 336, accuracy: 0.01,
                       "같은 높이라야 두 키보드를 오갈 때 애니메이션할 차이가 없다")
    }

    /// **이 변경의 핵심.** 예전 `버튼 높이` 슬라이더는 바닥 계산에만 들어가서, 키를 크게
    /// 쓰는 사람이 끝까지 내려도 키보드가 안 낮아졌다. 고른 값은 바닥에 막히면 안 된다.
    func test_시스템과_같게는_키를_크게_쓰는_사람에게도_낮아진다() {
        let size = Self.uncappedScreen  // 아이폰 세로는 높이 바닥이 먼저다
        KeyboardHeightBook.record(height: 336, for: size)

        // 바닥이 기본 높이를 넘어서는 설정(한 칸씩 · 큰 키)을 고른 사람.
        var metrics = KeyboardHeightBook.ContentMetrics()
        metrics.buttonHeight = 80
        metrics.columns = 1
        let keyArea = 336 - KeyboardHeightBook.systemChrome(for: size)
        XCTAssertGreaterThan(metrics.floorHeight, keyArea + metrics.headerHeight,
                             "이 시험이 뜻을 가지려면 바닥이 기본 높이보다 높아야 한다")

        let standard = KeyboardHeightBook.height(for: size, content: metrics, preset: .standard)
        let compact = KeyboardHeightBook.height(for: size, content: metrics, preset: .compact)

        XCTAssertLessThan(compact, standard, "고른 것이 아무 일도 안 하면 설정이 아니다")
        XCTAssertEqual(compact + KeyboardHeightBook.systemChrome(for: size), 336, accuracy: 0.01)
    }

    /// 판이 통째로 사라지지는 않는다. 바닥을 치우는 것과 없애는 것은 다르다.
    func test_시스템과_같게도_최소_높이는_지킨다() {
        let tiny = CGSize(width: 320, height: 480)
        let panel = KeyboardHeightBook.height(for: tiny,
                                              content: KeyboardHeightBook.ContentMetrics(),
                                              preset: .compact)

        XCTAssertGreaterThanOrEqual(panel, KeyboardHeightBook.minimumContentHeight)
    }

    /// 넉넉하게는 기본보다 **그 사람이 쓰는 키 한 줄**만큼 높다. 44 를 쓰는 사람과
    /// 80 을 쓰는 사람의 한 줄은 같은 한 줄이 아니다.
    func test_넉넉하게는_키_한_줄만큼_더_높다() {
        let size = Self.uncappedScreen
        KeyboardHeightBook.record(height: 336, for: size)

        var metrics = KeyboardHeightBook.ContentMetrics()
        metrics.buttonHeight = 44

        let standard = KeyboardHeightBook.height(for: size, content: metrics, preset: .standard)
        let roomy = KeyboardHeightBook.height(for: size, content: metrics, preset: .roomy)

        XCTAssertEqual(roomy - standard, metrics.buttonHeight + metrics.rowSpacing, accuracy: 0.01)
    }

    /// 세 값은 순서가 있다. 이름이 크기를 말하고 있으므로 어긋나면 거짓말이 된다.
    func test_세_값은_낮은_것부터_높은_것까지_순서대로다() {
        let size = CGSize(width: 393, height: 852)
        KeyboardHeightBook.record(height: 336, for: size)
        let metrics = KeyboardHeightBook.ContentMetrics()

        let heights = KeyboardHeightPreset.allCases.map {
            KeyboardHeightBook.height(for: size, content: metrics, preset: $0)
        }
        XCTAssertEqual(heights, heights.sorted(), "compact < standard < roomy 여야 한다")
    }

    /// 넉넉하게라도 화면을 통째로 먹지는 않는다. 무엇에 입력하는지가 안 보이면 안 된다.
    func test_넉넉하게도_천장을_넘지_않는다() {
        let size = CGSize(width: 393, height: 852)
        KeyboardHeightBook.record(height: 336, for: size)

        var metrics = KeyboardHeightBook.ContentMetrics()
        metrics.buttonHeight = 120

        let panel = KeyboardHeightBook.height(for: size, content: metrics, preset: .roomy)
        XCTAssertLessThanOrEqual(panel, KeyboardHeightBook.maximumContentHeight(for: size))
    }

    /// 아무것도 안 고른 사람은 예전 그대로여야 한다. 업데이트로 남의 키보드가 바뀌지 않는다.
    func test_고른_적_없으면_기본이고_모르는_값도_기본이다() {
        AppGroup.defaults?.removeObject(forKey: DefaultsKey.keyboardHeightPreset)
        XCTAssertEqual(KeyboardHeightPreset.current, .standard)

        AppGroup.defaults?.set("한때_있었던_값", forKey: DefaultsKey.keyboardHeightPreset)
        XCTAssertEqual(KeyboardHeightPreset.current, .standard,
                       "모르는 값에 걸려 키보드가 짜부라지면 안 된다")

        AppGroup.defaults?.set(KeyboardHeightPreset.compact.rawValue,
                               forKey: DefaultsKey.keyboardHeightPreset)
        XCTAssertEqual(KeyboardHeightPreset.current, .compact)
    }

    /// 저장되는 글자는 **설정 값 그 자체**다. 바꾸면 이미 고른 사람의 선택이 날아간다.
    func test_저장되는_글자를_바꾸지_않는다() {
        XCTAssertEqual(KeyboardHeightPreset.compact.rawValue, "compact")
        XCTAssertEqual(KeyboardHeightPreset.standard.rawValue, "standard")
        XCTAssertEqual(KeyboardHeightPreset.roomy.rawValue, "roomy")
    }

    // MARK: - ⑦ 조작 키 크기

    /// 조작 키가 커지면 머리 줄이 두꺼워진다. 이 고리가 끊기면 키운 만큼 머리 줄이
    /// 격자를 **덮어** 첫 줄이 잘린다(예전에 `headerHeight` 가 38 에 박혀 있었다).
    func test_조작_키를_키우면_머리_줄도_두꺼워진다() {
        var small = KeyboardHeightBook.ContentMetrics()
        small.controlKeySize = 28
        var large = KeyboardHeightBook.ContentMetrics()
        large.controlKeySize = 44

        XCTAssertEqual(small.headerHeight, 38, accuracy: 0.01, "예전 고정값과 같아야 한다")
        XCTAssertEqual(large.headerHeight - small.headerHeight, 16, accuracy: 0.01,
                       "키가 커진 만큼 그대로 두꺼워진다")
    }

    /// 그리고 판 전체도 그만큼 높아진다. 설정 화면이 보여 주는 숫자가 이 계산에서 나온다.
    func test_조작_키를_키우면_판도_그만큼_높아진다() {
        let size = Self.uncappedScreen
        KeyboardHeightBook.record(height: 336, for: size)

        var small = KeyboardHeightBook.ContentMetrics()
        small.controlKeySize = 28
        var large = KeyboardHeightBook.ContentMetrics()
        large.controlKeySize = 44

        let a = KeyboardHeightBook.height(for: size, content: small, preset: .standard)
        let b = KeyboardHeightBook.height(for: size, content: large, preset: .standard)
        XCTAssertEqual(b - a, 16, accuracy: 0.01)
    }

    /// `.compact` 은 머리 줄을 안 얹으므로 조작 키를 키워도 총 높이가 그대로다.
    /// "시스템 키보드와 같게" 라는 약속이 다른 설정에 흔들리면 안 된다.
    func test_시스템과_같게는_조작_키를_키워도_높이가_그대로다() {
        let size = Self.uncappedScreen  // 아이폰 세로는 높이 바닥이 먼저다
        KeyboardHeightBook.record(height: 336, for: size)

        var large = KeyboardHeightBook.ContentMetrics()
        large.controlKeySize = 44

        let total = KeyboardHeightBook.height(for: size, content: large, preset: .compact)
            + KeyboardHeightBook.systemChrome(for: size)
        XCTAssertEqual(total, 336, accuracy: 0.01)
    }

    /// `UserDefaults` 는 키가 없으면 0 을 준다. 그대로 쓰면 머리 줄이 10pt 가 되어
    /// 윗줄이 통째로 사라진다.
    func test_조작_키_크기는_없거나_벗어나면_제자리로_돌아온다() {
        XCTAssertEqual(KeyboardHeightBook.resolvedControlKeySize(0),
                       KeyboardHeightBook.defaultControlKeySize)
        XCTAssertEqual(KeyboardHeightBook.resolvedControlKeySize(-5),
                       KeyboardHeightBook.defaultControlKeySize)
        XCTAssertEqual(KeyboardHeightBook.resolvedControlKeySize(4),
                       KeyboardHeightBook.minimumControlKeySize)
        XCTAssertEqual(KeyboardHeightBook.resolvedControlKeySize(999),
                       KeyboardHeightBook.maximumControlKeySize)
        XCTAssertEqual(KeyboardHeightBook.resolvedControlKeySize(36), 36)
    }

    // MARK: - 자판 키가 남는 높이를 받는다

    /// 아이폰 세로 바닥(언어별)에서 우리 판이 받는 높이.
    private func typingMetrics(screenHeight: CGFloat, width: CGFloat, rows: Int) -> NativeKeyMetrics {
        let size = CGSize(width: width, height: screenHeight)
        return NativeKeyMetrics(size: CGSize(width: width, height: KeyboardHeightBook.minimumShareHeight(for: size, typingRows: rows)),
                                rowCount: rows,
                                columns: 10)
    }

    /// 사용자 신고(2026-10-31): 영어 자판의 단축어 칩 위아래로 빈 자리가 크게 남았다.
    func testTypingStripDoesNotHoardSpareHeight() {
        for (width, height) in [(CGFloat(402), CGFloat(874)), (440, 956)] {
            let metrics = typingMetrics(screenHeight: height, width: width, rows: 4)
            XCTAssertLessThanOrEqual(metrics.stripHeight, metrics.rowPitch, "띠가 줄 하나보다 높아지면 빈 자리로 보인다")
            XCTAssertGreaterThan(metrics.keyHeight, 46.3, "바닥까지 높인 몫은 키가 받아야 한다")
            XCTAssertEqual(metrics.stripHeight + metrics.rowPitch * 4, metrics.size.height, accuracy: 0.01)
        }
    }

    /// 키가 커져도 맨 윗줄 풍선은 판 안에서 끝난다(키보드 확장은 제 영역 밖에 못 그린다).
    func testTopRowPopupStaysInsidePanel() {
        for (width, height) in [(CGFloat(402), CGFloat(874)), (440, 956), (375, 667)] {
            for rows in [4, 5] where !(height == 667 && rows == 5) {
                let metrics = typingMetrics(screenHeight: height, width: width, rows: rows)
                let rise = metrics.stripHeight + metrics.gapY / 2 - 2
                XCTAssertLessThanOrEqual(metrics.keyHeight + 3, rise + 0.01, "\(height)pt · \(rows)줄")
            }
        }
    }

    /// 사용자(2026-11): "상단에 빈칸 왜 있어? 뭔가 넣을 게 생기면 키보드가 늘어나게."
    /// 띠가 비면 그만큼 키보드를 낮추고, 키 크기는 그대로 둔다. 맨 윗줄 풍선은 판 밖으로 나가지 않는다.
    func testEmptyStripFoldsKeyboardWithoutResizingKeys() {
        for (width, height) in [(CGFloat(402), CGFloat(874)), (440, 956), (375, 667)] {
            let full = typingMetrics(screenHeight: height, width: width, rows: 4)
            let fold = full.stripHeight - NativeKeyMetrics.foldedStripHeight
            XCTAssertGreaterThan(fold, 20, "\(height)pt: 접을 자리가 거의 없으면 빈칸이 그대로 보인다")

            let folded = full.shown(in: full.size.height - fold)
            XCTAssertEqual(folded.visibleStripHeight, NativeKeyMetrics.foldedStripHeight, accuracy: 0.01)
            XCTAssertEqual(folded.rowPitch, full.rowPitch, "접는 동안 키가 출렁이면 안 된다")
            XCTAssertEqual(full.shown(in: full.size.height).visibleStripHeight, full.stripHeight, accuracy: 0.01,
                           "칩이 서면 띠를 다 편다")

            // 접힌 판에서 맨 윗줄 풍선이 솟을 수 있는 높이. 풍선은 이 안에서 끝나게 내려 그린다.
            let rise = folded.visibleStripHeight + folded.gapY / 2 - 2
            XCTAssertGreaterThan(rise, 0, "\(height)pt: 풍선이 놓일 자리가 아예 없다")
        }
    }

    // MARK: - 언어마다 다른 높이 바닥

    /// 사용자 결정(2026-10-31): 4줄 언어 43%, 5줄 언어 46%.
    func testPortraitFloorDependsOnTypingRows() {
        let screen = CGSize(width: 402, height: 874)
        var fourRows = KeyboardHeightBook.ContentMetrics()
        fourRows.typingRowCount = 4
        var fiveRows = KeyboardHeightBook.ContentMetrics()
        fiveRows.typingRowCount = 5
        let chrome = KeyboardHeightBook.systemChrome(for: screen)
        // 바닥만 보려고 시스템 키보드를 아주 낮게 적어 둔다. 기본 높이가 바닥에 닿는다.
        KeyboardHeightBook.record(height: 874 * 0.25, for: screen)
        XCTAssertEqual(KeyboardHeightBook.height(for: screen, content: fourRows, preset: .standard) + chrome, 874 * 0.43, accuracy: 0.5)
        XCTAssertEqual(KeyboardHeightBook.height(for: screen, content: fiveRows, preset: .standard) + chrome, 874 * 0.46, accuracy: 0.5)
    }

    /// 사용자 의견(2026-11): "키보드 높이가 제일 낮은 거로 해도 높던데".
    /// 가장 낮은 높이는 아이폰 세로에서도 기본 키보드와 같다. 43% 바닥에 막히지 않는다.
    func testCompactMatchesSystemKeyboardOnPortraitPhone() {
        let screen = CGSize(width: 402, height: 874)
        KeyboardHeightBook.record(height: 311, for: screen)
        let total = KeyboardHeightBook.height(for: screen,
                                              content: KeyboardHeightBook.ContentMetrics(),
                                              preset: .compact)
            + KeyboardHeightBook.systemChrome(for: screen)
        XCTAssertEqual(total, 311, accuracy: 0.01)
        XCTAssertLessThan(total, 874 * 0.43)
    }

    /// 낮춘 판에서도 자판 줄은 판 안에 다 들어간다(작은 화면 · 5줄 언어까지).
    func testCompactNeverClipsTypingRows() {
        XCTAssertEqual(KeyboardHeightBook.minimumTypingHeight(rows: 4),
                       NativeKeyMetrics.minStripHeight + 4 * NativeKeyMetrics.minRowPitch)
        for (screen, system) in [(CGSize(width: 375, height: 667), CGFloat(260)),
                                 (CGSize(width: 402, height: 874), 311)] {
            KeyboardHeightBook.record(height: system, for: screen)
            for rows in [4, 5] {
                var content = KeyboardHeightBook.ContentMetrics()
                content.typingRowCount = rows
                let panel = KeyboardHeightBook.height(for: screen, content: content, preset: .compact)
                let metrics = NativeKeyMetrics(size: CGSize(width: screen.width, height: panel),
                                               rowCount: rows, columns: 10)
                XCTAssertLessThanOrEqual(metrics.stripHeight + metrics.rowPitch * CGFloat(rows), panel + 0.01,
                                         "\(screen.height)pt · \(rows)줄")
            }
        }
    }

    func testOnlyThaiAndZhuyinHaveFiveTypingRows() {
        let five = TypingLanguage.allCases.filter { $0.typingRowCount == 5 }
        XCTAssertEqual(Set(five), [.th, .zhHant])
        XCTAssertTrue(TypingLanguage.allCases.allSatisfy { $0.typingRowCount == 4 || $0.typingRowCount == 5 })
    }

    /// 작은 화면은 4줄 언어도 46% 를 쓴다. 43% 면 키가 너무 낮아진다.
    func testSmallPhoneKeepsRoomyFloor() {
        let screen = CGSize(width: 375, height: 667)
        XCTAssertEqual(KeyboardHeightBook.minimumShareHeight(for: screen, typingRows: 4),
                       667 * 0.46 - KeyboardHeightBook.systemChrome(for: screen), accuracy: 0.01)
    }

    /// 저장된 언어가 켜 둔 목록에 없으면 목록의 첫 언어로 본다. 자판 판과 높이 계산이 같은 답을 낸다.
    func testCurrentLanguageFallsBackToFirstEnabled() {
        XCTAssertEqual(TypingPrefs.currentLanguage(currentRaw: "th", languagesRaw: "en,th"), .th)
        XCTAssertEqual(TypingPrefs.currentLanguage(currentRaw: "th", languagesRaw: "en,ko"), .en)
    }
}
