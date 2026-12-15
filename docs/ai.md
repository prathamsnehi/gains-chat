# Logging and questions

The composer sends each message as written to the agent. The model interprets questions, conversational requests and workout shorthand such as `bp 155 5`. It can look up exercise aliases, ask which set to keep, or propose a change. Chat requires a connection to the agent.

The exercise-page question field has read-only access. In the main composer, the model uses lookup tools for questions and selects a logging tool for clear, complete requests to record a new set. The phone validates and saves new sets immediately. Corrections, deletions, bodyweight readings and Undo require a tap. Exercise creation uses an approval form. Recent chat supplies record references, and the phone rechecks snapshots at confirmation time.

## Request and response

The iOS client posts to the Firebase HTTPS function configured in Info.plist. Debug builds omit App Check. Release builds request a token through App Attest. The function currently accepts requests without a token.

- Online turns use TokenRouter Responses with streaming, sequential tools and storage disabled. Version 3 selects tools available to the composer, the read-only entry point, or the continuation after exercise creation. Earlier clients retain their tool schemas. The phone verifies tool names, arguments, record IDs and approval locally.
- Context includes up to six recent user turns, bounded earlier actions and current record references. The phone excludes legacy local-only turns. History is newest first. Same-day numbers count from the earliest entry. Exercise and set lookups page by offset.
- A form can create an exercise and return its ID for the pending log. Stop and Cancel release the waiting request. Only completed output enters the transcript. Retry keeps the original permissions and becomes read-only once the workout change is committed.
- Automatic summaries use the separate read-only Chat Completions route with measurements from up to five top sets. They never have access to tools.

## Recovery

The phone saves a proposed or pending action on a local chat line, then commits the workout changes in a single Core Data save and updates the same line with the outcome. A pending line after relaunch is reconciled against the stored records. Conflicts require review. Undo checks the current records against the saved snapshots, including all members of a group. Only workout data syncs through CloudKit.

The Cloud Function has no direct write access to the workout database. The provider key stays in the Firebase secret TOKENROUTER_API_KEY. Debug tool diagnostics record names, outcomes and elapsed time without arguments or conversation text.
