#!/bin/bash
set -euo pipefail

echo "=========================================================="
echo " BrushCleanerMac - Universal Binary Build Script"
echo "=========================================================="

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

OUTPUT_DIR="$PROJECT_ROOT/dist"
mkdir -p "$OUTPUT_DIR"

TARGET_ARM64="aarch64-apple-darwin"
TARGET_X86="x86_64-apple-darwin"

echo "==> Ensuring Rust targets are installed..."
rustup target add "$TARGET_ARM64" "$TARGET_X86" || true

echo "==> Building cleaner-ffi for Apple Silicon ($TARGET_ARM64)..."
cargo build --release --target "$TARGET_ARM64" -p cleaner-ffi

echo "==> Building cleaner-ffi for Intel ($TARGET_X86)..."
cargo build --release --target "$TARGET_X86" -p cleaner-ffi

echo "==> Creating Universal static library using lipo..."
mkdir -p "$PROJECT_ROOT/target/universal/release"
lipo -create \
  "$PROJECT_ROOT/target/$TARGET_ARM64/release/libcleaner_ffi.a" \
  "$PROJECT_ROOT/target/$TARGET_X86/release/libcleaner_ffi.a" \
  -output "$PROJECT_ROOT/target/universal/release/libcleaner_ffi.a"

echo "==> Generating UniFFI Swift Bindings..."
cargo run --bin uniffi-bindgen generate \
  --library "$PROJECT_ROOT/target/universal/release/libcleaner_ffi.a" \
  --language swift \
  --out-dir "$PROJECT_ROOT/apps/macos-swiftui/Sources/Generated" || true

echo "==> Building CLI tool universal binary..."
cargo build --release --target "$TARGET_ARM64" -p cleaner-cli
cargo build --release --target "$TARGET_X86" -p cleaner-cli

lipo -create \
  "$PROJECT_ROOT/target/$TARGET_ARM64/release/brush-cleaner" \
  "$PROJECT_ROOT/target/$TARGET_X86/release/brush-cleaner" \
  -output "$OUTPUT_DIR/brush-cleaner"

echo "==> CLI binary created at $OUTPUT_DIR/brush-cleaner"

echo "==> Building macOS SwiftUI application..."
cd "$PROJECT_ROOT/apps/macos-swiftui"
swift build -c release --arch arm64 --arch x86_64 || swift build -c release

echo "=========================================================="
echo " Build Completed Successfully!"
echo " Artifacts in: $OUTPUT_DIR"
echo "=========================================================="
