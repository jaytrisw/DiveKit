#!/bin/bash
# Compiles and runs every code snapshot in the DocC tutorials.
#
# Usage: Scripts/check-tutorials.sh
#
# DocC shows the Swift files in the catalog's Resources folder as text, so
# neither `swift build` nor the documentation build notices when one stops
# compiling. This builds each file as its own executable in a generated
# package, with warnings as errors so deprecated APIs fail too, then runs it to
# catch snapshots that compile but throw.
set -euo pipefail

cd "$(dirname "$0")/.."

ROOT="$PWD"
SNAPSHOT_DIR="Sources/DiveKit/DiveKit.docc/Resources"
WORK_DIR=".build/tutorials"

shopt -s nullglob
snapshots=("$SNAPSHOT_DIR"/*.swift)
if [[ ${#snapshots[@]} -eq 0 ]]; then
  echo "No tutorial snapshots found in $SNAPSHOT_DIR." >&2
  exit 1
fi

# Keep the build folder so repeated runs are incremental.
rm -rf "$WORK_DIR/Sources"
mkdir -p "$WORK_DIR/Sources"

names=()
for snapshot in "${snapshots[@]}"; do
  name="$(basename "$snapshot" .swift)"
  names+=("$name")
  mkdir "$WORK_DIR/Sources/$name"
  cp -p "$snapshot" "$WORK_DIR/Sources/$name/main.swift"
done

cat > "$WORK_DIR/Package.swift" <<MANIFEST
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Tutorials",
    platforms: [.macOS(.v13)],
    dependencies: [.package(name: "DiveKit", path: "$ROOT")],
    targets: [
$(printf '        "%s",\n' "${names[@]}")
    ].map { name in
        .executableTarget(
            name: name,
            dependencies: [.product(name: "DiveKit", package: "DiveKit")],
            swiftSettings: [.treatAllWarnings(as: .error)])
    })
MANIFEST

swift build --package-path "$WORK_DIR"
BIN_DIR="$(swift build --package-path "$WORK_DIR" --show-bin-path)"

failures=0
for name in "${names[@]}"; do
  if ! output="$("$BIN_DIR/$name" 2>&1)"; then
    echo "error: $SNAPSHOT_DIR/$name.swift failed to run:" >&2
    echo "$output" >&2
    failures=$((failures + 1))
  fi
done

if [[ $failures -gt 0 ]]; then
  echo "$failures of ${#names[@]} tutorial snapshots failed." >&2
  exit 1
fi
echo "All ${#names[@]} tutorial snapshots compile and run."
