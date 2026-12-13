# Homebrew tap for LocalTable

[LocalTable](https://github.com/gioguidi/LocalTable) imports screenshots, copied tables, and PDFs from the Excel sidebar. Table recognition runs on your Mac.

**Requirements** · Apple silicon, macOS 26+, Excel for Mac with ExcelApi 1.16 and local add-ins enabled, Apple developer tools with Swift 6.2+, and arm64 Python 3.9 at `/usr/bin/python3`. [Check your setup](https://github.com/gioguidi/LocalTable/blob/main/docs/INSTALL.md#dependencies).

## Install

Save your work, quit Excel, and run this in Terminal.

```sh
brew install gioguidi/tap/localtable && localtable install
```

Homebrew fetches the [formula](Formula/localtable.rb) and builds the Swift worker from the tagged release. It verifies the source, Office.js, OCR libraries, and English model against pinned checksums. The first build requires an internet connection. No prebuilt installer is hosted here.

The second command registers the sidebar and per-user login helper. If prompted, approve the LocalTable certificate for `localhost` in your login keychain. Wait for **LocalTable is ready**, then open Excel and choose **Home → LocalTable**. If the button is missing, load it once from **Home → Add-ins**.

Select **C3** in a blank worksheet and choose **Try a sample table → Insert table**. The result should fill **C3:F7** with **40%** in **F4**. See the [visual walkthrough](https://github.com/gioguidi/LocalTable#your-first-import).

## Manage the sidebar

| Task | Command |
| --- | --- |
| Show the packaged version | `localtable --version` |
| Test your registered helper with the bundled example | `localtable check` |
| Inspect the optional reader’s downloads | `localtable third-reader --sources` |
| Enable local PP-OCRv5 checks | `localtable third-reader --install` |
| Return to the two default readers | `localtable third-reader --disable` |

The third reader downloads additional verified files during setup. It is optional. See [how the checks work](https://github.com/gioguidi/LocalTable/blob/main/docs/DEVELOPMENT.md).

## Update

Homebrew manages the command and runtime. Excel uses a separate copy in your user profile. Quit Excel and run both steps so the sidebar receives the new version.

```sh
brew update
brew upgrade gioguidi/tap/localtable && localtable install
```

If you already installed the sidebar from source, the same installation command updates that copy and reuses its existing identity. No prior removal is required.

## Uninstall

Quit Excel. Remove the per-user helper, matching certificate, and Excel registration before uninstalling the command.

```sh
localtable remove && brew uninstall gioguidi/tap/localtable
```

If you no longer use this tap, run `brew untap gioguidi/tap`. Uninstalling the formula alone leaves the sidebar registered. You can reinstall the formula and run `localtable remove` if needed.

[Installation and troubleshooting](https://github.com/gioguidi/LocalTable/blob/main/docs/INSTALL.md) · [Report issues](https://github.com/gioguidi/LocalTable/issues) · [MIT license](LICENSE) · [Third-party terms](https://github.com/gioguidi/LocalTable/blob/main/THIRD_PARTY_NOTICES.md)
