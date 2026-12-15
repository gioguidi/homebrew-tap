# Homebrew tap for LocalTable

[LocalTable](https://github.com/gioguidi/LocalTable) imports screenshots, copied tables, and PDFs from the Excel sidebar. Table recognition runs on your Mac.

**Requirements** · Apple silicon, macOS 26+, Excel for Mac with ExcelApi 1.16 and local add-ins enabled, and Apple developer tools with Swift 6.2+. Homebrew installs Python 3.13 for the sidebar. [Check your setup](https://github.com/gioguidi/LocalTable/blob/main/docs/INSTALL.md#dependencies).

## Install

Save your work, quit Excel, and run this in Terminal.

```sh
brew install gioguidi/tap/localtable && localtable install
```

The first command downloads the tagged source, Office.js, the OCR libraries, and the English recognition model. The [formula](Formula/localtable.rb) verifies their checksums, checks the release signature against a pinned public key, and checks the source files against the signed manifest before building the Swift worker. The first build needs an internet connection. Recognition runs offline.

The second command registers the sidebar and per-user login helper. If prompted, approve the LocalTable certificate for `localhost` in your login keychain. Wait for **LocalTable is ready**, then open Excel and choose **Home → LocalTable**. If the button is missing, load it once from **Home → Add-ins**.

Select **C3** in a blank worksheet and choose **Try a sample table → Insert table**. The result should fill **C3:F7** with **40%** in **F4**. See the [visual walkthrough](https://github.com/gioguidi/LocalTable#your-first-import).

For a multipage PDF, choose **Open file** and select up to 20 pages (e.g., `2, 4-6`). Turn on **Join matching tables** if the same table continues across consecutive pages with matching headers. Choose **Read pages** and check the source previews before inserting.

## Manage the sidebar

| Task | Command |
| --- | --- |
| Check this Mac and package without registering the sidebar | `localtable install --check` |
| Show the packaged version | `localtable --version` |
| Diagnose a missing or unresponsive sidebar without changing the installation or scanning an image | `localtable doctor` |
| Restore missing registration files or start an unloaded helper when recommended | `localtable repair` |
| Verify the sidebar version, Excel registration, optional reader files, and recognition on a bundled example | `localtable check` |
| Inspect the optional reader’s downloads | `localtable third-reader --sources` |
| Enable local PP-OCRv5 checks | `localtable third-reader --install` |
| Return to the two default readers | `localtable third-reader --disable` |

**If the sidebar disappears**, run `localtable doctor` first. If it recommends repair, save your work, quit Excel, and run `localtable repair`. Repair leaves existing files, running helpers, and certificate trust alone. It verifies the installation before restoring missing files or starting the helper. Run `localtable check` to test recognition afterward. A failed check can diagnose local problems without applying repairs. See [diagnosis and repair](https://github.com/gioguidi/LocalTable/blob/main/docs/INSTALL.md#diagnose-and-repair).

The optional third reader checks disputed cells. Its setup downloads a model, a license, and two Python wheels. For offline setup, download the files listed by `localtable third-reader --sources` ahead of time and run `localtable third-reader --install --offline "/path/to/files"`. See [how the checks work](https://github.com/gioguidi/LocalTable/blob/main/docs/DEVELOPMENT.md).

## Update

Homebrew manages the command and runtime. Excel uses a separate copy in your user profile. Quit Excel and run both steps so the sidebar receives the new version.

```sh
brew update
brew upgrade gioguidi/tap/localtable && localtable install
```

Check for **LocalTable v2.0.0** below **Insert table** at the bottom of the Excel sidebar. The installer reuses a current optional reader and keeps its enabled or disabled setting. Registration makes no downloads.

**Upgrading an optional reader from 1.4.x?** After `brew upgrade`, prepare the files listed by `localtable third-reader --sources`. Use `localtable install --offline "/path/to/files"` for the registration step. Homebrew still needs the formula and build resources. See [offline migration](https://github.com/gioguidi/LocalTable/blob/main/docs/INSTALL.md#migrate-an-existing-third-reader).

The same registration command can update a sidebar installed from source. You can leave that installation in place.

## Uninstall

Quit Excel. Remove the per-user helper, matching certificate, and Excel registration before uninstalling the command.

```sh
localtable remove && brew uninstall gioguidi/tap/localtable
```

If you no longer use this tap, run `brew untap gioguidi/tap`. Uninstalling the formula alone leaves the sidebar registered. You can reinstall the formula and run `localtable remove` if needed.

[Installation and troubleshooting](https://github.com/gioguidi/LocalTable/blob/main/docs/INSTALL.md) · [Report issues](https://github.com/gioguidi/LocalTable/issues) · [MIT license](LICENSE) · [Third-party terms](https://github.com/gioguidi/LocalTable/blob/main/THIRD_PARTY_NOTICES.md)
