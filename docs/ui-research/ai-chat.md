# AI chat UI

Ten iOS apps whose product is a conversation with an AI. Captured from Mobbin on December 12, 2026, for Gains Chat. Each screenshot below is a file in this repo. Mobbin's image links expire, so nothing here hotlinks them. The black "curated by Mobbin" bar, and the 9:41 status bar, are the capture chrome.

Gains already opens on a transcript. The person types, dictates, adds an exercise, or sends, and Stop replaces send while a turn is in flight. A saved set stays in the thread as a record card. A question can carry history, a chart, follow-up choices, or Retry. Consent sits above the composer until the online assistant is allowed. The user line is a pale blue bubble on the right. The assistant line is plain text. Palette is system blue on the grouped background.

The three strongest references are Claude, ChatGPT, and Perplexity. They treat the answer as a document, keep the user's words as the only bubble, and put tools in the composer or in a card inside the column. Copilot, DeepSeek, and Dot are the next clearest. Gemini, Grok, Meta AI, and Pi are real chat products with one or two ideas worth taking and a few habits worth leaving alone.

## Claude

Claude is the closest overall reference. The canvas is a warm off-white. Color shows up in one place, a terracotta asterisk, and almost nowhere else.

The empty thread is a mark and a name, centered, with a large empty field around them. The greeting is "Lex returns!" under the asterisk. The composer is a white card: the line "Chat with Claude", a plus, a "Sonnet 4.6 Low" pill, a mic, and a black waveform button. An upgrade row, "Get more with Claude Pro" and an Upgrade button, is stacked on that same card. The upgrade is the weak part. It spends the quietest screen in the app on a promotion.

![Claude empty thread, terracotta asterisk, and composer card](resources/ai-chat/claude-empty.webp)

