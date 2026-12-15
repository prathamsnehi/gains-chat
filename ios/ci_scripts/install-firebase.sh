#!/bin/sh
set -eu
src="$SRCROOT/GainsChat/GoogleService-Info.plist"
dest="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/GoogleService-Info.plist"
if [ "$CONFIGURATION" = Beta ]; then
    src="$SRCROOT/GainsChat/GoogleService-Info-Beta.plist"
    [ -s "$src" ] || { echo "error: Missing beta Firebase plist. See docs/release.md"; exit 1; }
    value() { plutil -extract "$1" raw -expect string "$src" 2>/dev/null || return 1; }
    if [ "$CHAT_PROJECT" != gains-chat-beta ] || [ "$(value PROJECT_ID)" != "$CHAT_PROJECT" ] ||
       [ "$(value BUNDLE_ID)" != "$PRODUCT_BUNDLE_IDENTIFIER" ] ||
       [ "$(value GOOGLE_APP_ID)" != "1:27482538556:ios:babb594d8ccf4ec2c17939" ] ||
       ! value API_KEY >/dev/null || [ -z "$(value API_KEY)" ]; then
        echo "error: Incorrect beta Firebase configuration"
        exit 1
    fi
fi
if [ -f "$src" ]; then
    /usr/bin/install -m 644 "$src" "$dest"
elif [ -f "$dest" ]; then
    /bin/rm "$dest"
fi
