# 스타일 가이드

이 문서는 원칙과 규칙만 다룬다. 색, 간격, 모서리 같은 실제 값은 코드에만 두고 여기에 옮겨 적지 않는다.

## 값이 있는 곳

| 대상 | 위치 |
| --- | --- |
| 강조색, 상태색, 그래프 막대 색 | [Assets.xcassets](../sminata/Assets.xcassets) |
| 간격, 모서리 | [Spacing.swift](../sminata/DesignSystem/Spacing.swift) |
| 위쪽 탭, 화면 너비, Mac 시트 크기, 터치 영역 | [ScreenLayout.swift](../sminata/DesignSystem/ScreenLayout.swift) |
| 카드 | [CardStyle.swift](../sminata/DesignSystem/CardStyle.swift) |
| 칩, 강조색 위 글자색 | [Chip.swift](../sminata/DesignSystem/Chip.swift) |
| 폼과 목록 줄의 버튼 | [RowButton.swift](../sminata/DesignSystem/RowButton.swift) |
| 캡슐 버튼, 옅은 강조색의 진하기, 아래에 떠 있는 막대 | [CapsuleButton.swift](../sminata/DesignSystem/CapsuleButton.swift) |
| 고른 개수 | [SelectionCount.swift](../sminata/DesignSystem/SelectionCount.swift) |
| 상태 배지, 상태 기호 | [StatusBadge.swift](../sminata/DesignSystem/StatusBadge.swift) |
| PR 카드 이미지 | [PRCardStyle.swift](../sminata/DesignSystem/PRCardStyle.swift) |

## 원칙

- Apple 휴먼 인터페이스 가이드라인(HIG)을 따른다.
- SwiftUI 기본 컴포넌트를 먼저 쓴다. 기본 컴포넌트로 안 될 때만 새로 만든다.
- 화면 코드에 색이나 간격 값을 직접 쓰지 않는다. 필요한 값이 없으면 `DesignSystem`이나 Asset Catalog에 먼저 추가한다.

## 색

- 강조색은 하나만 쓴다. 버튼, 링크, 선택 상태처럼 누를 수 있거나 선택된 것에만 쓴다.
- 상태색은 성공, 실패, 예정을 나타낼 때만 쓴다. 오류 메시지나 장식에는 쓰지 않는다. 완료, 미수행은 시스템 색으로 나타낸다.
- 막대그래프의 막대는 `ChartBar`로, 진행 중인 기간의 막대는 같은 톤을 흐리게 한 `ChartBarCurrent`로 칠한다. 막대그래프 밖에서는 쓰지 않는다.
- 아직 수행하지 않은 일정은 채우지 않은 모양으로, 수행한 일정은 채운 모양으로 구분한다.
- 색만으로 상태를 구분하지 않는다. `StatusBadge`처럼 아이콘과 글자를 함께 쓴다.
- 상태마다 기호는 하나다. 배지는 기호(`systemImage`)를, 캘린더는 같은 기호를 원에 넣은 표시(`markImage`)를 쓴다. 상태 기호를 화면에서 따로 정하지 않는다.
- 본문과 배경은 시스템 색(`.primary`, `.secondary` 등)을 쓴다.
- 강조색 위의 글자와 아이콘은 `.onAccent`를 쓴다. 흰색으로 고정하면 다크 모드에서 대비가 모자란다.
- 고를 수 있는 줄에는 체크 표시를 두지 않는다. 줄 전체를 눌러 고르고, 고르면 줄에 옅은 강조색(`TintedFill.row`)을 깐다. 마우스를 올린 줄은 헷갈리지 않게 회색으로 칠한다. "색상 없이 구별" 설정을 켜면 고른 줄의 앞쪽 끝에 강조색 막대를 더한다.
- 고른 줄 위에서는 `isOnTint`로 배지와 버튼의 글자색을 진하게 하고, 보조하는 글도 `.primary`로 쓴다.
- 줄 안의 버튼과 막대의 버튼은 `.capsule()` 스타일을 쓴다. 상태 배지와 크기는 같고, 상태색 대신 강조색을 채워 구분한다.
- 삭제 버튼은 `role: .destructive`로 둔다. 목록에서 한 항목을 밀어 지울 때는 바로 지우고, 한 종목의 1RM을 모두 지우거나 상세 화면에서 지울 때는 `confirmationDialog`로 먼저 묻는다. 골라 둔 여러 일정을 지울 때는 지울 일정을 모두 보여 주는 확인 화면(`WorkoutDeleteView`)으로 묻고, 리턴만으로 지워지지 않게 한다. 확인을 기다리는 밀기 버튼은 줄이 먼저 사라지지 않도록 `role` 대신 `.tint(.red)`로 칠한다.
- 새 색을 추가할 때는 라이트 모드와 다크 모드 값을 모두 정한다.

