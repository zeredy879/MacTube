<p align="center"><strong>English</strong> · <a href="Docs/i18n/README.zh-Hans.md">简体中文</a> · <a href="Docs/i18n/README.zh-Hant.md">繁體中文</a> · <a href="Docs/i18n/README.ja.md">日本語</a> · <a href="Docs/i18n/README.ko.md">한국어</a> · <a href="Docs/i18n/README.es.md">Español</a></p>

<p align="center"><img src="Docs/assets/mactube.svg" alt="MacTube · macOS 14+ · Apple silicon + Intel" width="100%"></p>

<h2 align="center">YouTube in its own Mac window.</h2>

<p align="center">
  <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/MacTube-1.0.0-macOS-universal.zip"><strong>↓ Download for macOS · 1.0.0</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/tag/v1.0.0">Release notes</a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/SHA256SUMS">SHA-256</a>
</p>

Open MacTube to see YouTube’s own recommendations. Search with **⌘K**, paste a link, or open a playlist. Videos, Shorts, live streams and comments all share one WebKit window.

## Get started

1. Unzip the download, drag `MacTube.app` to **Applications**, then open it. One build runs on both Apple silicon and Intel Macs with macOS 14 or later.
2. Choose **Sign in** on YouTube. The Google page opens in the same window. No API key or Google Cloud setup is needed. MacTube stores website data separately from Safari and Chrome.
3. Change the app language under **System Settings → General → Language & Region → Applications**. YouTube has its own language menu.

> The app is ad hoc signed and hasn’t been notarized by Apple. If macOS blocks the download, you can build it from source.

## Keyboard shortcuts

| Keys | Action |
| --- | --- |
| <kbd>⌘K</kbd> | Search or open a YouTube link |
| <kbd>⌘O</kbd> | Open a link from the clipboard |
| <kbd>⇧⌘C</kbd> | Copy the current link |
| <kbd>⌘[</kbd> / <kbd>⌘]</kbd> | Back / Forward |
| <kbd>⌘R</kbd> | Reload |
| <kbd>⌘1</kbd> / <kbd>⌘2</kbd> | Home / Subscriptions |
| <kbd>⌘3</kbd> / <kbd>⌘4</kbd> | Watch Later / Liked videos |
| <kbd>⌘5</kbd> / <kbd>⌘6</kbd> | History / Playlists |
| <kbd>⇧⌘P</kbd> | Play or pause |
| <kbd>⌘=</kbd> / <kbd>⌘−</kbd> / <kbd>⌘0</kbd> | Zoom in / Zoom out / Actual size |
| <kbd>⇧⌘B</kbd> | Open in browser |
| <kbd>⌘,</kbd> | Settings |

## Common questions

<details>
<summary>Why is the home feed empty?</summary>

YouTube chooses what appears on the home page. A new session may start with a prompt to search or watch a video.

</details>

<details>
<summary>What if Google declines sign-in?</summary>

Google may [restrict sign-ins in embedded browsers](https://support.google.com/accounts/answer/7675428?hl=en). Press **⇧⌘B** to open YouTube in your default browser. Signing in there does not sign you in to MacTube.

</details>

<details>
<summary>Upgrading from a preview?</summary>

Press **⇧⌘L** to open the first preview’s local library in read-only mode. This version no longer uses the OAuth client or tokens from preview 3. You can [revoke that access](https://myaccount.google.com/connections?hl=en) separately.

</details>

## Build from source

With Xcode or Command Line Tools and the macOS 14 SDK or later, run these commands from the project directory.

```sh
./test.sh
./build.sh --run
```

[Build and release guide](Docs/Development.md) · [Improve a translation](CONTRIBUTING.md) · [Report an issue](https://github.com/zeredy879/MacTube/issues/new/choose)

---

MacTube is an independent project unaffiliated with Google or YouTube. [Terms of Service](https://www.youtube.com/t/terms?hl=en) · [Privacy Policy](https://policies.google.com/privacy?hl=en)
