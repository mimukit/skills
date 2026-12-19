# Plan: catchupkit, get back into old work and decide if it is still needed

Grilled: 2026-12-19

## Context

Old work piles up across worktrees, branches, PRs, and agent threads. When you come back to one, two things are lost: what the work was for, and whether it still matters. Often later work already merged into the base branch did the same job, fully or in part, so the old branch is dead weight. No kit covers this moment. statuskit surveys the whole project read-only and ranks the next move. handoffkit writes state forward from the current session. gitkit `clean` removes only work it can prove merged, so it cannot see a branch that a different change made obsolete.

Theo's `catch-up` skill (t3dotgg/tstack, `skills/catch-up/SKILL.md`) fills this gap for his setup. It checks first whether the work is still needed, then either drops it (close the PRs and issues, clean up, settle the thread) or continues it (check for conceptual conflicts, rebase, `git range-diff`, focused checks, a pinned `--force-with-lease` push) and ends with a 15-second summary. catchupkit is our version, written from scratch. It keeps the gate, the conceptual-conflict check, the range-diff, the cleanup-by-handle rule, and the four-part summary. It changes five things: it carries no host-specific tools, it asks once before any outward action, it treats a duplicate from another of your own branches as the common case instead of a teammate's PR, it rebuilds the intent from files when there is no chat history, and it adds a partial verdict for work that landed in part.

**Goal.** Coming back to old work costs one command and one decision, and dead branches leave instead of piling up.

**Check.** On a scratch repo where a branch's work landed on the base through a squash merge, catchupkit returns DROP and cites the patch-id match. On a branch with live, unlanded work, it returns CONTINUE and ends with the four-part brief.

## Design decisions (settled)

| Decision | Resolution |
|----------|-----------|
| Name | `catchupkit`, chosen by the user on 2026-12-19. "catch up" is the phrase the user says. |
| New skill or a mode | New skill. "I am back in old work and forgot it" is a distinct moment the user chooses. It is not a statuskit mode, because statuskit is project-wide and read-only, and this skill works on one target and can change it. It is not a gitkit `clean` mode, because the verdict is a judgement about intent, not a merge detection. |
| Visibility and invocation | Public (`internal: false`), model-invocable, so "what was I doing here" fires it. |
| Shape | One file, `skills/catchupkit/SKILL.md`. Every run walks the whole body, so the branch test gives no satellite. |
| Target | Default: the current worktree. Argument: a branch, a PR number, an issue number, or a worktree path. One target per run. |
| Intent sources | Issue and PR bodies, the plan in `docs/plans/`, a handoff in `docs/handoffs/`, commit messages, the branch diff, uncommitted files, the stash, and the chat history when the host has one. The goal sentence cites its source. |
| Verdicts | DROP (landed, or the problem is gone), TRIM (part landed; see the TRIM row), CONTINUE (needed and the code still fits), REWRITE (goal holds, code no longer fits; describe the smallest credible rewrite and stop). A borderline DROP becomes CONTINUE. |
| Evidence | Each verdict rests on named checks: PR and issue state from `gh`, gitkit's three merge tests from `skills/gitkit/clean.md` (ancestry, per-commit patch-id, combined patch-id), the problem area on the base (`git log -S`, path checks), and other open or merged PRs that reference the same issue. `git cherry` alone misses a squash merge (`clean.md`, test 2 note); test 3 catches it. Grilled 2026-12-19, defaulted. |
| TRIM | Applies when some commits pass the per-commit patch-id test, which a plain rebase skips, or when a lower stack layer was squash-merged, which gitkit's stack rules rebase `--onto`. Any other partial overlap is REWRITE. Defaulted. |
| Inferred intent | When no issue, PR, plan, or handoff states the goal, the brief marks the goal "inferred from commits". DROP then needs a merge-test match; "problem gone" alone does not allow DROP. Defaulted. |
| Old processes | Report processes a past session may have started; never stop one by port or name. gitkit teardown covers the worktree's declared resources. Defaulted. |
| Consent | The verdict and evidence are read-only. Before any outward action, one confirmation lists every action with its target. This follows the user's rule that a push or a close needs an explicit yes. |
| What it borrows | gitkit owns the base ref, `sync` (rebase, pre-sync ref, the repo gate, the lease push), and worktree removal with its teardown and dirty-tree stop. Without gitkit, fall back to the plain git commands with the same rules. |
| Conceptual-conflict check | Runs before any rebase. `git diff --name-status <merge-base> origin/<base> -- <paths the branch touches>` finds deleted or moved paths; then read the base diff of those paths for changed signatures the branch calls. Either leads to REWRITE. Defaulted. |
| After the rebase | `git range-diff` against `refs/gitkit/pre-sync/<branch>`, run after `gitkit sync` finishes (sync gates, then pushes, in one flow). The brief reports the result and names the pre-sync ref as the undo point. Defaulted. |
| Ownership guard | Close only a PR or issue the current `gh` user authored. Another author's PR is reported, never closed. |
| Host tools | None. No T3 thread, watch, or settle calls in the skill text; host wiring lives in the box config. |
| Output | A chat brief only, no file. The brief is the hand-off: what this is, where it is, what is left, and one next move routed to a kit. handoffkit owns written handoffs. |
| DROP branch removal | gitkit gains a drop exception: save `refs/gitkit/dropped/<branch>`, then delete the local branch with `-D` after a row confirmation that names the unmerged commits. The remote branch goes after its PR is closed, because GitHub can restore a closed PR's branch. Asked 2026-12-19. |
| Batch mode | v1 is single-target. statuskit and gitkit `clean` cover the sweep. Asked 2026-12-19. |
| Obsolete issue on DROP | catchupkit closes an issue the current user opened, with the evidence link, inside the same confirmation. Asked 2026-12-19. |
| Build-stop | No outward action during the build. The build needs no new test runner; trigger evals follow `skills/retrokit/evals/triggers.md`. No phase is attended. |
| Collection group | "Context & Handoffs" in `skills.sh.json`, beside statuskit and handoffkit. |

