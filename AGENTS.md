# AGENTS.md

- If using MobileBuildMCP, use the installed MobileBuildMCP skill before calling MobileBuildMCP tools. When `.mobilebuildmcp/config.yaml` has session defaults, run `mobilebuildmcp simulator build-and-run` immediately, outside the sandbox. Do not run `--help`, `tools`, or `simulator list` first, and do not screenshot unless asked.

## Internal previews

- Before committing a new TestFlight candidate, choose one version bump based on the combined user-visible changes since the last delivered preview. Run `./scripts/testflight version patch` for small fixes, polish or maintenance, or `./scripts/testflight version minor` for a meaningful feature, redesign or substantial improvement. Use patch when uncertain. Include the Xcode project change in the tested commit. Skip bumps for local work, infrastructure-only PRs, retries and rollbacks.
- Only bump the major when the user explicitly requests it for this release. Never infer one from scope or breaking changes. Use the exact next X.0.0 with `./scripts/testflight version X.0.0` and `./scripts/testflight release --major X.0.0`. Leave Xcode Cloud build numbering alone.
- For a requested iOS improvement, use a feature branch, test it, and prepare a draft PR. Unless the user opts out, include a short tester-facing summary in `ios/TestFlight/WhatToTest.en-US.txt`, commit and push, then run `./scripts/testflight`. Keep follow-ups on the same branch until approved.
- Run `./scripts/testflight doctor` for setup issues. Read `docs/release.md` before handling errors. Use `status` for an existing run and `retry` after resolving a failure. Report the tested SHA, PR, version, build number, and what to try. Only report ready when the Personal group has the build.
- Stop for explicit approval before merging, rolling back, changing production Firebase or CloudKit, or distributing outside internal TestFlight. Do not put secrets or real workout data in git, logs, or tester notes.
