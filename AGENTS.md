# AGENTS.md

- If using MobileBuildMCP, use the installed MobileBuildMCP skill before calling MobileBuildMCP tools. When `.mobilebuildmcp/config.yaml` has session defaults, run `mobilebuildmcp simulator build-and-run` immediately, outside the sandbox. Do not run `--help`, `tools`, or `simulator list` first, and do not screenshot unless asked.

## Everyday delivery

1. Start with `git fetch origin beta --tags` and `git switch --no-track -c feat/<name> origin/beta`. Preserve unrelated local changes. Implement and test. Keep local-only requests local.
2. For app changes, run `./scripts/testflight version patch` for fixes, polish or uncertainty, or `./scripts/testflight version minor` for a meaningful improvement. Choose one bump for the combined changes. Only use an exact next major like `./scripts/testflight version 4.0.0` on explicit request. Include the project, any major marker and nonprivate notes in `ios/TestFlight/WhatToTest.en-US.txt`. Xcode Cloud numbers builds. Backend-only, tooling and documentation changes need no iOS bump.
3. Test the candidate, commit the intended files and run `git push -u origin HEAD`. CI starts on the PR. For a draft-only request, create the draft against beta and stop here.
4. From a clean feature checkout, run `./scripts/testflight` with the owner's GitHub CLI login. It opens or reuses the PR, waits for checks, merges into beta and watches delivery. The user authorizes this for owner-created feature PRs only. Never auto-merge forks or third-party PRs.
5. Wait for verified beta. Beta reuses passing PR checks for identical contents or runs the full suite automatically. Report the PR, beta SHA, delivery result and what to try. Only announce a new TestFlight build when the Personal group has it for this SHA. For an interrupted watch after merge, run `./scripts/testflight watch`. Read [the release guide](docs/release.md) before recovering failures.

## Owner-only actions

- When the user requests App Store preparation, run `./scripts/testflight promote` and provide the pinned PR. Stop there. Only the owner merges into main and manages app builds and App Store uploads. Never enable auto-merge on main or trigger production manually. The owner's GitHub merge authorizes the production chat workflow.
- Require explicit instructions before recovery rollbacks, production schema changes or external distribution. Never commit keys, debug tokens, personal logs or real workout data.
