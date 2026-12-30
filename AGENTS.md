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
3. **In the app's repo,** set the Actions variable `TAP_APP_ID` and the Actions secret `TAP_APP_PRIVATE_KEY`: the ID and private key of the GitHub App that starts Bump. That App is installed on this repo only, with only the permission Actions: read and write; don't install it on the app's repo.
4. **In the app's repo,** copy [`templates/homebrew.yml`](templates/homebrew.yml) to `.github/workflows/homebrew.yml`, as is: it sends the repo's name as the app's. It has to be in the commit the release's tag points at.
5. **Publish a release** and check that the Homebrew run in the app's repo and the Bump run here both pass.

`homebrew.yml` runs on `release: published`, which is too early or never comes when:

- **files are attached after the release is published:** Bump would look for files that aren't there yet;
- **a workflow creates the release with its `GITHUB_TOKEN`:** GitHub starts no other workflow for it.

In both cases, put the steps of `homebrew.yml` in a last job of the app's release workflow, with the release's tag.

## When an update fails

- Look at the Homebrew run in the app's repo, then at the Bump run here.
- To retry a release, or go back to an older one, run Bump by hand with its tag.
- If a checksum doesn't match what users download, stop and find out why: the release's file may have been replaced.

## Rules

- Pin actions to a commit, with the version in a comment.
- `templates/homebrew.yml` is the source of the apps' `homebrew.yml`: after changing it, copy it to each app again.
- Run `actionlint` after changing a workflow.
- Never print or commit the App's private key.
