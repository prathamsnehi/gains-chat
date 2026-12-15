# Local and cloud data

Two Core Data configurations share one container.

- `Cloud` holds `Exercise`, `Lift`, `Athlete`, and `BodyweightSample`, and syncs to `iCloud.com.blackmaskexe.gainschat`.
- `Local` holds `ChatLine` and never syncs.

`Athlete` stores the current bodyweight. `BodyweightSample` stores each saved reading (id, weight, unit, recorded time) so the bodyweight page can chart it. A production CloudKit schema has to include `BodyweightSample` before those rows sync; the phone keeps them either way.

An exercise has a stable id, a canonical name, and aliases such as `bp` or `mid back row`. A lift has a stable id, exercise id, display name, weight, reps, unit, and performed time. Reps can be a half, such as 6.5. Bare weights are pounds. An explicit kilogram stays kilograms. Estimated one-rep max is `weight × (1 + reps / 30)`.

There is no preloaded exercise list. The shorthand parser expands familiar language (`bp`, `close grip bench`, `incline dumbbell press`, `bicep curls`) and then matches the user's own exercises. A name it has never seen, such as `mid back row`, is created from those words. `bp` does not attach to a dumbbell variation, and `close grip bench` does not attach to a plain bench press. Two equally good matches ask once and do not save.

On first launch the app reads an older `GainsLocalStore/Cloud.sqlite` if it is still on the phone. `LegacyImporter` keeps lift, exercise, and alias rows and ignores goals. New writes use the new entities only.

A local save does not prove the CloudKit export finished. Settings shows the iCloud account status on the page.

## Exercise files

Settings → Data exports a JSON file with exercise IDs, names, aliases, bodyweight settings and logged sets. Each set keeps its original unit, timestamp and any bodyweight snapshot used to calculate the load. Separate bodyweight readings, chat and app preferences stay out of the file.

The importer chooses a decoder by `schemaVersion`. Version 1 accepts the migration file with `exerciseId` and ISO 8601 dates. Version 2 uses `exerciseID` and Unix timestamps in milliseconds. It records the exporting app’s `appVersion`, `buildNumber` and `exportedAt`. When the format changes, keep a decoder for each earlier version.

Import validates the entire file before confirmation. A single Core Data save adds missing exercise and set IDs. Existing IDs retain their local values, and different IDs stay separate even when names match.
