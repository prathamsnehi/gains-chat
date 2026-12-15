# Internal TestFlight previews

Use Node 24+, git and a current GitHub CLI signed in as the repository owner.
Prepare the version below before committing and pushing a clean feature branch. Include a short, nonprivate
`ios/TestFlight/WhatToTest.en-US.txt` or the build uses the last commit title.
Run `./scripts/testflight`. The command opens or reuses a draft PR, waits for
push checks, and dispatches the workflow on main. Once dispatched the job
continues in the cloud even if the initiating machine goes offline.

- `./scripts/testflight doctor` checks GitHub prerequisites.
- `./scripts/testflight status` shows the latest run and its result.
- `./scripts/testflight retry` resumes the same commit or replaces a failed archive.
- `./scripts/testflight rollback` rebuilds the previous distinct successful release from its immutable tag and restores its function source. It does not undo data changes.

One beta chat endpoint serves all installed previews. Keep changes compatible
with the installed build. If a new backend deploy succeeds but the archive
fails, the new beta backend stays live. Re-run the last successful tag from
the matching PR or restore its function source in a fix. Never deploy production
to fix a preview. Confirm tester access before announcing availability.

Beta chat scales to zero when idle and requests a maximum of one instance
with two concurrent requests. A burst can queue or fail. These settings reduce
cost exposure without guaranteeing a maximum bill. The project budget sends
alerts. A [Functions spend cap](https://firebase.google.com/docs/projects/billing/spend-caps)
can pause service, but enforcement can lag. Build, storage and TokenRouter
costs fall outside that pause. Check the dedicated key's budget separately.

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
For an approved major, pass the same number at dispatch, for example
`./scripts/testflight release --major 4.0.0`. If that attempt fails, reuse
the commit with `./scripts/testflight retry --major 4.0.0`.

The helper reads the project at the last successful non-rollback release SHA
from GitHub. Repeating preparation against the same release gives the same
number. Debug, Release and Beta share that marketing version. Xcode Cloud
continues to assign the build number in parentheses. A retry reuses its
version, and a rollback uses the original version without resetting the
sequence. If another branch ships first, rerun preparation, commit and push
the refreshed version. The workflow rechecks the sequence before tagging
and checks the delivered version against the tested commit.

## One-time setup

1. Review and merge the infrastructure PR. Incorporate main into the candidate.
   Keep the main version of the test workflow. GitHub environment `testflight`
   must permit only the main branch. Protect `testflight-*` tags from edits and deletion.
2. In [Firebase Beta](https://console.firebase.google.com/project/gains-chat-beta/overview),
   enable Blaze billing with a budget alert. Register App Attest for the iOS app
   under team `T296YJXC87`. Use a dedicated TokenRouter key at the secure prompt
   of `firebase functions:secrets:set TOKENROUTER_API_KEY --project gains-chat-beta`.
   Run `scripts/release/setup-google` with the project owner's gcloud login
   (Cloud Shell works). This provisions beta-only GitHub OIDC access.
   The CLI checks both default service accounts, even though only the Compute
   account runs chat. Review any automatic Editor grants before delegation.
   Before the first noninteractive deploy, ensure the beta project's
   `us-central1` Docker repository `gcf-artifacts` has a cleanup policy.
   The current project deletes function build images after one day.
3. In [App Store Connect](https://appstoreconnect.apple.com/apps/6744004900)
   create the internal group **Personal**, add yourself, and accept the invitation.
   Connect Xcode Cloud to the repository in Xcode. Use the existing app record.
   Set up **Gains Chat — Internal Beta** with a manual tag start for `testflight-*`,
   a single iOS archive using the shared **GainsChatBeta** scheme, TestFlight
   **Internal Testing Only**, and an internal distribution post-action to **Personal**.
   Disable automatic triggers. Check the next build number against live 3.0.0 builds.
4. In Xcode Cloud set secret `BETA_FIREBASE_PLIST_BASE64` from the beta plist.
   For a fresh checkout run the following commands on macOS, then paste the
   clipboard into the secret field. The gitignored plist also enables local beta archives.

   ```sh
   firebase apps:sdkconfig IOS 1:27482538556:ios:babb594d8ccf4ec2c17939 --project gains-chat-beta --out ios/GainsChat/GoogleService-Info-Beta.plist
   base64 -i ios/GainsChat/GoogleService-Info-Beta.plist | pbcopy
   ```

5. Use an App Store Connect team API key with Xcode Cloud build and TestFlight
   read access plus permission to start builds. Set the following GitHub
   **environment secrets** via secure prompts and file input.

   ```sh
   gh secret set ASC_KEY_ID --env testflight
   gh secret set ASC_ISSUER_ID --env testflight
   gh secret set ASC_PRIVATE_KEY --env testflight < /path/to/AuthKey.p8
   ```

6. Back up the current phone before updating in place. The beta uses the real
   iCloud container. Verify the production schema for Exercise, Lift, Athlete
   and BodyweightSample. Obtain approval for any schema change. Once verified,
   set `gh variable set BETA_READY --env testflight --body true`. Run the doctor
   and release the candidate. For the first update, check history, offline logging,
   online chat, App Attest and iCloud sync on the phone. Send a second preview
   to confirm automatic numbering and delivery.

## Archive

Archive `ios/GainsChat.xcodeproj` with team `T296YJXC87`. Confirm the archive bundle is `com.blackmaskexe.gainschat`, the deployment target is 16.4, the CloudKit container is `iCloud.com.blackmaskexe.gainschat`, and App Attest is the production environment. The installed app should stay under 200 MB. `IntentRouter.mlmodel` is a few kilobytes. Firebase is linked for App Check only.

On a signed iPhone, log `bp 155 5` in airplane mode and confirm the set appears in History and Progress without a network call. Ask "what was the last weight I did on bp" and confirm the reply uses that set. Confirm `incline db bp 55 7 reps` does not attach to the barbell exercise.

## CloudKit

Deploy the development schema before a TestFlight build if the new `Exercise` and `Lift` record types are not already in the production container. Existing `CloudRecord` rows on a phone that already has the previous build are imported once. A reinstall does not replay that SQLite file.

## Production function and site (separate approval)

```sh
firebase functions:secrets:set TOKENROUTER_API_KEY --project gains-chat
firebase deploy --only functions,hosting --project gains-chat
```

After deploy, `GET /privacy-policy` on the Hosting site returns the preserved policy and `HEAD /privacy-policy` returns an empty body. `POST /chat` does not require an App Check token. The previous Cloud Functions `api` URL is not updated by this repository. Point the App Store privacy link at the Hosting `/privacy-policy` URL when you deploy.

Do not delete the TokenRouter secret from the Firebase project as part of a code change.
