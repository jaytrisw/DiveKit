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
# but not run. JSON files are excerpts of a string catalog, so their keys must
# exist in DiveKit's.
set -euo pipefail

cd "$(dirname "$0")/.."

ROOT="$PWD"
SNAPSHOT_DIR="Sources/DiveKit/DiveKit.docc/Resources"
CATALOG="Sources/DiveKitLocalization/Resources/Localizable.xcstrings"
WORK_DIR=".build/tutorials"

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
rm -rf "$WORK_DIR/Sources"
mkdir -p "$WORK_DIR/Sources"

names=()
apps=0
for snapshot in "${snapshots[@]}"; do
  name="$(basename "$snapshot" .swift)"
  names+=("$name")
  mkdir "$WORK_DIR/Sources/$name"
  if grep -q '^@main' "$snapshot"; then
    cp -p "$snapshot" "$WORK_DIR/Sources/$name/App.swift"
    apps=$((apps + 1))
  else
    cp -p "$snapshot" "$WORK_DIR/Sources/$name/main.swift"
  fi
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
echo "Built ${#names[@]} tutorial snapshots, ran $((${#names[@]} - apps)), and checked ${#excerpts[@]} catalog excerpts."