## 글자

- `.headline`, `.body`, `.caption` 같은 시스템 텍스트 스타일만 쓴다. 글자 크기를 숫자로 고정하지 않는다. 기기 설정과 관계없이 같아야 하는 PR 카드 이미지만 예외다.
- 날짜, 부하, 횟수, 세트 수에는 `.monospacedDigit()`을 쓴다.
- 사용자가 찾는 핵심 값(부하, 횟수, 세트 수, 날짜)은 `.primary`로 쓴다. 메모와 설명처럼 보조하는 글만 `.secondary`로 흐리게 한다. 카드나 칩처럼 채운 배경 위의 작은 글자는 흐리게 하지 않는다.
- 일정 목록의 줄은 `WorkoutRow`를 쓴다. 종목과 상태, 볼륨, 계획, 결과를 한 줄씩 적고, 부하는 볼륨의 맨 앞에 조금 크고 굵게 적는다. 넘치면 끝을 줄이고 비어 있으면 옅은 `–`로 자리를 남겨 모든 일정의 높이를 같게 한다. 손쉬운 사용 글자 크기에서는 상태와 상세 버튼을 종목 아래 줄에 둔다.
- 부하, 횟수, 세트 수는 길이가 정해지지 않은 텍스트다. 잘라내지 말고 줄을 바꿔 보여 준다. 다음만 예외다.
  - 일정 목록의 줄(`WorkoutRow`)은 한 줄로 줄이고, 전체 내용은 상세에서 보여 준다.
  - 높이가 정해진 Mac 캘린더의 날짜 칸은 한 줄로 줄이고, 전체 내용은 상세에서 보여 준다.
  - 위젯은 크기가 정해져 있어 줄이거나 자른다. 전체 내용은 앱에서 보여 준다.
- 글자 크기는 제한하지 않는다. 다음만 예외다.
  - iPhone·iPad 캘린더는 일곱 칸에 날짜가 들어가도록 `xxxLarge`까지만 키운다. 고른 날의 목록은 제한 없이 커진다.
  - 위젯은 시스템이 정한 크기 안에 들어가도록 필요한 곳만 제한한다.

## 레이아웃

- 간격은 `Spacing`의 값만 쓴다.
- iPhone과 iPad는 `TabView` 안에, Mac은 도구 막대의 탭 아래에 `NavigationStack`을 쓴다. 사이드바나 `NavigationSplitView`는 쓰지 않는다.
- 화면 안에서 보기를 바꾸는 탭은 `topTabs`로, 넓은 화면에서 목록과 폼의 너비는 `readableWidth`로 맞춘다.
- 고른 일정의 막대처럼 잠깐 나타나는 막대는 `checkingBarStyle`로 `overlay`에 띄워 화면을 밀지 않게 한다. 뒤의 목록에는 `checkingBarMargin`으로 늘 같은 여백을 두어 마지막 줄이 막대 위로 올라오게 한다.
- 목록은 `List`, 입력 화면은 `Form`을 쓴다. 카드는 목록이 아닌 화면에서 내용을 묶을 때만 쓴다.
- 모서리는 `Radius`의 값만 쓴다. 간격 값을 모서리에 빌려 쓰지 않는다.
- Mac의 시트와 설정 창은 `SheetSize`의 너비를 쓴다.
- 폼과 목록의 줄에 놓인 버튼, 링크, 공유 링크는 `rowButtonStyle()`을 붙여 Mac에서도 줄 전체를 누르는 강조색 행으로 보이게 한다. 회색 버튼을 줄 안에 띄우지 않는다.
- 누를 수 있는 것은 44×44pt 이상이어야 한다. 작은 아이콘 버튼은 라벨에 `touchTarget()`을 붙인다.

## 동작

- 애니메이션은 상태가 바뀐 것을 알리는 데만 쓴다.
- 화면을 옮기거나 크기를 바꾸는 애니메이션은 동작 줄이기(`accessibilityReduceMotion`)가 켜져 있으면 끄거나 바로 바꾼다.

## 확인

화면을 만들거나 고치면 다음을 확인한다.

- 라이트 모드와 다크 모드
- 가장 큰 손쉬운 사용 글자 크기
- iPhone, iPad, Mac
- 글자와 배경의 대비 4.5:1 이상(큰 글자와 아이콘은 3:1 이상), 대비 증가 설정
- VoiceOver로 읽었을 때 상태와 값이 빠짐없이 들리는지
- 동작 줄이기 설정
