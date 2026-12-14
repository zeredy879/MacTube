<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <strong>한국어</strong> · <a href="README.es.md">Español</a></p>

<p align="center"><img src="../assets/mactube.svg" alt="MacTube · macOS 14+ · Apple silicon + Intel" width="100%"></p>

<h2 align="center">Mac 전용 창에서 만나는 YouTube</h2>

<p align="center">
  <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/MacTube-1.0.0-macOS-universal.zip"><strong>↓ macOS용 다운로드 · 1.0.0</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/tag/v1.0.0">출시 정보</a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/SHA256SUMS">SHA-256</a>
</p>

MacTube를 열면 YouTube 홈의 추천 영상이 나타납니다. **⌘K** 를 눌러 검색하거나 링크를 붙여 넣고 재생목록을 열어 보세요. 동영상, Shorts, 실시간 스트림, 댓글을 하나의 WebKit 창에서 이용할 수 있습니다.

## 시작하기

1. 다운로드한 ZIP 파일의 압축을 풀고 `MacTube.app`을 **응용 프로그램** 폴더로 드래그한 뒤 실행하세요. macOS 14 이상을 사용하는 Apple Silicon 및 Intel Mac에서 같은 설치 파일을 사용할 수 있습니다.
2. YouTube 페이지에서 **로그인**을 선택하고 같은 창에서 Google 인증을 완료하세요. API 키나 Google Cloud 설정은 필요 없습니다. MacTube는 Safari 및 Chrome과 별도로 웹사이트 데이터를 저장합니다.
3. 앱 언어는 **시스템 설정 → 일반 → 언어 및 지역 → 응용 프로그램**에서 변경할 수 있습니다. 웹사이트 언어는 YouTube 메뉴에서 선택하세요.

> 이 앱은 임시 서명되었으며 Apple 공증을 받지 않았습니다. macOS에서 실행을 차단하면 소스에서 직접 빌드할 수 있습니다.

## 키보드 단축키

| 키 | 동작 |
| --- | --- |
| <kbd>⌘K</kbd> | YouTube 검색 또는 링크 열기 |
| <kbd>⌘O</kbd> | 클립보드의 링크 열기 |
| <kbd>⇧⌘C</kbd> | 현재 링크 복사 |
| <kbd>⌘[</kbd> / <kbd>⌘]</kbd> | 뒤로 / 앞으로 |
| <kbd>⌘R</kbd> | 새로고침 |
| <kbd>⌘1</kbd> / <kbd>⌘2</kbd> | 홈 / 구독 |
| <kbd>⌘3</kbd> / <kbd>⌘4</kbd> | 나중에 볼 동영상 / 좋아요 표시한 동영상 |
| <kbd>⌘5</kbd> / <kbd>⌘6</kbd> | 시청 기록 / 재생목록 |
| <kbd>⇧⌘P</kbd> | 재생 또는 일시 정지 |
| <kbd>⌘=</kbd> / <kbd>⌘−</kbd> / <kbd>⌘0</kbd> | 확대 / 축소 / 실제 크기 |
| <kbd>⇧⌘B</kbd> | 브라우저에서 열기 |
| <kbd>⌘,</kbd> | 설정 |

## 자주 묻는 질문

<details>
<summary>홈에 추천 영상이 보이지 않아요.</summary>

홈에 표시할 영상은 YouTube가 결정합니다. 처음 사용할 때는 먼저 동영상을 검색하거나 시청하라는 안내가 표시될 수 있습니다.

</details>

<details>
<summary>Google에서 로그인을 허용하지 않으면 어떻게 하나요?</summary>

Google은 [내장 브라우저에서의 로그인을 제한](https://support.google.com/accounts/answer/7675428?hl=ko)할 수 있습니다. **⇧⌘B** 를 누르면 기본 브라우저에서 YouTube가 열립니다. 브라우저의 로그인 상태는 MacTube와 공유되지 않습니다.

</details>

<details>
<summary>미리보기 버전의 데이터는 어디에 있나요?</summary>

**⇧⌘L** 을 누르면 첫 번째 미리보기 버전의 로컬 보관함을 읽기 전용으로 열 수 있습니다. 정식 버전에서는 세 번째 미리보기 버전의 OAuth 클라이언트와 토큰을 사용하지 않습니다. 이전 권한은 [Google 계정](https://myaccount.google.com/connections?hl=ko)에서 취소할 수 있습니다.

</details>

## 소스에서 빌드하기

macOS 14 이상의 SDK가 포함된 Xcode 또는 Command Line Tools를 설치한 뒤 프로젝트 폴더에서 다음 명령을 실행하세요.

```sh
./test.sh
./build.sh --run
```

[빌드 및 출시 안내](../Development.md) · [번역 개선](../../CONTRIBUTING.md) · [문제 신고](https://github.com/zeredy879/MacTube/issues/new/choose)

---

MacTube는 Google 또는 YouTube와 제휴하지 않은 독립 프로젝트입니다. [서비스 약관](https://www.youtube.com/t/terms?hl=ko) · [개인정보처리방침](https://policies.google.com/privacy?hl=ko)
