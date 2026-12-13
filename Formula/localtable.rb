class Localtable < Formula
  desc "Import screenshots, copied tables, and PDFs into Excel for Mac with local OCR"
  homepage "https://github.com/gioguidi/LocalTable"
  url "https://github.com/gioguidi/LocalTable/archive/refs/tags/v1.4.1.tar.gz"
  sha256 "1f3b1565aa99fcb05739f4b5cd1470d358849154fbb2e4c4f1481c40fccf07ed"
  license "MIT"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  resource "office-js" do
    url "https://registry.npmjs.org/@microsoft/office-js/-/office-js-2.0.0.tgz"
    sha256 "a1f766e44e471ae6990e5f835cdb0877eb4baaee617f08ff9381f779092d792f"
  end

  resource "pillow" do
    url "https://files.pythonhosted.org/packages/b5/a9/5749930caf674695867eb56a581e78eb5f524b7583ff10b01b6e5048acb3/pillow-11.3.0-cp39-cp39-macosx_11_0_arm64.whl"
    sha256 "7aee118e30a4cf54fdd873bd3a29de51e29105ab11f9aad8c32123f58c8f8081"
  end

  resource "tesserocr" do
    url "https://files.pythonhosted.org/packages/fe/6e/4745cc865eed71975fdafeaa6fb73ee82a7a53e700e5a2580f2cc0600904/tesserocr-2.12.0-cp39-cp39-macosx_15_0_arm64.whl"
    sha256 "ff36296a7e8f3a65694ce7680561c61363033cfb1f3fd1561cbb91bb17d4be5f"
  end

  resource "english" do
    url "https://raw.githubusercontent.com/tesseract-ocr/tessdata_fast/4.1.0/eng.traineddata"
    sha256 "7d4322bd2a7749724879683fc3912cb542f19906c83bcc1a52132556427170b2"
  end

  def install
    # Feed the upstream verifier the original archives, including the wheel metadata.
    cache = buildpath/".build/ocr-cache"
    cache.mkpath
    resources.each do |item|
      filename = File.basename(item.url)
      if item.name == "office-js"
        cp item.cached_download, cache.parent/filename
      else
        cp item.cached_download, cache/filename
      end
    end

    # Keep SwiftPM's build configuration and --show-bin-path in sync.
    inreplace "Pane/stage.sh", "xcrun swift build", "xcrun swift build #{std_swift_args.join(" ")}"
    system "./Pane/stage.sh"

    (libexec/"dist/pane").install "dist/pane/stage"
    helpers = %w[configure.py installer.py registration.py manifest.xml.in new_certificate.sh check_install.py
                 setup_third_reader.py]
    (libexec/"Pane").install helpers.map { |file| "Pane/#{file}" }
    libexec.install "Install Sidebar.command", "Remove Sidebar.command"
    doc.install "THIRD_PARTY_NOTICES.md", "docs/INSTALL.md"

    # Keychain trust, clipboard access and the user's Excel profile are outside the brew build.
    (bin/"localtable").write <<~BASH
      #!/bin/bash
      set -euo pipefail
      root="$HOME/Library/Application Support/LocalTable"
      usage() {
        echo "LocalTable #{version} for Excel on Mac"
        echo "Usage: localtable install | check | remove | third-reader [options] | --version"
        echo "Quit Excel before install or remove. Run install again after brew upgrade."
        echo "Third reader options: --install, --disable, --sources, --help"
      }
      if [[ "${1:-}" == "third-reader" ]]; then
        shift
        exec /usr/bin/python3 -I -B "#{libexec}/Pane/setup_third_reader.py" "$@"
      fi
      if [[ $# -gt 1 ]]; then
        usage >&2
        exit 2
      fi
      case "${1:-}" in
        install) exec "#{libexec}/Install Sidebar.command" ;;
        remove) exec "#{libexec}/Remove Sidebar.command" ;;
        check)
          if [[ ! -f "$root/.localtable-install" ]]; then
            echo "Run localtable install first." >&2
            exit 1
          fi
          exec /usr/bin/python3 -I -B "#{libexec}/Pane/check_install.py" "$root" ;;
        --version|-v) echo "LocalTable #{version}" ;;
        --help|-h|"") usage ;;
        *) usage >&2; exit 2 ;;
      esac
    BASH
  end

  def caveats
    <<~EOS
      Save your work, quit Excel, and run:
        localtable install
      Approve the localhost certificate if prompted. Reopen Excel and choose Home > LocalTable.
      After a brew upgrade, rerun localtable install to update your sidebar.
      To remove the sidebar, run localtable remove before brew uninstall.
      Optional third reader: localtable third-reader --install
    EOS
  end

  test do
    assert_equal "LocalTable #{version}", shell_output("#{bin}/localtable --version").strip
    assert_match "localtable install", shell_output("#{bin}/localtable check 2>&1", 1)
    assert_match "en_PP-OCRv5_rec_mobile.onnx", shell_output("#{bin}/localtable third-reader --sources")
    assert_path_exists libexec/"Pane/manifest.xml.in"
    assert_path_exists libexec/"Pane/installer.py"
    assert_path_exists libexec/"Pane/registration.py"
    assert_path_exists libexec/"dist/pane/stage/public/validation.js"
    assert_path_exists libexec/"dist/pane/stage/public/office/index.js"
    system "/usr/bin/python3", "-I", "-B", libexec/"dist/pane/stage/second_reader.py", "--self-test"
    input = '{"numbers":"automatic","cells":[["Milan","1250","40%"]]}'
    data = pipe_output("#{libexec}/dist/pane/stage/bin/LocalTableOCR convert", input, 0)
    assert_equal [["Milan", 1250, 0.4]], JSON.parse(data).fetch("values")
  end
end
