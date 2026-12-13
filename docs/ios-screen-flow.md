# iOS screen map

Gains Chat opens on Chat. The sidebar switches between four sections that stay mounted. Log, Progress, and Settings each keep their own navigation stack.

Solid arrows are pushes, sheets, and the sidebar switch. Dotted arrows show shortcuts between sections.

```mermaid
flowchart TD
  app["GainsChatApp"] --> sidebar["Sidebar"]
  sidebar --> chat["Chat"]
  sidebar --> log["Log"]
  sidebar --> progress["Progress"]
  sidebar --> settings["Settings"]
  chat --> edit["Edit set"]
  log --> bodyweight["Bodyweight"]
  log --> exercise["Exercise"]
  exercise --> edit
  progress --> graph["Exercise progress"]
  exercise -.->|"View Progress"| graph
  settings --> bodyweight
  settings --> library["Exercises"]
  settings --> delete["Delete all"]
  log -.->|"empty library"| chat
  exercise -.->|"ask about this lift"| chat
```

## Screens

**GainsChatApp** is the launch scene, in `ios/GainsChat/App/GainsChatApp.swift`. The window hosts `RootNavigationView`. A debug launch that passes `--workout-ui-test` builds `TrainingStore` on a temporary directory and a separate UserDefaults suite.

**Sidebar** is the shell, in `ios/GainsChat/App/RootNavigationView.swift`. The toolbar button on every section opens it. Chat, Log, Progress, and Settings stay mounted, so each navigation stack keeps its place. The sidebar slides over the leading edge. A leading-edge drag opens it on Chat, and while it is already open. Log, Progress, and Settings keep the system back gesture. Choosing a section, or tapping the dimmed foreground, closes it.

**Chat** is where the app opens, in `ios/GainsChat/Chat/ChatView.swift`. The transcript has a composer: type, dictate, add an exercise, or send. While a question is in flight the send button becomes Stop. Adding an exercise drops an inline form into the transcript. A saved set stays there as a record card with Edit and Undo. Edit opens the Edit set sheet. A question can embed history, a chart, follow-up choices, or Retry in the same transcript. Questions start streaming automatically when sent. Errors use an alert.

**Log** is the exercise index, in `ios/GainsChat/Logs/LogsView.swift`. Search, and sort by Recent, Name, or Biggest move. Recent also shows a Suggested group. The Bodyweight row pushes Bodyweight. Each exercise row pushes Exercise. An empty library offers Open Chat, which switches the section.

**Progress** opens `ios/GainsChat/Progress/ProgressOverview.swift`. Search by name or alias. Cards use each exercise’s last five sessions and appear in most-recent-first order. Each shows the latest estimated 1RM. With at least two estimates, the card also shows a trend line and the change from the first estimate shown. Tap a card to inspect the full graph and select a date range. The range defaults to three months and only affects the full graph.

**Settings** is in `ios/GainsChat/Settings/SettingsView.swift`. It shows the weight unit, estimated 1RM formula, and iCloud sync status. Bodyweight pushes the same Bodyweight screen Log uses, on this stack. The Exercises row shows the exercise count and opens the exercise library. Delete All Data opens the confirmation dialog.

**Exercises** opens from Settings in `ios/GainsChat/Settings/ExerciseSettingsView.swift`. Choose which lifts include bodyweight or use Edit to remove an exercise and its logged sets.

**Bodyweight** is pushed from Log and from Settings, in `ios/GainsChat/Logs/BodyweightLogView.swift`. Each stack has its own copy. Latest reading, a chart once two samples exist, a range picker, the readings list, and a decimal field that saves a new reading. Factored lifts snapshot the current value into the set.

**Exercise** is pushed from an exercise row on Log, in `ios/GainsChat/Logs/ExerciseLogView.swift`. The route value is `ExerciseRoute`. Sets are grouped by month. View Progress opens the chart for the same exercise in the Progress stack. Returning to Log restores the exercise page. Edit toggles deletion. Tapping a set opens the Edit set sheet. The bottom field asks about this lift and switches to Chat with the exercise name already in the question. Opening the page marks the exercise viewed, which feeds Log’s Suggested group.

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
| Compare exercise trends | Progress | `ios/GainsChat/Progress/ProgressOverview.swift` lists exercises with recorded sets. |
| Progress for one lift | Exercise progress | Open `ExerciseChartCard` from a Progress card or View Progress in the exercise log. |
| Track bodyweight | Bodyweight | `ios/GainsChat/Logs/BodyweightLogView.swift`. Readings, the change chart, and the entry field. Log and Settings only push this screen. |
| Ask about training | Chat | `ios/GainsChat/Chat/ChatView.swift`. A question about one lift starts in the field on `ExerciseLogView.swift` and opens Chat with the name already filled in. History, a chart, and follow-up choices render inside `ChatMessageRow.swift`. |
| Add an exercise | Chat | `ComposerBar.swift` starts it. The name and bodyweight toggle are an inline form in `ChatMessageRow.swift`, not a separate screen. |

A log is parsed and saved on the phone, then shown as a record card. A question stays in the same transcript. Neither one pushes a new screen. The exercise question field switches to Chat. View Progress selects Progress and opens the chart without changing the Log stack.
