# MacTube

**macOS 原生 YouTube 客户端 · 预览版**

[下载预览版](https://github.com/zeredy879/MacTube/releases)　·　[从源码构建](#从源码构建)　·　[发布流程](#发布预览版)

![MacTube 探索页](Docs/Explore.png)

适用于 macOS 14 及更新版本。界面使用 SwiftUI 和 AppKit，视频通过 WebKit 中的 YouTube 官方播放器播放。打开应用即可搜索和观看，无需配置密钥或运行后台服务。

## 快速开始

解压应用包后打开 `MacTube.app`，也可以把它拖进“应用程序”。发布包包含 Apple 芯片和 Intel 版本，采用本地临时签名，未经过 Apple 公证。若系统不接受下载的构建，可以按下文从源码在本机编译。

按 ⌘K 输入关键词，或粘贴 YouTube 链接并回车。支持 watch、youtu.be、Shorts、直播和嵌入式链接。链接中的时间戳优先于本机播放进度。

| 快捷键 | 操作 |
| --- | --- |
| ⌘K | 搜索或粘贴链接 |
| ⌘O | 打开剪贴板中的 YouTube 链接 |
| ⌘[ / ⌘] | 后退 / 前进 |
| ⌘1 到 ⌘5 | 探索、频道动态、稍后观看、我的收藏、观看记录 |
| ⇧⌘P | 播放或暂停 |
| ⌃⌘S | 显示或隐藏侧栏 |
| ⌘, | 设置 |

也可使用自定义 URL，例如 `mactube://open?url=https%3A%2F%2Fyoutu.be%2FyQNEKTOL_oA%3Ft%3D16`。

## 使用说明

- **探索** 收录 13 部精选视频，使用随应用提供的原创 AI 插画和摄影风格封面。可切换精选片、按主题筛选或切换列表视图。这一页不使用个人账号推荐。
- **频道动态** 通过 YouTube 公开的 Atom 频道源按发布时间汇总更新。点侧栏加号固定频道。使用以 UC 开头的频道 ID 或 /channel/ 链接可获取更新，@用户名只会固定网页快捷方式。右键可移除默认的五个频道。
- **搜索** 默认在应用内展示 YouTube 搜索页，选择视频后进入观看界面。可切换到“本机与精选”。如已拥有 [YouTube Data API v3](https://developers.google.com/youtube/v3/docs/search/list) 密钥，可在设置里启用原生全站结果，密钥存放于系统钥匙串，搜索会使用对应项目的配额。
- **观看** 支持影院模式、官方播放器全屏、收藏、稍后观看及复制带时间的链接。是否可在线播放取决于网络、所在地区、内容限制和作者的嵌入设置。遇到限制可选择打开视频原页或浏览器。
- **记录** 在播放器开始播放后写入，每 5 秒及暂停时更新。播放不足 5 秒、距离结尾不足 11 秒和直播不续播。保留最近 250 个视频和 8 个搜索词，可在设置里关闭记录或清空。

## 数据与隐私

资料库存放于 `~/Library/Application Support/MacTube/library.json`。应用本身不提供 Google 账户登录、云同步或视频下载。网页使用独立的 WebKit 数据存储，网页活动受站点设置影响。搜索、视频元数据、缩略图、频道更新和播放需要连接 YouTube 或 Google 服务，没有额外的开发者中转服务器。

MacTube 是独立的第三方项目。媒体及相关商标归原权利人所有。参见 [YouTube 服务条款](https://www.youtube.com/t/terms)、[Google 隐私政策](https://policies.google.com/privacy) 和 [YouTube 播放器接口](https://developers.google.com/youtube/iframe_api_reference)。

## 从源码构建

使用提供 macOS 14 或更高 SDK 的 Xcode 或 Command Line Tools。在解压后的源码目录执行以下命令。

```sh
./test.sh
./build.sh --run
```

构建产物为 `.build-local/MacTube.app`。可省略 `--run` 仅构建。完整应用包由脚本生成，包含 Info.plist、通用可执行文件、图标、封面与本地签名。也可用 Xcode 打开 `Package.swift` 阅读和调试。若本机有多套 SDK，可先设置 `SDKROOT` 指向和 Swift 编译器匹配的版本。

测试使用临时目录，不接触个人资料库。离线检查覆盖链接验证、时间戳、频道 ID、收藏、历史、恢复、深层链接的目标解析、Atom 与搜索响应解码、播放器文档和资源完整性。在线服务及 API 配额不属于离线测试范围。

## 发布预览版

发布由维护者手动触发。提交改动后，在干净的 main 分支上使用未占用的标签。下面以第二个预览版为例。

```sh
./release.sh v1.0.0-preview.2
```

脚本读取当前 Git 提交，在临时目录内运行测试并构建双架构应用，解压验证签名和版本，再用 GitHub CLI 推送 main 和标签、创建 Pre-release 并上传 ZIP 与 SHA256SUMS。首次使用需在本机以仓库所有者身份登录 gh，目标仓库为 zeredy879/MacTube。目标不存在时脚本会创建公开仓库，已有仓库的可见性不会被修改。

可将说明写入与标签同名的文件，例如 `Docs/v1.0.0-preview.2.md`，随版本提交。缺省时使用 GitHub 自动生成的说明。重复发布不会覆盖既有版本。

如果只想验证构建，在任意干净的提交上运行下面的命令。它只在本机生成 dist 目录，不需要 GitHub 权限。

```sh
./release.sh --package-only v1.0.0-preview.2
```
