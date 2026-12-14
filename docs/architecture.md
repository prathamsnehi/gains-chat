# Architecture

The iPhone owns workout records. `ios/GainsChat` stores exercises and lifts in Core Data and mirrors them with `NSPersistentCloudKitContainer` to the private database `iCloud.com.blackmaskexe.gainschat`. Chat lines live in a second, local store so sending a message does not wait on iCloud.

The app opens to Chat. The top-left navigation button opens a sidebar with Chat, Log, Progress, and Settings. Log contains exercise history and bodyweight. Progress shows estimated one-rep max (1RM) trends for recorded lifts. Settings contains the weight unit, the 1RM formula, iCloud status, the exercise library, and delete-all.

Chat keeps a logged set in the transcript with its load, estimated 1RM, and change from the previous top set, along with Edit and Undo. While the agent works, the send button becomes Stop. Follow-up choices are rows. Chat sends recent messages and relevant workout references through Firebase to TokenRouter and its model provider. When a prior set exists, automatic summaries use measurements from up to five sets of that exercise.

The exercise log groups sets by month. Tap a set to edit it or use Edit to delete sets. The question field opens Chat with the exercise name included. View Progress opens the corresponding chart in the Progress stack, leaving the log in place.

Workout dates follow the device’s local calendar. Charts space entries evenly in chronological order. When a day has multiple entries, #1 identifies the earliest set for that exercise or the earliest bodyweight reading. History lists the newest first and uses the same numbers. Moving an entry to another day places it last on that day. The existing date fields retain their internal ordering for stored records.

Progress groups top sets by exercise and orders exercises by most recent performance. Each preview uses the last five logged top sets for that exercise, with one evenly spaced point per session that has an estimate. The detail chart has a separate date range, initially three months. Both use the same estimate calculation, display unit, and bodyweight snapshots as the log. The chart shows individual estimates, the average, and the change from the first estimate in the range. Drag over the chart or adjust it with VoiceOver to inspect a point.

Bodyweight is a page of readings, reached from Log and from Settings. Each save keeps the current value and appends a sample. Factored lifts still snapshot the current value into the set.

The agent interprets the latest request and selects a tool. The Firebase function streams provider responses. The phone validates tool calls against local data, saves new sets immediately, and asks for confirmation on corrections, deletions, bodyweight readings and Undo. See [Logging and questions](ai.md) for the protocol and recovery rules.

```text
composer → Firebase chat → TokenRouter Responses → iOS lookup or proposed change
  proposed change → user confirmation → local save
```

The Firebase project is `gains-chat`. `functions/` is the `chat` function. `hosting/` is the public website, which is not in this repo yet. `firebase.json` points `functions.source` at `functions` and `hosting.public` at `hosting/public`. The privacy policy is the static file `hosting/public/privacy-policy.html`, served at `/privacy-policy`.
