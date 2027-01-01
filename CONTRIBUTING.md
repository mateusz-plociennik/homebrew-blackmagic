# Contributing

## Prerequisites

- macOS
- Homebrew

## Configure the checkout

Enable the repository Git hooks one time for each checkout:

```sh
git config core.hooksPath .githooks
```

- The `pre-commit` hook runs `bin/verify`. If a check fails, the commit stops.
- The `pre-push` hook stops a force push to `main`.

## Verify a change

Run this command before you commit a Ruby or cask change:

```sh
bin/verify
```

The script does the same checks as the `test-bot` job in `ci.yml`:

1. It links this checkout as a temporary tap.
2. It runs `brew test-bot --only-tap-syntax` on that tap.
3. It runs `bin/test`, which runs each `test/*_test.rb` and `test/*_test.sh` file. A new test file
   needs no registration.

Use `brew ruby` for the tests, because they load Homebrew libraries. The script makes no network
requests.

## Add a cask

1. Make the cask file. The script downloads the artifact and examines it:

   ```sh
   brew ruby bin/generate-cask "<Product Name>" [<version>]
   ```

2. Make a record of the installed package receipts:

   ```sh
   pkgutil --pkgs > before
   ```

3. Install and uninstall the cask:

   ```sh
   brew install --cask mateusz-plociennik/blackmagic/<token>
   brew uninstall --cask <token>
   ```

   The casks load `lib/` from the installed tap. Thus, do this work in the tap checkout at
   `$(brew --repo mateusz-plociennik/blackmagic)`.

4. Make a second record and compare the two records:

   ```sh
   pkgutil --pkgs > after
   bin/compare-receipts before after
   ```

   The script fails if a receipt stays after the uninstall, or if the uninstall removes a receipt
   that was there before.

5. Make sure that the uninstall does not remove files that other Blackmagic products share. A
   receipt comparison does not find this problem. Refer to the notes in
   [`blackmagic-davinci-resolve.rb`](Casks/blackmagic-davinci-resolve.rb).

### Uninstall policy

The generated `uninstall` stanza removes only the package receipts and their files, by exact ID. If the product has a vendor
uninstaller, change the stanza:

- Remove the same items as the vendor uninstaller. If the vendor uninstaller is a script, run it
  with `uninstall script:`. If the vendor uninstaller cannot run unattended, copy its steps into
  `launchctl:`, `delete:` and `rmdir:`.
- Keep the receipts correct. Remove a receipt when the uninstall removes its files. Keep a receipt
  when the vendor uninstaller keeps its files.
- Write a note in the cask. The note tells how to change to receipt-only cleanup.

If the uninstall keeps receipts on purpose, list them, one per line, in
`test/retained-receipts/<cask>`. CI then lets those receipts remain after uninstall, and fails on
any other leftover or removal of a pre-existing receipt, even if listed. Document the versioned
installer/uninstaller evidence in the cask; a list is not evidence that shared payload survives.
Add a cask to `SKIP_CASKS` in `ci.yml` only when it cannot install or uninstall unattended.

### Find products with no cask

Each `bump.yml` run, except a **report-only** run, files a GitHub issue that lists new Blackmagic
products with no cask. To run the report by hand, with a logged-in `gh`:

```sh
brew ruby -- bin/generate-cask --report-missing
```

The report leaves out a product that has one of these:

- A skip reason in [`lib/bmd_skip_list.rb`](lib/bmd_skip_list.rb).
- An open issue with the exact title `Cask coverage: <Product Name>`.
- A row in an open report issue.

A closed issue does not count. If a product will not get a cask, add a skip reason before you close
its issue. Otherwise the next run reports the product again.

## Design notes

The design notes are comments in the code. Read the comments in [`lib/`](lib) and in the casks
before you change the download, resolve or config logic.

## Workflows

| Workflow | Trigger | Function |
|---|---|---|
| `ci.yml` | Pull request | Runs the `bin/verify` checks. On macOS, installs and uninstalls each cask that the pull request changes. If the pull request changes the `lib/` code that casks load, it also installs `blackmagic-raw-player`. |
| `bump.yml` | Monday and Thursday | Runs `brew bump` for each cask and opens a pull request for each new release. The factory loop starts `ci.yml` for them. A release that needs registration uses the `bmd-registration` secrets. If they are not set, or the release has a licence agreement, it gets a `Manual bump:` issue instead. Files an issue for new products with no cask. |
| `audit-online.yml` | Monday | Runs `brew audit --cask --online`. This downloads each full artifact. |
| `copilot-issue.yml` | Issue events | Assigns `ready-for-agent` issues to the Copilot coding agent. After you close a pull request without merging it, start this manually. |
| `factory-pr.yml` | Every 10 minutes, CI and review completions | Moves each factory pull request one step through the loop below. |
| `factory-review.yml` | Started by `factory-pr.yml` | The cold reviewer: Copilot CLI reviews one commit and posts a comment-only review. |

A failing scheduled `bump.yml` or `audit-online.yml` run opens a `Scheduled run failing:` issue, comments
on it at each further failure, and closes it at the next success.

To see the result of `bump.yml` without new pull requests, start it manually from the Actions tab
and select **report-only**.

If the factory loop cannot start CI for a bump pull request, close the pull request and delete its
branch. The next bump run opens it again from `main`. If the loop itself is not running, approve the
pull request's waiting CI run by hand: only that run's checks count for merging.

## Factory loop

