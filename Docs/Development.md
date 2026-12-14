# Building MacTube

[English](../README.md) · [简体中文](i18n/README.zh-Hans.md) · [繁體中文](i18n/README.zh-Hant.md) · [日本語](i18n/README.ja.md) · [한국어](i18n/README.ko.md) · [Español](i18n/README.es.md)

Use Xcode or Command Line Tools with a compatible macOS 14 or newer SDK. The app uses SwiftUI and WebKit. There are no third-party dependencies or developer credentials to configure.

```sh
./test.sh
./build.sh --run
```

The scripts invoke `swiftc` directly. Set `SDKROOT` if you have multiple SDKs. The build script creates `.build-local/MacTube.app`, includes the icon and all language resources, and signs the universal app locally. Omit `--run` to build without launching. For localization work, see [Contributing](../CONTRIBUTING.md).

## What to check

- Open the home page and try a search, a channel, a video, a playlist and a timestamped short link. Use the trackpad or toolbar to navigate back and forward.
- Choose **Sign in** on YouTube. Check that the title shows `accounts.google.com`, copying the link is disabled and Back returns to YouTube. Google controls which sign-ins are accepted. Use a personal device for testing a real session.
- Check the menu and settings in another app language. For a one-time Spanish test, quit MacTube and run `open .build-local/MacTube.app --args -AppleLanguages '(es)'`.
- Run `./test.sh` to check URL handling, navigation, the read-only local archive and all translation keys. The checks run offline.

## Links and data

MacTube accepts `mactube://open?url=https%3A%2F%2Fyoutu.be%2FyQNEKTOL_oA%3Ft%3D16` and ordinary YouTube URLs. Search and deep links never open a Google account URL. YouTube, Google sign-in and consent pages share the app’s persistent WebKit data store.

The first preview’s archive remains at `~/Library/Application Support/MacTube/library.json`. No data is imported into YouTube. If you used preview 3, you can [revoke the old grant](https://myaccount.google.com/connections) and optionally remove the old `app.mactube.desktop.oauth` item in Keychain Access. MacTube 1.0 never reads that item.

## Maintainer release process

1. Update the stable version and build number in `Info.plist`, the download links in all six READMEs and the matching `Docs/vX.Y.Z.md` release notes. Commit the changes on `main`.
2. Run `./release.sh --package-only vX.Y.Z` to build only. Inspect the ZIP and `SHA256SUMS` under `dist/vX.Y.Z/`. The script builds a clean archive of the current commit, then checks the extracted app’s signature, version, CPU architectures and language files.
3. With GitHub CLI authenticated as the repository owner, run `./release.sh vX.Y.Z`. This pushes the commit and tag together to the configured public repository and publishes the ZIP and checksums on GitHub. A stable tag becomes Latest. Use a tag such as `v1.1.0-preview.1` for a pre-release.

To verify a downloaded ZIP, put it and its matching `SHA256SUMS` in the same folder and run `shasum -a 256 -c SHA256SUMS` there.
