#!/bin/bash
# Builds DiveKit's combined DocC archive, the same way the documentation
# workflow does.
#
# Usage: Scripts/build-documentation.sh [--version VERSION]
#                                       [--hosting-base-path PATH]
#                                       [--output-path DIR]
#
# The output directory is deleted and replaced, so don't point --output-path at
# a directory that holds anything else.
#
# The version defaults to version.json and the output to .build/docc. Without
# a hosting base path, preview the result with
# `python3 -m http.server --directory .build/docc` and open
# http://localhost:8000/documentation/divekit.
#
# Xcode's Build Documentation builds each module on its own, so it can't
# resolve the catalog's links into DiveKitCore, DiveKitLocalization, or SPI
# symbols. Use this script to check the documentation instead.
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION=""
HOSTING_BASE_PATH=""
OUTPUT_DIR=".build/docc"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="$2"; shift 2 ;;
    --hosting-base-path) HOSTING_BASE_PATH="$2"; shift 2 ;;
    --output-path) OUTPUT_DIR="$2"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 64 ;;
  esac
done

if [[ -z "$VERSION" ]]; then
  VERSION="$(jq -re '.version | select(type == "string" and length > 0)' version.json)"
fi

WORK_DIR=".build/docc-work"
rm -rf "$OUTPUT_DIR" "$WORK_DIR"

# swift-docc-plugin can't include SPI symbols, so build the symbol graphs
# directly. SPI symbols are published so the experimental APIs are documented;
# DocC badges them as SPI. The default build system ignores
# --include-spi-symbols, so this uses the native one.
set +e
swift package \
  --scratch-path "$WORK_DIR/build" \
  --build-system native \
  dump-symbol-graph \
  --include-spi-symbols \
  --emit-extension-block-symbols
DUMP_SYMBOL_GRAPH_STATUS=$?
set -e

SYMBOL_GRAPH_DIR="$(find "$WORK_DIR/build" -type d -name symbolgraph -print -quit)"

# The dump also tries the test module and fails on it, so check for the graphs
# this build needs rather than the exit status.
for module in DiveKit DiveKitCore DiveKitLocalization DiveKitMocks; do
  if [[ ! -f "$SYMBOL_GRAPH_DIR/$module.symbols.json" ]]; then
    echo "Missing $module symbol graph; dump-symbol-graph exited with status ${DUMP_SYMBOL_GRAPH_STATUS}." >&2
    exit 1
  fi
done

hosting_arguments=()
if [[ -n "$HOSTING_BASE_PATH" ]]; then
  hosting_arguments=(--hosting-base-path "$HOSTING_BASE_PATH")
fi

# Build each module separately, linking each to the archives of the modules it
# depends on, then merge them. A single build fed every module's symbol graphs
# drops the DocC catalog's articles.
convert() {
  local module="$1"
  shift
  mkdir -p "$WORK_DIR/graphs/$module"
  cp "$SYMBOL_GRAPH_DIR/$module".symbols.json "$SYMBOL_GRAPH_DIR/$module"@*.symbols.json "$WORK_DIR/graphs/$module/"
  xcrun docc convert "$@" \
    --additional-symbol-graph-dir "$WORK_DIR/graphs/$module" \
    --fallback-display-name "$module" \
    --fallback-bundle-identifier "$module" \
    --fallback-bundle-version "$VERSION" \
    --enable-experimental-external-link-support \
    --transform-for-static-hosting \
    ${hosting_arguments[@]+"${hosting_arguments[@]}"} \
    --output-path "$WORK_DIR/$module.doccarchive"
}

shopt -s nullglob
convert DiveKitCore
convert DiveKitLocalization \
  --dependency "$WORK_DIR/DiveKitCore.doccarchive"
convert DiveKit Sources/DiveKit/DiveKit.docc \
  --dependency "$WORK_DIR/DiveKitCore.doccarchive" \
  --dependency "$WORK_DIR/DiveKitLocalization.doccarchive"
convert DiveKitMocks Sources/DiveKitMocks/DiveKitMocks.docc \
  --dependency "$WORK_DIR/DiveKit.doccarchive" \
  --dependency "$WORK_DIR/DiveKitCore.doccarchive"

xcrun docc merge \
  "$WORK_DIR/DiveKit.doccarchive" \
  "$WORK_DIR/DiveKitCore.doccarchive" \
  "$WORK_DIR/DiveKitLocalization.doccarchive" \
  "$WORK_DIR/DiveKitMocks.doccarchive" \
  --synthesized-landing-page-name DiveKit \
  --synthesized-landing-page-kind Package \
  --output-path "$OUTPUT_DIR"
