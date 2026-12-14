# MacTube

**在独立的 macOS 窗口中使用 YouTube 桌面网站。**

[预览版下载](https://github.com/zeredy879/MacTube/releases)　·　[从源码构建](#从源码构建)　·　[发布流程](#发布预览版)

适用于 macOS 14 及以上版本。MacTube 在同一个窗口中打开 [YouTube 首页](https://www.youtube.com/)、搜索结果、频道、Shorts、直播及视频观看页。推荐和评论来自 YouTube。浏览公开内容只需联网。要在 MacTube 里查看个人频道、订阅和播放列表，请先[配置 Google 授权](#登录与账号)。

## 快速开始

解压后打开 `MacTube.app`，也可以把它拖进“应用程序”。通用版支持 Apple 芯片和 Intel，采用本地临时签名，尚未经过 Apple 公证。如果系统不接受下载的构建，可以在本机从源码编译。

首次使用时，YouTube 可能会提示先搜索或观看视频。首页内容取决于 YouTube 提供的推荐、账号设置和当前会话。按 ⌘1 可以随时回到首页。

### 登录与账号

点击 MacTube 工具栏或 YouTube 网页上的“登录”。首次使用会看到配置引导，里面的链接可以打开 Google Cloud。已有“桌面应用”客户端 JSON 时，可直接跳到第 5 步。

1. 选择或创建一个 Google Cloud 项目，启用 [YouTube Data API v3](https://console.cloud.google.com/apis/library/youtube.googleapis.com)。接下来的配置都使用这个项目。
2. 在 [Google Auth Platform](https://console.cloud.google.com/auth/audience) 按提示填写应用名和联系邮箱。个人项目可选择“外部”。如果项目处于测试阶段，在“受众 → 测试用户”中添加要登录的 Google 账号。详见 [Google 授权同意屏幕配置指南](https://developers.google.com/workspace/guides/configure-oauth-consent)。
3. 在[数据访问权限](https://console.cloud.google.com/auth/scopes)中选择“添加或移除范围”，添加 `https://www.googleapis.com/auth/youtube.readonly` 并保存。MacTube 只请求此项只读权限。
4. 在[客户端](https://console.cloud.google.com/auth/clients)中创建 OAuth 客户端，应用类型选 **桌面应用**，下载 JSON。请妥善保管文件，无需把内容发给任何人。参见 [Google 创建凭据指南](https://developers.google.com/workspace/guides/create-credentials)。
5. 回到 MacTube，选择“导入客户端 JSON…”，选中下载的文件，点击“在默认浏览器中登录”。如果 Chrome 是默认浏览器，授权页就会在 Chrome 中打开。选择账号并允许访问后，MacTube 会自动回到前台。等待期间请保持应用和账号面板打开。

**如何确认已登录**　MacTube 工具栏会显示频道名称。按 ⌘2 查看订阅频道，按 ⌘6 查看自己的播放列表。点击列表可查看其中的视频，点击视频会在当前窗口打开观看页。

**为什么网页还会显示“登录”**　[Google 桌面应用 OAuth](https://developers.google.com/identity/protocols/oauth2/native-app) 授权 MacTube 通过 [YouTube Data API](https://developers.google.com/youtube/data/guides/authentication) 读取账号数据。应用中的 YouTube 网页有独立的持久化会话。MacTube 不导入浏览器 Cookie，首页推荐、观看记录、会员权益和需要网页登录的操作取决于网页会话。需要使用浏览器里的账号时，可在账号面板底部点“在浏览器查看此页”。

**管理授权**　MacTube 通过本机临时端口接收授权结果，等待五分钟后超时。客户端配置和 Google 返回的刷新令牌保存在 macOS 钥匙串中，访问令牌只保存在内存中。按 ⇧⌘A 打开账号面板，点右上角的“…”可退出账号或移除本机配置。退出后保留客户端配置，方便换账号。如需撤销 Google 端的授权，请打开 [Google 账号关联管理](https://myaccount.google.com/connections)。

### 快捷键

| 快捷键 | 操作 |
| --- | --- |
| ⌘K | 搜索 YouTube，或打开频道、视频及播放列表链接 |
| ⌘O | 打开剪贴板中的 YouTube 链接 |
| ⇧⌘C | 复制当前网页链接 |
| ⌘[ / ⌘] | 后退 / 前进 |
| ⌘R | 重新载入 |
| ⌘1 | YouTube 首页 |
| ⇧⌘A | MacTube 账号面板 |
| ⌘2 / ⌘6 | 订阅频道 / 播放列表 |
| ⌘3 / ⌘4 / ⌘5 | 网页的稍后观看 / 喜欢的视频 / 观看记录 |
| ⇧⌘P | 播放或暂停当前视频 |
| ⌘= / ⌘- / ⌘0 | 放大、缩小、还原网页缩放 |
| ⇧⌘L | 打开旧版本机资料库 |
| ⌘, | 设置 |

支持 `watch`、`youtu.be`、Shorts、直播、频道、播放列表和嵌入式视频链接。视频链接保留时间戳和播放列表参数。也可使用自定义 URL，例如 `mactube://open?url=https%3A%2F%2Fyoutu.be%2FyQNEKTOL_oA%3Ft%3D16`。

## 从第一个预览版升级

旧版收藏、稍后观看、固定频道、搜索和观看记录可从右上角的“更多 → 本机资料库”只读打开，源文件位于 `~/Library/Application Support/MacTube/library.json`。这些数据不会自动导入 YouTube 账号。新收藏和观看记录通过 YouTube 使用和管理。若旧版启用过原生搜索，可在设置中移除原来保存在钥匙串的 API 密钥。

MacTube 是独立的第三方项目。媒体及相关商标归原权利人所有。参见 [YouTube 服务条款](https://www.youtube.com/t/terms) 和 [Google 隐私政策](https://policies.google.com/privacy)。

## 从源码构建

使用提供 macOS 14 或更高 SDK 的 Xcode 或 Command Line Tools。在解压后的源码目录执行以下命令。

```sh
./test.sh
./build.sh --run
```

构建产物为 `.build-local/MacTube.app`。可省略 `--run` 仅构建。脚本将 Info.plist、通用可执行文件和图标打包并签名。也可用 Xcode 打开 `Package.swift`。若本机有多套 SDK，可先设置 `SDKROOT` 指向与 Swift 编译器匹配的版本。

离线检查覆盖网页导航、深层链接、旧版资料读取、OAuth 配置、令牌刷新与账号数据解析。执行 `./test.sh --loopback` 还会在 `127.0.0.1` 上模拟浏览器回调，检查取消、拒绝、无效请求和成功返回。测试使用模拟的 Google 服务和内存存储。真实账号授权需要在应用中配置客户端后验证。

## 发布预览版

发布由维护者手动触发。提交改动后，在干净的 main 分支上使用未占用的标签。下面以第三个预览版为例。

```sh
./release.sh v1.0.0-preview.3
```

脚本读取当前 Git 提交，在临时目录内运行测试并构建双架构应用，解压验证签名和版本，再用 GitHub CLI 推送 main 和标签、创建 Pre-release 并上传 ZIP 与 SHA256SUMS。首次使用需在本机以仓库所有者身份登录 gh，目标仓库为 zeredy879/MacTube。目标不存在时脚本会创建公开仓库，已有仓库的可见性不会被修改。

可将说明写入与标签同名的文件，例如 `Docs/v1.0.0-preview.3.md`，随版本提交。缺省时使用 GitHub 自动生成的说明。重复发布不会覆盖既有版本。

如果只想验证构建，在任意干净的提交上运行下面的命令。它只在本机生成 dist 目录，不需要 GitHub 权限。

```sh
./release.sh --package-only v1.0.0-preview.3
```
