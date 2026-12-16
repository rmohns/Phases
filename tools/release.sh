#!/bin/zsh
# Builds a notarized, stapled copy of Phases for a GitHub release.
#
#   tools/release.sh
#
# Steps: build Release with Bitrig, sign it again with Developer ID
# (keeping the entitlements and Hardened Runtime `[D-hardened-runtime]`),
# send it to Apple's notary service and wait, staple the ticket, check
# it with Gatekeeper, and zip it for upload. Publishing the release on
# GitHub is left to a person: it's public.
#
# Needs, once per Mac:
#   - a "Developer ID Application" certificate for team Y382W2CA47 in the
#     login keychain (Xcode › Settings › Accounts › Manage Certificates…);
#   - notarytool credentials saved as the keychain profile below:
#       xcrun notarytool store-credentials phases-notary \
#         --apple-id <Apple ID> --team-id Y382W2CA47
#
# Settings, from the environment:
#   NOTARY_PROFILE  keychain profile name (default: phases-notary)
#   SIGN_IDENTITY   signing identity (default: the keychain's one
#                   "Developer ID Application: … (Y382W2CA47)")
#   OUT_DIR         where the release goes (default: build/release/<version>,
#                   which .gitignore leaves out)
#
# Where it builds: with `bitrig` when it's on the PATH (in Bitrig's own
# shell, where builds should go through Bitrig); otherwise, as in
# Terminal, with xcodebuild into build/xcodebuild. `bitrig` refuses to run
# outside sessions Bitrig starts ("bitrig only works in agent sessions
# that Bitrig starts", 2026-12-16), so Terminal can't use it. The
# xcodebuild build is arm64 only, as Bitrig's is (Apple silicon only),
# and unsigned: step 2 signs it.

set -euo pipefail

TEAM_ID=Y382W2CA47
NOTARY_PROFILE=${NOTARY_PROFILE:-phases-notary}
ENTITLEMENTS=App/Phases.entitlements

cd "${0:A:h}/.."

step() { print -P "\n%B==> $*%b" }
fail() { print -u2 "error: $*"; exit 1 }

# Version and build number, as the Release configuration sets them.
setting() {
  xcrun xcodeproj setting get "$1" --project Phases.xcodeproj --target Phases \
    | sed -n "s/^  Release: '\(.*\)'$/\1/p"
}
VERSION=$(setting MARKETING_VERSION)
BUILD=$(setting CURRENT_PROJECT_VERSION)
[[ -n $VERSION && -n $BUILD ]] || fail "couldn't read the version from Phases.xcodeproj"
OUT_DIR=${OUT_DIR:-build/release/$VERSION}
ZIP_NAME="Phases-$VERSION.zip"

if [[ -z ${SIGN_IDENTITY:-} ]]; then
  SIGN_IDENTITY=$(security find-identity -v -p codesigning \
    | sed -n "s/.*\"\(Developer ID Application: .* ($TEAM_ID)\)\"/\1/p" | head -1)
  [[ -n $SIGN_IDENTITY ]] || fail "no Developer ID Application certificate for team $TEAM_ID in the keychain"
fi

if command -v bitrig >/dev/null; then BUILDER=bitrig; else BUILDER=xcodebuild; fi

print "Phases $VERSION ($BUILD)"
print "Building with: $BUILDER"
print "Signing as: $SIGN_IDENTITY"
print "Notary profile: $NOTARY_PROFILE"
print "Output: $OUT_DIR"

# 1. Build Release.
step "Building Release with $BUILDER"
if [[ $BUILDER == bitrig ]]; then
  RESULT=$(bitrig build -destination generic/platform=macOS -scheme Phases -configuration Release)
  [[ $(print -r -- $RESULT | plutil -extract result raw -) == success ]] \
    || { print -r -- $RESULT; fail "the build failed"; }
  BUILT_APP=$(print -r -- $RESULT | plutil -extract builds.0.apps.0 raw -)
else
  DERIVED=build/xcodebuild
  xcodebuild -project Phases.xcodeproj -scheme Phases -configuration Release \
    -destination generic/platform=macOS -derivedDataPath "$DERIVED" \
    ARCHS=arm64 CODE_SIGNING_ALLOWED=NO -quiet build \
    || fail "the build failed"
  BUILT_APP="$DERIVED/Build/Products/Release/Phases.app"
