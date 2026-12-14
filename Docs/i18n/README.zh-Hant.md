<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <strong>繁體中文</strong> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.es.md">Español</a></p>

<p align="center"><img src="../assets/mactube.svg" alt="MacTube · macOS 14+ · Apple silicon + Intel" width="100%"></p>

<h2 align="center">在 Mac 上，給 YouTube 一個獨立視窗。</h2>

<p align="center">
  <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/MacTube-1.0.0-macOS-universal.zip"><strong>↓ 下載 macOS 版 · 1.0.0</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/tag/v1.0.0">版本說明</a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/SHA256SUMS">SHA-256</a>
</p>

開啟 MacTube 即可瀏覽 YouTube 首頁推薦。按 **⌘K** 搜尋或貼上連結，也能直接開啟播放清單。影片、Shorts、直播和留言都在同一個 WebKit 視窗裡。

## 快速上手

1. 解壓縮後，將 `MacTube.app` 拖進「**應用程式**」並開啟。通用版支援搭載 Apple 晶片或 Intel 處理器的 Mac，需使用 macOS 14 或以上版本。
2. 按一下 YouTube 網頁上的「**登入**」，在同一個視窗完成 Google 驗證。無須 API 金鑰或 Google Cloud 設定。MacTube 的網站資料與 Safari、Chrome 分開儲存。
3. 若要變更 App 語言，請前往「**系統設定 → 一般 → 語言與地區 → 應用程式**」。網頁語言可在 YouTube 選單中另行設定。

> App 採用本機臨時簽署，尚未經過 Apple 公證。若 macOS 阻擋下載的版本，可從原始碼建置。

## 鍵盤快速鍵

| 按鍵 | 操作 |
| --- | --- |
| <kbd>⌘K</kbd> | 搜尋或開啟 YouTube 連結 |
| <kbd>⌘O</kbd> | 開啟剪貼簿中的連結 |
| <kbd>⇧⌘C</kbd> | 複製目前的連結 |
| <kbd>⌘[</kbd> / <kbd>⌘]</kbd> | 上一頁 / 下一頁 |
| <kbd>⌘R</kbd> | 重新載入 |
| <kbd>⌘1</kbd> / <kbd>⌘2</kbd> | 首頁 / 訂閱內容 |
| <kbd>⌘3</kbd> / <kbd>⌘4</kbd> | 稍後觀看 / 喜歡的影片 |
| <kbd>⌘5</kbd> / <kbd>⌘6</kbd> | 觀看記錄 / 播放清單 |
| <kbd>⇧⌘P</kbd> | 播放或暫停 |
| <kbd>⌘=</kbd> / <kbd>⌘−</kbd> / <kbd>⌘0</kbd> | 放大 / 縮小 / 實際大小 |
| <kbd>⇧⌘B</kbd> | 在瀏覽器中開啟 |
| <kbd>⌘,</kbd> | 設定 |

## 常見問題

<details>
<summary>為什麼首頁沒有推薦影片？</summary>

首頁內容由 YouTube 決定。初次使用時，YouTube 可能會先提示你搜尋或觀看影片。

</details>

<details>
<summary>如果 Google 拒絕登入怎麼辦？</summary>

Google 可能會[限制從內嵌瀏覽器登入](https://support.google.com/accounts/answer/7675428?hl=zh-Hant)。按 **⇧⌘B** 可在預設瀏覽器開啟 YouTube。瀏覽器的登入狀態不會同步至 MacTube。

</details>

<details>
<summary>從預覽版升級後，原有的資料在哪裡？</summary>

按 **⇧⌘L** 可用唯讀模式檢視第一個預覽版的本機資料庫。正式版不再使用第三個預覽版的 OAuth 用戶端和權杖。你可以在 [Google 帳戶](https://myaccount.google.com/connections?hl=zh-Hant)中撤銷先前的授權。

</details>

## 從原始碼建置

安裝 Xcode 或 Command Line Tools，確認包含 macOS 14 或更新的 SDK，再到專案目錄執行以下指令。

```sh
./test.sh
./build.sh --run
```

[建置與發佈指南](../Development.md) · [改善翻譯](../../CONTRIBUTING.md) · [回報問題](https://github.com/zeredy879/MacTube/issues/new/choose)

---

MacTube 是獨立專案，與 Google 或 YouTube 並無關聯。 [服務條款](https://www.youtube.com/t/terms?hl=zh-Hant) · [隱私權政策](https://policies.google.com/privacy?hl=zh-Hant)
