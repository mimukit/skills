# Plan: shipkit, see what is not live yet and take it to production

**Status, 2026-12-23:** Phase 1 is built. The user chose the name `shipkit`, the rename of `releasekit` in place of a new skill, and the `rollback-*` tag.

## Context

The user works on several projects in parallel and forgets to deploy finished work. A release today starts with one typed prompt, "Let's prepare for a new release to deploy to production." Nothing shows the backlog before that prompt.

Five Haiku subagents read 20 session transcripts from 2026-12-06 to 2026-12-20: 14 for unishopr-reborn, 3 for saasaloy, 2 for primeshopr, and 1 for growaloy. Git tags supplied the longer history.

**What the evidence shows**

| Finding | Evidence |
|---|---|
| Work piles up in bursts. | The median deploy carries 10 to 12 non-merge commits. The largest carried 143 (primeshopr), 101 (growaloy), and 85 (unishopr-reborn). |
| There is a backlog now. | After a fetch on 2026-12-23: growaloy has 32 commits and 5 new migrations, unishopr-reborn has 22 and 1, primeshopr has 5, saasaloy has 5 past its `v0.16.0` tag, shajaloy has 0. |
| A stale clone gives a wrong count. | Before the fetch, primeshopr showed 29 pending commits against an old deploy tag. The true count was 5, because a later deploy had run elsewhere. |
| The flow has one shape. | Dry runs, one proposal, one explicit "go", release, CI wait, deploy, smoke checks. Every session that deployed followed it. |
| The deploy itself is fast. | "Go" to live took 2 to 8 minutes in 14 of 15 deploys. The other took 18 minutes, during a domain cutover. The time before "go" ranged from about 1 to 32 minutes. |
| Environment gaps surface late. | growaloy v0.12.0 was committed and tagged, then its deploy stopped because `.env.prod` was missing. Missing or read-only Infisical access also stopped unishopr-reborn v0.1.0 and v0.3.0. |
| Other work gets into the release. | A dirty tree or a diverged `main` stopped 3 releases. Another session's commit entered v0.9.0 after its dry run, and the user learned that only after the deploy. |
| Live checks stay open. | The agent cannot sign in or pay, so it leaves checks to the user. In the last 5 unishopr-reborn deploys, no transcript holds an answer. |
| A deployed fix can still fail. | v0.10.0 shipped the login SMS fix, and login still failed because the SMS account had no credit. |
| A release can stop part way. | saasaloy v0.14.0 took three sessions and about 18 hours from the first "yes" to live. |

`releasekit` already exists in this repo. No stored session invokes it (the oldest file is from 2026-11-27), while 17 session files invoke a project deploy skill. It stops at the tag, and `disable-model-invocation: true` means that no other skill can dispatch it.

**Goal.** One command shows what is not live, for one project or all of them, and one command with one "go" takes it live.

**Check.** `shipkit status all`, run from any project, reports the same live commit and pending count as `git rev-list --count --no-merges <live tag>..origin/<base>` for growaloy, primeshopr, unishopr-reborn, saasaloy, and shajaloy, and changes no working tree.

## Design decisions (proposed)

| Decision | Resolution |
|---|---|
| New skill or a mode | `releasekit` renamed to `shipkit`, with new modes. "Is my work live, and can I put it live" is a moment the user chooses. |
| `releasekit` | It becomes `shipkit release`, with its procedure unchanged in `modes/release.md`. It is also the fallback for a repo with no release command. Nothing goes to `archive/`. |
| Project runbooks | They win. A project's deploy skill, `docs/runbook-deploy.md`, or `deploy:production` script owns the commands, gates, and documents. This skill never copies them and never calls the platform CLI around them. |
| Visibility | Public, model-invocable, portable. It names no project, host, or agent tool. The "go" gate protects the outward steps, so model invocation is safe. |
| Shape | A routing root plus `modes/<mode>.md`, because each run skips the other modes. The root holds the live-commit rule, the "go" rule, and mode selection. |
| Live commit | Resolve in this order: the newest deploy or rollback marker, the deployment the platform or GitHub reports, the newest published release for a package or app, then "unknown". Say which source answered. Never treat `main` as live. |
| Freshness | Fetch with tags first. When the fetch fails, print the count as "stale since <last fetch>". |
| Hotfix tags | The newest deploy tag may sit off the base branch. Compare by patch with `git rev-list --cherry-pick --right-only --no-merges <live>...origin/<base>`, so a cherry-picked fix is not counted twice. |
| State | No state file. Tags, GitHub, and the project's own config hold the state. |
| The "go" | One proposal, one "go". The "go" binds to the SHA in the proposal. If `origin/<base>` moves, show the new commits and ask again. A migration needs its own mention in the proposal and in the "go". |
| Order | Every gate that can run before the release runs before the release, so a version is never spent on a deploy that cannot start. |

## The modes

