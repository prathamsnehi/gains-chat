# Gains Chat

Gains Chat is an iPhone lifting log. Single-set shorthand works offline. The assistant uses TokenRouter through a Firebase function for questions and automatic set summaries. Debug builds do not use App Check.

- `ios/`: the SwiftUI app and the `GainsCore` package. Open `ios/GainsChat.xcodeproj`.
- `functions/`: the `chat` Cloud Function.
- `hosting/`: the public website. The site is not in this repo yet. Hosting currently serves the privacy policy at `hosting/public/privacy-policy.html`.
- `docs/`: architecture, data, the on-device router, development, and release.

For changes, start from `origin/beta` and follow the [beta delivery guide](docs/release.md). The agent handles the beta PR and internal TestFlight delivery. The owner merges promotions into `main` and manages App Store builds manually.

The app is iOS 16.4 or later. There is no exercise catalog. The first time you log `bp 155 5`, the phone creates Barbell Bench Press and remembers `bp`. `incline db bp 55 7 reps` is a separate Incline Dumbbell Bench Press. Pounds are the default.

Workouts sync through the private CloudKit container `iCloud.com.blackmaskexe.gainschat`. The current transcript is stored locally. Online requests include recent conversation and relevant workout data. The bundle identifier is `com.blackmaskexe.gainschat`.
