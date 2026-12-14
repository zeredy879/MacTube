<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <strong>日本語</strong> · <a href="README.ko.md">한국어</a> · <a href="README.es.md">Español</a></p>

<p align="center"><img src="../assets/mactube.svg" alt="MacTube · macOS 14+ · Apple silicon + Intel" width="100%"></p>

<h2 align="center">YouTube を、Mac の専用ウインドウで。</h2>

<p align="center">
  <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/MacTube-1.0.0-macOS-universal.zip"><strong>↓ macOS 版をダウンロード · 1.0.0</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/tag/v1.0.0">リリースノート</a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/SHA256SUMS">SHA-256</a>
</p>

MacTube を開くと、YouTube ホームのおすすめが表示されます。**⌘K** で検索したり、リンクを貼り付けたり、再生リストを開いたりできます。動画、ショート、ライブ配信、コメントはすべて同じ WebKit ウインドウで楽しめます。

## はじめに

1. ダウンロードした ZIP を展開し、`MacTube.app` を「**アプリケーション**」にドラッグして開きます。macOS 14 以降を搭載した Apple シリコンと Intel の両方の Mac に対応しています。
2. YouTube ページの「**ログイン**」をクリックし、同じウインドウで Google の認証を行います。API キーや Google Cloud の設定は不要です。MacTube は Safari や Chrome とは別にサイトデータを保存します。
3. アプリの言語は「**システム設定 → 一般 → 言語と地域 → アプリケーション**」で変更できます。サイトの言語は YouTube のメニューで選択します。

> このアプリはアドホック署名を使用しており、Apple の公証を受けていません。macOS で開けない場合はソースからビルドできます。

## キーボードショートカット

| キー | 操作 |
| --- | --- |
| <kbd>⌘K</kbd> | YouTube を検索、またはリンクを開く |
| <kbd>⌘O</kbd> | クリップボードのリンクを開く |
| <kbd>⇧⌘C</kbd> | 現在のリンクをコピー |
| <kbd>⌘[</kbd> / <kbd>⌘]</kbd> | 戻る / 進む |
| <kbd>⌘R</kbd> | 再読み込み |
| <kbd>⌘1</kbd> / <kbd>⌘2</kbd> | ホーム / 登録チャンネル |
| <kbd>⌘3</kbd> / <kbd>⌘4</kbd> | 後で見る / 高く評価した動画 |
| <kbd>⌘5</kbd> / <kbd>⌘6</kbd> | 履歴 / 再生リスト |
| <kbd>⇧⌘P</kbd> | 再生 / 一時停止 |
| <kbd>⌘=</kbd> / <kbd>⌘−</kbd> / <kbd>⌘0</kbd> | 拡大 / 縮小 / 実際のサイズ |
| <kbd>⇧⌘B</kbd> | ブラウザで開く |
| <kbd>⌘,</kbd> | 設定 |

## よくある質問

<details>
<summary>ホームにおすすめが表示されないのはなぜですか？</summary>

ホームの内容は YouTube が決定します。初めて使う場合、先に動画を検索するか視聴するよう求められることがあります。

</details>

<details>
<summary>Google にログインできない場合は？</summary>

Google は[埋め込みブラウザからのログインを制限する](https://support.google.com/accounts/answer/7675428?hl=ja)ことがあります。**⇧⌘B** でデフォルトのブラウザに YouTube を開けます。ブラウザのログイン状態は MacTube と共有されません。

</details>

<details>
<summary>プレビュー版のデータはどこにありますか？</summary>

**⇧⌘L** で最初のプレビュー版のローカルライブラリを読み取り専用で開けます。正式版はプレビュー第 3 版の OAuth クライアントやトークンを使用しません。以前のアクセス権は [Google アカウント](https://myaccount.google.com/connections?hl=ja)で取り消せます。

</details>

## ソースからビルド

macOS 14 以降の SDK を含む Xcode または Command Line Tools をインストールし、プロジェクトのディレクトリで次のコマンドを実行します。

```sh
./test.sh
./build.sh --run
```

[ビルドとリリースの手順](../Development.md) · [翻訳に協力する](../../CONTRIBUTING.md) · [問題を報告](https://github.com/zeredy879/MacTube/issues/new/choose)

---

MacTube は Google および YouTube とは関係のない独立したプロジェクトです。 [利用規約](https://www.youtube.com/t/terms?hl=ja) · [プライバシー ポリシー](https://policies.google.com/privacy?hl=ja)