| Mode | What it does | Why it earns a place | Changes anything |
|---|---|---|---|
| `status` | Shows the live version and its age, the pending features, fixes, and migrations, the open PRs, and a verdict. | The original request. | No |
| `status all` | Shows one row per project, with the project that most needs a deploy first. | The user forgets across projects, so a one-project view is not enough. | No |
| bare `shipkit` | Preflight, proposal, "go", release, deploy, verify. Resumes a run that stopped part way. | Replaces the typed prompt. | After "go" |
| `release` | Version, changelog, tag, and GitHub release only. It stops at the tag. | The former `releasekit`. | After "go" |
| `check` | Answers "is this fix live?", reruns the smoke checks, and walks the user through the live checks still open. | No recorded answer in the last 5 unishopr-reborn deploys, and one fix that did not work live. | No |
| `hotfix` | Branches from the live commit, ships only the fix, then brings it back to the base. | `main` often holds dozens of commits that should not go out with an urgent fix. | After "go" |
| `rollback` | Finds the last good deploy, states what a rollback cannot undo, and rolls back. | No transcript shows one. It is here because a failed deploy is the worst time to work out the steps. | After "go" |

Until Phase 2 ships, a bare `shipkit` runs `status`, so no command promises a deploy it cannot do.

Stakeholder summaries and walkthroughs stay in the project runbook. The bare run makes whatever documents that runbook asks for.

### What `status` prints

```text
growaloy   live v0.14.0, 2 days ago (deploy-20261221-1341)
Pending    32 commits: 15 features, 8 fixes, 9 other. 5 new migrations.
Open PRs   3, not counted above
Verdict    DEPLOY: users are waiting on 23 changes
Next       the project's deploy runbook, or shipkit release
```

The verdict is one of five:

- **LIVE**: nothing is pending.
- **MINOR**: only docs, tests, or chores are pending.
- **DEPLOY**: at least one feature, fix, or performance change is pending.
- **STUCK**: a release tag exists that no deploy carries. This is the growaloy v0.12.0 case.
- **UNKNOWN**: no source names the live commit.

`status all` looks at the git repos beside the current project's main checkout and keeps those with a deploy tag, a release tag, or a deploy command. It fetches them in parallel with a time limit for each, then sorts by STUCK, DEPLOY, UNKNOWN, MINOR, LIVE. Inside DEPLOY, the oldest pending fix comes first.

## Approach

### Phase 1: `status` and the rename (built)

- Create `skills/shipkit/SKILL.md` with the live-commit rule, the "go" rule, and mode selection, plus `modes/status.md`.
- Ship the count as a small script in the skill directory, so that every run and every project uses the same arithmetic. The script takes repo paths and prints one line per repo.

Done when: the Check above passes; scratch repos produce all five verdicts; a scratch repo with a cherry-picked hotfix does not count it twice; a repo with an unreachable remote prints "stale since"; and `git status --porcelain` is unchanged in every surveyed repo.

### Phase 2: the bare `shipkit` run and `check`

- The bare run finds the project runbook and follows it. With no runbook but a deploy command, it wraps that command in the proposal and the "go". With no release command, it uses `shipkit release`.
- Preflight lists every blocker at once: tree, sync, CI, production environment, credentials, migrations, and tools the runbook needs.
- The proposal lists the commits by author and marks any that arrived from another session or an unpushed local branch.
- Right before the release, the run compares `origin/<base>` with the proposed SHA.
- After the deploy, `check` lists the live checks that need a person, one at a time, and records each as pass, fail, or not done in the hand-off.

Done when: on a scratch repo with a stub deploy command, a missing environment value stops the run with no tag created; a commit pushed after the proposal causes a second question; a run killed after the tag resumes at the deploy with the same version; and dry runs on growaloy and unishopr-reborn follow each project's own runbook.

### Phase 3: `hotfix` and `rollback`

- `hotfix` uses gitkit for the branch and falls back to plain git from the live commit. The project's rule for returning the fix to the base wins.
- `rollback` never moves or deletes a deploy tag. It adds an annotated `rollback-<UTC yyyymmdd-hhmm>` tag on the commit that is live again, so `status` stays correct. It names each migration that the rollback does not undo.

Done when: on a scratch repo, a hotfix ships without the pending commits on the base; after a rollback, `status` names the restored commit as live; and the existing deploy command still finds its own `deploy-*` tag.

### Phase 4: fit it into the collection

- The rename in `skills.sh.json`, `README.md`, and the wiki pages is done with Phase 1. Update them again for each new mode, then run `make cheatsheet`.
- Add the pending count to statuskit's dashboard and to the hand-off of `mergekit`, so the user sees it without asking.
- Extend the trigger evals so that they separate this skill from commitkit, statuskit, mergekit, and the project deploy skills.

Done when: `make lint` passes, no live page routes to `releasekit`, and the trigger evals pass.

## Reminder outside the skill

`status` helps only when somebody runs it, and forgetting is the original problem. After Phase 1, schedule `status all` once each morning on the devaloy box and report only STUCK and DEPLOY rows. That schedule belongs in the box config, because skill text stays host-neutral.

## Non-goals

- No automatic deploy. Every deploy waits for a "go".
- No replacement for `pnpm deploy:production` or a CI release workflow.
- No batch deploy across projects. `status all` ranks them, and the user ships one at a time.
- No hosting setup, DNS change, or secret creation.
