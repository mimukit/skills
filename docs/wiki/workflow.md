# The workflow

How these skills fit together day to day. Every skill here is usable on its own, but they were designed as one loop: **decide → plan → file → build → ship → land**. This page is the map — what to reach for, in what order, and where one skill hands off to the next.

Depth on any single skill lives in its `SKILL.md`, linked from [the index](./index.md#the-skills). What this page covers is the seams: what each phase takes in, what it produces, and what has to be true before the next one starts.

If you only remember one thing: **[`statuskit`](../../skills/statuskit/SKILL.md) tells you which of these to run next.** Start there when you sit down and aren't sure.

## The loop at a glance

```
   ORIENT   statuskit  ──▶ one next move, routed to the kit that does it
            catchupkit ──▶ one old branch: drop · trim · continue · rewrite
            ▼
   DECIDE   validatekit  ──▶ validated / unproven / contradicted
            researchkit  ──▶ one recommended option, with cited evidence
            prototypekit ──▶ one question answered by building, code deleted
            ▼
   PLAN     plankit ──▶ grillkit ──▶ plan doc, stamped `Grilled:`
            ▼
   FILE     issuekit create ──▶ ready / blocked / needs-planning
            ▼
   START    issuekit start ──▶ worktree + setup, ready ──▶ in-progress
            ▼
   BUILD    implementkit ──▶ commitkit ──▶ reviewkit ──▶ verifykit / qakit ──▶ wikikit update
            (+ uikit on visual surfaces)
            ▼
   SHIP     prkit ──▶ PR open, issue ──▶ in-review
            ▼
   LAND     mergekit start ──▶ mergekit close (runs issuekit close + sync)
            ▼
   RELEASE  shipkit status ──▶ what is not live yet, one project or all
            shipkit        ──▶ release · deploy · smoke checks, behind one go-ahead
                               (+ check · hotfix · rollback · release)

            gitkit    ┄┄▶ worktree · setup · branch name · base ref · rebase vs merge · stacks
                          borrowed by issuekit start, prkit, mergekit, issuekit close
            domainkit ┄┄▶ CONTEXT.md overview + glossary, ADRs: record · init · audit
```

The same loop, rendered (GitHub only — the ASCII above is what an agent or terminal reader sees):

```mermaid
flowchart TD
    ST["statuskit<br>read-only sweep · crowns one next move"]
    CU["catchupkit<br>old branch: still needed? drop or bring up to date"]
    ST -.-> CU

    subgraph decide["DECIDE"]
        direction LR
        V["validatekit<br>is it worth building at all?"]
        R["researchkit<br>which option do we pick?"]
        PR["prototypekit<br>does it hold up? which shape?"]
    end

    subgraph plan["PLAN"]
        direction LR
        P["plankit"] --> G["grillkit"] --> PD["plan doc<br>stamped Grilled:"]
    end

    F["issuekit create<br>ready / blocked / needs-planning"]
    S["issuekit start<br>worktree · setup · ready to in-progress"]

    subgraph build["BUILD"]
        direction LR
        I["implementkit<br>+ uikit on visual surfaces"] --> C["commitkit"] --> RV["reviewkit"] --> Q["verifykit / qakit"] --> W["wikikit update<br>docs follow the code"]
    end

    SH["prkit<br>PR open · issue to in-review"]

    subgraph land["LAND"]
        direction LR
        M1["mergekit start"] --> M2["mergekit close<br>runs issuekit close + sync"]
    end

    RL["shipkit<br>status: what is not live yet<br>bare: release · deploy · smoke checks<br>per release, not per issue"]

    GK["gitkit<br>worktree · setup · branch name · base ref · rebase vs merge · stacks"]
    DK["domainkit<br>CONTEXT.md overview + glossary · ADRs<br>record · init · audit"]

    V --> P
    R --> P
    PR --> P
    PD --> F --> S --> I
    W --> SH --> M1
    M2 --> RL

    ST -.-> F
    ST -.-> S
    ST -.-> I
    ST -.-> SH

    GK -.-> S
    GK -.-> SH
    GK -.-> M1
    GK -.-> M2

    G -.-> DK
```

Read either one top to bottom. A solid arrow (`──▶`, `▼`) is a step — the next kit you run, or the thing this one produces. A dotted arrow (`┄┄▶`) is a layer being called rather than a step you take, and [The layers underneath](#the-layers-underneath) is where those live. `statuskit` sits above the loop rather than in it: read-only, launches nothing, and its whole job is telling you which row to jump to, so it can point at any of them.

Several kits stay off the map entirely, and for three different reasons. [`repokit`](../../skills/repokit/SKILL.md) runs *before* the loop, once per repo, provisioning the label vocabulary everything downstream reads. [`afkkit`](../../skills/afkkit/SKILL.md) runs the whole START → SHIP span unattended, so it replaces a stretch of the map rather than adding to it. Everything else is invoked on demand and enters from wherever you already are — those are [the side kits](#the-side-kits). Two are worth singling out. `promptkit` runs before you invoke anything at all, so a box for it would imply a step that doesn't exist. `debugkit` enters from a *symptom* rather than from a phase, which is why nothing on the map points at it — you arrive there because something broke, not because you finished the row above.

## Orientation: start with statuskit

[`statuskit`](../../skills/statuskit/SKILL.md) is a read-only sweep of the working tree, open issues and their priority labels, open PRs, unfiled plans, and docs stamped `Review: pending`. It prints a one-screen dashboard and crowns exactly one next move, routed to the kit that does it. It never launches anything for you, and each run is a fresh read — no cache, always re-derived from git and GitHub. By default it also saves the dashboard as a gitignored scratch snapshot under `docs/status/`; add "just print it" to skip the file.

Its ladder, when `gh` is available:

| # | What it sees | Where it routes you |
|---|---|---|
| 0 † | a workable `critical` issue that isn't already the crowned move | drop what you're on — `issuekit start` it, or resume it |
| 1 | your PR is red or has changes requested | `mergekit fix` |
| 2 | your PR that nobody is reviewing | self-review it with `mergekit start <N>`, or request a reviewer |
| 3 † | an in-progress issue whose branch you're on | `implementkit` |
| 4 | orphaned uncommitted or unpushed work | `commitkit`, which commits and pushes |
| 5 | a stash | `gitkit rescue`, or drop it |
| 6 | an unmerged local feature branch | `catchupkit <branch>`, which drops it or brings it up to date |
| 7 † | a stale-tracker signal | `issuekit sync` |
| 7b | merged features or fixes that no deploy carries | `shipkit` |
| 8 † | a `ready` issue, or a startable `stacked` one, waiting | `issuekit start`, then `implementkit` |
| 8b | **no tracker:** the next unbuilt phase of the newest plan | `implementkit` |
| 8c † | a `needs-planning` issue | `grillkit`, then `issuekit triage` to promote it |
| 9 † | an unlabeled or odd-status issue | `issuekit triage` |
| 10 † | an unassessed backlog — open issues with no priority label | `issuekit triage` |
| 10b | a doc stamped `Review: pending` | read it, then `commitkit` marks it reviewed |
| 11 | an unfiled plan, or nothing at all | `issuekit create` or `plankit` |
| 12 | `CONTEXT.md` missing beside ADRs or plans, or older than the newest ADR or 50 commits | `domainkit init` or `domainkit audit` |

**Rung 0 is numbered zero because it is not really a rung.** It is the one documented override of the finish-first spine — everything below it is the actual ladder, read in order. If rung 0 fires most runs, `critical` has stopped meaning anything, and the real move is `issuekit triage`.

**† fires only when the project actually tracks work in GitHub Issues.** That is a policy fact rather than a capability one, so `gh` answering proves nothing: a repo can have Issues enabled and full of user bug reports while every planned change lives in Linear. statuskit resolves it explicitly — the prompt, then the repo's agent-guide file, then detection, then unknown — and it is the only skill in the collection that does. Seven of these seventeen rungs turn on the answer, which is why rung 8b exists: without it a trackerless project falls past every issue rung and gets crowned nothing.

Without `gh` it falls back to a nine-rung git-only ladder over the same shape: uncommitted work, unpushed commits, a stash, an unmerged branch, merged work that is not live, a doc awaiting review, the newest plan on disk, "start something", then the `CONTEXT.md` check. No repo yet? The move is `plankit`.

### catchupkit — is this old branch still needed?

[`catchupkit`](../../skills/catchupkit/SKILL.md) works on one old branch, worktree, or PR, and statuskit's rung 6 routes to it. It rebuilds what the work was for from the issue, the PR, plans, handoffs, and commits, then checks whether the work already landed (including squash merges), whether the problem still exists on the base, and whether the base moved under the code. The verdict is DROP, TRIM, CONTINUE, or REWRITE. After one confirmation it closes your own PR and issue and removes the branch through gitkit's drop exception, which keeps a backup ref, or it syncs the branch onto the latest base. It ends with a short brief: what the work is, where it stands, what is left, and the next kit.

## Phase 1 — Decide

All three are entry points. The one kit upstream of them is [`ideakit`](../../skills/ideakit/SKILL.md), which dispatches an idea's research questions into `researchkit` from its own ideas repo; `validatekit` runs only when you invoke it, so for validation you run it and bring the verdict back. A few kits route sideways into them: `researchkit` and `implementkit` send a question only building can settle to `prototypekit`, and `tutorkit` sends a tool decision to `researchkit`. All three hand off forward into planning. They split by what kind of answer you're short of: `validatekit` for whether the thing should exist, `researchkit` for which option to pick, `prototypekit` for anything only building will settle.

### validatekit — should this exist at all?

[`validatekit`](../../skills/validatekit/SKILL.md) is for a product or business idea, not a technical change. It asks a handful of forcing questions one at a time, picks the question set by stage (pre-product / has users, not paying / has paying customers), and grades the evidence you can actually produce into one of three verdicts:

- **Validated** → go to `plankit` and turn the wedge into a plan.
- **Unproven** → go run the real-world assignment it gives you. Come back after, not before.
- **Contradicted** → take the reframe, or go to `plankit` anyway with your eyes open.

Chat output is the deliverable. It writes `docs/validation/NNNN-validation-<slug>-YYYY-MM-DD.md` only if you say yes. Side projects get an off-ramp: some things don't need validating, they need building.

### researchkit — which option do we pick?

[`researchkit`](../../skills/researchkit/SKILL.md) is for a technical decision with more than one credible answer: a library, a framework, a service, an architecture. It reads primary sources, cites and dates the evidence, and recommends one. Prints inline by default; writes `docs/research/NNNN-research-<slug>-YYYY-MM-DD.md` only when you ask.

It does not build to find out, and it does not read your codebase for reuse patterns — that's planning work. Leftover uncertainties become the open questions `plankit` and `grillkit` pick up, and any of them that needs a spike goes to `prototypekit`.

### prototypekit — does it hold up, and which shape?

[`prototypekit`](../../skills/prototypekit/SKILL.md) takes the decisions reading can't settle. `researchkit` refuses to build and says so; this is where the cases it refuses land, along with anything where the design is unsettled *because nobody has seen it work*. It gates hard on a stated question — no question, no prototype, and "build me a demo" bounces — then routes to one of two branches:

- **`logic`** — a state model, a reducer, a flow, or a feasibility question. Imports the real code when it exists, invents a self-contained file when it doesn't, and renders either as something a human clicks through or as a script that prints a number.
- **`ui`** — three structurally different mocks on one route, switchable by a URL param, each naming the axis it diverges on. A winner is evidence, not a starting point: `uikit` builds it for real, from scratch. An image of a screen, or image options of one, is `uikit mockup` instead.

The code is throwaway by construction — marked `*.prototype.*`, registered in the repo's private exclude so `commitkit` and `reviewkit` never see it, and deleted at hand-off with per-file confirmation. What survives is a four-line verdict that lands in whatever asked the question; in a plan, it strikes the open question and writes a settled-decisions row.

**Never run it unattended.** The deliverable is a human judgment, so it sits outside `afkkit`'s span for the same reason `validatekit` and `researchkit` do.

## Phase 2 — Plan

The flow is **plankit drafts → grillkit hardens → issuekit files**, and on a project that tracks work outside GitHub it is **plankit drafts → grillkit hardens → implementkit builds**. The plan document is the contract every one of them reads, and on the second path it is also the work list: `implementkit` stamps `(built YYYY-MM-DD)` onto each phase heading it finishes, so the plan itself says what is left and `statuskit` can rank it.

### plankit — draft the plan

[`plankit`](../../skills/plankit/SKILL.md) takes a rough idea through capture → ground (reads the actual repo) → diverge → converge → write → hand off, and produces `docs/plans/NNNN-plan-<slug>-YYYY-MM-DD.md` with a fixed shape: Context, Design decisions (settled), Approach, Open questions, Non-goals. Keep the body phase- and task-shaped, because `issuekit` slices issues out of it.

It writes no code and files no issues. It also isn't the interrogator — it drafts, then hands to `grillkit`.

### grillkit — harden it

[`grillkit`](../../skills/grillkit/SKILL.md) pressure-tests a round of unblocked decisions at a time, each with a recommended answer, until you and it share the same picture. It first answers every decision it can from the code, the docs, and the repo's conventions, and asks you only product, money, permission, policy-number, public-wording, scope, and private-fact decisions. When none remain, it asks no question and stamps the plan. Started from a plan file, it folds the settled decisions back into that same file by default and stamps it:

```
Grilled: YYYY-MM-DD
```

**That stamp is load-bearing.** `issuekit create` reads it as provenance: a grilled plan produces `ready` and `blocked` issues that are safe to work unattended; an ungrilled one produces `needs-planning` issues instead, unless you tell `issuekit` the work is grilled. Skipping the grill doesn't just cost you rigor, it gates you out of `afkkit`.

When the grill ends, grillkit commits and pushes the plan and files one issue for it through `issuekit create`. It names these actions when the grill opens, and "commit only" or "don't publish" at any round limits them. It skips the issue on a `hotfix-<slug>` branch, because a hotfix skips the tracker.

Started from anything else — a concept, an architecture, a PR — it recaps and asks where the decisions should go. When a round settles a domain term or a hard-to-reverse trade-off, that's [`domainkit`](#domainkit--scribe-the-model)'s cue.

## Phase 3 — File and start

[`issuekit`](../../skills/issuekit/SKILL.md) owns the whole tracker lifecycle in five modes. If the mode isn't clear from your ask, it asks first. Every mutation is previewed before it runs, except label writes in `create`, `start`, `close`, and `sync`, and it never merges PRs.

| Mode | What it does |
|---|---|
| `issuekit create` | turn a plan document or a plain description into well-formed issues, one per plan by default |
| `issuekit start` | take a `ready` or `stacked` issue into its own worktree, run the repo's declared worktree setup, and flip it `in-progress` |
| `issuekit close` | once its PR has merged, close the issue, unblock what it was holding up, tear the worktree down, and delete the QA screenshots its plans left in `~/qakit/` |
| `issuekit sync` | reconcile and repair PR↔issue links after the fact, across the whole tracker |
| `issuekit triage` | report the tracker's lifecycle, priority, and title gaps and the issues already done, duplicated, or obsolete, then apply the fixes you approve |

Issue titles use the same `type(scope): summary` shape as commits, so the tracker and the git log read as one workflow.

### The label vocabulary

Two orthogonal axes, one label from each. **Lifecycle** answers *can this be worked?*; **priority** answers *should this be worked next?* Neither implies the other, and inferring one from the other is the mistake the whole scheme exists to prevent — promoting an issue to `ready` because somebody marked it `critical` is how ungrilled work reaches an unattended worker.

Exactly one lifecycle label is active at a time. Two pairs carry most of the meaning:

- **`ready` vs `blocked`** is the *parallel-work* pair. `ready` means specified and independent — safe to take into its own worktree right now. `blocked` means it has an unmet prerequisite that has not started. The dependency itself is recorded as a native GitHub issue dependency, with a `Blocked by #N` body line kept as prose for a human reader.
- **`blocked` vs `stacked`** splits a wait from stackable work. Once the prerequisite's PR is *open*, the code exists on a branch, so the dependent becomes `stacked` and is worked on a layer cut from that branch rather than waiting for a review. On a solo project this is the difference between working and idling.
- **`needs-planning` vs `ready`** is the *human-gate* pair. `ready` means specified enough to work unattended.

The rest: `triage` (filed, not yet assessed), `in-progress` (being worked in a worktree), `in-review` (PR open), `needs-info`, `wontfix`, `duplicate`. A closed issue needs no `done` label — the closed state is the signal. Type lives in the title, never in a label.

There are only two paths to `ready`: a human grilled its decisions settled, or `issuekit close` or `issuekit sync` promoted it from `blocked` or `stacked` when its prerequisite landed. `stacked` is written by `issuekit create` for a dependent whose prerequisite is already in flight, by `prkit` when it opens the prerequisite's PR, and by `issuekit close` for a dependent whose remaining prerequisites all have open PRs in one chain; `issuekit sync` repairs it; because a stored label can go stale, `issuekit start` re-checks the prerequisite's PR live before it cuts a layer.

Priority is a four-step scale — `critical`, `high`, `medium`, `low` — and **its absence is a real state, not a default.** An unranked issue is unassessed; treating it as `medium` makes it indistinguishable from one somebody actually thought about, which is the entire value of the scale. That absence is what `issuekit triage` hunts for, and what `statuskit` reports rather than silently sorting around.

**`issuekit` uses labels, it never creates them.** If a label is missing it stops and points at [`repokit`](#repokit--provision-the-ground-first).

## Phase 4 — Build

### implementkit — write the code

[`implementkit`](../../skills/implementkit/SKILL.md) wants an explicit input: a plan file, an issue (`#42`), a spec in the prompt, or a fix round (review findings or a failing reproduction). It won't go hunting for one, with one exception: on an `issue-<n>-<slug>` branch it takes `#<n>` as the input. It picks one of three build modes, **straight-through**, **tests-after**, or **TDD**, by precedence, taking the first tier that answers:

1. **Your prompt** — an explicit "do this TDD" always wins.
2. **Agent instructions** — `CLAUDE.md` or equivalent.
3. **Repo habit** — TDD only when real test infrastructure exists *and* the repo actually ships tests with features. Infra with no habit is not TDD.
4. **Ask once**, and default to straight-through when nobody's there to answer. Both test modes are heavier and are never imposed silently.

It runs the repo's own test and build/typecheck commands as a done-gate. A gate command the repo's agent-guide file declares, such as `make check`, wins; otherwise it discovers the commands from `package.json`, `Makefile`, `pyproject.toml`, `justfile`, or CI config. Each acceptance item ends with evidence or an `unverified` mark. Fixing on red is bounded to roughly three attempts, then it stops rather than green-washing.

It leaves everything **unstaged** and commits nothing. An underspecified input gets bounced back to `grillkit` or `plankit` with the specific gaps named — that's a success, not a failure.

### uikit — make the UI half look chosen

[`uikit`](../../skills/uikit/SKILL.md) is not a step of its own: `implementkit` delegates to it when the work includes a visual surface, so it rides in on the same invocation and keeps no gate of its own. It exists because nothing else in the loop looks at the screen — `reviewkit` reads source, `verifykit` photographs without judging, and `designkit` explicitly refuses to generate.

It works off a precedence ladder — `DESIGN.md`, then the shipped components, then the product's own subject matter, then stack defaults — so taste gets spent only where nothing else constrains the choice. Before writing anything it declares a **design read** in five words: surface, audience, rung, signature, density. That line is the only durable record of why the UI looks the way it does, and `uikit` returns it to the caller in its hand-off.

`uikit audit` is the read-only half, and the one worth knowing about separately: point it at UI that predates the skill and it returns `file:line` findings against a capped catalog of the tells — three equal feature cards, invented metrics, div-built fake dashboards, missing empty states. It writes nothing and routes findings back to `uikit build`.

`uikit mockup` is the third mode. It shows a screen, or up to four options of it, as an image, and writes code only when you ask for code. Its mockup gate decides when a change needs one, so no kit asks you whether to make mockups. A small or medium change on an existing page builds to that page's styles with no image. A new page in a project with an established design gets mockups that edit captures of the closest shipped pages, taken from the running app, and a shipped screen that does the same job sets the layout. Mockups from earlier rounds never serve as references, because they drift from the built UI. A project with no design yet starts with a talk about the direction, then up to four different options. It takes an image-generation tool when the session has one. When that path is missing or fails, it names what is missing and asks you to pick another image generator or take a prompt to run elsewhere; an unattended run reports the blocker and stops. It writes HTML only when you ask for code, and that request goes to `uikit build`. An approved mockup is never promoted to production code. `uikit build` builds the chosen option from scratch.

[`motionkit`](../../skills/motionkit/SKILL.md) is the motion half of that seam. `uikit build` decides whether motion fits the design read; motionkit decides how it moves: the curve, the duration, the spring, the properties. It has three modes (`motionkit build`, `motionkit review`, `motionkit perf`) plus a vocabulary lookup for when you can picture the effect but not name it. `uikit audit` still flags extra animation as a tell, and when motionkit is installed it routes that finding to `motionkit review`, which judges whether to keep, change, or remove it. Nothing invokes motionkit automatically; you reach for it by name or by asking about an animation.

### commitkit — land it in git

[`commitkit`](../../skills/commitkit/SKILL.md) commits **this session's changes** with Conventional Commits messages written from the actual diff. A worktree often carries other agents' work too, so a run touches only the paths the session created, edited, or removed, and leaves every other change exactly as it found it; `commitkit all` takes the whole tree. In a coding session the default is **multiple commits**, one per logical group, and it works autonomously: stages the session's files, groups the work, commits, pushes to `origin` when the push is a fast-forward, and reports a table. It pauses only for genuine ambiguity — half-finished work, a secret, or a change you likely did not mean to commit. A partially staged file is not a question: it commits only the hunks you staged. It also asks once on the base branch of a repo that works through issue branches and pull requests: the commits can go on the base branch, on a new `hotfix-*` branch, or on a new `issue-*` branch whose issue it files first. It also stamps a doc `Review: pending` when you commit it for later review, and marks it `Review: done` when you say you reviewed it; `statuskit` reads the stamp.

The message shape, with a mandatory scope (fallback `repo`) and a required body:

```
type(scope): short imperative summary

one-line summary of why the change was made

- reason/change bullet
- reason/change bullet
```

It pushes unless you or a calling skill say `no-push`, never force-pushes, and never amends or rewrites history unless you ask. The one exception is the first commit of a new repo that GitHub auto-initialized: after one question, it rewords that commit and pushes with `--force-with-lease`. A repo with its own convention in `CONTRIBUTING.md` or an obviously different `git log` style wins over these defaults.

### reviewkit — check the agent's work

[`reviewkit`](../../skills/reviewkit/SKILL.md) makes four ordered passes over the diff: convention-fit, agent-slop signatures, requirement-completeness, then correctness. It targets uncommitted work first, then the branch diff against the base from `gitkit`. Findings are ranked by severity with quoted evidence — 🔴 Blocker, 🟡 Should-fix, 🟢 Nit — and the verdict falls out mechanically: **needs-work** with any blocker, **ready-with-fixes** with any should-fix, **ready** with only nits.

It needs the change's stated intent to run the completeness pass; without one it skips that pass rather than inventing a spec. It never edits source and never applies fixes — you take the findings back to an implement step or fix by hand and re-run. Optional report at `docs/reviews/NNNN-review-<slug>-YYYY-MM-DD.md`, offered but never saved unprompted. Its correctness pass carries the static half of the worst-case data checks: for each rendered field the diff touches, it quotes the field's limit and flags a render that does not handle it. `qakit` carries the runtime half, and in an unattended run `afkkit`'s Fix step fixes what either one finds.

### verifykit and qakit — prove it works

Two different jobs, often both:

- **[`verifykit`](../../skills/verifykit/SKILL.md)** drives the feature in a real browser, in three modes. `show` takes screenshots for you to look at now and publishes nothing. `proof` captures screenshots plus a short GIF into `docs/verify/NNNN-verify-<slug>-YYYY-MM-DD/`. `setup` installs the browser driver and readies the publish path. The proof bundle's `proof.md` is a hand-off contract: `prkit` reads it and splices it straight into the PR's Proof section when the bundle is fresh, and embeds nothing from a bundle marked `dirty: yes` or older than the last code change. Add `docs/verify/` to `.gitignore` — the assets publish to a hidden git ref instead, so a normal clone never fetches them. Frontend changes only, and it degrades honestly: no browser automation available means a manual capture recipe, not faked proof.
- **[`qakit`](../../skills/qakit/SKILL.md)** writes a manual test plan for a human to run, grounded in the diff, at `docs/qa/NNNN-qa-<slug>-YYYY-MM-DD.md`. It walks eleven dimensions (happy path, edges, negative, regression, security, data, concurrency, compatibility, accessibility, performance, UX), tags each case by priority, and splits the work honestly: it runs the automated checks itself and records the real output, and leaves only genuine human-judgment steps in the manual list. It won't mark a manual case passed on your behalf. When the change renders data, it also mocks each list request with worst-case values (long names, unbroken emails, 0 and 1 items, missing fields), reloads the screen, and records each break as a ❌ with what the page showed. Nothing is written to the repo; `reviewkit` holds the static half, and `afkkit`'s Fix step fixes the breaks.

### wikikit — keep the reader docs true

`wikikit update` is the docs half of the same change. It resolves the working tree first and the branch diff otherwise, maps the changed paths to affected pages through a per-set manifest at `<doc home>/.wikimap.yaml`, and **states which pages it will touch and which it is deliberately leaving alone before it edits anything**. Edits to existing pages go straight in; new pages and deletions are consent-gated. A page it has verified end to end carries a stamp — `` _Verified against `main`@`a1b2c3d` on 2026-08-06._ `` — which is what makes the audit cheap later. A page where it checked only the claims the change moved keeps its old stamp, an adopted page gets none in `update`, and on a feature branch it stamps nothing and lists the pages due a stamp after merge. This page is one of them; [`wikikit`](../../skills/wikikit/SKILL.md) has the other modes: `init`, `audit`, and an opt-in `publish`.

The rule underneath all of them: **a feature it cannot find in code does not get documented.** Commands come from the real manifest, and a fixed allowlist of side-effect-free probes (`--help`, `--version`, `make -n`, script listings) runs after one consent ask. It never installs, builds, migrates, or deploys to check a claim.

## Phase 5 — Ship

### prkit — open the PR

[`prkit`](../../skills/prkit/SKILL.md) writes the title, summary, and test plan from the real commits and diff, fills in the repo's PR template exactly when one exists, embeds `verifykit`'s `proof.md` when a bundle is present, pushes, and opens the PR with `gh`. It writes the forward `Closes #N` link at open time, and flips the linked issue `in-progress` → `in-review`.

That flip has exactly two legal starting states — `in-progress` and `ready`, and both swap the old label for `in-review` (from `ready`, it also says the issue arrived unstarted). Any other lifecycle label is drift rather than a transition, so it stops and reports instead of guessing.

At PR-open time the sync rule resolves to **rebase** onto the base, and force-pushes with `--force-with-lease` if needed. Never a bare `--force`. It never merges or closes without an explicit ask. Ask for the title and body only and it prints a draft, and never pushes, commits, or edits a PR or an issue.

## Phase 6 — Land

### mergekit — review it locally and merge

[`mergekit`](../../skills/mergekit/SKILL.md) has four modes:

- **`mergekit list`** — what's waiting on you, most-ready first, drafts and other people's PRs marked. It deliberately does not crown a "next" PR.
- **`mergekit start`** — pulls the PR into a worktree, sets the project up through `gitkit prepare`, and prints a review pack: PR metadata, the linked issue and its acceptance criteria, the commit log and diffstat, the QA plan and proof artifacts, unresolved review threads with `file:line`, CI status, and — explicitly — what's *missing*. It syncs only when you ask in the same breath ("start #34 and sync"); otherwise it reports how far the branch is behind, and you run `gitkit sync` in the worktree if that matters. It ends with the worktree path and the one command that starts the app.
- **`mergekit close`** — forks on your verdict. Say it's good and it merges with a merge commit (no squash, no rebase-merge). Say it needs changes and it takes the fix path instead.
- **`mergekit fix`** — the author's side, for a PR *you* opened that came back with review comments or red CI. It gathers the unresolved threads and failing checks, drives the fixes in the worktree, syncs through `gitkit`, pushes, and answers the threads — then stops. It never merges; that's still `close`, behind its human gate.

Name a PR without an action and it assumes `start`, because setting a PR up is reversible and merging isn't.

**`mergekit` is the only skill permitted to merge a pull request**, gated on a per-PR human confirmation — never batched, never inferred, never a side effect. Every mode is interactive; none is ever dispatched into an unattended run.

`prkit` and `mergekit` sync the same way — both **rebase**, both getting the rule from `gitkit`. `prkit` syncs a branch that usually isn't pushed yet, and `mergekit fix` syncs a published one. Both run straight through, and the hand-off names the review threads the rewrite outdated.

### issuekit close — reconcile the tracker

After the merge, `issuekit close` is one action that closes the issue, unblocks dependents, and tears the worktree down through `gitkit`. It requires proof the PR merged — a merged PR is required, not assumed. `mergekit close` runs it for you, then runs `issuekit sync`, and then removes the PR's own worktree and local branch through `gitkit`. You run `issuekit close` by hand only for a PR merged outside `mergekit`.

If the tracker has drifted more broadly — several PRs merged elsewhere whose issues are still open — run `issuekit sync`, which sweeps everything and touches no worktree.

### shipkit — take merged work to production

[`shipkit`](../../skills/shipkit/SKILL.md) starts where the merge ends, because merged work is not live work. It runs per release, not per issue.

- **`shipkit status`** counts what merged since the last deploy and gives one verdict: STUCK, HOLD, DEPLOY, UNKNOWN, MINOR, or LIVE. `shipkit status all` ranks every project beside this one, which is how you find the project you forgot.
- **`shipkit`**, with no mode, does the whole job. It runs every check that can run before the release, prints one proposal, and waits for your go-ahead. Then it releases, deploys, runs the smoke checks, and marks the deploy with a tag. It can leave a walkthrough of the new features as a checklist, a Markdown guide, or a PDF. It asks for that choice one time per project and saves it, and you can change it in plain words. When an earlier run stopped part way, it resumes that version.
- **`shipkit check`** answers "is this fix live?" and reruns the smoke checks.
- **`shipkit hotfix`** ships one fix from the live commit, and then brings it back to the base.
- **`shipkit rollback`** puts the last good deploy back. It names the migrations that stay applied, and it leaves a `rollback-*` tag so `status` stays correct.

The project's own runbook or deploy skill owns the commands and the gates. shipkit follows it and adds the order and the go-ahead. The go-ahead binds to one commit, so a commit that lands after the proposal brings a second question. `statuskit` and `mergekit close` print the not-live count, so you see it without asking.

**`shipkit release`** cuts a version and stops there. A bare `shipkit` uses the same procedure in a project with no release command. It reads back the tax `commitkit` collects on every commit: the type, the scope, and the `!` marker are exactly the inputs a semver bump and a changelog are computed from. It resolves the range since the last release tag, derives the version, renders one Keep a Changelog section, bumps the manifest, tags it, and publishes the GitHub release.

It is one procedure with two exits. `shipkit release preview` stops after the preview having mutated nothing; `shipkit release` waits at that same preview for your confirmation. That gate has no exemption, which is why it sits outside `afkkit`'s span: a version number is spent permanently, so a run with nobody to answer stops rather than assuming a yes.

The branch protection on your base picks the shape of the run. Unprotected gets the direct path — commit, tag, push, release. Protected gets a **release PR**: the bump and changelog land on a `release-v<version>` branch and `shipkit release` stops, so on that path it is *not* terminal and takes two invocations. You merge the PR (`mergekit`, or by hand), then run it again to tag the merged commit. It works out which half it's in by reading the repo — a merged, untagged `chore(release):` commit means finish — rather than keeping state that could drift.

Two rules surprise people, so the preview states both in words. On `0.x`, a breaking change bumps the **minor** and a `feat` bumps the patch, because taking `0.3.0` to `1.0.0` declares an API stable off one commit footer. And the last release is the highest semver tag *merged into* HEAD, not the highest tag in the repo — which is what lets a project running `v1.x` alongside `v2.x` read its own lineage.

**`shipkit release` stops at the tag.** No `npm publish`, no `cargo publish`. The tag it pushes is already the trigger a publish workflow listens for, and it never moves or deletes a published tag — a bad release is fixed by cutting the next one.

## The layers underneath

Three kits the phases call into rather than sit beside. Other kits call `gitkit` and `domainkit` for you; `repokit` runs only when you invoke it by name, and other kits point you at it. If you find any of their rules restated inside another skill, that's a bug.

### repokit — provision the ground first

Run [`repokit`](../../skills/repokit/SKILL.md) once per repo, before the loop:

- `repokit labels` — creates and reconciles fifteen labels: the ten lifecycle states and the four priority steps that `issuekit` reads, plus the `ai-review` automation label that asks a repo's AI review tooling to look at a PR, each with its canonical name, color, and description. Re-run safe: missing ones get created, drifted ones get offered an update, matching ones are left alone, and your own non-canonical labels are never touched.
- `repokit about` — infers a one-line About description and topics from the repo's own contents.
- `repokit setup` — brings a new repo up to convention: the house settings (merge-commit-only, delete-branch-on-merge), the baseline files (LICENSE, README, `.gitignore`, `AGENTS.md`, and a `.claude/CLAUDE.md` that points at `AGENTS.md`), then `about` and `labels`, all on defaults with no questions. `gh repo create` stays with you.
- `repokit docs` — renames older `docs/` artifacts to carry a `NNNN-` serial in creation order. It needs no GitHub remote and never commits.

The lifecycle and priority maps are a shared contract with `issuekit`: `repokit` writes them, `issuekit` reads them. Both skills carry those tables, and they have to stay aligned on names, colors, and meanings.

### gitkit — the git layer

[`gitkit`](../../skills/gitkit/SKILL.md) is the single source of truth for five things:

- **Where a worktree lives** — `$WORKTREE_ROOT/<repo-basename>/<local-branch-name>`, defaulting to `~/worktrees`, always outside the repo. Slashes in a branch name flatten to dashes. A branch has at most one worktree, and lookup is by branch through git, never by guessing at a path.
- **What a branch is called** — `issue-<n>-<slug>` for tracker work, `hotfix-<slug>` for an urgent fix or a quick change that skips the issue and goes straight to the deploy branch, `pr-<n>-<slug>` only for a fork PR that has no local branch yet, and anything the repo already uses otherwise.
- **The base ref** — resolved through a ladder that starts at the branch's recorded `gh-merge-base` (which `hotfix` sets) and then asks `gh repo view --json defaultBranchRef`. Never assumed to be `main`.
- **How a worktree gets ready** — the repo declares `setup:`, `update:`, `teardown:`, and `watch:` blocks in a `## Worktree setup` section of its `AGENTS.md`. `prepare` runs them (or only the lockfile install when the repo declares none), re-runs when a watched path changes, and runs the teardown, such as a drop of the worktree's database, before a removal. gitkit names no database and picks no command of its own.
- **Rebase or merge** — rebase to sync a feature branch with its base, published or not. Merging the base in is an exception needing a stated reason and your consent, and it commits as `chore(repo): sync with origin <base>`, never git's default subject. A sync rebases and pushes with `--force-with-lease` straight through, published or not, and reports how many review threads it outdated. It stops to ask only on a dirty tree, a conflict that needs a ruling, a failed gate, or a rejected lease.

Those five facts are what the other kits borrow. Seven modes act on them: `worktree` (create, adopt, look up, list, remove), `prepare` (run the declared setup, and the teardown before a removal), `sync` (rebase onto the latest base and force-push with a lease), `clean` (sweep the merged worktrees and branches away, one confirmation each), `rescue` (find work that looks lost and restore it onto a new branch), `hotfix` (cut a fix or a quick change from the deploy branch with no issue, and backport it after the merge), and `stack`.

Invoke it directly for housekeeping: "spin up a worktree for this", "where's the worktree for #42", "set up this worktree", "tear down this worktree", "start a hotfix for the login crash", "clean up my merged worktrees", "I lost a commit".

### domainkit — scribe the model

[`domainkit`](../../skills/domainkit/SKILL.md) runs the other way from `gitkit`: planning settles something, and this writes it down. It maintains two artifacts and asks before writing either:

- `CONTEXT.md` at the repo root — a one-screen overview of what the product is and who it is for, then the glossary of the ubiquitous language.
- `docs/adr/NNNN-adr-<slug>-YYYY-MM-DD.md` — decision records, zero-padded and sequential.

It has three modes:

- `record`, the default, fires when a plan or a grill round settles a domain term or a hard-to-reverse trade-off. The ADR bar is three-part: hard to reverse, surprising without context, and a genuine trade-off. It records settled understanding; if a term is still genuinely unsettled, go back to `grillkit` rather than writing down a guess.
- `init` seeds `CONTEXT.md` in one pass: it reads the repo, asks the owner at most six questions, and proposes the overview and the first terms. On an existing file it only adds.
- `audit` lists every place `CONTEXT.md` disagrees with the code or the ADRs and applies the fixes you accept. `statuskit` routes here when `CONTEXT.md` has fallen behind.

## Unattended: afkkit

[`afkkit`](../../skills/afkkit/SKILL.md) runs the middle of the loop with nobody at the keyboard. It adds no worktree, tracker, or PR behavior of its own; it **sequences** the steps: start the issue, spec gate, implement (committing through `commitkit` with `no-push` at every phase boundary), QA plan, one acceptance check, fix, open the PR, hand off. It owns exactly one thing the others don't: the decision policy. Think of it as the autonomous sibling of `statuskit`: `statuskit` tells you what to do next, `afkkit` does the next several things and decides on your behalf where a human would normally be asked.

**It runs in one warm session.** The whole issue, from start to PR, stays in the session you invoke it in, so no step rediscovers what an earlier one read. That shape came from the history: the old one-subagent-per-step conductor took about 87 minutes on its one recorded run, and the same chain pasted by hand into one session took a median of 21. The run makes three kinds of dispatch of its own: the invariant check after each phase group, a risk review of a group that touches sign-in, permissions, approvals, money, or private data when more groups follow it, and the acceptance check. Each gets a fresh context on purpose: a reviewer that shares the builder's transcript shares its blind spots. A batch gives each issue its own agent.

**It gets its own worktree.** `afkkit` calls `issuekit start` as its first step and runs every later step against the path that comes back, so you run it from the main checkout, in the session you are already in — no `cd` into the worktree. The `ready` guard is still the safety property and is untouched by this: the human judgment lives in the *label*, earned at the grill, and nothing that calls `start` can award it. Label writes run without a prompt, and the exemption belongs to the kit that owns the mutation rather than to the caller — `issuekit start`'s `ready` → `in-progress` flip, and `prkit`'s advance to `in-review`. Nothing outside the label namespaces widens.

Invoke it per issue (`afkkit 42`, which also takes a named `stacked` or `in-progress` issue) or as a batch (`afkkit all`, which drains the `ready` queue sequentially, starting each issue just in time). A batch prints the queue and waits for one OK before it begins, unless you start it as `afkkit all yes`; a single issue doesn't ask, because naming the number is the intent.

A hotfix runs without an issue: `afkkit hotfix "<spec>"`. The spec you type is the issue. It names the symptom and at least one result a check can observe. The worktree comes from `gitkit hotfix`, so the branch is `hotfix-<slug>` and the PR targets the branch production deploys from. Nothing writes a label, and the PR body carries the spec. After the merge, `gitkit hotfix` backport moves the fix onto any branch the repo's hotfix flow lists.

The span **starts** at a `ready` issue and **ends** at an open PR. It does not plan, does not grill, does not merge, and does not tear anything down. It proves the environment first, while you are still there: the declared setup, every required key, and a dev server that answers. A blank key or a failed setup stops the run before it builds anything. After that it asks you nothing. An open question gets the best available answer, written down with the alternative and the reason, and the PR body lists those decisions first, without the ones a later decision replaced. A problem it cannot fix (a red gate, a blocker that survives the fix round) goes into an Open problems section, and the PR opens as a draft. It stops with no PR only before it builds anything, or when it finds commits or changes it did not make. Then it moves on to the next issue in the batch. When a run ends as a draft or a stop, or needed a fix round, its hand-off names `retrokit` as a runner-up and gives the session log path. afkkit never starts the retro itself: the agent that struggled would grade its own run, and a retro after every run adds rules nobody needs. The run records its session id in the repository's local git config (`afkkit.issue-<n>.session`), so you can run the retro later, after the worktree is gone. The PR body carries no session id.

## The side kits

Invoked on demand, from wherever you already are. None of them is a step in the loop, and none is reached by finishing the row above.

- **[`debugkit`](../../skills/debugkit/SKILL.md)** — the one kit whose input is a *symptom* rather than intent. Reproduce, isolate, hypothesize, prove, report, behind two gates that do the real work: **no reproduction, no diagnosis**, and the **on/off test** — you have the cause only when you can make the symptom appear and disappear by toggling it. It **diagnoses and never fixes**, reverting every probe it made, and hands a proven cause to `implementkit` as a failing reproduction.
- **[`dbkit`](../../skills/dbkit/SKILL.md)** is the data layer's kit, in four modes. `dbkit design` models the schema and generates the migration through the project's own tool, `dbkit migrate` writes a migration or checks one for the lock each statement takes, `dbkit tune` reads a slow query's plan, and `dbkit audit` sweeps the schema and its migration history into one ranked report. It never applies a migration and connects only to a host it has named first. Three kits route into it when it is installed: `debugkit` hands over a proven cause that turns out to be a query to `dbkit tune`, `reviewkit` names `dbkit migrate` check when a diff carries a migration file, and `plankit` offers `dbkit design` when a plan has a `Migration and rollback` section. Going out, a fix that `dbkit tune` or `dbkit audit` proposes ships through `dbkit migrate` write when it is a schema change, and, from `dbkit audit`, through `implementkit` when it is code.
- **[`testkit`](../../skills/testkit/SKILL.md)** — the one kit whose input is *working code nobody can safely change*. Every other test-adjacent kit assumes a suite already exists: `implementkit` covers only new work, `qakit` writes plans a human runs, `debugkit` produces exactly one failing test as a reproduction. `testkit audit` ranks the untested surface and crowns one slice into a ledger at `docs/tests/NNNN-testplan-<repo>-YYYY-MM-DD.md`; `testkit cover` stands up a runner if there is none and writes the tests. Its real rule is the **failure gate** — a test is kept only after it was watched to fail, so the suite is one that would catch a regression rather than a directory of green checkmarks. It never fixes the code and never restructures it; a contradiction routes to `debugkit`, a testability blocker to `refactorkit`.
- **[`refactorkit`](../../skills/refactorkit/SKILL.md)** — surveys a codebase you already have for the structural change worth making, and crowns one. It looks for a closed set of four frictions and gates every candidate on two questions: does removing it *concentrate* complexity rather than relocate it, and can the behavior be tested through the new interface alone. It **proposes and never edits** — `Edit` isn't in its tool set — and the crowned candidate goes to `plankit` to become a phased plan, then to a grilling.
- **[`designkit`](../../skills/designkit/SKILL.md)** — the design-system counterpart to `wikikit`, keeping a second in-repo contract true to the code. It writes `DESIGN.md` at the repo root, in the open Google Labs format that pairs machine-readable tokens with the rationale in prose, because that's where DESIGN.md-aware tools look. **Every token must be a value that already appears in your codebase**: clustering forty near-identical greys into a scale is derivation, picking a nicer neighboring hex is invention. It **generates no UI** — that's `uikit`, which reads `DESIGN.md` and never writes it.
- **[`promptkit`](../../skills/promptkit/SKILL.md)** — sharpens the prompt before you send it. `promptkit task` grounds a one-shot agent instruction against the real tree — *"the auth file"* becomes a path, *"make sure tests pass"* becomes the repo's actual command — and prints a resolution ledger naming what didn't resolve. `promptkit system` authors the durable prompt an application ships, landing at `docs/prompts/NNNN-prompt-<slug>-YYYY-MM-DD.md`. **Advisory only**: handed "add auth" it writes a prompt about auth, never the auth.
- **[`handoffkit`](../../skills/handoffkit/SKILL.md)** — compacts the session into `docs/handoffs/NNNN-handoff-<slug>-YYYY-MM-DD.md` for a cold pickup: goal, state, next steps, key files, decisions, blockers, how to verify. It links to specs and plans by path rather than pasting them. You must invoke it explicitly; auto-triggering is disabled in its frontmatter so a compaction never fires mid-work.
- **[`humankit`](../../skills/humankit/SKILL.md)** — strips AI-writing tells from prose. Rewrites by default; ask for a diagnosis only and it just reports the tells. Give it a sample of your own writing and it matches your patterns instead of a generic "good writing" default — a sample outranks every style rule it carries.
- **[`retrokit`](../../skills/retrokit/SKILL.md)** — the one kit whose input is a *finished session*. You run it after a session that was harder than it should have been. It has the session log digested by a subagent, finds the friction moments, and traces each one to a gap in the environment: a missing check, a missing pointer, a no-op instruction, or a skill defect. Every candidate quotes the moment it comes from, so a candidate with no quote is dropped and an empty report is a real result. It saves a ranked report to `docs/retros/NNNN-retro-<slug>-YYYY-MM-DD.md` and **changes nothing else**. Each fix routes to its owner: a skill defect to `skillkit`, a check or a pointer to `implementkit`, a term to `domainkit`, a stale doc to `wikikit`. A judgement-call rule lands in `CODING_STANDARDS.md`, which `reviewkit` reads, so the always-loaded agent guide stays a set of pointers. `retrokit all` reads a session from any repo on the box, and the report still lands in the repo you run it in.
- **[`skillkit`](../../skills/skillkit/SKILL.md)** — authors a new skill in this collection from scratch: naming, drafting, trigger cases, live testing, publishing. It also re-checks an existing skill after you change it. It hands you a commit message rather than committing. [Add a new skill](./how-to/add-a-new-skill.md) is the same path by hand.
- **[`ideakit`](../../skills/ideakit/SKILL.md)** — the loop's upstream. It keeps one ideas repo at `~/ideas`, a folder per idea plus a jotpad for the thoughts that have none, and thinks about exactly one idea at a time across sessions. Eight modes run from `jot` to `close`; `session` is the one that thinks, and nothing lands on disk until you ask, because the discussion is the deliverable. It dispatches an idea's research questions to `researchkit`, hands validation to you to run in `validatekit`, folds the answers you keep back into that idea's own log, and an idea settled enough to shape work leaves through `plankit` in the project repo, which is where it joins the map above.
- **[`namekit`](../../skills/namekit/SKILL.md)** — names a project to a naming convention you already use, then proves the name free before you commit to it. `generate` interviews, resolves the convention, and shows a ranked shortlist of twelve; you pick two or three and only those get probed against the domain, npm, and GitHub namespaces. `check` probes names you already have. It names the thing and stops: no logo, no tagline, and it never registers anything. A free name routes to `repokit` for the new repo's metadata, and a name that came out of an idea session routes the decision back into `ideakit`'s log.
- **[`tutorkit`](../../skills/tutorkit/SKILL.md)** — the only kit that targets the person rather than the repo. Every other skill assumes you already know the thing and makes you faster at it; this one is for ending up knowing it. State lives in a separate learning repo at `~/learning`, so it writes nothing into the project you're working in. Two devices carry it: **predict before you explain**, because a wrong prediction names the broken mental model that's blocking the correct one, and an **explain-back gate** that keeps a lesson open until you restate the concept yourself. It doesn't route into the loop; the only sideways moves are to `researchkit` when the question turns out to be a tool decision, and to `prototypekit` when the honest answer is to go build the thing.
- **[`seokit`](../../skills/seokit/SKILL.md)** — the one kit whose input is a URL rather than the repo. `audit` checks one page, `crawl` sweeps a site, and both write a dated report to `docs/seo/NNNN-seo-<slug>-YYYY-MM-DD.md` with every finding backed by evidence from the fetched page. It targets a local server inside the site's repository first, so a gap gets caught before deploy instead of after the next crawl, and it stops to offer a production build when the URL turns out to be a hot-reload dev server. Each run writes a new report and the next one diffs against it, which is how it answers "did my fixes land". It reports and plans; the fixes route to `implementkit`.

## Three traps worth internalizing

**The grill stamp gates unattended work.** No `Grilled: YYYY-MM-DD` on the plan, and no word from you that the work is grilled, means `issuekit create` files everything as `needs-planning`, which means `issuekit start` refuses it, which means `afkkit` can't touch it. That's the chain working as designed, not a bug — but it surprises people who skip the grill.

**A grilled issue can still need a person.** A phase marked `Attended:` (a design pick, a mockup approval) gets decided by `afkkit` itself, and an outward action the issue body does not approve, such as filing follow-up issues, becomes a line in the PR body instead. You see both in the PR's decisions section, after the work is built. If you want to make those calls yourself, settle them upstream: `plankit` marks attended phases and puts them first, `grillkit`'s build-stop round settles each one or records the approval in the plan, and its last round makes the mockups with `uikit mockup` and records the one you approve, so `afkkit` builds to it instead of picking.

**Rebase on both sides of review.** `prkit` rebases onto the base when it opens the PR. `mergekit fix` also rebases once the PR is under review, pushes with `--force-with-lease`, and reports how many review threads it outdated. Merging the base in is the exception, with a stated reason and your consent. Same rule from `gitkit`, applied on either side of the moment the PR becomes shared.

## A day, end to end

```sh
# Sitting down
/statuskit                          # what's the one next move?

# New idea, nothing filed
/researchkit which queue for this?  # if the stack is undecided
/plankit add background jobs        # → docs/plans/0001-plan-background-jobs-2026-08-03.md
/grillkit that plan                 # → folds decisions in, stamps Grilled:
issuekit create                     # → ready / blocked issues from the plan

# Working one
issuekit start 42                   # → gitkit worktree + setup, ready → in-progress
/implementkit #42                   # → unstaged, tests + build green
/commitkit                          # → grouped conventional commits, pushed
/reviewkit                          # → four passes over the branch diff
/verifykit proof                    # → docs/verify/... proof bundle (frontend)
/qakit                              # → docs/qa/0001-qa-<slug>-2026-08-03.md
/prkit                              # → PR open, issue → in-review

# Or all of that unattended, worktree included
afkkit 42

# Urgent fix or quick change, no issue
gitkit hotfix login crash on refresh # → hotfix-* worktree off the deploy branch
/commitkit && /prkit                # → hotfix(scope): PR into the deploy branch

# Landing it
mergekit list
mergekit start 34                   # → worktree + review pack + run command
mergekit close 34                   # → merge commit on your say-so, then issuekit close + sync
```

_Verified against `main`@`8f90290` on 2026-12-13._
