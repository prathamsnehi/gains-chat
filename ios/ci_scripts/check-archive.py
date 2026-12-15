import plistlib
import sys
from pathlib import Path

app = Path(sys.argv[1])
info = plistlib.loads((app / "Info.plist").read_bytes())
firebase = plistlib.loads((app / "GoogleService-Info.plist").read_bytes())
expected = {
    "CFBundleIdentifier": "com.blackmaskexe.gainschat",
    "ChatEndpoint": "https://us-central1-gains-chat-beta.cloudfunctions.net/chat",
    "MinimumOSVersion": "16.4",
}
for key, value in expected.items():
    if info.get(key) != value:
        sys.exit(f"Incorrect beta archive {key}")
if firebase.get("PROJECT_ID") != "gains-chat-beta" or firebase.get("BUNDLE_ID") != info["CFBundleIdentifier"]:
    sys.exit("Incorrect beta Firebase plist")
if info["CFBundleIcons"]["CFBundlePrimaryIcon"]["CFBundleIconName"] != "AppIcon":
    sys.exit("Missing application icon")
if sum(f.stat().st_size for f in app.rglob("*") if f.is_file()) >= 200_000_000:
    sys.exit("Beta app exceeds 200 MB")
print(f"Validated Gains Chat {info['CFBundleShortVersionString']} ({info['CFBundleVersion']})")
