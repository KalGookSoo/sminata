# 스타일 가이드

이 문서는 원칙과 규칙만 다룬다. 색, 간격, 모서리 같은 실제 값은 코드에만 두고 여기에 옮겨 적지 않는다.

## 값이 있는 곳

| 대상 | 위치 |
| --- | --- |
| 강조색, 상태색 | [Assets.xcassets](../sminata/Assets.xcassets) |
| 간격 | [Spacing.swift](../sminata/DesignSystem/Spacing.swift) |
| 위쪽 탭, 화면 너비 | [ScreenLayout.swift](../sminata/DesignSystem/ScreenLayout.swift) |
| 카드 | [CardStyle.swift](../sminata/DesignSystem/CardStyle.swift) |
| 상태 배지 | [StatusBadge.swift](../sminata/DesignSystem/StatusBadge.swift) |
| PR 카드 이미지 | [PRCardStyle.swift](../sminata/DesignSystem/PRCardStyle.swift) |

## 원칙

- Apple 휴먼 인터페이스 가이드라인(HIG)을 따른다.
- SwiftUI 기본 컴포넌트를 먼저 쓴다. 기본 컴포넌트로 안 될 때만 새로 만든다.
- 화면 코드에 색이나 간격 값을 직접 쓰지 않는다. 필요한 값이 없으면 `DesignSystem`이나 Asset Catalog에 먼저 추가한다.

## 색

- 강조색은 하나만 쓴다. 버튼, 링크, 선택 상태처럼 누를 수 있거나 선택된 것에만 쓴다.
- 상태색은 성공, 실패, 예정을 나타낼 때만 쓴다. 오류 메시지나 장식에는 쓰지 않는다. 완료, 미수행, 건너뜀은 시스템 색으로 나타낸다.
- 아직 수행하지 않은 일정은 채우지 않은 모양으로, 수행한 일정은 채운 모양으로 구분한다.
- 색만으로 상태를 구분하지 않는다. `StatusBadge`처럼 아이콘과 글자를 함께 쓴다.
- 본문과 배경은 시스템 색(`.primary`, `.secondary` 등)을 쓴다.
- 새 색을 추가할 때는 라이트 모드와 다크 모드 값을 모두 정한다.

## 글자

- `.headline`, `.body`, `.caption` 같은 시스템 텍스트 스타일만 쓴다. 글자 크기를 숫자로 고정하지 않는다. 기기 설정과 관계없이 같아야 하는 PR 카드 이미지만 예외다.
- 날짜, 부하, 횟수, 세트 수에는 `.monospacedDigit()`을 쓴다.
- 부하, 횟수, 세트 수는 길이가 정해지지 않은 텍스트다. 잘라내지 말고 줄을 바꿔 보여 준다. 높이가 정해진 Mac 캘린더의 날짜 칸만 한 줄로 줄이고, 전체 내용은 고른 날의 목록에서 보여 준다.

## 레이아웃

- 간격은 `Spacing`의 값만 쓴다.
- iPhone과 iPad는 `TabView` 안에, Mac은 도구 막대의 탭 아래에 `NavigationStack`을 쓴다. 사이드바나 `NavigationSplitView`는 쓰지 않는다.
- 화면 안에서 보기를 바꾸는 탭은 `topTabs`로, 넓은 화면에서 목록과 폼의 너비는 `readableWidth`로 맞춘다.
- 목록은 `List`, 입력 화면은 `Form`을 쓴다. 카드는 목록이 아닌 화면에서 내용을 묶을 때만 쓴다.

## 확인

화면을 만들거나 고치면 다음을 확인한다.

- 라이트 모드와 다크 모드
- 가장 큰 손쉬운 사용 글자 크기
- iPhone, iPad, Mac
