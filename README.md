# Bloodview

A read-only Markdown viewer for Windows and Mac, written in [Blood](https://github.com/anomalyco/blood) 0.0.26.

[Download the latest release](https://github.com/ehsanix/blood-mdview/releases/latest)

- **Windows:** `blood build bloodview.main -o build/bloodview.exe`
- **Mac (Apple chip, macOS 15 or later):** `blood build bloodview.main -o build/bloodview`, then `sh mac/package.sh` makes `build/Bloodview.app`.

`blood --all-errors check` and `blood test` check the code. GitHub Actions builds both apps on every push. To publish a release, set `version` in `package.blood`, then push a tag with the same number, such as `v0.1.0`.
