# Bloodview

A read-only Markdown viewer for Windows and Mac, written in [Blood](https://github.com/anomalyco/blood) 0.0.26.

[Download the latest release](https://github.com/ehsanix/blood-mdview/releases/latest)

![The welcome page on a Mac, with the file list on the left](docs/mac-welcome.png)

It opens a file or a whole folder, follows links between notes, searches every file, and lets you select and copy text. It never changes your files.

## Persian, Arabic and Hebrew

Right-to-left text reads correctly, also when it is mixed with English in the same line, list or table.

| Windows | Mac |
| --- | --- |
| ![A page with Persian and English on Windows](docs/windows-persian.png) | ![The same page on a Mac](docs/mac-persian.png) |

### What was wrong

On Windows, Blood 0.0.26 draws all text from left to right. The letters of a right-to-left word came out in reverse, so `کلمه` was shown as `هملک`.

### The fix

[`bidi.blood`](bidi.blood) puts each line in screen order before it is drawn:

1. **Direction.** The first letter with a direction decides whether a paragraph runs right to left. Inline code only counts when there is no other text. Table cells follow the direction of their table.
2. **Order.** The Unicode rules for mixed text (UAX #9), which Blood's `ui.tokens` package provides, split the line into stretches and put them in order.
3. **Drawing.** On Windows, each right-to-left stretch is handed over in reverse, with brackets mirrored and accents kept on their letters. The Mac reverses these stretches itself, so there they are handed over as written.

Only the drawing changes. Copied text and search use the text as it is in the file. The tests are in [`bidi_tests.blood`](bidi_tests.blood), and the page in the pictures is [`sample/guides/Persian and English.md`](sample/guides/Persian%20and%20English.md).

**Known limit:** on Windows, right-to-left text typed into the search box still looks reversed, because Blood draws that box itself. The search still finds the right lines.

## Build it yourself

- **Windows:** `blood build bloodview.main -o build/bloodview.exe`
- **Mac (Apple chip, macOS 15 or later):** `blood build bloodview.main -o build/bloodview`, then `sh mac/package.sh` makes `build/Bloodview.app`.

`blood --all-errors check` and `blood test` check the code. GitHub Actions builds both apps on every push. To publish a release, set `version` in `package.blood`, then push a tag with the same number, such as `v0.1.0`.
