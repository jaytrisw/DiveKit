#!/bin/bash
# Checks the Swift and JSON snapshots in the DocC tutorials. It doesn't check
# the shell snapshots, or what the Swift ones print.
#
# Usage: Scripts/check-tutorials.sh
#
# DocC shows the files in the catalog's Resources folder as text, so neither
# `swift build` nor the documentation build notices when one stops working.
# This builds each Swift file as its own executable in a generated package,
# with warnings as errors so deprecated APIs fail too, then runs it to catch
# snapshots that compile but throw. Apps, which have an `@main` type, are built
# but not run. Snapshots that import Testing are built and run as tests, and
# package manifests are only evaluated. JSON files are excerpts of a string
# catalog, so their keys must exist in DiveKit's.
set -euo pipefail

cd "$(dirname "$0")/.."

ROOT="$PWD"
SNAPSHOT_DIR="Sources/DiveKit/DiveKit.docc/Resources"
CATALOG="Sources/DiveKitLocalization/Resources/Localizable.xcstrings"
WORK_DIR=".build/tutorials"

# The finished app code that the test snapshots import as DiveApp.
APP_SNAPSHOTS=(mocks-01-03 mocks-06-01)

shopt -s nullglob
snapshots=("$SNAPSHOT_DIR"/*.swift)
if [[ ${#snapshots[@]} -eq 0 ]]; then
  echo "No tutorial snapshots found in $SNAPSHOT_DIR." >&2
  exit 1
fi

failures=0
excerpts=("$SNAPSHOT_DIR"/*.json)
for excerpt in ${excerpts[@]+"${excerpts[@]}"}; do
  unknown="$(jq -r --slurpfile catalog "$CATALOG" \
    '(.strings | keys) - ($catalog[0].strings | keys) | join(", ")' "$excerpt")"
  if [[ -n "$unknown" ]]; then
    echo "error: $excerpt has keys that DiveKit's catalog doesn't: $unknown" >&2
    failures=$((failures + 1))
  fi
done

# Keep the build folder so repeated runs are incremental.
rm -rf "$WORK_DIR/Sources" "$WORK_DIR/Tests" "$WORK_DIR/Manifests"
mkdir -p "$WORK_DIR/Sources/DiveApp" "$WORK_DIR/Tests" "$WORK_DIR/Manifests"

for name in "${APP_SNAPSHOTS[@]}"; do
  cp -p "$SNAPSHOT_DIR/$name.swift" "$WORK_DIR/Sources/DiveApp/"
done

names=()
tests=()
apps=0
manifests=0
for snapshot in "${snapshots[@]}"; do
  name="$(basename "$snapshot" .swift)"
  if grep -q '^// swift-tools-version' "$snapshot"; then
    mkdir "$WORK_DIR/Manifests/$name"
    cp -p "$snapshot" "$WORK_DIR/Manifests/$name/Package.swift"
    manifests=$((manifests + 1))
    if ! output="$(swift package --package-path "$WORK_DIR/Manifests/$name" dump-package 2>&1)"; then
      echo "error: $snapshot isn't a valid package manifest:" >&2
      echo "$output" >&2
      failures=$((failures + 1))
    fi
  elif grep -q '^import Testing' "$snapshot"; then
    tests+=("$name")
    mkdir "$WORK_DIR/Tests/$name"
    cp -p "$snapshot" "$WORK_DIR/Tests/$name/Tests.swift"
  else
    names+=("$name")
    mkdir "$WORK_DIR/Sources/$name"
    if grep -q '^@main' "$snapshot"; then
      cp -p "$snapshot" "$WORK_DIR/Sources/$name/App.swift"
      apps=$((apps + 1))
    else
      cp -p "$snapshot" "$WORK_DIR/Sources/$name/main.swift"
    fi
  fi
done

cat > "$WORK_DIR/Package.swift" <<MANIFEST
// swift-tools-version: 6.3
import PackageDescription

let executables = [
$(printf '    "%s",\n' "${names[@]}")
]
let tests = [
$(printf '    "%s",\n' "${tests[@]}")
]

let package = Package(
    name: "Tutorials",
    platforms: [.macOS(.v13)],
    dependencies: [.package(name: "DiveKit", path: "$ROOT")],
    targets: [
        .target(
            name: "DiveApp",
            dependencies: [.product(name: "DiveKit", package: "DiveKit")],
            swiftSettings: [.treatAllWarnings(as: .error)])
    ] + executables.map { name in
        .executableTarget(
            name: name,
            dependencies: [.product(name: "DiveKit", package: "DiveKit")],
            swiftSettings: [.treatAllWarnings(as: .error)])
    } + tests.map { name in
        .testTarget(
            name: name,
            dependencies: ["DiveApp", .product(name: "DiveKitMocks", package: "DiveKit")],
            swiftSettings: [.treatAllWarnings(as: .error)])
    })
MANIFEST

swift build --package-path "$WORK_DIR" --build-tests
BIN_DIR="$(swift build --package-path "$WORK_DIR" --show-bin-path)"

if ! output="$(swift test --package-path "$WORK_DIR" --skip-build 2>&1)"; then
  echo "error: The test snapshots in $SNAPSHOT_DIR failed:" >&2
  echo "$output" >&2
  failures=$((failures + 1))
fi

for name in "${names[@]}"; do
  [[ -f "$WORK_DIR/Sources/$name/main.swift" ]] || continue
  if ! output="$("$BIN_DIR/$name" 2>&1)"; then
    echo "error: $SNAPSHOT_DIR/$name.swift failed to run:" >&2
    echo "$output" >&2
    failures=$((failures + 1))
  fi
done

if [[ $failures -gt 0 ]]; then
  echo "$failures tutorial snapshots failed." >&2
  exit 1
fi
echo "Built ${#names[@]} tutorial snapshots and ran $((${#names[@]} - apps)), ran ${#tests[@]} as tests, and checked $manifests manifests and ${#excerpts[@]} catalog excerpts."