fi
BUILT_VERSION=$(plutil -extract CFBundleVersion raw "$BUILT_APP/Contents/Info.plist")
[[ $BUILT_VERSION == $BUILD ]] || fail "built build $BUILT_VERSION, expected $BUILD"

# Work on a copy, so the build stays as it was made.
# Clear only what this script makes: the folder can hold other files, such
# as the release notes (until 2026-12-16 this removed the whole folder).
mkdir -p "$OUT_DIR"
rm -rf "$OUT_DIR/Phases.app" "$OUT_DIR/Phases-submit.zip" "$OUT_DIR/$ZIP_NAME" \
  "$OUT_DIR/notarytool-submit.plist" "$OUT_DIR/notary-log.json"
APP="$OUT_DIR/Phases.app"
ditto "$BUILT_APP" "$APP"
# Builds update the bundle's contents in place, so the Phases.app folder
# keeps the date it was first made (2026-11-22), which Finder and the zip
# show. Date it now. The signature covers the contents, not this date.
touch "$APP"

# 2. Sign again with Developer ID. Phases has no nested code (frameworks,
# helpers, extensions); if it ever gets some, it has to be signed first.
step "Signing with Developer ID"
NESTED=$(find "$APP/Contents" -depth 2 \( -name Frameworks -o -name PlugIns -o -name XPCServices -o -name Helpers -o -name Library \) -print)
[[ -z $NESTED ]] || fail "the app now holds nested code; sign it inside-out first: $NESTED"
codesign --force --timestamp --options runtime \
  --entitlements "$ENTITLEMENTS" --sign "$SIGN_IDENTITY" "$APP"
codesign --verify --strict --verbose=2 "$APP"
# (Read into variables: grep -q stops early, which pipefail counts as failure.)
SIGNATURE=$(codesign -dv "$APP" 2>&1)
[[ $SIGNATURE == *'flags=0x10000(runtime)'* ]] || fail "the Hardened Runtime flag is missing"
SIGNED_ENTITLEMENTS=$(codesign -d --entitlements - --xml "$APP" 2>/dev/null)
if [[ $SIGNED_ENTITLEMENTS == *get-task-allow* ]]; then
  fail "the signature still has get-task-allow, which notarization rejects"
fi

# 3. Zip and send to the notary service, waiting for the verdict.
step "Notarizing (usually a few minutes)"
SUBMIT_ZIP="$OUT_DIR/Phases-submit.zip"
ditto -c -k --keepParent "$APP" "$SUBMIT_ZIP"
SUBMIT_LOG="$OUT_DIR/notarytool-submit.plist"
xcrun notarytool submit "$SUBMIT_ZIP" --keychain-profile "$NOTARY_PROFILE" \
  --wait --output-format plist > "$SUBMIT_LOG" || true
STATUS=$(plutil -extract status raw "$SUBMIT_LOG" 2>/dev/null || print unknown)
SUBMISSION_ID=$(plutil -extract id raw "$SUBMIT_LOG" 2>/dev/null || print "")
print "Submission $SUBMISSION_ID: $STATUS"
if [[ -n $SUBMISSION_ID ]]; then
  xcrun notarytool log "$SUBMISSION_ID" --keychain-profile "$NOTARY_PROFILE" \
    "$OUT_DIR/notary-log.json" >/dev/null || true
fi
[[ $STATUS == Accepted ]] || { cat "$SUBMIT_LOG"; fail "notarization didn't pass; see $OUT_DIR/notary-log.json"; }
rm "$SUBMIT_ZIP"

# 4. Staple the ticket, check with Gatekeeper, and zip for upload.
step "Stapling and checking"
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
ASSESSMENT=$(spctl --assess --type execute -vv "$APP" 2>&1)
print -r -- $ASSESSMENT
[[ $ASSESSMENT == *'source=Notarized Developer ID'* ]] || fail "Gatekeeper doesn't see it as notarized"
ditto -c -k --keepParent "$APP" "$OUT_DIR/$ZIP_NAME"

step "Done"
print "App: $APP"
print "Upload: $OUT_DIR/$ZIP_NAME"
print "SHA-256: $(shasum -a 256 "$OUT_DIR/$ZIP_NAME" | cut -d' ' -f1)"
print "\nTo publish (public), on github (github.com/rmohns/Phases):"
print "  gh release create v$VERSION '$OUT_DIR/$ZIP_NAME' --repo rmohns/Phases --title 'Phases $VERSION'"
