cask "brush-cleaner" do
  version "0.1.4"
  sha256 "4609bd8edfaf657aad92239b8e71fd376954b65ca5c725aebbdf3ba13ad74368"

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
