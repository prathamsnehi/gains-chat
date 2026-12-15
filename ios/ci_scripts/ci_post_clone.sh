#!/bin/sh
set -eu
[ "${CI_XCODE_SCHEME:-}" = GainsChatBeta ] || exit 0
cd "$CI_PRIMARY_REPOSITORY_PATH"
[ "$CI_TAG" = "testflight-$CI_COMMIT" ] || { echo "Beta requires an exact release tag"; exit 1; }
umask 077
printf '%s' "${BETA_FIREBASE_PLIST_BASE64:?Set the Xcode Cloud beta plist secret}" |
    base64 -D > ios/GainsChat/GoogleService-Info-Beta.plist
