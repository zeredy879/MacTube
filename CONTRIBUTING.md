# Help translate MacTube

[Report a translation issue](https://github.com/zeredy879/MacTube/issues/new?template=translation.yml) or submit a pull request. You can write in any language. Please leave out account details, sign-in URLs and cookies.

| Guide | How to suggest a change |
| --- | --- |
| [English](README.md) | Tell us where the text appears, what it says and what you would change. |
| [简体中文](Docs/i18n/README.zh-Hans.md) | 可以直接用中文反馈。请附上文字出现的位置、原文和建议译法。 |
| [繁體中文](Docs/i18n/README.zh-Hant.md) | 歡迎以繁體中文回報，請提供文字出現的位置、原文和建議譯文。 |
| [日本語](Docs/i18n/README.ja.md) | 日本語で報告できます。表示される場所、現在の文言、修正案をお知らせください。 |
| [한국어](Docs/i18n/README.ko.md) | 한국어로 작성하셔도 됩니다. 표시 위치, 현재 문구, 변경할 문구를 알려 주세요. |
| [Español](Docs/i18n/README.es.md) | Puedes escribir en español. Indica dónde aparece el texto, la frase actual y tu propuesta. |

## Add or update a language

1. Find the locale in [Sources/MacTube/Resources](Sources/MacTube/Resources). For a new language, copy `en.lproj` to a folder named after the locale, such as `fr.lproj`.
2. Translate the values on the right in `Localizable.strings` and `InfoPlist.strings`. Keep English keys, product names and shortcut symbols unchanged. The site’s own translations come from YouTube.
3. For a new guide, copy a file in [Docs/i18n](Docs/i18n), name it `README.<locale>.md`, and add links to the language selectors. Check relative links from both the root and the translated guides.
4. Run `./test.sh` and `./build.sh`. Check long labels and menu items in the [built app](Docs/Development.md).
