# Progress charts

Gains Chat already draws progress as a time series. On an exercise, `ExerciseChartCard` leads with the latest estimated 1RM, a sentence comparing it with the first set in the range, the average, the signed difference, and the date span. `ProgressChart` fills an accent area under a line, marks the selected point, and drops a vertical rule through it. A drag on iOS 17 snaps to the nearest set. The selected date and value also sit in a capsule under the plot. Range chips under the card are 1W, 2W, 1M, 3M, 6M, 1Y, and ALL. An empty range says "No top sets in this period." Bodyweight uses the same plot only after a second reading. One reading stays a sentence: "One reading so far. Save another to see the change."

This note is a study of ten iOS charts that already solve that job well. Screenshots were saved from Mobbin in December 2026. The image links on Mobbin expire, so the pictures live in `resources/charts/` and each one is cited back to its Mobbin screen.

The strongest charts are **Strava, Hevy, WHOOP, Oura, and Apple Health**. The Outsiders is close behind on bands and week-versus-week comparison. Bevel, Nike Run Club, adidas Running, and Lifesum each do one thing cleanly.

## Strava

Strava's progress screen is the clearest "what happened over this window" chart in the set. The number, the dates, the line, the range, and a sentence are one stack, and you can read the shape without parsing an axis.

![Strava Progress, total distance for a three-month window](resources/charts/strava-progress-distance.jpg)

