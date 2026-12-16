# Sminata

운동 계획과 결과를 텍스트로 자유롭게 기록하고, 캘린더, 미리 알림, 건강 등 Apple 앱으로 내보내는 운동일지 앱입니다. iPhone, iPad, Mac을 지원합니다.

> App Store 출시를 준비하고 있습니다.

## 설계 원칙

- **텍스트로 기록한다.** 종목, 부하, 횟수, 세트 수, 운동 방식은 입력한 그대로 저장합니다. 성장 그래프와 퍼센트 표처럼 계산이 필요할 때만 `100kg`, `225lb` 같은 부하를 무게로 읽고, 읽을 수 없는 값은 추측하지 않고 뺍니다. 단위 없이 숫자만 적으면 단위가 빠졌다고 알려 줍니다.
- **계획과 결과를 나눈다.** 한 일정 안에서 운동 전의 계획과 운동 후의 결과를 따로 적습니다.
- **앱이 원본이다.** 내보내기는 앱에서 다른 앱으로 가는 단방향입니다.

## 데이터

### 운동일지

| 항목 | 타입 | 예시 |
| --- | --- | --- |
| 운동일 | 날짜 | 2026. 1. 5 |
| 종목 | 텍스트 | 백스쿼트 |
| 부하 | 텍스트 | 60kg |
| 횟수 | 텍스트 | 5 |
| 세트 수 | 텍스트 | 5 |
| 운동 방식 | 텍스트 | E2MOM |
| 계획 | 텍스트 | 모든 세트 같은 속도 유지 |
| 결과 | 텍스트 | 마지막 세트 4회 |
| 성공 여부 | 성공 / 실패 / 건너뜀, 비워 둘 수 있음 | 실패 |
| 작성 일시 | 날짜와 시각 | 2026. 1. 5 09:30 |

종목과 운동일만 필수입니다. 작성 일시는 앱이 자동으로 저장하며, 같은 날의 일정을 작성한 순서로 정렬할 때 씁니다.

상태는 입력한 내용과 운동일로 판단합니다.

| 조건 | 상태 |
| --- | --- |
| 성공 여부가 있다 | 성공, 실패, 건너뜀 |
| 성공 여부는 없고 결과가 있다 | 완료 |
| 둘 다 없고 운동일이 오늘이거나 이후다 | 예정 |
| 둘 다 없고 운동일이 지났다 | 미수행 |

### 1RM 기록

| 항목 | 타입 | 예시 |
| --- | --- | --- |
| 종목 | 텍스트 | 백스쿼트 |
| 부하 | 텍스트 | 100kg |
| 달성일 | 날짜 | 2026. 1. 5 |
| 작성 일시 | 날짜와 시각 | 2026. 1. 5 09:30 |

일지와 따로 관리하며, 새 기록을 추가해도 이전 기록이 남습니다.

## 기능

완료 조건을 포함한 자세한 명세는 각 이슈에 있습니다.