## Approach

The recommended approach is the single-target skill above. It reuses gitkit for every git mutation, so catchupkit owns only the intent recovery, the verdict, and the brief.

Rejected, one line each:

- **statuskit mode.** statuskit's read-only contract and project-wide scope would both break.
- **gitkit `clean` extension.** `clean` removes on proof of merge; an obsolete-by-other-work verdict needs judgement that gitkit should not own.
- **Batch sweep (`catchupkit all`).** It overlaps statuskit and gitkit `clean`; rejected for v1 in the grill.

### Phase 1: gitkit drop exception (built 2026-12-19)

- In the Remove section of `skills/gitkit/SKILL.md`, add a drop exception beside the squash exception: when a caller holds a confirmed DROP verdict, save `refs/gitkit/dropped/<branch>` at the branch tip, then run `git branch -D`. The row confirmation names each unmerged commit and the backup ref.
- Allow the remote branch delete only after its PR is closed, and name it in the same row.
- Add the backup ref to `rescue` as a place to look.

Done when: on a scratch repo, a confirmed drop of an unmerged branch leaves `refs/gitkit/dropped/<branch>` at the old tip, the branch is gone from `git branch`, and `git branch <branch> refs/gitkit/dropped/<branch>` restores it.

### Phase 2: write the skill (built 2026-12-19)

- Frontmatter per the template, with `allowed-tools: Bash, Read, Grep, Glob, Skill`, and a description that leads with the what-clause and puts "Use when" inside 300 characters. Draft: "Get back into an old branch, worktree, or PR: recover what the work was, check it against the latest base and tracker, then drop it cleanly or bring it up to date with a short brief. Use when the user says "catch me up", "what was I doing here", "is this branch still needed", or "revive this old PR"."
- Root rules: the consent rule, the ownership guard, and what gitkit owns with its fallback, including the drop exception from Phase 1.
- Steps, each with a completion criterion: resolve the target, recover the intent, check if it is still needed, pick a verdict, confirm once, act, hand off.
- `## Hand off` in the procedural register with the four-part brief.

Done when: `make lint` passes with no new warning for `catchupkit`, and the scratch-repo check in Context gives DROP with a patch-id citation on the squash-merged branch and CONTINUE with the four-part brief on the live branch.

### Phase 3: trigger evals (built 2026-12-19)

- `skills/catchupkit/evals/triggers.md` in the shape of `skills/retrokit/evals/triggers.md`: should-fire prompts per entry point (current worktree, branch, PR number, issue number) and near misses routed to statuskit ("what should I do next"), handoffkit ("write a handoff"), gitkit ("clean up my merged worktrees"), and mergekit ("pull PR #34 down").

Done when: the file exists and every near miss names the kit that owns it.

### Phase 4: collection files (built 2026-12-19)

- Add `catchupkit` to the "Context & Handoffs" group in `skills.sh.json`.
- Link it under the same group in `docs/wiki/index.md`.
- Run `make cheatsheet`.
- Add it to the ORIENT phase in `docs/wiki/workflow.md`, beside statuskit, in both the ASCII map and the mermaid chart.

Done when: the repo's done-gate passes, and `make lint` reports no index, group, cheatsheet, or workflow mismatch.

### Phase 5: statuskit route (built 2026-12-19)

- In `skills/statuskit/SKILL.md`, change the "unmerged local feature branch" rungs (both rank tables) to route to `catchupkit <branch>` in place of "finish it, or clean it up with `gitkit clean`". No day threshold: the rung already finds the branch, and catchupkit makes the finish-or-drop choice.

Done when: on a repo whose only finding is an unmerged local feature branch, statuskit's Next move names `catchupkit <branch>`.

## Open questions

None. The grill on 2026-12-19 settled every open question.

## Non-goals

- Writing a handoff or status file. handoffkit and statuskit own those.
- Merging a PR. mergekit owns the merge.
- Implementing a REWRITE. catchupkit describes it and routes to implementkit.
- Closing or editing another author's PR or issue.
- Host-specific thread management.