`bin/factory-pr` takes each open pull request from Copilot, from `bump.yml`, or with the `agent:review`
label, and moves it one step on each scan until a human can merge it:

1. It waits while Copilot coding is active, CI is running, or the factory review is running.
   Native Copilot review activity is separate from coding and does not hold this loop.
2. When the head commit has no CI run, it starts `ci.yml`. The `pull_request` run of a Copilot or bot
   pull request waits for approval; a started run does not. A pull request that changes `.github/` gets
   `agent:blocked` instead, because a started run would execute the branch's workflow files with this
   repository's secrets. Approve its CI run by hand, then remove the label.
3. When CI fails, the branch conflicts, or the review finds defects, it posts an `@copilot` comment
   with the reason. Copilot pushes a fix, and the loop starts again on the new commit.
4. When CI passes, `factory-review.yml` reviews the commit. The reviewer can only read files: it has
   no shell, no network and no write token. It never approves.
5. When the review passes, the loop marks the pull request ready, adds `ready-for-human`, and mentions
   the owner. When only human checks remain, it adds `ready-for-human` and ensures the pull request is
   draft before recording the handoff. Existing human handoffs at the same commit are also returned
   to draft if necessary. You merge. Exception: a `bump.yml` pull request whose version keeps its major
   number, with only bot or owner commits and only its cask and the README changed, gets auto-merge
   instead, so the tap does not fall behind (and fail the online audit) while you are away. The loop
   first approves the PR's waiting `pull_request` CI run, because only that run's checks count. A major bump is handed to you like any other.
6. After 3 rework rounds, or 6 hours without a Copilot push, it adds `agent:blocked` with the reason.
   Remove the label to resume with 3 new rounds.
   An unmatched activity start without a confirmed active run uses the same 6-hour deadline
   (or the earlier outstanding rework deadline), then blocks rather than dispatching overlapping work.
   Inspect and resolve any coding session before removing `agent:blocked`; this acknowledges old
   starts, while confirmed active runs and newer starts still hold the loop. API failures take no action.

The loop never approves, and merges nothing except same-major bumps. To see the next step for each pull request without acting, run
`GH_REPO=mateusz-plociennik/homebrew-blackmagic bin/factory-pr --dry-run`.

Secrets:

- `COPILOT_ASSIGN_TOKEN`: a PAT of a Copilot-licensed user with read and write access to Issues and
  Pull requests. It assigns issues and posts the `@copilot` comments. Copilot ignores comments from
  `GITHUB_TOKEN`. The loop takes pull requests out of draft with `GITHUB_TOKEN`, which needs
  `contents: write` for that (cli/cli#8910).
- `COPILOT_REVIEW_TOKEN`: a fine-grained PAT with only the **Copilot Requests** permission and no
  repository access. Only the review step can read it.

### Registration details for scheduled runs

`audit-online.yml` and `bump.yml` download releases that need Blackmagic registration, such as
DaVinci Resolve. They read the owner's details from the `bmd-registration` environment. These
details are never in the repository.

1. In Settings → Environments, create `bmd-registration`. Set **Deployment branches** to `main` only.
   Do not add required reviewers, because they block scheduled runs. Only workflows on `main` can
   read the secrets, so pull request code cannot read them.
2. Add one environment secret for each field. GitHub then masks each value in logs on its own:
   `HOMEBREW_BMD_TAP_FIRSTNAME`, `HOMEBREW_BMD_TAP_LASTNAME`, `HOMEBREW_BMD_TAP_EMAIL`,
   `HOMEBREW_BMD_TAP_PHONE`, `HOMEBREW_BMD_TAP_COMPANY`, `HOMEBREW_BMD_TAP_STREET`,
   `HOMEBREW_BMD_TAP_CITY`, `HOMEBREW_BMD_TAP_STATE`, and optionally `HOMEBREW_BMD_TAP_COUNTRY`
   (default `au`). The `HOMEBREW_` prefix is required, because `brew` drops every other variable.

Each run that downloads such a release registers you with Blackmagic again. So `audit-online.yml`
downloads only DaVinci Resolve each week, and lists the other registration casks in its `SKIP_CASKS`.
Add a new registration cask there and in `ci.yml`. The environment cannot
accept licence terms (`agreeToTerms`). So each new release that needs them gets a `Manual bump:` issue.

## Issues and labels

Work is in GitHub Issues. Each issue shows its blocking issues.

| Label | Meaning |
|---|---|
| `needs-triage` | A maintainer must examine the issue. |
| `needs-info` | The reporter must supply more information. |
| `ready-for-agent` | The issue is fully specified. The Copilot coding agent can do it. |
| `ready-for-human` | A human must do the issue. |
| `backlog` | The issue is blocked or deferred. The Copilot queue ignores it. |
| `ready-for-human` (pull request) | CI and the review are done. A human merges. |
| `agent:blocked` (pull request) | The factory loop stopped. A comment gives the reason. Remove the label to resume. |
| `agent:review` (pull request) | Puts a human pull request through the factory loop. |
| `wontfix` | No work will occur. |

The Copilot queue assigns every eligible issue at once, oldest first:

- It selects open `ready-for-agent` issues that have no open blockers. There is no concurrency limit.
- It ignores issues with the `backlog` label, a Copilot assignee, or a linked implementation pull
  request.

Use `ready-for-agent` only for an issue that has no blockers now. To try an issue again, remove
Copilot from the assignees and then assign Copilot again.
