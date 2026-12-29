# Bloodview

A read-only Markdown viewer for Windows and Mac, written in [Blood](https://github.com/anomalyco/blood) 0.0.26.

- **Windows:** `blood build bloodview.main -o build/bloodview.exe`
- **Mac (Apple chip, macOS 15 or later):** `blood build bloodview.main -o build/bloodview`, then `sh mac/package.sh` makes `build/Bloodview.app`.

`blood --all-errors check` and `blood test` check the code. GitHub Actions builds the Mac app on every push; it is the `Bloodview-mac` download on the run's page.
