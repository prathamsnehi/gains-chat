# iOS screen map

Gains Chat opens on Chat. One sidebar switches three sections that stay mounted. Log and Settings are the only places that push another screen.

Solid arrows are pushes, sheets, and the sidebar switch. Dotted arrows switch back to Chat without pushing.

```mermaid
flowchart TD
  app["GainsChatApp"] --> sidebar["Sidebar"]
  sidebar --> chat["Chat"]
  sidebar --> log["Log"]
  sidebar --> settings["Settings"]
  chat --> edit["Edit set"]
  log --> bodyweight["Bodyweight"]
  log --> exercise["Exercise"]
  exercise --> edit
  settings --> bodyweight
  settings --> delete["Delete all"]
  log -.->|"empty library"| chat
  exercise -.->|"ask about this lift"| chat
```

Source: `ios/GainsChat` navigation on `cursor/interface-patterns-8e81`, including the uncommitted sidebar drag. Read December 2026.

## Screens

**GainsChatApp** is the launch scene, in `ios/GainsChat/App/GainsChatApp.swift`. The window hosts `RootNavigationView`. A debug launch that passes `--workout-ui-test` builds `TrainingStore` on a temporary directory and a separate UserDefaults suite.

**Sidebar** is the shell, in `ios/GainsChat/App/RootNavigationView.swift`. The toolbar button on every section opens it. Chat, Log, and Settings stay mounted, so each navigation stack keeps its place. The sidebar slides over the leading edge. A leading-edge drag opens it on Chat, and while it is already open. Log and Settings keep the system back gesture. Choosing a section, or tapping the dimmed foreground, closes it.

**Chat** is where the app opens, in `ios/GainsChat/Chat/ChatView.swift`. The transcript has a composer: type, dictate, add an exercise, or send. While a question is in flight the send button becomes Stop. Adding an exercise drops an inline form into the transcript. A saved set stays there as a record card with Edit and Undo. Edit opens the Edit set sheet. A question can embed history, a chart, follow-up choices, or Retry in the same transcript. Until the online assistant is allowed, the consent notice sits above the composer. Errors use an alert.

**Log** is the exercise index, in `ios/GainsChat/Logs/LogsView.swift`. Search, and sort by Recent, Name, or Biggest move. Recent also shows a Suggested group. The Bodyweight row pushes Bodyweight. Each exercise row pushes Exercise. An empty library offers Open Chat, which switches the section.

**Settings** is in `ios/GainsChat/Settings/SettingsView.swift`. Weight unit, estimated 1RM formula, iCloud sync status, and the online-assistant toggle. Bodyweight pushes the same Bodyweight screen Log uses, on this stack. The exercise list can mark a lift as factored by bodyweight, or delete it. Delete All Data opens the confirmation dialog.

**Bodyweight** is pushed from Log and from Settings, in `ios/GainsChat/Logs/BodyweightLogView.swift`. Each stack has its own copy. Latest reading, a chart once two samples exist, a range picker, the readings list, and a decimal field that saves a new reading. Factored lifts snapshot the current value into the set.

**Exercise** is pushed from an exercise row on Log, in `ios/GainsChat/Logs/ExerciseLogView.swift`. The route value is `ExerciseRoute`. Estimated 1RM chart for the selected range, then a month history of sets. Edit toggles deletion. Tapping a set opens the Edit set sheet. The bottom field asks about this lift and switches to Chat with the exercise name already in the question. Opening the page marks the exercise viewed, which feeds Log’s Suggested group.

**Edit set** is a sheet, in `ios/GainsChat/History/LiftEditorSheet.swift`. It opens from a Chat record card or from a set on Exercise. Weight, reps, unit, date, and the estimated 1RM. Factored lifts also edit the bodyweight snapshot. Save writes through `TrainingStore`.

**Delete all** is a confirmation on Settings, not a route. Delete Everything calls `chat.erase()`, which removes exercises, sets, bodyweight, and chat on this iPhone and in iCloud.

## Features and the screen that does them

Logging a set, reading it back, and asking about it are the product. Preferences, sync status, and delete-all sit on Settings and are not listed here.

| Feature | Screen | File |
| --- | --- | --- |
| Log a set | Chat | `ios/GainsChat/Chat/ChatView.swift`. The field is `ComposerBar.swift`, including dictation. The saved set stays in the transcript as the record card in `ChatMessageRow.swift`. |
| Undo a set | Chat | `ios/GainsChat/Chat/ChatMessageRow.swift`. Undo is on the record card, next to Edit. |
| Edit a set | Edit set | `ios/GainsChat/History/LiftEditorSheet.swift`. Opened from the chat record card and from a row on `ExerciseLogView.swift`. |
| Browse exercises | Log | `ios/GainsChat/Logs/LogsView.swift`. Search, sort, the suggested group, and the latest load on each row. |
| Progress for one lift | Exercise | `ios/GainsChat/Logs/ExerciseLogView.swift`. The estimated-1RM chart is `ExerciseChartCard.swift`. History under it is the set ledger. |
| Track bodyweight | Bodyweight | `ios/GainsChat/Logs/BodyweightLogView.swift`. Readings, the change chart, and the entry field. Log and Settings only push this screen. |
| Ask about training | Chat | `ios/GainsChat/Chat/ChatView.swift`. A question about one lift starts in the field on `ExerciseLogView.swift` and opens Chat with the name already filled in. History, a chart, and follow-up choices render inside `ChatMessageRow.swift`. |
| Add an exercise | Chat | `ComposerBar.swift` starts it. The name and bodyweight toggle are an inline form in `ChatMessageRow.swift`, not a separate screen. |

A log is parsed and saved on the phone, then shown as a record card. A question stays in the same transcript. Neither one pushes a new screen. The exercise ask field is the path that switches sections, and it lands back on Chat.
