DIVEKIT_CHECKOUT=$(find ~/Library/Developer/Xcode/DerivedData \
  -type d \
  -path '*/DiveLog-*/SourcePackages/checkouts/DiveKit' \
  -print -quit)

swift run --package-path "$DIVEKIT_CHECKOUT" catalog-sync \
  --target DiveLog/Localizable.xcstrings \
  --dry-run
