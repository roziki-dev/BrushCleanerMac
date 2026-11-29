cask "brush-cleaner" do
  version "0.1.5"
  sha256 "a03f8a0dee37f1fe6a19bcbe9568003266e7c2c8dd34b6ba2cf35162362c67e2"

  url "https://github.com/roziki-dev/BrushCleanerMac/releases/download/v#{version}/BrushCleanerMac-#{version}.dmg"
  name "BrushCleanerMac"
  desc "Ultra-lightweight, open-source macOS cleaner and RAM optimizer built with Rust & SwiftUI"
  homepage "https://github.com/roziki-dev/BrushCleanerMac"

  depends_on macos: ">= :ventura"

  app "BrushCleanerMac.app"
  binary "brush-cleaner"

  postflight do
    system_command "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister",
                   args: ["-f", "#{appdir}/BrushCleanerMac.app"]
  end

  zap trash: [
    "~/Library/Application Support/BrushCleanerMac",
    "~/Library/Caches/BrushCleanerMac",
    "~/Library/Logs/BrushCleanerMac",
    "~/Library/LaunchAgents/com.brushcleaner.mac.plist",
    "~/Library/Preferences/com.brushcleaner.mac.plist",
  ]

  caveats <<~EOS
    BrushCleanerMac is an open-source, ad-hoc signed app.
    If macOS Gatekeeper blocks launch, install with:
      brew install --cask brush-cleaner --no-quarantine
    Or remove the quarantine attribute manually:
      xattr -cr /Applications/BrushCleanerMac.app
  EOS
end
