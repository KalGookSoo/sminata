# 정보구조도

[유즈케이스](USECASES.md)를 화면으로 옮긴 구조다. 화면을 추가하거나 옮길 때는 유즈케이스를 먼저 고친다.

## 화면 트리

```mermaid
flowchart LR
    App([Sminata])

    App --> Log[일정]
    App --> RM[1RM]
    App --> Settings[설정]

    Log --> Detail[일정 상세]
    Log --> Editor[일정 작성·수정]
    Detail --> Result[결과 입력]
    Log --> Export[내보내기·공유]
    Detail --> Editor
    Detail --> Export

    RM --> RMHistory[종목별 1RM 이력]
    RM --> RMEditor[1RM 작성·수정]
    RM --> Share[텍스트 공유]
    RMHistory --> RMEditor
    RMHistory --> Card[PR 카드]
    RMEditor --> Card

    Settings --> Import[CSV 가져오기]
    Import --> Preview[가져오기 미리보기]
    Settings --> CSV[CSV 내보내기]

    File([받은 .sminata 파일]) --> PlanPreview[운동계획 미리보기]
    PlanPreview --> Log
```

## 화면별 내용

| 화면 | 내용 | 유즈케이스 |
| --- | --- | --- |
| 일정 | 오늘 예정, 운동일별 전체 일정, 새 일정 추가, 여러 개 선택. 목록과 캘린더 중 선택 | UC-01, UC-03, UC-04, UC-16 |
| 일정 상세 | 계획과 결과, 미수행 일정 옮기기와 건너뛰기, 복사, 삭제 | UC-02, UC-03, UC-04, UC-14 |
| 결과 입력 | 계획을 보면서 결과와 성공 여부 입력 | UC-03 |
| 일정 작성·수정 | 일지 항목 입력, 종목과 운동 방식 제안 | UC-01, UC-02, UC-03, UC-04 |
| 내보내기·공유 | 캘린더, 미리 알림, 건강, 텍스트 공유, 운동계획 보내기 중 선택 | UC-07, UC-08, UC-09, UC-12 |
| 1RM | 종목별 최신 기록 | UC-05 |
| 종목별 1RM 이력 | 한 종목의 모든 기록, 삭제 | UC-05 |
| 1RM 작성·수정 | 종목, 부하, 달성일 입력 | UC-05 |
| PR 카드 | 이미지 미리보기, 공유 | UC-18 |
| 텍스트 공유 | 시스템 공유 시트 | UC-09 |
| 설정 | CSV 가져오기와 내보내기, 일정 알림 | UC-06, UC-10, UC-15 |
| 가져오기 미리보기 | 추가, 건너뜀, 오류 행 확인 | UC-06 |
| 운동계획 미리보기 | 받은 파일의 계획 확인, 시작일 선택, 추가 | UC-13 |

단축어와 Siri(UC-11), 위젯(UC-17)은 앱 화면 밖에서 동작하므로 화면 트리에 없다. 위젯을 누르면 일정이나 종목별 1RM 이력이 열린다.

## 기기별 탐색

구조는 같고 보여 주는 방식만 다르다.

| 기기 | 최상위 이동 | 상세 | 작성·수정 |
| --- | --- | --- | --- |
| iPhone | 하단 탭 | 화면 이동 | 시트 |
| iPad, Mac | 사이드바 | 옆 칸에 표시 | 시트 |

- iPhone과 iPad의 캘린더는 날짜마다 상태만 간략히 표시한다. 고른 날의 일정은 iPhone에서 캘린더 아래에, iPad에서 옆 칸에 보여 준다.
- Mac의 캘린더는 사이드바를 뺀 너비를 모두 쓰고 날짜 칸에 종목과 부하를 적는다. 고른 날의 일정은 오른쪽에 보여 주고, 상세는 화면 이동으로 연다.
- Mac에서 설정은 사이드바가 아니라 앱 메뉴의 설정 창(`⌘,`)으로 연다.
- 건강 내보내기는 Mac에서 숨긴다.

## v1.2 개편안

구조는 확정했고 아직 구현하지 않았다. [#32](https://github.com/KalGookSoo/sminata/issues/32)를 구현할 때 유즈케이스와 위 내용에 합치고 이 절을 지운다.

1RM 탭을 성장으로 넓히고 도구 탭을 추가한다. 내 기록을 보는 화면은 성장에, 기록 없이도 쓰는 계산은 도구에 둔다.

```mermaid
flowchart LR
    App([Sminata])

    App --> Log[일정]
    App --> Growth[성장]
    App --> Tools[도구]
    App --> Settings[설정]

    Growth --> Exercise[종목별 성장]
    Growth --> RMEditor[1RM 작성·수정]
    Growth --> Share[텍스트 공유]
    Exercise --> RMEditor

    Tools --> Estimate[1RM 계산기]
    Tools --> Plate[원판 계산기]
    Tools --> Unit[단위 변환]
```

일정과 설정의 하위 화면은 지금과 같다.

| 화면 | 내용 | 이슈 |
| --- | --- | --- |
| 성장 | 종목별 최신 1RM | [#32](https://github.com/KalGookSoo/sminata/issues/32) |
| 종목별 성장 | 성장 그래프, 퍼센트 표, 1RM 이력 | [#34](https://github.com/KalGookSoo/sminata/issues/34), [#35](https://github.com/KalGookSoo/sminata/issues/35), [#39](https://github.com/KalGookSoo/sminata/issues/39) |
| 1RM 계산기 | 무게와 횟수로 1RM 추정 | [#36](https://github.com/KalGookSoo/sminata/issues/36) |
| 원판 계산기 | 목표 무게에 맞는 한쪽 원판 구성 | [#37](https://github.com/KalGookSoo/sminata/issues/37) |
| 단위 변환 | kg과 lb 변환 | [#38](https://github.com/KalGookSoo/sminata/issues/38) |

iPhone은 하단 탭, iPad와 Mac은 사이드바에 일정, 성장, 도구, 설정 순서로 보여 준다. Mac의 설정은 지금처럼 설정 창으로 연다.
