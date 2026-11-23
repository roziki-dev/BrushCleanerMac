cask "brush-cleaner" do
  version "0.1.0"
  sha256 :no_check # Replace with release SHA256

  url "https://github.com/example/BrushCleanerMac/releases/download/v#{version}/BrushCleanerMac-v#{version}.dmg"
  name "BrushCleanerMac"
  desc "Ultra-fast, open-source macOS cleaner written in Rust and SwiftUI"
  homepage "https://github.com/example/BrushCleanerMac"

  # Note for users without Apple Developer certificate:
  # Install with: brew install --cask brush-cleaner --no-quarantine

  app "BrushCleanerMac.app"
  binary "brush-cleaner"

  zap trash: [
    "~/Library/Application Support/BrushCleanerMac",
    "~/Library/Caches/BrushCleanerMac",
    "~/Library/Preferences/com.brushcleaner.mac.plist",
  ]
end
