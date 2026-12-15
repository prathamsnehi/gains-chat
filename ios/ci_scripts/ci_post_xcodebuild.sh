#!/bin/sh
set -eu
[ "${CI_XCODE_SCHEME:-}" = GainsChatBeta ] && [ "$CI_XCODEBUILD_ACTION" = archive ] || exit 0
[ "$CI_XCODEBUILD_EXIT_CODE" = 0 ] || exit 1
app="$CI_ARCHIVE_PATH/Products/Applications/GainsChat.app"
cd "$CI_PRIMARY_REPOSITORY_PATH"
python3 ios/ci_scripts/check-archive.py "$app"
# Xcode Cloud collects tester notes beside the project after archiving.
mkdir -p ios/TestFlight
if [ ! -s ios/TestFlight/WhatToTest.en-US.txt ]; then
    git log -1 --format='%s%n%n%h' > ios/TestFlight/WhatToTest.en-US.txt
fi