[Strava, Progress](https://mobbin.com/screens/8dc137a4-09f0-4a04-adfd-1f4c6719c712?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The header is "Total Distance", then **16.5 km**, then the explicit window "Mar 23, 2026 – Jun 14, 2026". A Run chip picks the sport. Distance, Time, and Elevation Gain are separate chips, and Distance is the only one filled orange. The plot is an orange line with a pale orange area. Open circles mark every month, including the months that sit on zero. The line is flat on the axis through April and May, jumps in June, and turns down slightly at the last point. The y-axis is on the right: 0, 3, 6, 9 km. The x-axis is three month names, APR MAY JUN. Under the plot, 7D, 1M, 3M, 6M, YTD, and 1Y sit in a single row, with 3M selected. A card underneath says "You logged 16.5 km in the last three months. Keep it up, Sam!"

The You tab repeats the same series as a sparkline, with a smaller scale (0, 1, 2 km), the same open circles, and a filled dot on the last point. The button is "See more of your progress". This week is a separate readout (1.61 km, 4m 18s, 11 m) so the sparkline is the longer story and the numbers are the current week.

![Strava You tab, past-12-weeks sparkline](resources/charts/strava-you-sparkline.jpg)

[Strava, You](https://mobbin.com/screens/5189b97e-e26f-4946-b1b6-cafd7b6103f1?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

A lap chart on a single run is a different job. Pace is a bar per kilometer, and the axis is inverted: 5:00 /km at the top, 8:00 /km at the bottom, so a faster lap is a taller bar. A gray shape sits behind the bars. The table under the chart repeats distance, time, and pace for each lap.

![Strava laps, pace bars with a faster-is-higher axis](resources/charts/strava-laps.jpg)

[Strava, Laps](https://mobbin.com/screens/e6556a29-90b5-496c-b061-6951da38bcfa?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**Axes.** Few labels, round units, and the axis is a backup for the headline. Month names are enough when each vertex is a month. The zero line is a real value, drawn with the same open circle as the other months, so a quiet month reads as a logged zero.

**Color.** One orange for the selected metric. The chips, the line, the fill, and the You-tab accent are the same hue. Unselected metrics stay gray.

**At a glance.** The spike is the whole story. April and May are a row of dots on the axis, June is a tower, and the last segment bends down. The sentence repeats the headline in the range's own words ("in the last three months"), so the 3M chip and the card agree.

**For Gains.** Keep the range chips under the plot. Strava's 7D through 1Y is the same control as 1W through ALL. Add the window's dates in the readout, next to the big number, the way "Mar 23, 2026 – Jun 14, 2026" sits under 16.5 km. Gains already prints a span under the average. Putting that span with the headline makes the range obvious before the eye hits the line. A one-sentence card tied to the selected range ("You logged… in the last three months") is the plain-language version of the change sentence Gains already computes. The open-circle zeros are right for a sum per month. They are the wrong mark for estimated 1RM: a week with no set is an absent point, which is how the exercise chart already behaves. Use the circles on a volume-by-week chart, if one is added. The lap chart is a session view. Leave it off the progress card.

## Hevy

Hevy is the closest analog. The chart is one exercise, the series is a weight, and the title of the chart is the point you are looking at.

![Hevy deadlift, heaviest weight across a year, latest point in the title](resources/charts/hevy-deadlift.jpg)

[Hevy, Deadlift summary](https://mobbin.com/screens/f245512f-9025-4dfc-8475-d4f8d48d8ff1?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Deadlift shows **100 kg Aug 19** in blue, the same blue as the line. "Year" is a dropdown on the right, so the range does not compete with the metric chips. The line has no fill. Horizontal gridlines sit at 80, 90, and 100 kg. The x labels are the dates that have a point: Jul 28, Aug 15, Aug 18, Aug 19. The shape is a plateau near 95 kg, a drop to the Aug 18 point, and a rise to 100 kg. Chips under the plot are Heaviest Weight (selected), One Rep Max, and Best Set.

Dragging onto the dip rewrites the title and plants a vertical rule. The title becomes **75 kg Aug 18**. The rule passes through that vertex. The axis, the chips, and the Year dropdown stay put.

![Hevy deadlift, scrubbed to the Aug 18 dip](resources/charts/hevy-deadlift-scrub.jpg)

[Hevy, Deadlift with a selected point](https://mobbin.com/screens/80f164aa-c011-4469-ba7a-158116427cab?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Bodyweight uses the same frame. **78.8kg Aug 6**, dropdown "Last 3 months", y-axis 76.0 / 78.0 / 80.0 kg, dates Jul 1, Jul 7, Jul 20, Aug 6. The line climbs and then eases off. The chips are Bodyweight, Bodyfat %, Neck, and Shoulder. A history list under the chart repeats the same numbers next to photos.

![Hevy measurements, bodyweight over the last three months](resources/charts/hevy-bodyweight.jpg)

[Hevy, Measurements](https://mobbin.com/screens/e08c325b-da4c-4dcc-a871-2f119fbddde6?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Two readings are a straight segment, still titled with the later point (**80.5kg Jul 7**), on an axis that only spans 75.0 to 81.0 kg.

![Hevy measurements, two bodyweight points](resources/charts/hevy-bodyweight-two-points.jpg)

[Hevy, Measurements with two readings](https://mobbin.com/screens/3af37b11-e24c-4b43-8179-d1967bd318e2?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

A routine has its own series, and it is a sum, not a max. Legs shows **5895 kg Sep 4**, "Last 3 months", chips Volume / Reps / Duration. The axis runs 5000 to 7000 kg. The line rises from late July to a peak on Sep 3, then drops on Sep 4.

![Hevy routine, volume over the last three months](resources/charts/hevy-routine-volume.jpg)

[Hevy, Legs routine](https://mobbin.com/screens/d17584fe-b4ed-4300-b026-ed14474cdbb0?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**Axes.** The domain hugs the data. A deadlift that lives between 75 and 100 kg is not drawn from zero. Bodyweight gets a 5 kg window. Labels are the real dates of the points when there are only a handful of them, which is the usual case for a lift.

**Interaction.** The title is the selection. Gains keeps the latest 1RM in the large type and puts the scrubbed point in a capsule underneath. Hevy uses that large type for the point under your finger, in the series color, with the date in the same phrase. The capsule can stay for the chat transcript, where a card may be glanced after the finger is gone. On the exercise screen, the headline should swap.

**Color.** Blue is the series. Gridlines are gray. Nothing else on the plot is colored, so the dip is a shape, not a status.

**At a glance.** The V in the deadlift line is obvious because the axis is tight and the line is bare. An area fill under that V would paint a large region under the recovery and make the drop look like lost volume. The routine chart is where a sum belongs, and it gets its own title (5895 kg) so nobody reads the deadlift line as tonnage.

**For Gains.** Estimated 1RM should stay an unfilled line, or keep a much quieter fill than the current 22% area. The area reads as volume, and volume is a different series. Offer Heaviest Weight, Estimated 1RM, and Best Set as chips that swap the line, the way Hevy swaps Heaviest Weight and One Rep Max. Keep the range as a dropdown once those chips exist. Seven range chips plus three metric chips is two controls fighting for one row. Plot a single bodyweight reading as a dot on a tight axis. Gains currently waits for a second reading and shows a sentence. Hevy's one-dot chart is the better empty-to-trend step. The two-point bodyweight screen is the same chart Gains already shows once a second sample exists. The axis padding (a few kilograms around the readings) is the part to copy.

## WHOOP

WHOOP puts a judgment in the chart. Color, a comparison to the previous window, and a sentence all say whether the week was a good one. The line is the evidence.

![WHOOP home, strain line and recovery markers on one week](resources/charts/whoop-strain-recovery.jpg)

[WHOOP, Strain and recovery](https://mobbin.com/screens/fa1bef8d-d47d-4077-a61f-c0672c41acc5?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Strain & Recovery is one week, Wed 26 through Tue 1. Strain is a blue line on the left axis, 0 to 21, with the value printed on each point: 12.1, 6.2, 15.6, 7.4, 8.2, 5.5. Recovery is a marker on the same days, on a right axis marked 0%, 33%, 66%, and 100%. The markers are green at 87, 71, 76, and 86, and yellow at 57. A gray column covers the unfinished day. The same screen has a Stress Monitor above it: a teal line across one afternoon, ending at a pin that reads MEDIUM 1.6. That pin is a within-day chart. The week chart is the progress view.

Weekly Trends splits the same week into bars. Strain bars are labeled 7.2, 12.1, 6.2, 15.6, 7.4, 8.2, 5.5. HR Zones 1–3 are stacked bars in gray, blue, and green, labeled with a duration when the stack is tall enough to hold one (0:32, 0:46, 0:15). A legend names the three zones. Days with no time in those zones stay on the axis without a stack.

![WHOOP weekly trends, strain bars and stacked heart-rate zones](resources/charts/whoop-weekly-strain.jpg)

[WHOOP, Weekly trends](https://mobbin.com/screens/fa9775f5-34b2-4607-81a2-fa15a1f1c245?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The trend view for steps makes the comparison explicit. The week view leads with AVERAGE **6,648**, an orange "32% vs. prior week", the range W / M / 6M, and a pager for Aug 26–Sep 1. A sentence sits between the number and the plot: "A decrease in your week-over-week average steps happens. Add a few more steps each day." Bars are labeled 5,488, 3,326, 7,476, 6,334, 10,618, and 6,780. Tuesday has no bar. The y-axis is 0, 5,000, 10,000, 15,000.

![WHOOP steps, one week with values on the bars](resources/charts/whoop-steps-week.jpg)

[WHOOP, Steps trend, week](https://mobbin.com/screens/2576c34c-186e-4b65-a8b1-5cc95ab79cad?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The 6M view of the same metric shows what a long range does to a short history. AVERAGE **7,857**, March through September, and the bars only exist in August and September. The axis runs to 25,000, so the recent bars are short. An orange average line crosses them, and a callout reads 8,437 against 7,580 and −10%.

![WHOOP steps, six months with data only at the right edge](resources/charts/whoop-steps-six-months.jpg)

[WHOOP, Steps trend, six months](https://mobbin.com/screens/f078a8af-1c74-4347-aa40-40b13007874b?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Strength activity time is the lifting version of the week chart. WEEKLY TOTAL **1:44 hr**, a green "184% vs. prior week", and the sentence "During this 7-day period, your total time in strength activities (1:44) was above your previous 7-day total of 0:36." Wednesday is a bar labeled 0:46 and Friday is a bar labeled 0:58. Thursday, Saturday, Sunday, Monday, and Tuesday are labeled 0:00 on the baseline. The y-axis runs from 0:00 to 1:00.

![WHOOP strength activity time for one week](resources/charts/whoop-strength-time.jpg)

[WHOOP, Strength activity time](https://mobbin.com/screens/85a01364-7f9d-4c55-9f1d-c12be7b67320?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

HRV is a noisy line with a scrub. The title is **64 ms** for Mon, Aug 24. W / M / 6M and a date pager sit beside it. A dashed vertical rule hits a blue point. The y-axis runs 25 to 105. A legend under the plot colors a band along the axis for cycle phases. The line itself stays blue.

![WHOOP heart-rate variability, selected day on a month view](resources/charts/whoop-hrv-trend.jpg)

[WHOOP, HRV trend](https://mobbin.com/screens/cc99d5a2-38ee-40e3-931c-95106f6b5a26?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**Axes.** A week gets a label on every point. A six-month view does not, and it suffers for it: the data occupies the last slice of the axis. Two axes on the strain chart work because the two series are named by color and by the axis titles (strain counts on the left, recovery percent on the right). A dual axis with one color would be unreadable.

**Interaction.** W / M / 6M changes the bucket, and the pager moves the window without changing the bucket. Scrubbing HRV writes the day into the headline and drops a rule, same as Hevy. The sentence updates with the window. Gains clears the selection when the range changes, which is the right companion to this: a selected point from 1W should not survive a jump to 1Y.

**Color.** Green and yellow on recovery are a judgment. The percent versus the prior week is a judgment too: green on the strength week that beat the previous one, orange on the steps week that fell behind. The series itself stays one color. The gray column is "not yet", which is different from a zero bar.

**At a glance.** On the home chart you see a blue line bouncing between about 6 and 16, and a row of green dots with one yellow. The week was mostly recovered, with one softer day, and strain peaked on Friday. You do not need the right-hand percent scale to get that. The 6M steps chart fails the same test: the eye lands on a clump at the right edge and an average line, and the empty spring is the loudest shape.

**For Gains.** Print values on points only when the range is a week and the points are few. A 1Y of every top set cannot carry a number per set. Color the change, and leave the line on one hue. The signed difference Gains already shows can go green or orange the way WHOOP colors "184% vs. prior week" and "32% vs. prior week". Add one sentence under the headline that uses the selected range, the way the strength chart says the 1:44 was above the previous 0:36. An average rule across the plot would make that sentence visible. Skip the dual axis. Estimated 1RM is one series. The 6M steps screen is the argument for aggregating past 3M: a year of individual sets on one axis turns into a smear at the right edge. Bucket by week from 3M upward.

## Oura

Oura is the best of the set at putting several series on one plot without losing the trend, and at drawing a threshold you can see.

![Oura year in review, readiness, sleep, and activity by month](resources/charts/oura-scores-months.jpg)

[Oura, Scores over the year, by month](https://mobbin.com/screens/e801cdc6-d6b8-4b7f-829c-382534a2bb50?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

"Your scores over the year" draws three smoothed lines. The legend is Readiness (darker blue), Sleep (lighter blue), and Activity (gold). By month, the y-axis runs 60 to 100. Activity sits near the mid-60s, spikes toward the mid-90s around month 8, and falls back toward 70 by month 11. Readiness and Sleep stay in a band around 75 to 85, crossing each other. The x labels are month numbers: 2, 3, 4, 8, 9, 10, 11, 12. A segmented control under the plot reads Months and Days of week.

Days of week redraws the same three series and rescales the axis to 70–90. Activity is the line that dips midweek and recovers on Saturday. Readiness and Sleep stay near the top of the plot. The tighter axis is why the weekday shape is visible. On the 60–100 scale that wiggle would be a flat ribbon.

![Oura year in review, the same scores by weekday](resources/charts/oura-scores-weekdays.jpg)

[Oura, Scores over the year, by weekday](https://mobbin.com/screens/a941cbbe-8aa1-4a46-a93a-93d0d2b85ec9?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Sleep Health draws one line against named bands. The line is green while it holds, and it turns yellow as it sags at the right. A callout reads "Jul 9–22: 79" with a rule at the end of the line. The right edge is labeled in words: Optimal at 85, Good at 70, Fair at 60, Pay attention below that. The x-axis is May 13 through Today. Under the chart, "Typical Sleep Score" repeats 79 and GOOD, with a slider from Pay attention to Optimal.

![Oura sleep health, a median line against named score bands](resources/charts/oura-sleep-health.jpg)

[Oura, Sleep Health](https://mobbin.com/screens/617fe7b4-c91a-427b-a0f2-184ee8deb1ed?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Activity goal completion puts the goal on the plot. The headline is **100%**. Day / Week / Month sits above it, with Week selected. The line runs above 200% early in the week (a 114% label marks the shoulder of that peak), falls through the 100% dashed line, and settles under it. Friday is a larger white dot, and "26 Jun" is printed under the chart as the selected day. The right axis is 0%, 100%, 200%, 500%, so the top of the scale is stretched and the 100% line sits where the eye expects a middle. Tag icons mark each day.

![Oura activity goal, a week of completion against a 100% line](resources/charts/oura-activity-goal.jpg)

[Oura, Activity goal completion](https://mobbin.com/screens/85f64354-b654-443b-a8ff-239a1b7896d9?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

A week of sleep scores is a quieter line. Average **78**, with Last 7d and Last 30d. The line starts Friday, peaks Sunday, and eases through Wednesday. Thursday has no vertex, only a dot on the baseline with the other days. The y-axis is 20 to 100, which leaves the line in the top third.

![Oura average sleep score for the last seven days](resources/charts/oura-sleep-score-week.jpg)

[Oura, Average sleep score](https://mobbin.com/screens/1584a10c-dd2e-49f5-8ad9-221602a556cb?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**Axes.** The year chart rescales when you change the grouping. That is the difference between a trend and a flat line. Named bands (Optimal, Good, Fair) replace a unitless 0–100 axis for a score. A goal line at 100% is a reference, and the 500% top tick shows the cost of a scale that has to fit one spike: the rest of the week crowds the 100% line.

**Interaction.** Months versus Days of week is a grouping control, not a date range. Last 7d versus Last 30d is a range. The Friday dot plus the date "26 Jun" is a selection without a scrubbing rule. Gains' rule-plus-capsule is more precise for a set. The date under the plot is a good fallback when the finger leaves.

**Color.** Three series, three colors, one legend, placed above the plot. The sleep-health line changes from green to yellow along its length, so color follows the band the point sits in. Activity's gold is the series you notice, which matches it being the one that moves.

**At a glance.** By month, activity had a peak and the two recovery scores did not. By weekday, activity is the line that sags and comes back. The legend is short enough to hold in your head while you look. The sleep-health chart answers "is 79 good?" without a second screen: the line ends in the Good band, under Optimal.

**For Gains.** One exercise stays one line. The three-line year chart is the pattern for a later comparison (estimated 1RM against bodyweight, or two lifts), and only with a legend of three items or fewer. Copy the rescale: the y domain should fit the points on screen, with a little padding, the way the weekday chart tightens to 70–90. A bodyweight goal is a horizontal line on the bodyweight chart, labeled with the goal weight. Sleep Health's named bands are right for a score that has cutoffs. Estimated 1RM does not have those cutoffs, so a green-to-yellow line would invent a judgment the data does not have. A missing day as a baseline dot, like Thursday on the sleep-score week, is a reasonable mark for "no set that day" on a week view. On a year view those dots become noise.

## Apple Health

Apple Health is the cleanest bar chart of a daily total, and the cleanest example of the headline changing when you touch a bar.

![Apple Health steps for a week, average in the header](resources/charts/apple-steps-week.jpg)

[Apple Health, Steps, week](https://mobbin.com/screens/92cf868c-3d1c-434b-aba1-ea52a196e03a?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Steps leads with a segmented control: D, W, M, 6M, Y. On W, the headline is AVERAGE **1,259 steps** and the range "Aug 5–11, 2025". Orange bars mark Tue, Wed, Fri, and Mon. Thu, Sat, and Sun have no bar. The y-axis is on the right, 0 and 3,000 only. Gridlines are light. The axis does not try to label the height of each bar. The headline is the summary, and a scrub is how you get a single day.

Touching Wednesday replaces the headline. It becomes TOTAL **1,535 steps**, "Aug 6, 2025", in a rounded rectangle, with a vertical rule down through that bar. The other bars stay orange. The range chips stay on W.

![Apple Health steps, Wednesday selected](resources/charts/apple-steps-scrub.jpg)

[Apple Health, Steps, a selected day](https://mobbin.com/screens/51dd8941-0326-4b0d-8f48-b5fbbcdd3539?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Month changes the bucket. M shows AVERAGE **1,495 steps** for Jul 22–Aug 21, with more bars and x labels only at 27, 3, 10, and 17. The same 0-to-3,000 axis still fits. Days without steps are still gaps.

![Apple Health steps for a month](resources/charts/apple-steps-month.jpg)

[Apple Health, Steps, month](https://mobbin.com/screens/c6701e04-13cd-40ee-825f-e98a516ff86d?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**Axes.** Two y labels. The chart is a shape, and the number you came for is in the header. X labels are weekdays on W and a few dates on M. Missing days are gaps, so a rest day is not drawn as a zero-height bar. That matches a lift: a day with no set is not an estimated 1RM of zero.

**Interaction.** The segmented control is above the number, so you set the bucket before you read it. Scrubbing does not add a second number. It changes the number already in the header from AVERAGE to TOTAL, and it names the day. Gains does the opposite: the large number stays on the latest point, and the selection is a capsule in a smaller size. Apple's swap is easier to read with a thumb on the chart. The capsule is easier to read in a chat bubble after the touch is over. Both belong: swap the headline on the exercise screen, and keep the capsule where the chart is embedded in a message.

**Color.** One orange. Selection is a rule and a change of headline, not a recolored bar.

**At a glance.** The week is four bars and three holes, tallest on Monday. You know the average is 1,259 before you care which day. The month is the same orange, denser, with a quiet patch you can see without reading the dates.

**For Gains.** D / W / M / 6M / Y changes aggregation. Gains' 1W through ALL changes which points are included and still plots every set. That is right through 1M. From 3M on, follow Health: one bar or one point per week, and let the headline stay an average or a latest, with a scrub that names the bucket. Put the word AVERAGE or the selected date in the headline so the number's meaning changes visibly. Health can get away with a y-axis of two ticks because the headline carries the value. Gains' y-axis label is the unit, which is enough if the headline is large.

## The Outsiders

The Outsiders draws a target band on the series, and it compares this week with last week on the same plot.

![The Outsiders training-load ratio against risk bands](resources/charts/outsiders-load-ratio.jpg)

[The Outsiders, Training load ratio](https://mobbin.com/screens/1dc0864e-2d72-4048-bab6-14260b48a48e?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Training Load Ratio opens with **0.83** and the date Dec 12, 2025, then a sentence: "Training load is in its sweet spot. A solid balance of stress and recovery that supports progress with low risk of injury or overtraining." The plot's y-axis is named zones: High Risk, Medium R., Optimal, and Detraining, with ticks at 1.50, 1.30, 0.80, and 0.00. A gray band marks the optimal strip. The line is labeled 0.71 at the left, dips toward detraining, spikes through the top of the band, and settles. The window is Oct 18–Nov 14, 2025, with a 4W control. X labels are 19, 26, 2 Nov, and 9.

Endurance Fitness is the same frame for a flatter series. **27 chronic load**, a sentence about building a base, and a line that barely moves, ending in a yellow dot. The axis is Good / Fair / Low and 75 / 50 / 25 / 0. A "28" sits on the line. The range menu is 7 days, 4 weeks (checked), and 6 months.

![The Outsiders endurance fitness, a flat series with an end dot](resources/charts/outsiders-endurance.jpg)

[The Outsiders, Endurance fitness](https://mobbin.com/screens/81a19adc-6846-459a-afbe-213d58275c23?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![The Outsiders range menu on the endurance chart](resources/charts/outsiders-range-menu.jpg)

[The Outsiders, Endurance fitness range](https://mobbin.com/screens/44332844-75ce-48dd-8dc9-ce95e6da1a69?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The workouts week is two charts sharing an x-axis of Sun–Sat. A blue step line climbs toward 200, with a gray step line behind it. A vertical rule on Saturday ends in an open circle on the blue line. Under that, daily bars: blue on Tuesday and Friday, gray on Thursday. A blue callout on the bar axis reads 29. The header says Nov 23–29, 2025, versus Nov 16–22, 2025. Summary tiles under the chart repeat the comparison in numbers: training load 206 against 230, duration 1h 55m against 2h 5m.

![The Outsiders workouts for one week, cumulative line and daily bars](resources/charts/outsiders-week-volume.jpg)

[The Outsiders, Workouts week](https://mobbin.com/screens/d81a7928-5359-4d12-b4e9-120918c6bec1?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**For Gains.** The sentence above the band is the pattern for any metric that has a real target. Estimated 1RM does not. A weekly volume total could, if Gains ever defines a target week. The week screen is the one to copy for a training-week summary: a cumulative line for the running total, bars for which days the work happened, and the previous week named in the header. The gray step line has no legend on this screen, so a Gains version should name it ("last week") in the header the way this screen already names the two date ranges. Three range choices in a menu (7 days, 4 weeks, 6 months) fit a detail screen better than seven chips, once the screen also has metric chips.

## Bevel

Bevel's time series is a sparkline on each lift. The radar beside it is a snapshot of the last 30 days, not a trend.

![Bevel fitness, muscle-group volume and a sparkline per lift](resources/charts/bevel-volume-radar.jpg)

[Bevel, Fitness, total volume](https://mobbin.com/screens/5e9f39ef-11f4-4dac-a75d-1106b70e9f5f?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Last 30 days, Strength. Total Volume is a menu. The radar labels each wedge: Arms 3,422 kg, Chest 2,01K kg, Back 2,36K kg, Legs 8,44K kg, Shoulders 1,91K kg, Core 690 kg. Legs is the cyan wedge and it dominates. The other wedges run from yellow through green. Under that, Strength Progression lists Arm Circles (bodyweight, 6 sessions), Back Squat (barbell, 6 sessions), and Bench Press (dumbbell, 6 sessions). Each row has a tiny line and a blue dot at the end. Arm Circles and Back Squat rise. Bench Press dips, then rises.

The same radar with Workout Frequency selected turns into an even teal disk: every group reads 7 sessions. The sparklines underneath do not change. The menu is the control. The chart is allowed to say "these are equal."

![Bevel fitness, the same radar showing workout frequency](resources/charts/bevel-frequency-radar.jpg)

[Bevel, Fitness, workout frequency](https://mobbin.com/screens/8afe35f5-23d2-4fb4-873a-74f68efceb86?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Cardio on the same screen uses sparklines for a judgment. Cardio Load is 13, the line is flat and then spikes, and the word under the number is Overtraining in pink. HRR is 69 bpm, Superior, with a short sparkline. The volume radar below is a sparser month: Chest 371 kg, Arms 690 kg, Back 445 kg.

![Bevel fitness, cardio sparklines above a quieter volume radar](resources/charts/bevel-cardio-sparklines.jpg)

[Bevel, Fitness, cardio](https://mobbin.com/screens/70391296-e949-458c-aa02-d4d0dd63df76?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**For Gains.** The log of exercises is a list with no shape. A sparkline and an end dot on each row would show direction before you open the chart. Six sessions is enough history for that line to mean something. The radar is a 30-day balance check across muscle groups. It is useful next to the list and useless as a replacement for the per-lift chart. The frequency disk is a reminder that a balanced chart can look empty of news. The numbers (7 and 7 and 7) are doing the work the shape cannot. Color a word like Overtraining only when the app has a real threshold. A sparkline spike alone should not turn a 1RM red.

## Nike Run Club

Nike Run Club puts the period total in enormous type and uses the bars as the breakdown.

![Nike Run Club, last week of mileage with values on the bars](resources/charts/nrc-week-miles.jpg)

[Nike Run Club, Activity, week](https://mobbin.com/screens/990cfe5c-7b29-4608-a26f-6797264cf2fd?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

W / M / Y / All, with W selected and a "Last Week" dropdown. **39.5** Miles. Under it: 9 runs, 10'03" average pace, 6:37:18 time. The bars are orange. Monday 7.5, Tuesday 3.1, Wednesday empty, Thursday 19.9, Friday 9.0, weekend empty. The y-axis on the right runs 0 to 24. The tall bars carry their own labels, so you never have to trace Thursday across to the axis.

Month keeps the same header and drops most of the bar labels. September 2025 is **42.5** miles, 10 runs, 9'49" pace, 6:57:18. Bars cluster after the 21st. One bar is labeled 8.5. The x-axis is 1, 7, 14, 21, 28, 30. The axis still goes to 24.

![Nike Run Club, September mileage](resources/charts/nrc-month-miles.jpg)

[Nike Run Club, Activity, month](https://mobbin.com/screens/b689bdd6-045d-4e4d-8785-ef053793b835?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**For Gains.** Label the mark when the range has a handful of points, and stop labeling once the range is a month of daily marks. The secondary line (runs, pace, time) is the right place for context that is not the series. Gains' average and difference already occupy that slot. The huge period total is Strava's idea again, and Nike commits to it harder: the number is the screen.

## adidas Running

adidas draws the same week as a cumulative area and as bars, and the two pictures disagree until you notice what each one totals.

![adidas Running statistics, cumulative distance and duration](resources/charts/adidas-distance-area.jpg)

[adidas Running, Statistics, area](https://mobbin.com/screens/e760219d-f67c-45c1-811c-9da59b79da1b?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Distance is **11.2 km** for Dec 1–7, 2024, with a blue tick beside the title. A chart icon and a table icon sit at the right. The area climbs from Sunday to Monday and is flat through Saturday. The y-axis is 0 to 12 km. A scrub on Wednesday shows a black tooltip, "11.2 km / Wed, Dec 4", and a dashed rule. The tooltip is the running total, which had already reached 11.2 km on Monday. Duration underneath is the same shape in green: **56 min**, flat after the early rise, on an axis of 0 to 1 hour.

The bar version of distance, on the same screen layout, is a single blue bar on Monday. The rest of the week is empty. Duration on that screen is still the cumulative area, because each chart has its own chart-or-table toggle.

![adidas Running statistics, the same distance as one Monday bar](resources/charts/adidas-distance-bars.jpg)

[adidas Running, Statistics, bars](https://mobbin.com/screens/ebf3ba39-bf33-4e3c-b5c2-fee4d474bdcd?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**For Gains.** A cumulative area is a running total. It will look like a steady week when the work happened on one day. Bars tell you the day. Estimated 1RM is neither a sum nor a cumulative total, so the area under it has the same problem in a quieter way: the filled region is not a quantity of training. If a weekly volume chart is added, prefer bars, or pair a cumulative line with daily bars the way The Outsiders does. The tooltip-on-the-point is a third selection style, after Hevy's rewritten title and Apple's rewritten header. It works on a tall plot. On Gains' chart height, the header swap costs less space.

## Lifesum

Lifesum is a weight chart with a goal, including the awkward cases of one point and a projected ending.

![Lifesum goal progress, weight over three weeks with the latest point labeled](resources/charts/lifesum-goal-progress.jpg)

[Lifesum, Weight goal](https://mobbin.com/screens/b8edfe1c-6909-44aa-b34b-19d97b0a3509?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The screen says "You've lost 0.2 lbs" and shows a bar from 151.7 lbs to a goal of 149.5 lbs. The chart under that is a green area, "Goal progress", "tracked via Apple Health". The y-axis is 145.5, 149.7, and 153.9 lbs. The x-axis is 07/01 to 21/07. Dots mark the samples. The line holds, drops to the bottom gridline, holds, spikes to the top, and settles. The last point wears a green pill: **151.5 lbs**. The goal bar and the chart are separate, so the 149.5 goal is not a line on the plot. The spike to 153.9 is the shape you see first, and the "lost 0.2 lbs" sentence is about the endpoints.

A single reading is a dot and a pill, on a grid of 69, 70, and 71 kg. There is no line. The pill reads **70 kg**. The goal (60 kg) is stated above the chart, not on it.

![Lifesum goal progress, one weight reading](resources/charts/lifesum-single-point.jpg)

[Lifesum, Weight goal with one reading](https://mobbin.com/screens/acd606ff-f5d6-40ab-91a6-f7f094799472?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The plan screen draws history and the goal as two different strokes. A green line falls from July to a dot in August, then a dark green horizontal runs through September. Under it, the goal is **60 kg**, and the copy says the goal date is 30 June 2027. The axis you can see is Jul, Aug, Sep.

![Lifesum plan, a falling line joining a flat goal](resources/charts/lifesum-goal-projection.jpg)

[Lifesum, Goal plan](https://mobbin.com/screens/387e3e82-0f43-495e-b0c7-2596f690de3f?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

**For Gains.** The pill on the last point is the callout Gains puts in a capsule, moved onto the mark. That works when nothing is selected and the latest point is the one you mean. A single bodyweight dot with a tight axis (one kilogram of padding) is the screen Gains currently replaces with "Save another to see the change." Draw the dot. Keep the sentence. The goal should be a line on the same plot as the readings, in a second color, the way the plan screen uses dark green for the flat goal and bright green for the history. Leaving the goal in a separate bar, as the progress screen does, makes the spike to 153.9 and the sentence "lost 0.2 lbs" argue with each other.

## What to change in Gains Chat

These are the changes the five strongest charts support. They fit the card that already exists.

1. **Make the headline the selected point.** Hevy and Apple Health both do this. On the exercise screen, scrubbing should replace the large estimated 1RM with the selected set's value and date, in the series color. Keep the capsule for a chart embedded in the chat, where the finger is gone.
2. **Drop the area fill on a max, and tighten the y-axis.** Hevy's deadlift line is readable because nothing is filled and the axis starts at 80 kg, not at 0. Oura rescales the same series when the grouping changes. Pad the domain to the points on screen.
3. **Aggregate long ranges.** WHOOP's six-month steps chart is a clump of bars at the right edge. From 3M through ALL, bucket sets by week. Apple Health's D / W / M control is the model: the headline says whether you are looking at an average or a selected bucket.
4. **Color the delta, and say it in one sentence.** WHOOP's green "184% vs. prior week" and red "32% vs. prior week", plus the sentence under the number, are the change sentence Gains already has. Color the signed difference. Add the plain sentence Strava puts under the chart, using the selected range's name.
5. **Split "max" from "sum".** Hevy's deadlift and Hevy's routine volume are different charts. adidas' cumulative area hides a one-day week that the bar chart shows immediately. A weekly volume view, if it is added, should be bars or a step line plus bars, as on The Outsiders' week screen. It should not be an area under the 1RM line.
6. **Sparkline the exercise list.** Bevel's strength rows show six sessions as a line and an end dot. That is the right preview on the log, in front of the full chart.
7. **Draw one bodyweight point.** Lifesum and Hevy both plot a single dot on a tight axis. Gains waits for a second reading. Show the dot, keep the sentence that asks for another, and when a goal exists, draw it as a second stroke on that same plot.
