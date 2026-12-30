# AGENTS.md

Guidance for people and AI coding agents working on this tap. Claude Code reads it as `CLAUDE.md` through the symlink at the repo root.

Formulae live in `Formula/`, casks in `Casks/`. Both are generated: change the script in the app's repo, never the file here.

## How an update works

1. An app publishes a GitHub release.
2. The app's `.github/workflows/homebrew.yml` starts [`bump.yml`](.github/workflows/bump.yml) here, with the app's name and the tag.
3. `bump.yml` checks out the app at that tag, runs its script, and pushes the file it prints to `main`, as `<app> <version>`. If nothing changed, it commits nothing.

Nothing installs or audits the file before users get it.

## Adding an app

What the app needs first:

- **A public repo.** Its name is the app's name in `bump.yml`, which checks out `carlosrberto/<app>`.
- **Tags like `v1.2.3`.** `bump.yml` refuses any other.
- **A script that prints the formula or cask**, committed as executable. It takes the tag as its only argument, prints the file to stdout and anything else to stderr, and exits non-zero on an error. It runs on Ubuntu with a clean checkout, so it reads checksums from the published release, not from local files; `gh` works there. Examples: [woma's `formula.sh`](https://github.com/carlosrberto/woma/blob/main/scripts/formula.sh) (binaries with a `checksums.txt`), [Markraw's `cask.sh`](https://github.com/carlosrberto/markraw/blob/main/scripts/cask.sh) (an app in a zip).

Then:

1. **Here,** in `bump.yml`: add the app to the `app` input's `options`, and a line to "Look up the app" with its script and file. Add it to the README's table. Push this first.
2. **Try it:** once a release's tag has the script, run Bump by hand (Actions, Bump, Run workflow) with that tag. It adds the file. Check it with `brew install carlosrberto/tap/<app>` (`--cask` for a cask).
3. **Give the app's repo the key** of the GitHub App that starts Bump. In the repo's Settings, Secrets and variables, Actions, add:

   | Name | Tab | Value |
   |---|---|---|
   | `TAP_APP_ID` | Variables | The App's ID, a number on its settings page |
   | `TAP_APP_PRIVATE_KEY` | Secrets | The App's private key: the whole `.pem`, with its `BEGIN` and `END` lines |

   They're the same for every app. `scripts/set-app-secrets.sh <app-id> <key.pem> <app>` sets both from a terminal instead. Keep the key in a password manager, never in a repo: GitHub can't show it again.

   The App is installed on this repo only, with only the permission Actions: read and write; don't install it on the app's repo.
4. **In the app's repo,** copy [`templates/homebrew.yml`](templates/homebrew.yml) to `.github/workflows/homebrew.yml`, as is: it sends the repo's name as the app's. It has to be in the commit the release's tag points at.
5. **Check the key:** once `homebrew.yml` is on the app's `main`, run it by hand (Actions, Homebrew, Run workflow) with the tag from step 2. The run there and the Bump run it starts here should both pass, and Bump commits nothing.
6. **Publish a release** and check that both runs pass again.

`homebrew.yml` runs on `release: published`, which is too early or never comes when:

- **files are attached after the release is published:** Bump would look for files that aren't there yet;
- **a workflow creates the release with its `GITHUB_TOKEN`:** GitHub starts no other workflow for it.

In both cases, put the steps of `homebrew.yml` in a last job of the app's release workflow, with the release's tag.

## When an update fails

The app's release is fine; only Homebrew stays on the version before. Look at the Homebrew run in the app's repo first, then at the Bump run here.

| What you see | What to do |
|---|---|
| No Homebrew run in the app's repo | It's a pre-release, `homebrew.yml` isn't in the tag's commit, or a workflow made the release with `GITHUB_TOKEN`. Run Bump by hand. |
| "Get a token for the tap" fails | Check `TAP_APP_ID` and `TAP_APP_PRIVATE_KEY` in the app's repo, and that the App is still installed here. If in doubt, set both again. Then re-run the job. |
| "Start Bump" fails | Check that the app is in `bump.yml`'s `options`, under its repo's name, that Bump isn't disabled, and that the App has Actions: read and write. Then re-run the job. |
| "Look up the app" fails | The tag isn't like `v1.2.3`, or the app has no line there. |
| The checkout of the app fails | The tag doesn't exist, or the repo is private. |
| "Write the formula or cask" fails | If a release file was missing, attach it and run Bump again. If the script has a bug, see below. |
| "Commit and push" fails | Another update may have landed at the same moment. Run Bump again. |

**To run Bump by hand:** Actions, Bump, Run workflow, on `main`, with the app and the tag. Running it twice is safe: with nothing to change, it commits nothing. Running Homebrew by hand in the app's repo starts Bump too, and also checks the App's key.

**A bug in the app's script:** Bump uses the script at the release's tag, so fix it in the app's repo and publish a new release.

**The update went in but users can't install it:** run Bump with the previous tag to put that version back, then fix the cause. If the checksum doesn't match, find out why before anything else: the release's file may have been replaced.

**A release was undone or deleted:** the file here still points at it, so installs fail. Run Bump with the previous tag right away.

## Rules

- Pin actions to a commit, with the version in a comment.
- `templates/homebrew.yml` is the source of the apps' `homebrew.yml`: after changing it, copy it to each app again.
- Run `actionlint` after changing a workflow.
- Run `shellcheck` after changing a script.
- Never print or commit the App's private key.
