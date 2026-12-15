# 정보구조도

[유즈케이스](USECASES.md)를 화면으로 옮긴 구조다. 화면을 추가하거나 옮길 때는 유즈케이스를 먼저 고친다.

## 화면 트리

```mermaid
flowchart LR
    App([Sminata])

    App --> Today[오늘]
    App --> Log[기록]
    App --> RM[1RM]
    App --> Settings[설정]

    Today --> Detail[기록 상세]
    Today --> Editor[기록 작성·수정]
    Log --> Detail
    Log --> Editor
    Log --> Export[내보내기·공유]
    Detail --> Editor
    Detail --> Export

    RM --> RMHistory[종목별 1RM 이력]
    RM --> RMEditor[1RM 작성·수정]
    RM --> Share[텍스트 공유]
    RMHistory --> RMEditor

    Settings --> Import[CSV 가져오기]
    Import --> Preview[가져오기 미리보기]
    Settings --> CSV[CSV 내보내기]

    File([받은 .sminata 파일]) --> PlanPreview[운동계획 미리보기]
    PlanPreview --> Log
```

## 화면별 내용

| 화면 | 내용 | 유즈케이스 |
| --- | --- | --- |
| 오늘 | 오늘 운동일인 기록, 새 기록 추가 | UC-01, UC-03 |
| 기록 | 운동일별 전체 기록, 새 기록 추가, 여러 개 선택 | UC-01, UC-03, UC-04 |
| 기록 상세 | 계획과 결과, 상태 변경, 복사, 삭제 | UC-02, UC-03, UC-04 |
| 기록 작성·수정 | 일지 항목 입력, 종목과 운동 방식 제안 | UC-01, UC-02, UC-03, UC-04 |
| 내보내기·공유 | 캘린더, 미리 알림, 건강, 텍스트 공유, 운동계획 보내기 중 선택 | UC-07, UC-08, UC-09, UC-12 |
| 1RM | 종목별 최신 기록 | UC-05 |
| 종목별 1RM 이력 | 한 종목의 모든 기록, 삭제 | UC-05 |
| 1RM 작성·수정 | 종목, 부하, 달성일 입력 | UC-05 |
| 텍스트 공유 | 시스템 공유 시트 | UC-09 |
| 설정 | CSV 가져오기와 내보내기 | UC-06, UC-10 |
| 가져오기 미리보기 | 추가, 건너뜀, 오류 행 확인 | UC-06 |
| 운동계획 미리보기 | 받은 파일의 계획 확인, 시작일 선택, 추가 | UC-13 |

단축어와 Siri(UC-11)는 앱 화면 없이 동작하므로 화면 트리에 없다.

## 기기별 탐색

구조는 같고 보여 주는 방식만 다르다.

| 기기 | 최상위 이동 | 상세 | 작성·수정 |
| --- | --- | --- | --- |
| iPhone | 하단 탭 | 화면 이동 | 시트 |
| iPad, Mac | 사이드바 | 옆 칸에 표시 | 시트 |

- Mac에서 설정은 사이드바가 아니라 앱 메뉴의 설정 창(`⌘,`)으로 연다.
- 건강 내보내기는 Mac에서 숨긴다.
