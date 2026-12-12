# Workout trackers

iOS screens from Mobbin, reviewed December 2026. Ten apps that log a set or a workout and then show it again. Each note is from the screenshot, and each image is saved under `resources/workout/`.

Gains Chat logs a set in Chat and leaves a record card with Edit and Undo. Log is the exercise index. Exercise is an estimated-1RM chart over a month of sets. Edit set is the sheet for weight, reps, unit, date, and the 1RM, plus a bodyweight snapshot on factored lifts. The comparisons below point at those four surfaces. Screen map: `docs/ios-screen-flow.md`.

The four with the strongest logging and history UI are **Hevy**, **Ladder**, **Bevel**, and **Fitbod**. Those sections go into how a set is entered, how a later session is scanned, and what to take. WHOOP, Peloton, Gymshark Training and Fitness, Future Pro, Nike Training Club, and Gentler Streak are shorter. They are real workout products. Several of them record a session or a class, and the gap is part of the finding.

## Hevy

Hevy keeps the whole workout on one scrolling page. Checking a set turns the row green and leaves the numbers readable. History for one lift is a list of days, and each day is a short stack of `weight x reps` lines. That pair is the closest match to the chat record and the exercise ledger.

### Logging a set

The log opens on the exercise. Squat (Barbell) is a blue name, then a note in the same block ("Knees felt a little wobbly on the way up"), then a rest line ("Rest Timer: 2min 30s"). Under that is a table: SET, PREVIOUS, KG, REPS, and a check. The headers are small and gray. The weight header carries a sort mark, so the unit is a control.

A warm-up is a row, marked with an orange W, on the same table as the working sets. On this session the warm-up and set 1 are both 5 kg for 15. Sets 2 and 3 are 7.5 kg for 12. Checking a row paints it light green and fills the check. The warm-up and the three working sets sit in one green block, so the saved work reads as a group. Set 4 is still white, with 7.5 kg and 12 already filled in, and an empty circle. Add Set is a gray full-width button. Incline Bench Press (Dumbbell) starts below with rest off and a first row of 0 kg and 0 reps.

The header is the duration ("3min 0s") and a blue Finish pill. Finish is the only saturated action. Exercise names use that same blue. Green is reserved for a saved row. PREVIOUS is a column of dashes here. The slot still matters: last time has a place in the row, beside the number being typed.

Row height is generous. Four sets, the add button, and the start of the next exercise fit on one phone without a second mode.

![Hevy squat log. The warm-up and three sets are green. Set 4 is still white.](resources/workout/hevy-log-sets.jpg)

