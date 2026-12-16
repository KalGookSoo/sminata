# 운동계획 링크로 앱 열기

`https://kalgooksoo.github.io/sminata/plan/#…`을 누르면 앱이 열리도록 하는 설정이다. 설정하기 전에는 앱이 있어도 [소개 페이지](plan/index.html)가 열린다.

## 도메인에 올릴 파일

Apple은 도메인 최상위만 확인하므로 이 저장소가 아니라 `kalgooksoo.github.io` 저장소에 올린다.

1. 공개 저장소 `kalgooksoo.github.io`를 만들고 GitHub Pages를 켠다.
2. 빈 `.nojekyll` 파일을 최상위에 둔다. 없으면 GitHub Pages가 `.well-known` 폴더를 빼고 올린다.
3. 아래 내용을 확장자 없이 `.well-known/apple-app-site-association`으로 올린다.

```json
{
  "applinks": {
    "details": [
      {
        "appIDs": ["5BDB573D9N.kr.me.seesaw.sminata"],
        "components": [{ "/": "/sminata/plan/*" }]
      }
    ]
  }
}
```

`5BDB573D9N`은 프로젝트에 설정된 Team ID다. Apple Developer의 App ID에 표시된 접두사가 다르면 그 값으로 바꾼다.

## 확인

1. `https://kalgooksoo.github.io/.well-known/apple-app-site-association`이 열리는지 확인한다.
2. Apple이 읽은 내용은 `https://app-site-association.cdn-apple.com/a/v1/kalgooksoo.github.io`에서 확인한다. 반영에 시간이 걸릴 수 있다.
3. 앱을 새로 설치한 실제 기기의 메모나 메시지에서 링크를 누른다. 주소창에 직접 입력하면 앱이 열리지 않는다.

## 도메인을 바꿀 때

`ProgramLibrary.swift`의 `URL.website`, `sminata.entitlements`의 연결된 도메인, 위 파일의 위치와 경로를 함께 바꾼다. 이전에 보낸 링크도 열려면 이전 도메인을 남겨 둔다.
