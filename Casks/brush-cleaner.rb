cask "brush-cleaner" do
  version "0.2.0"
  sha256 "5990ca1cd59344fdcae3042fa83ec040613e2dd7080e641b37920f70bd64ea2e"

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