[Hevy, squat log](https://mobbin.com/screens/8bde1e5b-2e6a-4ff9-8079-40ac9b93d2b1?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

### Scanning history

Deadlift (Barbell) has four tabs: Summary, History, How to, Leaderboard. History groups by session. "Day 6" is the heading, then "19 Aug 2025, 15:56", then the exercise name again, then two columns, SET and WEIGHT & REPS. The lines are "20kg x 10 reps", "65kg x 8 reps", "95kg x 5 reps" with a gold 1RM badge under the line, and "100kg x 3 reps" with a Weight badge. Rows alternate a very light gray. Day 5 starts immediately under that, "18 Aug 2025, 14:44", and its first line is "20kg x 10 reps". A chevron on the day heading is the only hint of a deeper page. The scan itself is the list.

Summary puts a short anatomy block above the chart. Primary is one line ("Primary: Glutes"). Secondary is one line of muscles. "How to log barbell exercises" is a text link. The chart headline is the latest point in the same type as the data: "100 kg" and "Aug 19", with a Year menu on the right. The line sits near 95 kg, drops below 80 kg on Aug 18, and returns to 100 kg on Aug 19. Chips under the chart switch the series. Heaviest Weight is selected in blue, then One Rep Max, then Best Set, which is clipped by the screen edge. One chart, three readings.

Further down the same Summary tab, records are a table. Best Session Volume is 2000 kg, set in blue at the right of its row. Best 1RM is 106.74 kg, labeled Intermediate on a Beginner-to-Elite bar, with one sentence under it: "You are stronger than 48% of male lifters your age and bodyweight." Set Records is two columns, Reps and Personal Best: 3 reps at 100 kg, 5 at 95 kg, 8 at 75 kg, 10 at 20 kg.

A routine page uses the same chart language for the plan. Legs shows "5895 kg" and "Sep 4", last three months, and chips for Volume, Reps, and Duration. The line rises from late July to a peak on Sep 3, then steps down on Sep 4. Under the chart, a warm-up is a timed block (10:00) and Deadlift (Barbell) is the next row. Start Routine is the same blue as Finish on the log.

![Hevy deadlift history. Day 6 lists four sets. Two of them carry a badge.](resources/workout/hevy-deadlift-history.jpg)

[Hevy, deadlift history](https://mobbin.com/screens/4d2233ca-a56c-4244-bde5-821bf3f1b6a9?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Hevy deadlift summary. Anatomy, a 100 kg chart, and metric chips.](resources/workout/hevy-deadlift-chart.jpg)

[Hevy, deadlift chart](https://mobbin.com/screens/f245512f-9025-4dfc-8475-d4f8d48d8ff1?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Hevy strength level and the best weight at each rep count.](resources/workout/hevy-deadlift-records.jpg)

[Hevy, deadlift records](https://mobbin.com/screens/69d88520-1cf0-45b3-82a1-d801ed57a610?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Hevy Legs routine. Volume chart, a timed warm-up, then Deadlift.](resources/workout/hevy-routine-volume.jpg)

[Hevy, Legs routine](https://mobbin.com/screens/d17584fe-b4ed-4300-b026-ed14474cdbb0?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

History and the chart sit in the [History flow](https://mobbin.com/flows/7570053a-9514-4451-87d9-e92fb088997b?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp). The records table continues on [Exercise detail](https://mobbin.com/flows/c2621492-cd68-4948-b2dc-07435ee63203?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp). The routine is [Routine details](https://mobbin.com/flows/c41c8cc5-176f-4e86-8c62-363635206552?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp).

### What to take

The chat record card can stay one line, in Hevy's history voice: `65kg x 8 reps`, with a small 1RM or weight mark when that line is a record. The exercise ledger can group by session the way Day 6 does, with the date under the heading and the sets as lines, and it can offer the best weight at 3, 5, 8, and 10 reps as a two-column table under the chart. The chart Gains already has is estimated 1RM. Hevy's chips (heaviest, one-rep max, best set) are the way to put a second reading on that same chart. The edit sheet can show last time in the row, the way the PREVIOUS column is already reserved, and a saved set can stay a filled row the way the green block does.

## Ladder

Ladder logs one exercise on a sheet. The other sets stay visible while a keypad covers the bottom. History is a real table, with effort as its own column. The week is a list you can scan by a checkmark.

### Logging a set

The sheet is titled "Front Squat • 90%" with "1 of 3" in yellow at the right. Under a thumbnail and the exercise name are three controls in a row: an equipment chip (Dumbbells), Notes, and View History. View History is on the logger, so the past is one tap from the number being typed.

The columns are Log It, Time, Effort, Reps, and Weight. Three rows are already checked in yellow. Each row is 40 s. Effort is 90% in orange, so the target intensity is a different color from "done." Reps are 10, 10, and 12. The first weight cell is selected, outlined in yellow, and shows 1. The other two weights are still "--". Above the keypad, lb, kg, and Done sit on one line, and kg is the yellow selection. The keypad is the system phone pad, including a decimal and a backspace. The rows do not leave the screen while the pad is up.

The page is near-black. Yellow is the action color: the check, the selected unit, the selected cell. Orange is only the effort number. Rows are short. Five columns fit because the labels are tiny and the values are a few characters.

![Ladder front squat sheet. The weight cell is selected and the keypad is open.](resources/workout/ladder-set-keypad.jpg)

[Ladder, front squat keypad](https://mobbin.com/screens/3daed3ec-2832-48af-9f73-0aab0d428f51?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

### Scanning history

Chest Press opens with two chips, All (3) and Dumbbells (3). Dumbbells is outlined in yellow. Four tiles sit under the chips: Total Volume 0 lb, Total Reps 36, Avg Weight 0 lb, Max Weight "--". The volume is zero because the weight column in the table is "--". The tiles still tell you, at a glance, that reps were logged and load was not.

The table headers run Date, Equipment, Time, Effort, Reps, Wt, and 1RM. The 1RM header is cut off by the right edge. Three rows, all "7/1", read Dumbbells, 45 s, 80% in yellow, 12 reps, and a dash for weight. Effort is the only colored figure in the row, same orange-yellow as on the logger. The table is the right idea and the wrong width. Six data columns plus a clipped seventh do not scan on a phone.

This Week (Sep 14–Sep 20) is a vertical list of day cards. Each card has a photo, a duration, a name, and a muscle-group line. Tuesday carries a yellow check in the day column. Welcome Workout is marked Complete in yellow text, with a ring control on the right. The other days are still open. You can see which sessions are done without opening one.

![Ladder chest press history. Stat tiles above a table that runs off the right edge.](resources/workout/ladder-chest-history.jpg)

[Ladder, chest press history](https://mobbin.com/screens/8f5f75ee-f162-472c-a2b1-3344bda4616d?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Ladder week. Tuesday and Welcome Workout are marked complete.](resources/workout/ladder-week.jpg)

[Ladder, this week](https://mobbin.com/screens/2ee4fa31-6bbb-427a-b282-6c333a83236b?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

### What to take

Edit set can keep the other sets on screen and put the keypad only on the active number, with the unit (lb or kg) as a choice on the pad itself. View History belongs next to the fields, not only on the exercise page. An effort or "versus last time" cue can be one colored figure, the way 90% and 80% are, and it can use a color that is separate from the saved-state check. The log index can take the week-list idea in a smaller form: a check on the row when the lift has been touched recently. The history table's extra columns (time, equipment, 1RM, all at once) are the part to leave. Gains' ledger is weight, reps, and the estimated 1RM. Two or three columns will scan. Seven will not.

## Bevel

Bevel uses one set table while the workout is running and the same table again on the summary. Completed sets turn into quiet green pills and stay readable. Rest is a time written between the rows. Effort is a single dial after the work, with a word and a sentence.

### Logging a set

The live screen leads with a large tabular timer ("01:00") and a coral Finish pill. The workout name is truncated under the timer. Leg Press is a card: "Machine · 3 sets". Set 1 is filled mint, 40 kg and 8 reps, with a green check. Set 2 is still an outlined pair of pills, 45 kg and 8 reps, also checked. Set 3 is outlined, 50 kg and 8 reps, with a play icon. Rest sits on the hairline between rows: 00:03 after the first set, 03:00 after the second and the third. Progression and Add Set are text buttons under the card. A link icon separates Leg Press from Bench Press, which is faded below. A small floating bar reads "Leg Press 00:01" with its own check, so the current exercise stays put while the page scrolls.

Opening the weight on set 3 changes the cell to a lavender fill ("50 kg") and brings up a Plate Calculator keypad. Sets 1 and 2 are both mint by then. The rest line between set 2 and set 3 shows 01:59, highlighted. The workout timer has moved to 02:04. Finish stays coral and small. The keypad has a plate icon, a decimal, a backspace, and a black arrow. The set list is still visible above the pad.

The type is large in the timer and ordinary in the pills. Spacing inside a pill is enough that 40 kg and 8 reps are separate tap targets. The card radius is large, and the page behind the cards is a soft gray.

![Bevel live workout. Set 1 is mint. Set 3 still has a play button.](resources/workout/bevel-live.jpg)

[Bevel, live leg press](https://mobbin.com/screens/710bdf95-86e5-4d41-9a84-4884a9cfd8e9?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Bevel plate calculator over the same leg press card. The 50 kg cell is selected.](resources/workout/bevel-plate.jpg)

[Bevel, plate calculator](https://mobbin.com/screens/2081248a-e1a9-4822-8593-dfa1344a2212?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

These two screens are in [Starting a workout](https://mobbin.com/flows/be713de3-2956-48c2-aefc-dd73108540df?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp).

### Scanning history, and ending the session

Before the summary, Bevel asks "How was the workout?" on its own screen. A dial runs from 1 to 10. The value is 5, the word is "Tiring", and the sentence is "Exerting; heavy breathing, hard to talk." One black button says "Save and end workout". There is no second form.

The summary is "Beginner Strength Foundation", Sep 3 at 12:16 PM. Activity Strain is 6, "Little physical demand". A stats grid gives Active Duration 0:10 against Total Duration 2:55, Total Reps 16, Total Weight 680 kg, and 9 kcal for both active and total energy. Under that, the Leg Press card is back, now "Machine · 2 sets", with the same kind of cells: set 1 is 40 kg, 8 reps, rest 00:04; set 2 is 45 kg, 8 reps, rest as a dash. Done is a black button. Update template and View activity are quieter pills beside each other.

How to log, on Ab Crunch Machine, is one sentence and a diagram. "Log the weight loaded on the machine. If the loaded weight is total 90 lb, log 90." A stack highlights 90. Equipment is labeled Machine. The illustration marks the abs. That is the whole instruction.

![Bevel effort dial at 5, labeled Tiring.](resources/workout/bevel-effort.jpg)

[Bevel, effort](https://mobbin.com/screens/97ea5d85-f5ac-44ea-af2b-2fd05232e981?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Bevel summary. Strain and totals, then the same set table.](resources/workout/bevel-summary.jpg)

[Bevel, workout summary](https://mobbin.com/screens/9dcab6d1-881d-446d-b49e-eaa0e417f2bb?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Bevel how to log a machine. One sentence, and 90 highlighted on the stack.](resources/workout/bevel-how-to-log.jpg)

[Bevel, how to log](https://mobbin.com/screens/eb5345d0-e165-45d0-be5e-dd050fda178e?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The logging instruction is the [How to log](https://mobbin.com/flows/63e97631-7b3d-4e99-af04-71a0f25dc858?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp) flow.

### What to take

The edit sheet and the exercise ledger can share one row shape: weight and reps as two pills, rest as a quiet line between them, a saved set filled in and still readable. After a workout, the chat card can expand to the same numbers the summary shows, reps and tonnage first, then the sets. Effort can be a word plus one sentence ("Tiring. Exerting; heavy breathing, hard to talk.") on the record card. The full-screen dial is more than a chat composer needs. For a factored lift, Bevel's machine note is the right length of help: one sentence on the sheet about what the weight field means. Gains already snapshots bodyweight. The sentence belongs next to that field. The plate calculator is gym equipment math, and it can stay out of the chat.

## Fitbod

Fitbod puts the prescription on the exercise row before the workout starts, then logs one exercise at a time with a check on each set. The exercise page leads with the record and a single chart. The summary leads with the same records.

### Logging a set

The workout tab is titled with the muscles, "Chest, Back, Abs", each with a body diagram at 100%. Add an exercise is pink. Warm-up is one row, "+6 MIN". Hammerstrength Chest Press is a photo, the name, and one gray line: "4 sets • 10 reps • 50 lb". A superset is marked "4 ROUNDS", and Dumbbell Bench Press repeats the same kind of line. Start Workout is a pink pill that sits over the list. The bottom tabs are Workout, Recovery, and Log. Pink is the only action color on a near-black page.

Inside the exercise, Ab Crunch Machine opens with a video still and a Video label. "3 SETS" is centered, and a timer reads ON. Each set is "10 REPS / 20 POUNDS" with a mint hex check. Between sets, a rest label sits on the vertical rule: "0:30 REST". Add Set is pink. DONE is a white pill. Under DONE, an exertion line asks "How difficult was 10 Reps x 20 Pounds?"

Rest can also take over the screen. With set 1 checked and set 2 still numbered, a sheet shows "0:11", a minus-10 control, a plus-10 control, and a pause. The set list stays dimmed behind it. The next rest label still reads 0:30.

![Fitbod workout. Each exercise row carries sets, reps, and load on one line.](resources/workout/fitbod-workout.jpg)

[Fitbod, workout](https://mobbin.com/screens/f666f5aa-4ab1-423e-a560-b9fdb707b4ba?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Fitbod logger. Three sets checked, rest between them, and an exertion question.](resources/workout/fitbod-sets.jpg)

[Fitbod, ab crunch sets](https://mobbin.com/screens/4916bf3c-f6ac-4138-873d-2f09817b2a89?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Fitbod rest sheet at 0:11, over the same set list.](resources/workout/fitbod-rest.jpg)

[Fitbod, rest](https://mobbin.com/screens/253d6da9-a4af-4e03-b74a-3662133cbcd9?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

### Scanning history

The exercise page for Ab Crunch Machine leads with the name and a photo. Projected 1 Rep Max Record is 28.11 lbs, with "+28.11 lbs" under it. A green area chart runs from about 25 lbs up to 28 lbs and ends on May 31. Under the chart, three rows: Weight Record 20 lbs in 1 rep, Volume Record 600 lbs in 3 sets, Repetition Record 10 reps in 1 set. EXERCISE HISTORY is a link at the bottom. This pass did not open that list, so the per-session rows are not described here. What is on the page is already a scannable history of the lift: the current record, the shape of the chart, and the best weight, volume, and reps.

The workout summary on May 31 leads with Abs, then Exercises 1, Volume 640 lb, Calories 35 kcal. The same records repeat as rows, each named with the exercise: projected 1RM 28.11 lbs (+28.11 lbs), weight 20 lbs in 1 rep, volume 600 lbs in 3 sets, reps 10 in 1 set, and total weight lifted 640 lbs across 1 exercise. Share Workout Summary is the pink action. Done is red text in the header.

![Fitbod exercise page. The projected max, the chart, then three records.](resources/workout/fitbod-chart.jpg)

[Fitbod, ab crunch chart](https://mobbin.com/screens/eaec425d-75fe-4f6e-972e-9ac2ba7700ff?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Fitbod workout summary. The records are the body of the page.](resources/workout/fitbod-summary.jpg)

[Fitbod, workout summary](https://mobbin.com/screens/e6db5849-7a33-46e3-a9c0-0ad9178e690d?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

### What to take

The log index can carry Fitbod's prescription line on each exercise: sets, reps, and the latest load, in one gray line under the name. Gains already sorts by Recent, Name, and Biggest move. The row can still say what the last work was. On the exercise page, lead with the record number and the delta, then the chart Gains already draws, then a few record rows (best weight, best volume, best reps). The set-by-set month ledger stays under that. Exertion can be the one question Fitbod pins under DONE, naming the set it refers to ("10 Reps x 20 Pounds"), as an optional line on the chat card. The rest sheet, with plus and minus ten seconds, is the right weight of UI if a rest timer is ever added. It should not become a step the user has to pass through to save the set.

## WHOOP

WHOOP's strength trainer logs sets in place, with the active set outlined, and puts a personal record and a history row on the exercise page.

The session is "LEGS & GLUTES - AUG 31 (10M)", timer 00:00:13, on the Exercises tab (Live Session is the other tab). Squat - Bodyweight says "2 Sets" and, in smaller type, "Exclude your bodyweight when inputting weight." Set 1 is outlined in mint: reps 15, weight "--", and a progress ring on the right. Set 2 repeats 15 and "--", with a play icon. Minus, plus, and a trash can sit under the rows. Glute Bridge is the next card. A dashed superset box holds Reverse Lunge to Stand and Countermovement Jump, two sets each. END SET is a full-width button, separate from the row check.

Exercise details for Glute Bridge has tabs Progress, History, and Instructions, with Progress selected. Personal Records opens on "15 reps" with a gold medal, dated September 1, 2026. Inside the card, two lines show REPS 15 and WEIGHT 0 lbs, the second line also badged, then a total of 30 reps and 0 lbs, then GO TO ACTIVITY. A second 15-rep record is collapsed under it. A History section further down the same scroll repeats a 15-rep row for that date. Instructions is the next heading. The page is dark. The mint outline on the live set is the only strong color besides the medal.

![WHOOP squat sets. The active row is outlined, and a note says to leave bodyweight out.](resources/workout/whoop-sets.jpg)

[WHOOP, strength sets](https://mobbin.com/screens/ca481471-672d-4562-8c00-c45a0a458095?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![WHOOP glute bridge. A 15-rep record, the sets that made it, and a history row.](resources/workout/whoop-exercise.jpg)

[WHOOP, glute bridge details](https://mobbin.com/screens/b0fa0e26-1820-41c8-8c22-9876f20e2919?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The note above the weight field is the piece that fits Gains. Factored lifts already store a bodyweight snapshot. One line on the edit sheet can say whether the weight field includes that snapshot. The exercise page can put the record and the sets that made it on one card, the way the 15-rep card does, and still keep the month ledger underneath.

## Peloton

Peloton's strength mode, in the main Peloton app, checks off a prescribed block. The load is written on the movement before the workout starts. The live screen does not ask for a typed weight.

The player is "60 min Full Body Strength" at 3:11, with a stop square and a red pause. "7/7 Blocks" is a full green bar. Dumbbell Squat is "8 reps", and a full-width DONE button sits under it, already checked. A superset of 4 rounds includes Tunde's notes, Squat Jump for 30 sec, and High Plank for 30 sec, with a second DONE. Heart rate is a footer label.

The workout plan, before start, says the session is self-guided. Warm Up is 2 rounds. Rows are a name plus a prescription: 30 sec, 60 sec, "30 sec each side", or "10 reps" for Goblet Squat and Runners Lunge. START is a red pill. Body Activity, on a class details screen, is a front and back body map and a percent list: hamstrings 17%, quads 17%, glutes 16%, calves 12%, core 11%, other muscles 27%. START is on that page too. The percents describe the class. They are not a ledger of what the user lifted.

![Peloton strength player. A block is finished with one DONE button.](resources/workout/peloton-live.jpg)

[Peloton, strength player](https://mobbin.com/screens/14eaed94-0e01-428d-b98c-522452ffc217?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Peloton workout plan. Each movement already has a time or a rep count.](resources/workout/peloton-plan.jpg)

[Peloton, workout plan](https://mobbin.com/screens/2363fb40-3246-47d1-a6da-3b55e6d0331e?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Peloton body activity. Muscle percents for the class, then Start.](resources/workout/peloton-muscles.jpg)

[Peloton, body activity](https://mobbin.com/screens/e93bd372-561e-4c61-a022-fd16fc90140f?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The useful piece for a chat card is the size of the action. One DONE finishes the block, and the prescription is already a single line ("8 reps", "30 sec"). Gains is recording the user's numbers, so the card still needs weight and reps. It can stay that one line. A class-level muscle map is a weaker history than Hevy's per-lift list, and Gains' exercise page should keep the sets.

## Gymshark Training and Fitness

Gymshark logs the current set with a wheel, then shows the finished session as a plain table.

Planks is the open exercise, duration 00:02:36, with Notes, Rest, and Finish in the header. Set 1 is a blue chip. A wheel is set to 0 min 45 sec. Under the wheel, Target Time is 00:30 and Previous is a dash. COMPLETE SET is a white pill. Add another exercise is a text button below the card.

After the session, the review is black and almost entirely a table. The date is "11 Jun 2025 at 8.23 AM". Columns are WORKOUT, SET, UNITS, and REPS. Ab Roll Outs, marked superset, is two sets of 12 with units as a dash. Ab Crunch matches it. Weighted Planks is 10 lb for 12. Planks is 45 s, with reps as a dash. A workout notes field sits under the table, placeholder "Add a workout note...", and DONE is a white pill.

![Gymshark plank logger. Target time and previous sit under the wheel.](resources/workout/gymshark-set.jpg)

[Gymshark Training, plank set](https://mobbin.com/screens/ead5467e-5cff-44ba-b5b7-b6eaed9f3ff5?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Gymshark review. One table for the session, then a notes field.](resources/workout/gymshark-review.jpg)

[Gymshark Training, workout review](https://mobbin.com/screens/a4bf2686-24c9-4bce-a697-796f3b7c264a?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Target and previous, side by side under the value being set, belong on the edit sheet next to weight and reps. The review table is the readable artifact after the workout: exercise, set, units, reps, then a notes field. These two screens are the session. A multi-month ledger for one lift was not part of what was on them.

## Future Pro

Future Pro's history is a list of named sessions. The exercise list inside a session is a checklist with a duration on each movement.

Workout History is grouped by date. Recent rows are "Morning Yoga Flow" at 18:51 and "Running" at 35:00, each with a check. Older strength sessions use a title, a duration, and a tag: "SMOOTH LIKE", 35 min, CONDITIONING; "STARTED FROM THE BOTTOM, NOW WE HERE", 29 min, PRESS; "LEGS LIKE WOAH", 35 min, SQUAT. The title is the thing you scan. The sets are not on this list.

On a finished session, the Exercises tab (Summary, Feedback, and Exercises, with a badge of 1) shows a coach intro and "Primary Flow- Prep for Peak", 6 min. Downward Dog, Standing Forward Fold, Mountain Pose Breathing, and another Standing Forward Fold each have a green check and ":30". Modified Plyo Push-Up is ":30 • 15 reps" and uses a different mark than the green check. Summary is a share card: Coach Lee, 50 estimated calorie burn, duration 18:51, and "Strong Start Challenge, You've knocked out 1 of 12 workouts!"

![Future Pro workout history. Sessions are titles, durations, and a tag.](resources/workout/future-history.jpg)

[Future Pro, workout history](https://mobbin.com/screens/125e9263-da33-4eed-8e74-8067d39671b9?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Future Pro exercises. Checked movements with a duration, one of them also listing reps.](resources/workout/future-exercises.jpg)

[Future Pro, exercises](https://mobbin.com/screens/a4f3b6eb-6959-43d8-a2ad-d85646459890?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Future Pro summary card. Calories, duration, and a challenge line.](resources/workout/future-summary.jpg)

[Future Pro, summary](https://mobbin.com/screens/31b0845c-6099-464f-9709-6d63ad259719?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Gains' exercise page should keep the sets. A history that collapses a squat session to "35 min SQUAT" is the wrong resolution for a lift ledger. The summary card is a share surface. The record card in chat can stay the numbers.

## Nike Training Club

Nike Training Club's activity history counts finished classes. The class page is a video hero and a start button.

Activity, on the History tab, leads with a large "2" for Total Workouts and "40" for Total Minutes. September 2026 repeats "2 Workouts, 40 Mins". The rows have a photo, a class name, and a timestamp: "10-Min Hip & Knee Prehab", Fri Sep 25 at 10:14, and "15-Min Agility for Athletes", Fri Sep 25 at 29:35. Achievements is the other tab.

The class "60-Min Game Speed & Strength" is a full-bleed still, a description, and Start Workout. A sheet over the page explains Whiteboard Workouts as a circuit-style list and offers Got It. The circuit list itself is behind that sheet on this screen. No set table is visible.

![Nike Training Club activity. Two workouts and 40 minutes, then the class rows.](resources/workout/ntc-activity.jpg)

[Nike Training Club, activity](https://mobbin.com/screens/d921995e-5680-4b3a-995e-187fea253728?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Nike Training Club class. A hero, a format explainer, and Start Workout.](resources/workout/ntc-class.jpg)

[Nike Training Club, class](https://mobbin.com/screens/f3aca2ec-280c-4e44-823c-d24271250aa9?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The big totals are a good header for a month, and a weak body. Gains' exercise page already has the chart. Under it, the ledger should stay sets, with the month's workout count as a line, not as the whole screen.

## Gentler Streak

Gentler Streak logs a workout as a session, and it compares the effort to this user's usual range for that activity.

Add Workout is a short form. Activity Type is Outdoor Walk. Start is Nov 3, 2025 at 7:30 AM. Duration is 1 hour, 15 minutes. "How did it feel?" has a chip, "As Usual", and the word "Tiring", with the sentence "Labored breathing, while still inside my comfort zone." A slider is marked AVG OUTDOOR WALK and YOUR USUAL RANGE. The handle sits to the right of the average, in the orange part of the track. Active Energy is 214 kcal. Distance is Optional. The button is two lines: "Add", and "With Effort Above Your Usual Range".

The saved activity is a map of an Outdoor Walk on Wednesday, October 29, 2025 at 6:31 PM, tracked with Gentler Streak. Under the map: Total Time 1:30:02, Distance 0.55 mi, average pace, Elevation Gain 22 ft, and Avg Cadence 12 spm.

![Gentler Streak add workout. The slider compares this effort with the usual range for an outdoor walk.](resources/workout/gentler-add.jpg)

[Gentler Streak, add workout](https://mobbin.com/screens/2a20f5f2-0c82-4ebf-a2e8-dd5c927b8d0b?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Gentler Streak outdoor walk. A map, then time, distance, pace, elevation, and cadence.](resources/workout/gentler-detail.jpg)

[Gentler Streak, outdoor walk](https://mobbin.com/screens/b0c8f7e7-b38f-485b-9298-907d47f499ab?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The map and the pace stats are for a walk. The piece that transfers to a lifting chat is the comparison sentence, written on the button: effort above your usual range, for this activity, for this person. On a record card, that sentence can sit next to last time's load.

## What to take for Gains Chat

**Chat record card.** Keep it one line, in the form Hevy uses in history: weight, reps, and a small mark when the line is a record. Peloton's DONE is a reminder that the action can be a single control. Ladder's effort percent and Gentler Streak's "above your usual range" can share that line as a short cue, in a color that is separate from the saved state. Fitbod's exertion question can be optional, and it should name the set it refers to.

**Exercise page.** Group sets by session, the way Hevy's Day 6 does, under the estimated-1RM chart. Put the record and its delta first, the way Fitbod does, and keep Hevy's chips so heaviest weight and best set can share that chart. A two-column best-at-this-rep-count table can sit under the chart. Leave Future's "35 min SQUAT" and Nike Training Club's "2 workouts, 40 minutes" as headers at most. They are too coarse to be the ledger.

**Edit set.** Keep the other sets visible, and put the keypad on the active number, the way Ladder does. Show last time beside the field: Hevy reserves a PREVIOUS column, and Gymshark puts Target and Previous under the wheel. A saved set should stay readable, mint or green, the way Bevel's pills and Hevy's green rows do. For a factored lift, one sentence on the sheet can say what to type, the way WHOOP says to leave bodyweight out and Bevel says to log the loaded weight.

**Log index.** Give each exercise Fitbod's one-line prescription: sets, reps, and the latest load. A check on a recent row, as on Ladder's week list, is enough to see what has been touched.
