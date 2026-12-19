class Localtable < Formula
  desc "Import screenshots, copied tables, and PDFs into Excel for Mac with local OCR"
  homepage "https://github.com/gioguidi/LocalTable"
  url "https://github.com/gioguidi/LocalTable/archive/refs/tags/v2.3.0.tar.gz"
  sha256 "a8221d2a28acd3f70a545591136706756189b4b59c893658af5161770ce10521"
  license "MIT"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "python@3.13"

  resource "office-js" do
    url "https://registry.npmjs.org/@microsoft/office-js/-/office-js-2.0.0.tgz"
    sha256 "a1f766e44e471ae6990e5f835cdb0877eb4baaee617f08ff9381f779092d792f"
  end

  resource "pillow" do
    url "https://files.pythonhosted.org/packages/98/c8/ccede3dcc4f274b80fb49199eed1ef34ba05566c8b71976b9d1f111da2e3/pillow-13.0.0-cp313-cp313-macosx_11_0_arm64.whl"
    sha256 "f11a3c1358bb3c68012a7b1f41b223c3db9f7bfde90b481df028cfe1c3363313"
  end

  resource "tesserocr" do
    url "https://files.pythonhosted.org/packages/07/ca/2108ae8a173048080bf0e282d72c94faa58e81466320757b3988b1272981/tesserocr-2.13.0-cp313-cp313-macosx_15_0_arm64.whl"
    sha256 "99ab3cca8197b15a5bea31bd1bcabf60577f7ec5252c20b0a7eb7ffbcd72a1c3"
  end

  resource "english" do
    url "https://raw.githubusercontent.com/tesseract-ocr/tessdata_fast/4.1.0/eng.traineddata"
    sha256 "7d4322bd2a7749724879683fc3912cb542f19906c83bcc1a52132556427170b2"
  end

  resource "numpy" do
    url "https://files.pythonhosted.org/packages/03/bd/a1a721ab8da5632c811caf56b7735646a440eddbbf6e57817ae1a900c9c9/numpy-2.5.5-cp313-cp313-macosx_14_0_arm64.whl"
    sha256 "e0cf407a83118faf0463ade48a4533982f1737c7c58aac29e08855f7d9ad2977"
  end

  resource "onnxruntime" do
    url "https://files.pythonhosted.org/packages/f1/0c/97eb4ac42266545d7630e8231f8cc969f5c3f144d2ee6cb568ef45f81360/onnxruntime-1.32.0-cp313-cp313-macosx_14_0_arm64.whl"
    sha256 "27bf5dad46355a8a435c9c4e1556464d99ca834ea44e0f452909712068b8821b"
  end

  resource "third-model" do
    url "https://www.modelscope.cn/models/RapidAI/RapidOCR/resolve/v3.10.0/onnx/PP-OCRv5/rec/en_PP-OCRv5_rec_mobile.onnx"
    sha256 "c3461add59bb4323ecba96a492ab75e06dda42467c9e3d0c18db5d1d21924be8"
  end

  resource "third-license" do
    url "https://raw.githubusercontent.com/PaddlePaddle/PaddleOCR/release/3.2/LICENSE"
    sha256 "3840c5c0c61c294264d2dd77b8777be6ddd90121ef4e0e64abcd22edea581d6e"
  end

  resource "table-structure" do
    url "https://github.com/gioguidi/LocalTable/releases/download/v2.3.0/table-structure-fin-v1.1.onnx"
    sha256 "23b91852e977fe1449c39649d898cb49500829ecb28e9e4e53f19f39aba96096"
  end

  def install
    # Authenticate the release before running its verifier or changing the source.
    key = buildpath/"release/signing.pub"
    pin = "1be714bda045f5d827ea4079fba4ceb968f7a16668d479a246eddf4afa09e2da"
    odie "Unexpected LocalTable release key" if key.sha256 != pin

    manifest = buildpath/"release/source.sha256"
    Dir.mktmpdir("localtable-signature", HOMEBREW_TEMP) do |dir|
      signature = File.join(dir, "signature.der")
      system "/usr/bin/openssl", "base64", "-d", "-in", "#{manifest}.sig", "-out", signature
      system "/usr/bin/openssl", "dgst", "-sha256", "-verify", key, "-signature", signature, manifest
    end
    system "/usr/bin/shasum", "-a", "256", "-c", "--quiet", manifest
    python = formula_opt_bin("python@3.13")/"python3.13"
    ENV["LOCALTABLE_PYTHON"] = python.to_s
    # Homebrew puts its own .brew_home beside the extracted release. Verify
    # and build a clean copy, keeping all other entries in the inventory.
    source = buildpath.children.reject { |entry| entry.basename.to_s == ".brew_home" }
    mkdir "verified-source" do
      cp_r source, "."
      system "./script/verify_source.sh"

      # Feed the upstream verifier the original archives, including the wheel metadata.
      cache = Pathname.pwd/".build/ocr-cache"
      cache.mkpath
      third = libexec/"dist/pane/third-assets"
      third.mkpath
      resources.each do |item|
        filename = File.basename(item.url)
        if %w[numpy onnxruntime third-model third-license].include?(item.name)
          filename = "PaddleOCR-LICENSE.txt" if item.name == "third-license"
          cp item.cached_download, third/filename
        elsif %w[office-js table-structure].include?(item.name)
          cp item.cached_download, cache.parent/filename
        else
          cp item.cached_download, cache/filename
        end
      end

      # Keep SwiftPM's build configuration and --show-bin-path in sync.
      inreplace "Pane/stage.sh", "xcrun swift build", "xcrun swift build #{std_swift_args.join(" ")}"
      system "./Pane/stage.sh"

      # Homebrew relocates Mach-O library IDs after installation. Set those
      # exact IDs here so the inventory hashes the final signed libraries.
      stage = Pathname.pwd/"dist/pane/stage"
      stage.glob("ocr-vendor/*/.dylibs/*.dylib").each do |library|
        identifier = opt_libexec/"dist/pane/stage"/library.relative_path_from(stage)
        # The pinned JPEG library links only libSystem. Drop the wheel
        # builder's unused Cellar search path before Homebrew rewrites it.
        if library.basename.to_s == "libjpeg.8.3.2.dylib"
          system "/usr/bin/install_name_tool", "-delete_rpath", "/opt/homebrew/Cellar/jpeg-turbo/3.2.1/lib", library
        end
        system "/usr/bin/install_name_tool", "-id", identifier, library
        system "/usr/bin/codesign", "--force", "--sign", "-", library
      end
      (stage/"release-manifest.json").unlink
      system python, "-I", "-B", "-S", "Pane/integrity.py", "create", stage

      (libexec/"dist/pane").install "dist/pane/stage"
      helpers = %w[python.sh integrity.py configure.py installer.py registration.py manifest.xml.in
                   new_certificate.sh check_install.py setup_third_reader.py third_integrity.py]
      (libexec/"Pane").install helpers.map { |file| "Pane/#{file}" }
      libexec.install "Install Sidebar.command", "Remove Sidebar.command"
      doc.install "THIRD_PARTY_NOTICES.md", "docs/INSTALL.md"
    end

    # Keychain trust, clipboard access and the user's Excel profile are outside the brew build.
    (bin/"localtable").write <<~BASH
      #!/bin/bash
      set -euo pipefail
      export LOCALTABLE_PYTHON="#{python}"
      root="$HOME/Library/Application Support/LocalTable"
      usage() {
        echo "LocalTable #{version} for Excel on Mac"
        echo "Usage: localtable install [--offline DIR] | install --check | doctor | repair | check | remove"
        echo "       localtable third-reader [options] | --version | --help"
        echo "Run doctor to diagnose the sidebar without changing it. Run check for a sample scan."
        echo "Quit Excel before install, repair, or remove. Run install again after brew upgrade."
        echo "Third reader options: --install [--offline DIR], --disable, --sources, --help"
      }
      case "${1:-}" in
        install)
          shift
          if [[ $# -ne 0 && ( $# -ne 1 || "$1" != "--check" ) &&
                ( $# -ne 2 || "$1" != "--offline" || -z "$2" || "$2" == --* ) ]]; then
            usage >&2
            exit 2
          fi
          exec "$LOCALTABLE_PYTHON" -I -B -S "#{libexec}/Pane/installer.py" install "$@" ;;
        third-reader)
          shift
          exec "$LOCALTABLE_PYTHON" -I -B -S "#{libexec}/Pane/setup_third_reader.py" "$@" ;;
      esac
      if [[ $# -gt 1 ]]; then
        usage >&2
        exit 2
      fi
      case "${1:-}" in
        doctor|repair)
          exec "$LOCALTABLE_PYTHON" -I -B -S "#{libexec}/Pane/installer.py" install "--$1" ;;
        remove) exec "#{libexec}/Remove Sidebar.command" ;;
        check)
          if [[ ! -f "$root/.localtable-install" ]]; then
            echo "Run localtable install first." >&2
            exit 1
          fi
          exec "$LOCALTABLE_PYTHON" -I -B -S "#{libexec}/Pane/check_install.py" "$root" ;;
        --version|-v) echo "LocalTable #{version}" ;;
        --help|-h|"") usage ;;
        *) usage >&2; exit 2 ;;
      esac
    BASH
  end

  def caveats
    <<~EOS
      To check this Mac without changing Excel, run localtable install --check.
      Save your work, quit Excel, and run:
        localtable install
      Approve the localhost certificate if prompted. Reopen Excel and choose Home > LocalTable.
      If the sidebar is missing, run localtable doctor. Use localtable repair only if suggested.
      To test recognition with a sample picture, run localtable check.
      After a brew upgrade, rerun localtable install to update your sidebar.
      To remove the sidebar, run localtable remove before brew uninstall.
      PP-OCRv5 and table layout recognition are included.
      Disable both with localtable third-reader --disable and re-enable with --install.
    EOS
  end

  test do
    assert_equal "LocalTable #{version}", shell_output("#{bin}/localtable --version").strip
    assert_match "localtable install", shell_output("#{bin}/localtable check 2>&1", 1)
    assets = shell_output("#{bin}/localtable third-reader --sources").lines.map(&:chomp)
    assert_path_exists libexec/"dist/pane/stage/table-structure-fin-v1.1.onnx"
    assert_path_exists libexec/"dist/pane/stage/ocr-vendor/licenses/TableTransformer-MIT.txt"
    assert_includes assets, "en_PP-OCRv5_rec_mobile.onnx"
    assets.each_slice(3) do |name, _, pin|
      assert_equal pin, (libexec/"dist/pane/third-assets"/name).sha256
    end
    assert_path_exists libexec/"Pane/manifest.xml.in"
    assert_path_exists libexec/"Pane/installer.py"
    assert_path_exists libexec/"Pane/python.sh"
    assert_path_exists libexec/"Pane/integrity.py"
    assert_path_exists libexec/"Pane/third_integrity.py"
    assert_path_exists libexec/"Pane/registration.py"
    assert_path_exists libexec/"dist/pane/stage/third_integrity.py"
    assert_match "LocalTable v#{version}</small>", (libexec/"dist/pane/stage/public/taskpane.html").read
    assert_path_exists libexec/"dist/pane/stage/public/validation.js"
    assert_path_exists libexec/"dist/pane/stage/public/document.js"
    assert_path_exists libexec/"dist/pane/stage/public/office/index.js"
    assert_match "install --check", shell_output("#{bin}/localtable --help")
    assert_match "install --check", shell_output("#{bin}/localtable install --check extra 2>&1", 2)
    assert_match "install [--offline DIR]", shell_output("#{bin}/localtable install --offline 2>&1", 2)
    assert_match "doctor | repair", shell_output("#{bin}/localtable --help")
    ["doctor --repair", "repair --doctor", "repair extra", "install --doctor", "install --repair",
     "install --offline --repair", "install --offline --doctor"].each do |args|
      assert_match "Usage: localtable", shell_output("#{bin}/localtable #{args} 2>&1", 2)
    end

    # Stop both commands before any launchd, Keychain, or Excel integration.
    # Neither may recover or discard an interrupted transaction.
    pending = testpath/"mock-home/Library/Application Support/.LocalTable-setup/pending.json"
    pending.dirname.mkpath
    pending.dirname.chmod 0700
    pending.write "untouched"
    command = "HOME='#{testpath}/mock-home' #{bin}/localtable"
    assert_match "setup is pending", shell_output("#{command} doctor 2>&1", 1)
    assert_match "setup was interrupted", shell_output("#{command} repair 2>&1", 1)
    assert_equal "untouched", pending.read

    python = formula_opt_bin("python@3.13")/"python3.13"
    system python, "-I", "-B", "-S", libexec/"Pane/integrity.py", "verify", libexec/"dist/pane/stage"
    system python, "-I", "-B", "-S", libexec/"dist/pane/stage/second_reader.py", "--self-test"
    input = '{"numbers":"automatic","cells":[["Milan","1250","40%"]]}'
    data = pipe_output("#{libexec}/dist/pane/stage/bin/LocalTableOCR convert", input, 0)
    assert_equal [["Milan", 1250, 0.4]], JSON.parse(data).fetch("values")
  end
end