| 기능 | 내용 | 이슈 |
| --- | --- | --- |
| 저장과 동기화 | SwiftData와 CloudKit으로 기기 간 동기화 | [#1](https://github.com/KalGookSoo/sminata/issues/1) |
| 운동일지 | 날짜별 목록, 계획과 결과 작성 | [#2](https://github.com/KalGookSoo/sminata/issues/2) |
| 빠른 입력 | 이전 입력 자동완성, 일정 복사 | [#3](https://github.com/KalGookSoo/sminata/issues/3) |
| 1RM 기록 | 종목별 최신 기록과 이력 | [#4](https://github.com/KalGookSoo/sminata/issues/4) |
| CSV 가져오기 | 기존 구글 시트의 일지와 1RM 기록 이전 | [#5](https://github.com/KalGookSoo/sminata/issues/5) |
| 캘린더 | 일정을 종일 이벤트로 내보내기 | [#6](https://github.com/KalGookSoo/sminata/issues/6) |
| 미리 알림 | 일정을 할 일로 내보내기 | [#7](https://github.com/KalGookSoo/sminata/issues/7) |
| 건강 | 하루 운동을 근력 강화 운동 한 건으로 내보내기 | [#8](https://github.com/KalGookSoo/sminata/issues/8) |
| 공유 | 텍스트 공유와 CSV 내보내기 | [#9](https://github.com/KalGookSoo/sminata/issues/9) |
| 단축어와 Siri | 일지 추가와 조회, 최신 1RM 조회 | [#10](https://github.com/KalGookSoo/sminata/issues/10) |
| 운동계획 공유 | 계획을 프로그램 정보와 함께 파일로 보내고, 받은 파일을 원하는 시작일에 맞춰 내 일지에 추가 | [#11](https://github.com/KalGookSoo/sminata/issues/11), [#27](https://github.com/KalGookSoo/sminata/issues/27) |
| 프로그램 라이브러리 | 개발자가 올린 프로그램을 확인하고 시작일에 맞춰 추가 | [#28](https://github.com/KalGookSoo/sminata/issues/28) |
| 상태 자동 판단 | 오늘 예정 모아 보기, 결과 입력, 미수행 일정 옮기기와 건너뛰기, 알림 | [#13](https://github.com/KalGookSoo/sminata/issues/13) |
| 캘린더 보기 | 월간과 주간 캘린더에서 상태와 1RM 달성일 확인, 날짜별 목록과 추가 | [#14](https://github.com/KalGookSoo/sminata/issues/14) |
| 위젯 | 홈 화면의 오늘 일정과 종목별 최신 1RM, 잠금 화면의 다음 일정 | [#15](https://github.com/KalGookSoo/sminata/issues/15) |
| PR 카드 | 1RM 기록을 이미지로 만들어 공유 | [#20](https://github.com/KalGookSoo/sminata/issues/20) |
| 성장 그래프 | 종목별 1RM 변화 | [#34](https://github.com/KalGookSoo/sminata/issues/34) |
| 추정 1RM | 성공한 일정으로 추정한 1RM을 그래프에 겹쳐 표시 | [#39](https://github.com/KalGookSoo/sminata/issues/39) |
| 퍼센트 표 | 최신 1RM의 50~100% 무게 | [#35](https://github.com/KalGookSoo/sminata/issues/35) |
| 1RM 계산기 | 무게와 횟수로 1RM 추정 | [#36](https://github.com/KalGookSoo/sminata/issues/36) |
| 원판 계산기 | 목표 무게에 맞는 바벨 한쪽 원판 구성 | [#37](https://github.com/KalGookSoo/sminata/issues/37) |
| 단위 변환 | kg과 lb 변환 | [#38](https://github.com/KalGookSoo/sminata/issues/38) |

### 내보내기의 제약

- **캘린더, 미리 알림:** 권한은 처음 내보낼 때 요청합니다. 같은 일정을 다시 내보내면 기존 항목을 갱신합니다.
- **건강:** Mac에서는 쓸 수 없어 iPhone이나 iPad에서 내보냅니다. 종목과 부하 같은 세부 내용은 건강 앱 화면에 표시되지 않습니다.
- **메모:** 공개 API가 없어 직접 저장할 수 없습니다. 공유 시트에서 메모를 선택해 보냅니다.
- **운동계획 공유:** 회원가입이나 서버 없이 `.sminata` 파일로 주고받습니다. 결과, 상태, 1RM 기록은 파일에 넣지 않습니다.
- **프로그램 라이브러리:** `docs/library`의 `index.json`과 `.sminata` 파일을 GitHub Pages로 내려받습니다. 새 프로그램은 파일을 넣고 목록에 적으면 앱을 업데이트하지 않아도 나타납니다.

## 첫 버전에서 제외

- 계정, 팔로우, 피드 같은 소셜 기능
- 링크로 계획을 공유하고 이후 수정까지 반영하는 기능
- AI 코칭
- Apple Watch 앱
- Android 앱
- 다른 앱에서 바꾼 내용을 가져오는 양방향 동기화
