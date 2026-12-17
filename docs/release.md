# Gains Chat delivery

## Everyday work

Use Node 24+, Git and the repository owner's authenticated GitHub CLI. For a
normal change, the agent handles the entire beta release. If the user requests
local work only, stop before pushing. For a draft only, open a draft targeting
`beta` and stop before running the release helper, which marks drafts ready.

1. Run `git fetch origin beta --tags` and `git switch --no-track -c feat/<name> origin/beta` with a descriptive branch name.
2. Implement the change. For app changes, [choose one version bump](#choosing-the-app-version) and update `ios/TestFlight/WhatToTest.en-US.txt` with nonprivate test steps.
3. Run the relevant tests. For release automation run `node --test scripts/release/*.test.mjs`. Review the diff, commit only intended files and run `git push -u origin HEAD`.
4. Run `./scripts/testflight` from the clean feature checkout. A feature push alone starts no checks. The helper opens or reuses the beta PR, waits for CI, verifies the owner and tested head, squash-merges, then watches the beta workflow. Keep the helper running through the merge. After merge the cloud workflow continues independently.
5. Report the PR link, verified beta SHA, delivery result and what to try. For a new app build, report the version and build number only after Personal access is verified. If the helper says `No new app build`, the displayed TestFlight version belongs to an earlier commit.

| Change | After merge to beta | After owner promotion to main |
| --- | --- | --- |
| App, project or GainsCore runtime | Personal TestFlight | Manual App Store archive |
| Function runtime or dependencies | Deploy beta chat | Deploy production chat |
| Both | Verify chat first, then deliver app | Deploy production chat only |
| Tests, documentation, tooling | Checks only | Checks only |

## How beta verifies a merge

The PR runs `ios`, `functions` and `gains-core`. Its `beta-pr-<number>-tree-<hash>`
job records the Git tree of the checkout GitHub tested, including the base changes.
Squashing changes the commit ID even when all file contents match.

On a beta push, open **Internal TestFlight → verify** to see the decision.
The workflow checks the merged owner PR, the successful Test workflow for its
head, all three job results and the recorded tree. If they match the beta
checkout, `checks` is intentionally skipped. Missing metadata, a different tree
or a GitHub lookup error causes a full test run. Failed fallback tests block
delivery. Both paths still require the current beta head, owner authorization,
version checks and applicable deployment verification. No manual skip is needed.

The production chat workflow runs its own checks on main. Each release compares
against verified history, so a change awaiting delivery after a failure can still ship
with the next push. Release tags identify the precise Apple input. Protected
`verified-app-<sha>-<build>`, `verified-beta-<sha>` and `verified-production-<sha>`
tags record successful delivery. The initial baseline is the verified
3.0.0 (1) preview from commit `6c054d8`. Beta uses the real private iCloud
store. Keep new chat APIs compatible with installed versions. Preserve workout
data by updating in place. CloudKit schema changes require separate approval.

## Choosing the app version

The agent chooses one bump for the combined changes since the last successful
TestFlight release. Prepare it on the feature branch before the final commit
and tests. Include the updated Xcode project with the change.

| Change | Preparation | Example |
| --- | --- | --- |
| Bug fix, small polish, or maintenance | `./scripts/testflight version patch` | 3.1.1 → 3.1.2 |
| New feature or meaningful improvement | `./scripts/testflight version minor` | 3.1.1 → 3.2.0 |
| Owner explicitly requests the next major | `./scripts/testflight version 4.0.0` | 3.1.1 → 4.0.0 |

Use patch when uncertain. Even a large redesign needs explicit user direction
to advance the major. For ordinary previews run `./scripts/testflight`.
For a major release the helper also writes the exact approval marker in
`ios/TestFlight/MajorVersion.txt`. Include that file in the tested commit.
The workflow checks the version before it tags the candidate and verifies
the final Apple version, internal audience and Personal group.

## Promotion

When requested, run `./scripts/testflight promote`. It copies the exact verified
beta tree to a fixed `promote/<sha>` snapshot based on current main and opens
a PR. Review the changed files and TestFlight version. Only the owner merges
on GitHub. If main changes, prepare a new promotion from a synchronized beta.
Never update the snapshot to include later beta work. The first owner merge
synchronizes production chat. Subsequent merges update chat only when the
deployed source needs to change.

Wait for the **Production chat** workflow before manually archiving the merged
main commit with the **GainsChat** scheme and Release configuration. Verify
the production endpoint and plist. The owner handles the App Store upload,
review submission and public release. Nothing on main starts Xcode Cloud
or TestFlight. Production deployment patches just the existing Gen 2
`us-central1/chat` function in `gains-chat`. It keeps secrets, ingress, scaling
and other functions intact. No Hosting or CloudKit deployment is included.

## Recovery and configuration

- `./scripts/testflight status` shows the current beta run. `watch` waits for it.
  `doctor` checks the owner login, protected branches and environment settings.
  After addressing a failure, `retry` reruns the current beta push. A successful
  archive for the same commit is reused. An older run cannot deploy over a newer tip.
- If the app fails after beta chat deploys, the backend stays live. Verify
  compatibility and fix forward. With approval, `rollback` prepares an isolated
  recovery branch with the previous app and function sources. Review it, stage
  the fresh patch version and notes, commit, push and use the usual beta PR.
  This preserves increasing app versions. Data changes are not undone.
- For a failed main deployment rerun the current production workflow in GitHub
  after fixing the cause. The previous production receipt stays in place.
- The protected `testflight` environment permits only beta. It contains
  `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_PRIVATE_KEY` and the `BETA_READY` switch.
  The `production-chat` environment permits only main and has a separate
  `CHAT_READY` switch. Setting a switch to false stops its deployment jobs.
  Use only project-specific GitHub OIDC providers bound to the owner, push,
  branch, environment and workflow. Keep the Xcode Cloud beta workflow
  manual-tag-only with `testflight-`, `GainsChatBeta`, internal distribution
  to Personal and the private `BETA_FIREBASE_PLIST_BASE64` variable.
- Google production identities are `chat-deploy`, `chat-build` and
  `chat-runtime` in `gains-chat`. The deployer has source upload and operation
  read access, update/get on chat and actAs on the two dedicated identities.
  The builder reads chat source, writes logs and publishes build artifacts.
  Only the runtime needs access to the production TokenRouter secret.
  Leave the shared default accounts and other functions alone.
- Beta chat uses `gains-chat-beta` with dedicated App Check and TokenRouter
  credentials, zero idle instances, maximum one instance and concurrency two.
  Spending caps may lag. Cloud builds, storage and TokenRouter have separate costs.
  Firebase commands must explicitly target their project.

## Local iOS development

Debug and Beta target `gains-chat-beta`. Release targets `gains-chat`.
Keep `GoogleService-Info-Beta.plist` and the production `GoogleService-Info.plist`
in the ignored app directory. The build phase checks their identities.
Use an unshared local Xcode scheme and set the launch environment variable
`FIRAAppCheckDebugToken` to a private token registered only for the beta app.
Keep it out of shared schemes, CI, archives, git and logs. Revoke it in
Firebase App Check when the machine is retired. Offline tests need neither
a token nor a plist. Beta and Release archives use App Attest.
