# Bloodview

A Markdown viewer for Windows and Mac, written in [Blood](https://github.com/anomalyco/blood) 0.0.26.

[Download the latest release](https://github.com/ehsanix/blood-mdview/releases/latest)

![The welcome page on a Mac, with the file list on the left](docs/mac-welcome.png)

It opens a file or a whole folder, follows links between notes, searches every file, and lets you select and copy text.

There are two versions:

- **Bloodview** is read-only. It never changes your files.
- **Bloodview Full** adds an editor next to the page. The page updates while you type and follows the editor when you scroll.

![Bloodview Full on Windows, with the editor in the middle and the page on the right](docs/windows-full.png)

In Bloodview Full, **Ctrl+S** saves, **Ctrl+N** makes a new file, **Ctrl+E** hides or shows the editor, and **Tab** and **Shift+Tab** move the selected lines. Use **Cmd** on a Mac. It asks before it throws away changes, and before it saves over a file that another program changed.

## Persian, Arabic and Hebrew

Right-to-left text reads correctly, also when it is mixed with English in the same line, list or table.

| Windows | Mac |
| --- | --- |
| ![A page with Persian and English on Windows](docs/windows-persian.png) | ![The same page on a Mac](docs/mac-persian.png) |

**Known limit:** on Windows, right-to-left text typed into the search box still looks reversed, because Blood draws that box itself. The search still finds the right lines.

## Build it yourself

- **Windows:** `blood build bloodview.main -o build/bloodview.exe`, or `blood build bloodview.full.main -o build/bloodview-full.exe` for the full version.
- **Mac (Apple chip, macOS 15 or later):** `blood build bloodview.main -o build/bloodview`, then `sh mac/package.sh` makes `build/Bloodview.app`. For the full version: `blood build bloodview.full.main -o build/bloodview-full`, then `sh mac/package.sh full`.

`blood --all-errors check` and `blood test` check the code. GitHub Actions builds everything on every push. To publish a release, set `version` in `package.blood`, then push a tag with the same number, such as `v0.1.0`.
