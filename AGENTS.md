# AGENTS.md

- If using MobileBuildMCP, use the installed MobileBuildMCP skill before calling MobileBuildMCP tools. When `.mobilebuildmcp/config.yaml` has session defaults, run `mobilebuildmcp simulator build-and-run` immediately, outside the sandbox. Do not run `--help`, `tools`, or `simulator list` first, and do not screenshot unless asked.

## Delivery

- For everyday changes, fetch `origin/beta` and tags, branch from it as `feat/<name>`, implement and test. Never start routine features from main. Keep local-only work local when requested.
- Before the final app commit choose one bump for the combined user-visible changes. Use `./scripts/testflight version patch` for fixes, polish or uncertainty, and `./scripts/testflight version minor` for a meaningful improvement. Only use an exact next major like `./scripts/testflight version 4.0.0` when explicitly requested by the user. Commit the project and any major marker. Include nonprivate tester notes in `ios/TestFlight/WhatToTest.en-US.txt`. Leave build numbering to Xcode Cloud. Backend-only, tooling and documentation changes need no iOS bump.
- Commit and push the feature branch. Run `./scripts/testflight` as the repository owner. The user authorizes merging owner-created feature PRs into beta after all checks pass. Wait for verified delivery. If the user asks for a draft only, stop before the merge. Never auto-merge a fork or a third party's PR.
- Read `docs/release.md` before recovering failures. Use `status`, `watch`, `doctor` and `retry` as appropriate. Report the PR, beta SHA, release result and what to try. Only announce TestFlight when the Personal group has the build.
- When the user requests App Store preparation, run `./scripts/testflight promote` and provide the pinned promotion PR. Only the user clicks Merge into main. Never merge to main, enable auto-merge there, upload to the App Store, or trigger production manually. The owner's GitHub merge authorizes the production chat workflow.
- Require explicit instructions before recovery rollbacks, production schema changes or external distribution. Never commit keys, debug tokens, personal logs or real workout data.