[Claude empty thread](https://mobbin.com/screens/be3c902d-eb8d-42b0-b6bc-847ae95e05b2?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

In a thread, the user's sentence is a light gray pill, right aligned, with comfortable horizontal padding and a short height. The assistant has no bubble. "Day 1" is a bold heading with a small sunrise mark, meal names are bold, and the method is a paragraph with real line height. A gray card of questions and answers sits in the column before the prose: foods to avoid, and how long the person will cook. That card is the pattern for a logged set or a clarifying question. It is structured, inset, and still in the same scroll as the answer.

Small action icons (copy, play, thumbs) sit under the user pill on this screen. They are easy to miss, and they belong under the answer more than under the question. The composer changes its placeholder to "Reply to Claude", keeps the model pill, and swaps the waveform for a black stop square while the reply is open. The last lines of the meal plan scroll underneath the card, and a down chevron floats just above it. The field should not cover the last line of a plan.

![Claude thread with a Q and A card and an unbubbled meal plan](resources/ai-chat/claude-thread.webp)

[Claude meal-plan thread](https://mobbin.com/screens/aa347de2-b40a-4fbe-9607-b4cf90f3c251?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The plus opens a sheet titled "Add to Chat". A camera tile and a photo strip sit on top. Under that, grouped rows: Add files, Add to project (None), Tool access (Auto). Web search is its own capsule with a blue toggle, on. Connectors is another capsule. The sheet is how a composer grows past one action without turning the field into a toolbar.

![Claude Add to Chat sheet](resources/ai-chat/claude-tools.webp)

[Add to Chat](https://mobbin.com/flows/4bf99c87-ab26-48dd-ba9c-03650ac1a898?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp), screen `94918e43-0dfb-4fc1-9979-4b6c23f487ed`

Take the warm paper, the unbubbled answer, the gray Q&A card, the model pill inside the field, and the stop square. Leave the upgrade card off the empty canvas. Keep consent where Gains already has it, one line above the composer. If "add an exercise" ever shares the plus with a photo or a history lookup, use this sheet, not a second row of icons.

## ChatGPT

ChatGPT is the reference for a long answer that still feels like a page.

The empty capture is mostly white space. A faint knot logo sits in the middle. Two gray cards rest just above the composer: "Create a cartoon illustration of my pet" and "What can ChatGPT do and how to get started". A "Get Plus" pill is centered in the nav. This composer is an older row: camera, photos, files, a "Message" pill, a mic, and headphones. The thread captures below use a different composer, one pill. Copy the empty state's two cards and the faint mark. Copy the pill from the thread, not this icon row.

![ChatGPT empty state with two suggestion cards](resources/ai-chat/chatgpt-empty.webp)

[ChatGPT empty state](https://mobbin.com/flows/86f171f6-2b2c-498b-a76d-fd21dd493a10?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp), screen `f7e6514e-4106-4b5a-8c37-1b86aa42a9f1`

In the thread, short user lines sit in pale gray bubbles on the right. In this capture the user text is italic and quoted ("Hi.", "Explain to me what I see UX design."). The assistant is roman, full width, no fill, with a loose measure. Icons appear only under the assistant: copy, thumbs, share, and on the longer reply a speaker. The composer is a single white pill: plus, "Ask ChatGPT", mic, and a black circle with a waveform. Nothing else competes with it.

![ChatGPT thread, gray user bubbles, plain assistant text](resources/ai-chat/chatgpt-thread.webp)

[ChatGPT thread](https://mobbin.com/screens/10f190d9-afcf-456a-b86b-ceadedcc14ab?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

A sourced answer keeps the same column. A status sentence comes first ("I'm checking the current description…"), then a gray disclosure, "Thought for a couple of seconds". The body is ordinary paragraphs. Each claim ends with a small gray pill: "Mobbin +2", "Mobbin", "Mobbin +1". The action row gains a "Sources" label with two tiny favicons. The pill is the citation. It does not highlight the sentence.

![ChatGPT answer with inline source pills](resources/ai-chat/chatgpt-citations.webp)

[ChatGPT citations](https://mobbin.com/screens/8cf567ec-633b-4d0b-81b8-4e05de5fdb9c?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The sources list is a sheet, not more thread. A large title, then a card with Sources and "Activity · 15m", then "Citations · 23", grouped by domain. Each domain has a favicon and numbered excerpts. A research turn puts the write-up in a document card inside the thread: blue doc icon, title, download, expand, and superscript numbers on the figures (4.9, 2.3, 1.5). Above the card, one line: "Research completed in 15m · 23 citations · 0 searches". The composer grows a blue "Research" chip that can be dismissed, the plus steps outside the field, and the placeholder becomes "Get a detailed report".

![ChatGPT sources sheet grouped by domain](resources/ai-chat/chatgpt-sources.webp)

[ChatGPT sources](https://mobbin.com/screens/57a5fc2b-4f37-4b1b-9006-579e4a3df0c7?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![ChatGPT research card inside the thread](resources/ai-chat/chatgpt-research.webp)

[ChatGPT research card](https://mobbin.com/screens/7fd897fd-d03d-4191-8eb1-b84552e57c3a?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Take the single pill composer, the one-line "thought for a moment" disclosure, the gray source pill, and the document card with a title and one or two actions. Gains' chart and history table already play the role of that card. A long source list, if a training claim ever needs one, belongs in a sheet. Leave the Plus promotion and the older icon-row composer.

## Perplexity

Perplexity is the reference for citations and for the next question.

The empty screen is white. The word "perplexity" is a faint watermark. The top bar is an avatar, Search, Computer, and a files button. The composer is a card: "Ask anything…", plus, a Model pill, a small tool glyph, a mic, and a teal waveform button. The top bar is busier than Claude's or ChatGPT's. The field itself is calm.

![Perplexity empty screen and composer](resources/ai-chat/perplexity-empty.webp)

[Perplexity empty screen](https://mobbin.com/flows/6bd0be5b-c1ff-4c06-aaf3-ac0e5f91203f?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp), screen `f1fbcc17-9ce6-48bb-b9f4-a8a7db2f27c3`

The thread puts the query in a gray pill on the right ("matcha latte recipe"). Under it, "2 steps completed" on the left and a small perplexity mark on the right. The recipe is a document: a lead paragraph, a "Hot recipe" heading, an Ingredients line, and bullets. Source chips sit at the end of the sentence they support: loveandlemons +1, drink-milk +1, naokimatcha +2, youtube +1. They are the same gray as ChatGPT's pills, and they are specific to the line. A down chevron floats over the last bullet, and the composer reads "Ask a follow up…" with the mic inside the pill and a pencil-plus button outside it.

![Perplexity recipe with inline source chips](resources/ai-chat/perplexity-thread.webp)

[Perplexity recipe thread](https://mobbin.com/screens/b7355c29-b0a6-40f7-b41e-cba3c173428a?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

At the end of the answer, an action row (share, download, refresh, copy) leads into "10 sources" with overlapping favicons. Related questions are full-width rows with a corner arrow, not a wrap of pills. A toast, "Saved to Recipe", sits above the composer. Gains' follow-up choices are already this kind of row, with a chevron. Keep them. A short mode ("show the chart", "same weight") can be a chip. A real next question should stay a row.

![Perplexity follow-up rows and a saved toast](resources/ai-chat/perplexity-followups.webp)

[Perplexity follow-ups](https://mobbin.com/screens/42c044fd-ac4e-4cfc-abd9-b369573a26d3?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Deep research is a sheet of work in progress. "Deep research" with a Pro badge, then a checklist: gathering, searching, and expandable Insights. Open insights are bordered cards of one paragraph each. Collapsed rows stay a single line with a chevron. For a set log, the checklist is too much. The weight to copy is "2 steps completed": one line while history or a chart is being built, then the card.

![Perplexity deep research checklist and insight cards](resources/ai-chat/perplexity-research.webp)

[Perplexity deep research](https://mobbin.com/screens/de4e581f-945f-4abf-8be4-583c7bee04d5?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Take the inline domain pill, the "N sources" cluster, the full-width next question, and the one-line step count. Leave the mode cluster in the nav (sparkle, globe, image, video) off a training chat.

## Microsoft Copilot

Copilot's empty screen is the best greeting of the ten. The background is a warm off-white that fades slightly toward peach. The nav is a menu, "New conversation", and a compose icon. The greeting is huge, left aligned, and high on the page: "Hey Sam, how can I help?" The rest of the screen is empty until a horizontal row of white chips just above the composer. On the attach screen the chips read "Write a first draft", "Get advice", and "Learn something". On the plain empty screen the first chip is clipped by the left edge, so the row scrolls. The composer is a white card: "Message Copilot", the Copilot mark, a "Quick" menu, plus, and a mic. Plus opens a small popover, Upload photo and Upload file, rather than a sheet.

![Copilot empty conversation](resources/ai-chat/copilot-empty.webp)

[Copilot empty conversation](https://mobbin.com/screens/22fc091d-197d-43d5-a093-a9616321ef05?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

![Copilot attach menu over the empty conversation](resources/ai-chat/copilot-attach.webp)

[Copilot attach menu](https://mobbin.com/screens/231c3d21-0b02-41bc-a36c-1d90d3337b41?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

The thread starts with a "Today" rule and one gray line, "Copilot may make mistakes." The user's prompt is a peach block that spans the column, text left aligned inside it, not a small bubble on the right. The answer is full width. Citations are superscript circles, 1 and 2, at the end of a sentence. While that answer is in progress the composer shows "Think Deeper" and the mic has become an orange stop square.

![Copilot thread with a peach prompt block and superscript citations](resources/ai-chat/copilot-thread.webp)

[Copilot thread](https://mobbin.com/screens/2390a862-3b66-4754-ba18-788b3ea2af46?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Take the large greeting, two or three starters, the one-line disclaimer, the day rule, and the superscript when a number needs a source. The peach block is the part to skip. A long training note reads better as a small bubble on the right, which Gains already uses, than as a banner. The clipped chip row is a warning: starters should fit, or the first one should be fully on screen.

## DeepSeek

DeepSeek's finished answer is a clean document, and its thinking state shows why the trace should stay collapsed.

The user prompt is a pale blue pill, sitting toward the right: "Create a 7-day healthy meal plan". The answer has a title, "7-Day Healthy Meal Plan", a short intro, a "Monday" heading, and bullets with bold meal labels. No assistant bubble, no avatar, no action row on this screen. The composer is a large rounded card. Placeholder: "Message or hold to speak". Inside the card, a Think chip and a Search chip, then plus, a voice icon, and a blue circular send.

![DeepSeek meal-plan answer and composer](resources/ai-chat/deepseek-answer.webp)

[DeepSeek answer](https://mobbin.com/screens/9fa85a22-a24c-4224-a3db-6c40827c1db4?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

While it is still working, the nav title becomes "7-Day Healthy Meal Plan Guide", with "AI-generated response, for reference only." in gray underneath. "Thought for 5 seconds" expands into a long gray monologue behind a vertical rule: the model talking about variety, macros, and tone. Think is filled blue. Search stays an outline. The monologue pushes the actual plan off the screen. ChatGPT's single gray line does the same job without the essay.

![DeepSeek expanded thinking trace](resources/ai-chat/deepseek-thinking.webp)

[DeepSeek thinking](https://mobbin.com/screens/75233c29-f56c-4af8-b200-c0549a2827ca?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Take the titled answer, the bold labels in a list, and chips inside the composer for a control that changes the turn. Hold-to-speak in the placeholder matches a log someone will dictate between sets. Leave the open reasoning trace collapsed. One disclaimer line is enough, and Copilot's placement under the day rule is quieter than a subtitle on every title.

## Dot

Dot, from New Computer, is the quietest transcript. There is almost no chrome: a back arrow and an overflow menu. The ground is a pale pink gradient, lighter at the top. Assistant text is black, full width, in a comfortable measure, with paragraph breaks and no bubble. A centered gray timestamp, "Today at 9:04 AM", splits the morning note from the earlier introduction. The composer is a white pill, "Share with Dot…", with plus on the left and a waveform on the right.

![Dot thread with a centered timestamp](resources/ai-chat/dot-thread.webp)

[Dot thread](https://mobbin.com/screens/77e8b18e-9982-4f47-80eb-25834ac75c7b?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

User replies are small white bubbles on the right ("sure!", "yes, it's perfect!"). Sources are a single pill, "Source" or "Sources", with a chevron, sitting under the paragraph they belong to. They are easier to miss than Perplexity's inline chips, and they are also calmer.

![Dot thread with source pills](resources/ai-chat/dot-sources.webp)

[Dot sources](https://mobbin.com/screens/7fbb442e-88dd-497a-a36a-2b2f2dd5ef37?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

A photo about to be sent sits in a pink tray above the field, thumbnail with an X. The waveform becomes an up arrow once there is something to send. Another timestamp, "Today at 11:30 AM", marks a later proactive note ("I see you've got some focus time scheduled").

![Dot composer with a photo attached](resources/ai-chat/dot-attach.webp)

[Dot attachment](https://mobbin.com/screens/9ccefc4e-6c21-4bdd-a175-860ee64e1ebc?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Take the air, the type size, the centered time, and the attachment tray with a clear remove. Leave the gradient and the messages that arrive on their own. Gains is a log. It should speak when asked, and when a set has just been saved.

## Google Gemini

Gemini's empty state is a name, a question, and four pills. "Hi Alex" in a lighter weight, then "Where should we start?" The pills are left aligned and white: Create image, Create music, Help me learn, Write anything, each with a small picture. The ground is a cool light gray. The composer is a white sheet from the bottom: "Ask Gemini", plus, a tool glyph, a Fast pill, a mic, and a sparkle waveform.

![Gemini empty state with four starter pills](resources/ai-chat/gemini-empty.webp)

[Gemini empty state](https://mobbin.com/screens/9690ddb3-faf3-4b2a-baf9-ad2c105948d5?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

In a thread the user bubble is light gray and right aligned, and a photo of a yoga pose sits above it, also on the right. The assistant opens with a blue spark and "Analysis", a disclosure, plus a speaker on the far right. The body uses bold for the pose name and for "Why It Works", then bullets. A down chevron overlaps the last line, same problem as Claude: the composer covers the end of the answer.

![Gemini thread with an Analysis disclosure](resources/ai-chat/gemini-thread.webp)

[Gemini analysis thread](https://mobbin.com/screens/04c95565-8316-4576-9184-3a70311a90cc?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

A generated image is a large rounded rectangle in the column. Under it, a "Sources" pill with a link icon, then thumbs, redo, share, and the line "Gemini is AI and can make mistakes." The composer placeholder changes with the tool: "Describe your image", and a blue image chip with an X sits beside plus. Fast and the mic stay.

![Gemini image result with a Sources pill](resources/ai-chat/gemini-sources.webp)

[Gemini sources](https://mobbin.com/screens/9d6659f6-279f-4ee7-9cd8-aa31ab4be0cc?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Take the two-line empty greeting, the Analysis disclosure as the name of a tool that is running, and the Sources pill under a picture. A form-check photo can sit on the right with the question, the way this yoga photo does. The image-generation chip and the four creative starters are a different product than a training log.

## Grok

These screens are Grok's chat inside the X app. Mobbin files them under X. The X tab bar (home, search, Grok, notifications, messages) is part of every capture, and it is the main reason this column is less calm than Claude or ChatGPT.

The empty state has a faint compass watermark. A promo card sits at the top, "Introducing Grok 4.1", with a thumbnail. Under the watermark, three tiles scroll sideways: Create Images, Edit Image, Try Voice Mode. The composer says "Ask anything", with a paperclip and a black Speak pill. The nav is an avatar, Auto, history, and a new-chat pencil.

![Grok empty state inside X](resources/ai-chat/grok-empty.webp)

With text in the field, a black up-arrow appears to the left of Speak. Speak stays. Send is an extra control, not a replacement, until the turn is actually running.

![Grok composer with a draft and a send button](resources/ai-chat/grok-draft.webp)

The finished answer is a document. A "Bottom line" heading, a paragraph, then a question back to the reader. An icon row sits under it: rewrite, copy, share, refresh, thumbs up, thumbs down. Two chips follow: "Think harder" and "Explain time-reclaiming assistants". The composer returns to Ask anything and Speak.

![Grok answer with follow-up chips](resources/ai-chat/grok-followups.webp)

[Grok in X](https://mobbin.com/flows/26a5a345-d3f3-47d5-9ab9-63701f486740?tab=screens&utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp). Empty is screen `b3ce8fb3-b5a2-4a13-9d65-5feb1656f4cd`, the draft is `4c7b05b2-d8fa-4228-8863-42ded662b362`, and the answer is `4768d14c-96e1-4522-8b0a-f0f4eab11090`.

Take the unbubbled answer, the short follow-up chips, and Speak as a labeled voice button if the mic icon is ever unclear. Leave the promo card, the mode tiles, and any tab bar. Gains already keeps Chat as the whole screen, with the sidebar out of the way. That is the right call. Send should replace the idle voice button while a draft exists, or sit in the same slot, so the thumb has one primary control.

## Meta AI

Meta AI's thread is mostly the same document pattern, with two problems that are easy to see.

The user line is a gray bubble on the right. The assistant is full width and unbubbled, and it ends by offering a next step. On this screen the answer begins with the literal label "[cheerful]". That is a stage direction that leaked into the transcript. Three small icons sit under the answer: copy and two feedback marks. The composer is "Ask anything…", plus, a Fast menu, a mic, and a waveform. Under a hairline, a second bar holds a colored orb, a play button, and a glasses icon.

![Meta AI thread with a mode bar under the composer](resources/ai-chat/meta-thread.webp)

[Meta AI thread](https://mobbin.com/screens/74ff3d32-f5fd-4a4a-b631-3b6075030cd2?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

A longer answer starts with "Thought for 5.9 sec" in gray, then bold lead-ins on bullets. A small info mark sits at the end of one bullet, a citation the size of a period. The composer placeholder shortens to "Reply…". The same orb, play, and glasses bar stays underneath, so the thumb has two rows to choose from.

![Meta AI answer with a thought line](resources/ai-chat/meta-answer.webp)

[Meta AI answer](https://mobbin.com/screens/87770f07-d7e4-4b3d-a837-d72859df7521?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Take the one-line "Thought for 5.9 sec". Leave the second bar, and never print a tone tag in the transcript. Gains' composer is already one row: plus, mic, send. Keep it that way.

## Pi

Pi is a companion chat, and the UI is built for that. The canvas is cream. "Home chat" and the assistant's text are a dark green. The user bubble is a slightly deeper cream, right aligned. Hairline rules carry "Yesterday" and "Today" in the center of the line. Under each assistant turn, a copy icon and a small reaction (a smile, then a lightbulb in a circle). The composer is a white pill, "What's on your mind?", with a green phone button instead of a send arrow.

![Pi thread with day rules and green body text](resources/ai-chat/pi-thread.webp)

[Pi thread](https://mobbin.com/screens/16427281-f1f9-4255-862d-e6497b14ce84?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Voice mode replaces the composer with four circles over a green wash: more, captions, mic, and close. In that capture one user turn is split across two bubbles, "I'm working on a design project right now, and it's" and then "really been enjoyable." A set, or a dictated note, needs to stay one bubble.

![Pi voice controls and a split user message](resources/ai-chat/pi-voice.webp)

[Pi voice](https://mobbin.com/screens/f98ed11f-3f9f-4df1-b2fd-402633fb8839?utm_source=cursor&utm_medium=ai-assistant&utm_source_platform=mcp)

Take the day rules. A log that crosses midnight should grow a hairline with the day, the way Pi does, or a centered time the way Dot does. Leave the green body text. A week of sets is easier to scan in black on a neutral ground. Leave the phone button. Gains already has a mic inside the composer and a spectrum while dictation is live, which is the better fit for a note between sets.

## What to take into Gains

The strong apps agree on the column. The assistant is the page. The person is the only bubble, small, on the right, in a neutral or barely tinted fill. Gains already does the unbubbled assistant and the right-hand bubble. The pale blue wash can stay, as long as it stays pale, so a typed set is distinct from a card without becoming a banner like Copilot's peach block.

The composer is one capsule. Plus, a field, mic, and a send control that becomes a stop square while the turn is running. Claude, Copilot, and ChatGPT all do that swap. A mode chip belongs inside the capsule only when it changes the turn, the way DeepSeek's Think and Search do. Meta AI's second row under the field is the one to refuse.

Structured results stay in the column as cards. Claude's Q&A card, ChatGPT's research card, and Perplexity's insight cards are the same idea as a logged-set card, a history table, or a chart. Follow-up choices stay full-width rows, which Gains already uses and which Perplexity confirms. Chips are for short modes, like Grok's "Think harder".

If a number needs a source, put a gray domain pill at the end of the sentence, or a superscript, and put the list in a sheet. ChatGPT and Perplexity both do the pill. Copilot does the superscript. One line is enough while a tool runs: "Thought for a couple of seconds", "2 steps completed", "Thought for 5.9 sec". DeepSeek's open monologue is the version to avoid.

The empty screen is a sentence and two or three starters above the composer. Copilot's greeting and Gemini's pills are the models. Consent stays one line above the field, the way Copilot's "may make mistakes" does. A day rule, from Pi, belongs when the transcript crosses midnight. An attachment sits in a tray on the composer, with an X, the way Dot does it.
