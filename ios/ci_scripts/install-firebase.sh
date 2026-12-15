#!/bin/sh
set -eu
dest="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/GoogleService-Info.plist"
case "$CONFIGURATION" in
    Beta|Debug)
        src="$SRCROOT/GainsChat/GoogleService-Info-Beta.plist"
        project=gains-chat-beta
        app=1:27482538556:ios:babb594d8ccf4ec2c17939 ;;
    Release)
        src="$SRCROOT/GainsChat/GoogleService-Info.plist"
        project=gains-chat
        app=1:386183518119:ios:dcc9c8167e97f9cd480882 ;;
    *) echo "error: Unknown Firebase configuration"; exit 1 ;;
esac
[ "$CHAT_PROJECT" = "$project" ] || { echo "error: Incorrect chat endpoint"; exit 1; }
if [ "$CONFIGURATION" = Debug ] && [ ! -s "$src" ]; then
    # Clean CI checkouts can run the offline test clients without Firebase.
    if [ -f "$dest" ]; then /bin/rm "$dest"; fi
    exit 0
fi
value() { plutil -extract "$1" raw -expect string "$src" 2>/dev/null || return 1; }
if [ ! -s "$src" ] || [ "$(value PROJECT_ID)" != "$project" ] ||
   [ "$(value BUNDLE_ID)" != "$PRODUCT_BUNDLE_IDENTIFIER" ] ||
   [ "$(value GOOGLE_APP_ID)" != "$app" ] ||
   ! value API_KEY >/dev/null || [ -z "$(value API_KEY)" ]; then
    echo "error: Missing or incorrect Firebase configuration for $CONFIGURATION"
    exit 1
fi
/usr/bin/install -m 644 "$src" "$dest"
