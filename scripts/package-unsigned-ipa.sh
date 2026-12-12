#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 <app_path> <output_ipa_path> [expected_min_ios=15.0] [enable_file_sharing=true]" >&2
  exit 1
}

if [[ $# -lt 2 || $# -gt 4 ]]; then
  usage
fi

APP_PATH="${1%/}"
OUT_IPA="$2"
EXPECTED_MIN_IOS="${3:-15.0}"
ENABLE_FILE_SHARING="${4:-true}"

if [[ ! -d "$APP_PATH" ]]; then
  echo "ERROR: .app bundle not found at: $APP_PATH" >&2
  exit 1
fi

INFO_PLIST="$APP_PATH/Info.plist"
if [[ ! -f "$INFO_PLIST" ]]; then
  echo "ERROR: Info.plist not found at: $INFO_PLIST" >&2
  exit 1
fi

EXEC_NAME="$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$INFO_PLIST")"
if [[ -z "$EXEC_NAME" ]]; then
  echo "ERROR: CFBundleExecutable is empty in $INFO_PLIST" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

PAYLOAD_DIR="$WORK_DIR/Payload"
mkdir -p "$PAYLOAD_DIR"

APP_BASENAME="$(basename "$APP_PATH")"
cp -R "$APP_PATH" "$PAYLOAD_DIR/$APP_BASENAME"
STAGED_APP="$PAYLOAD_DIR/$APP_BASENAME"
STAGED_PLIST="$STAGED_APP/Info.plist"
STAGED_BIN="$STAGED_APP/$EXEC_NAME"

if [[ ! -f "$STAGED_BIN" ]]; then
  echo "ERROR: Main executable not found at: $STAGED_BIN" >&2
  exit 1
fi

if [[ "$ENABLE_FILE_SHARING" == "true" ]]; then
  /usr/libexec/PlistBuddy -c "Set :UIFileSharingEnabled true" "$STAGED_PLIST" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :UIFileSharingEnabled bool true" "$STAGED_PLIST"
  /usr/libexec/PlistBuddy -c "Set :LSSupportsOpeningDocumentsInPlace true" "$STAGED_PLIST" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :LSSupportsOpeningDocumentsInPlace bool true" "$STAGED_PLIST"
fi

/usr/libexec/PlistBuddy -c "Delete :UISupportedDevices" "$STAGED_PLIST" 2>/dev/null || true

# Strip any existing signatures and provisioning profiles so lcsign can sign cleanly.
find "$STAGED_APP" -name "_CodeSignature" -type d -exec rm -rf {} +
find "$STAGED_APP" -name "embedded.mobileprovision" -type f -delete

MIN_OS="$(/usr/libexec/PlistBuddy -c "Print :MinimumOSVersion" "$STAGED_PLIST" 2>/dev/null || echo "unset")"
echo "=== Unsigned IPA Verification ==="
echo "Bundle:            $APP_BASENAME"
echo "Executable:        $EXEC_NAME"
echo "Expected Min iOS:  $EXPECTED_MIN_IOS"
echo "MinimumOSVersion:  $MIN_OS"
echo "File Sharing:      $ENABLE_FILE_SHARING"

LIPO_OUT="$(lipo -info "$STAGED_BIN")"
echo "Architectures:     $LIPO_OUT"
if ! echo "$LIPO_OUT" | grep -qw "arm64"; then
  echo "ERROR: arm64 slice is missing in $STAGED_BIN" >&2
  exit 1
fi

echo "Mach-O deployment info:"
otool -l "$STAGED_BIN" | grep -A 4 -E "LC_BUILD_VERSION|LC_VERSION_MIN_IPHONEOS" || true

OUT_DIR="$(dirname "$OUT_IPA")"
mkdir -p "$OUT_DIR"
OUT_IPA_ABS="$(cd "$OUT_DIR" && pwd)/$(basename "$OUT_IPA")"
rm -f "$OUT_IPA_ABS"

(
  cd "$WORK_DIR"
  zip -qry -9 "$OUT_IPA_ABS" Payload
)

echo "Packaged unsigned IPA: $OUT_IPA_ABS"
ls -lh "$OUT_IPA_ABS"
