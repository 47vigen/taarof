#!/bin/sh
# packaging/formula.sh VERSION URL SHA256: prints the Homebrew formula of a release.
cat <<EOF
class Taarof < Formula
  desc "Shares one Mac between the tests and builds of several coding agents"
  homepage "https://github.com/47vigen/taarof"
  url "$2"
  version "$1"
  sha256 "$3"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  def install
    bin.install "taarof", "taarof-panel"
    prefix.install "THIRD-PARTY-NOTICES.md"
  end

  def caveats
    <<~TEXT
      To set this Mac up:
        taarof init
      Before you uninstall, take that back:
        taarof init --remove
    TEXT
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/taarof --version")
    ENV["TAAROF_HOME"] = testpath/"state"
    (testpath/"state").mkpath
    (testpath/"state").chmod 0700
    assert_equal "hello", shell_output("#{bin}/taarof echo hello").strip
  end
end
EOF
