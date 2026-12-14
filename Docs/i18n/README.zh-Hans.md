<p align="center"><a href="../../README.md">English</a> · <strong>简体中文</strong> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.es.md">Español</a></p>

<p align="center"><img src="../assets/mactube.svg" alt="MacTube · macOS 14+ · Apple silicon + Intel" width="100%"></p>

<h2 align="center">在 Mac 上，给 YouTube 一个独立窗口。</h2>

<p align="center">
  <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/MacTube-1.0.0-macOS-universal.zip"><strong>↓ 下载 macOS 版 · 1.0.0</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/tag/v1.0.0">更新说明</a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/SHA256SUMS">SHA-256</a>
</p>

打开 MacTube，看到的就是 YouTube 自己的首页推荐。按 **⌘K** 搜索或粘贴链接，也可以直接打开播放列表。视频、Shorts、直播和评论都在同一个 WebKit 窗口里。

## 快速开始

1. 解压后将 `MacTube.app` 拖入**应用程序**并打开。通用版适用于搭载 Apple 芯片或 Intel 处理器的 Mac，需要 macOS 14 或更高版本。
2. 点击 YouTube 网页上的**登录**，在同一窗口完成 Google 验证。无需 API 密钥或 Google Cloud 配置。MacTube 单独保存网站数据，与 Safari 和 Chrome 的登录状态互相独立。
3. 要更改应用语言，请前往**系统设置 → 通用 → 语言与地区 → 应用程序**。网页语言可以在 YouTube 菜单中单独选择。

> 应用采用本地临时签名，尚未经过 Apple 公证。如果 macOS 阻止打开下载版，可以从源码构建。

## 快捷键

| 按键 | 操作 |
| --- | --- |
| <kbd>⌘K</kbd> | 搜索或打开 YouTube 链接 |
| <kbd>⌘O</kbd> | 打开剪贴板中的链接 |
| <kbd>⇧⌘C</kbd> | 复制当前链接 |
| <kbd>⌘[</kbd> / <kbd>⌘]</kbd> | 后退 / 前进 |
| <kbd>⌘R</kbd> | 重新载入 |
| <kbd>⌘1</kbd> / <kbd>⌘2</kbd> | 首页 / 订阅频道 |
| <kbd>⌘3</kbd> / <kbd>⌘4</kbd> | 稍后观看 / 喜欢的视频 |
| <kbd>⌘5</kbd> / <kbd>⌘6</kbd> | 观看记录 / 播放列表 |
| <kbd>⇧⌘P</kbd> | 播放或暂停 |
| <kbd>⌘=</kbd> / <kbd>⌘−</kbd> / <kbd>⌘0</kbd> | 放大 / 缩小 / 实际大小 |
| <kbd>⇧⌘B</kbd> | 在浏览器中打开 |
| <kbd>⌘,</kbd> | 设置 |

## 常见问题

<details>
<summary>为什么首页暂时没有推荐？</summary>

首页内容由 YouTube 决定。刚开始使用时，YouTube 可能会先提示你搜索或观看视频。

</details>

<details>
<summary>如果 Google 拒绝登录怎么办？</summary>

Google 可能[限制内嵌浏览器登录](https://support.google.com/accounts/answer/7675428?hl=zh-Hans)。按 **⇧⌘B** 可以在默认浏览器中打开 YouTube。浏览器的登录状态不会同步到 MacTube。

</details>

<details>
<summary>从预览版升级后，原来的数据在哪里？</summary>

按 **⇧⌘L** 可只读查看首个预览版的本机资料库。正式版不再使用第三个预览版的 OAuth 客户端和令牌。如需撤销旧授权，请前往 [Google 账号管理](https://myaccount.google.com/connections?hl=zh-Hans)。

</details>

## 从源码构建

安装 Xcode 或 Command Line Tools，确保包含 macOS 14 或更新版本的 SDK，然后在项目目录运行以下命令。

```sh
./test.sh
./build.sh --run
```

[构建与发布指南](../Development.md) · [改进翻译](../../CONTRIBUTING.md) · [反馈问题](https://github.com/zeredy879/MacTube/issues/new/choose)

---

MacTube 是独立项目，与 Google 或 YouTube 没有关联。 [服务条款](https://www.youtube.com/t/terms?hl=zh-Hans) · [隐私政策](https://policies.google.com/privacy?hl=zh-Hans)
