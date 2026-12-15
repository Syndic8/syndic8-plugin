# Contributing

This repo is the **customer-facing** Syndic8 plugin. Everything under `syndic8/` ships to every customer who installs it from the Claude plugin directory, so the bar is "would we put this in product documentation".

## Where knowledge comes from

Most content is ported from Syndic8's internal toolkit skills. When porting:

- **Bugs don't ship.** A bug is filed in Jira and fixed; the plugin carries only the durable *practice* that avoids the symptom, stated without the bug narrative.
- **No internal identifiers.** No ticket ids, environment names, hostnames other than `app.syndic8.io` / `mcp.syndic8.io`, org or template ids, staff names, measurement dates, or "verified on" language.
- **No REST recipes or scripts.** Customers work through the MCP tools and the app. The generic `callApiRead` tool may be documented for *reads* no dedicated tool covers (org-scoped path, query params in `query`, no whitespace). `callApiWrite` guidance is always read → show the exact change → confirm → write → re-read, and never a bulk route without an explicit product list.
- **No retailer numbers.** Title lengths, bullet counts and image rules are pulled live from the template and the channel guidelines, never hard-coded.
- **One owner per fact.** If two skills would say it, one says it and the other links.

## Who contributes

Only Syndic8 staff contribute here. The repository is public so customers can install the plugin from it, not so that it takes outside changes: a pull request is opened by a member of the Syndic8 GitHub organization, and every commit in it is that person's or another staff member's. `scripts/check-staff-only.sh` enforces both on every PR.

Check the machine before your first commit. Git signs each commit with the name and address in that machine's configuration, whichever GitHub account pushes it, so a laptop someone else set up will publish your work under their name:

```
git config --global user.name
git config --global user.email
```

If either is not yours, set them, then re-author what you have already committed on the branch:

```
git config --global user.name "Your Name"
git config --global user.email "<id>+<login>@users.noreply.github.com"
git rebase -r <base> --exec 'git commit --amend --no-edit --reset-author'
git push --force-with-lease
```

### The token behind the staff check

The staff check reads organization membership with the `ORG_MEMBERS_READ_TOKEN` secret, and the organization lets a token live for at most 366 days. The `Token expiry` workflow asks GitHub every Monday when it runs out and fails from 30 days before, raising a ticket for the team (or, while the ticket credentials are not set on this repository, an issue here). To renew: create a token with organization "Members: read", store it under the same secret name, and run `Token expiry` by hand to confirm the new date. A new token secret in this repository goes into that workflow's list in the same change.

## This repository is public

Anyone can read every file, every commit and every pull request here, including the ones that never merge. Before you push:

- **Commit with a company or GitHub no-reply address.** The author, committer and `Co-authored-by` addresses of a commit are public for good. Turn on "Keep my email addresses private" in GitHub → Settings → Emails and set `git config user.email` to the no-reply address it gives you. `scripts/check-commit-identity.sh` enforces this on every PR.
- **Nothing from a customer's account.** No customer names, no values or counts read off a real catalog — in skills, in the PR description, or in a commit message. Describe what you tested in general terms and invent the examples.

## A skill is part of the plugin, not a prompt of its own

A workflow that worked well in one person's session still has to be fitted in before it ships:

- **Name it for its domain** (`syndic8-media`, `syndic8-data-audit`), as `syndic8-<domain>`. A skill's name cannot change quietly once customers have it installed.
- **Write the description like its siblings**: what it covers, then "Use whenever the user…", then which sibling owns the neighbouring questions.
- **Lean on the other skills.** Orientation, the safe-update steps and the `callApiRead` rules live in `syndic8-pim`; import history in `syndic8-import-export`; convert rules in `syndic8-templates`. Link to them. When your work turns up a fact every skill needs (how a tool behaves, what a filter accepts), add it to the skill that owns that tool and link to it from yours.
- **Leave out the scaffolding of a standalone prompt**: who the reader is, which assistant is running, how tool names are prefixed.
- **Wire it in**: a row in the README table, a link from at least one sibling's Related section, and an eval case whose `skill-fired` grader names it. `scripts/lint-skill-wiring.sh` checks all three.
- **Run the write path before you ask for review.** A skill that changes data has been run end to end, preview through re-read, on a test organization.

## Checks

`scripts/lint-customer-safe.sh` is the executable version of the porting rules and runs in CI on every PR, with `scripts/lint-skill-wiring.sh` and `scripts/check-commit-identity.sh` beside it; `claude plugin validate` runs alongside it (not strict: the CLI lags the portal on `icon` / `privacyPolicyUrl`). A PR that fails either is not reviewed.

## Releasing

- Bump `syndic8/.claude-plugin/plugin.json` `version` on every merged change that alters shipped files — installed copies only update on a version bump.
- Keep `syndic8/.mcp.json` pinned to the production MCP URL that is listed in the Claude connector directory.
- After merging, re-run Validate in the Claude plugin developer portal before submitting the new version.

## Evals

`syndic8/evals/` holds `claude plugin eval` cases guarding the skills' core doctrines. Add a case when you add a doctrine; run the suite before a release:

```
claude plugin eval ./syndic8 --trust-plugin --runs 1 --ablation none
```
