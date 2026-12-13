# Architecture

This repo has no application code. It's a collection of Markdown instruction files plus the shell tooling that keeps them consistent and gets them onto machines. Understanding it means understanding four things: where skills live, how they reach an agent, what enforces the conventions, and how they get published.

## A skill is a directory with one entry file

```
skills/<name>/SKILL.md
skills/<name>/modes/<mode>.md      # optional satellites
```

`SKILL.md` is the entry point and the only required file. YAML frontmatter declares the skill's identity and routing; the body is the instructions an agent reads. No manifest ties the collection together — `skill_names()` in `scripts/lib.sh` enumerates the collection by globbing `skills/*/` and keeping directories that contain a `SKILL.md`. Adding a skill is creating a directory; there is nothing to register.

The frontmatter carries the contract:

- **`name`** must match the directory exactly, and be one lowercase word ending in `kit`. The suffix is a personal brand that reads as "a kit for X"; the functional word leads so a search for `commit` still finds `commitkit`.
- **`description`** front-loads an English "Use when …" trigger. This is a routing rule, not a title — agents and skills.sh decide whether to activate a skill primarily from this field, so the branded name never has to be the thing that matches.
- **`metadata.internal`** declares visibility, and is the one field with consequences outside this repo.
- **`allowed-tools`** scopes what the skill may do. Every skill here declares it. A skill that leaves it out inherits every tool the host offers, Bash included — lint warns and the security scan flags it.

### Satellites, for a skill whose modes are skipped

A skill that runs one mode per invocation makes the agent read the other modes for nothing. Nineteen skills ship a satellite file. `SKILL.md` keeps mode selection, the guards, and the vocabulary every mode shares, then points at one file per mode: `` mode `close` → read [modes/close.md](modes/close.md), then follow it ``. A satellite assumes the root is loaded, never repeats it, and carries the hand-off for the mode body it closes.

The gate is the branch and never raw size. `afkkit` walks its whole body on every issue run, so that body stays in `SKILL.md` whatever it weighs; only its hotfix branch, which an issue run skips, moves out to `afkkit/hotfix.md`. Thirteen skills use the `modes/` shape: `dbkit`, `domainkit`, `ideakit`, `issuekit`, `mergekit`, `motionkit`, `promptkit`, `repokit`, `seokit`, `tutorkit`, `uikit`, `verifykit`, and `wikikit`. Other satellites disclose one heavy branch to a flat sibling or a directory: `afkkit/hotfix.md`; `gitkit/clean.md`, `gitkit/container.md`, `gitkit/hotfix.md`, `gitkit/prepare.md`, `gitkit/rescue.md`, and `gitkit/stacks.md`; `promptkit/worked-example.md`; `qakit/db.md` and `qakit/worst.md`; `statuskit/declaration.md`; `uikit/stack.md`, `uikit/mobile.md`, and `uikit/mockup-gist.md`; `motionkit/recipes.md` and `motionkit/vocabulary.md`; `dbkit/orms.md`, `dbkit/tenancy.md`, and `dbkit/engines/`; and `seokit/references/`. Eight skills also keep their trigger cases in `evals/triggers.md`: `afkkit`, `dbkit`, `issuekit`, `mergekit`, `motionkit`, `plankit`, `retrokit`, and `seokit`. `plankit` and `retrokit` ship no other satellite.

Satellites ship with the skill on install, so `make lint` holds them to the root's reference-integrity checks and resolves every relative pointer from the file that wrote it.

## Two homes, one boundary

| Location | For | Discovery |
|----------|-----|-----------|
| `skills/<name>/` | public skills, and any skill being dev-linked for testing | `make` tooling, `make lint`, skills.sh |
| `.agents/skills/<name>/` | internal skills that only make sense inside this repo | auto-discovered by tools that read `.agents/skills`, plus a committed relative symlink at `.claude/skills/<name>` |

The split exists because internal skills would otherwise pollute the public surface. A skill in `.agents/skills/` is always on inside this repo, needs no dev link, and stays out of the `skills/`-based lint, list, and skills.sh machinery by design.

`.agents/skills/` does not exist yet, because no skill has needed it yet. All 36 skills live in `skills/`, and every one is `metadata.internal: false`.

**`internal: true` is effectively unpublished.** skills.sh honors the field natively and hides such skills from discovery — they install only when someone sets `INSTALL_INTERNAL_SKILLS=1`. That's why the marker is a lint *error* rather than a warning: an undeclared skill has undefined publication behavior.

The price of `internal: false` is portability. A public skill gets installed alone into repos that have none of the others, so it must be self-contained — conventions inlined rather than linked, no dependency on this repo's `Makefile` or `AGENTS.md`, no repo-relative links, and it has to degrade to printing its output when there's no filesystem to write to. Lint checks the mechanical half of this.

## How a skill reaches an agent

Skills are tool-agnostic, but AI tools disagree about where skills live. The repo targets both conventions at once:

```
skills/<name>/  ──┬──▶  ~/.claude/skills/<name>     (Claude Code)
                  └──▶  ~/.agents/skills/<name>     (Codex, opencode, antigravity, …)
```

`scripts/lib.sh` holds both destinations in `SKILL_DEST_DIRS`, each overridable via `CLAUDE_SKILLS_DIR` and `AGENTS_SKILLS_DIR`. Every operation loops over that array, which is why one `make link` makes a skill live everywhere simultaneously.

### The status model

The interesting design problem is that a dev symlink and a real skills.sh install compete for the same path. `lib.sh` resolves this in two layers.

`link_status()` classifies one destination directory: **linked** (our symlink), **foreign** (a symlink pointing elsewhere), **real** (a genuine file or directory), or **unlinked** (nothing there).

`agg_status()` then folds the per-directory answers into the single badge you see in `make list`, and the folding rules encode a policy:

- Any `real` anywhere wins the whole verdict, because a non-symlink install is something the tooling must not silently modify.
- All destinations `linked` gives `linked` — or `swapped` when a `.skshbak` backup exists alongside, meaning the repo copy is running in place of a published install.
- Present in some destinations but not cleanly linked in all gives `partial`, which is the signature of an interrupted `link` or `unlink`.

**Nothing is ever deleted to make room.** When `link` meets a `foreign` or `real` entry it renames it to `<name>.skshbak` (the suffix is `SKILL_BACKUP_SUFFIX`) and symlinks over it; `unlink` removes the symlink and moves the backup back. If a backup already exists, `link` refuses that directory rather than clobber it — the one case where the tooling stops instead of resolving. [Recover a wedged dev link](./how-to/recover-a-wedged-dev-link.md) covers getting out of it.

`lib.sh` is sourced, never executed, and is kept bash 3.2 safe so it runs on macOS's system bash.

## What enforces the conventions

Two scripts, both surfaced through the `Makefile` and both run in CI by `.github/workflows/lint.yml` on pushes to `main` and on every pull request.

### `make lint`

Per skill, it checks frontmatter validity — `SKILL.md` exists with frontmatter, `name` matches the directory and fits the `kit` pattern, `description` carries a "Use when" trigger within its first 300 characters and stays under the 1,024-character Agent Skills limit, `license` is present, `metadata.internal` is declared as a boolean, and a description avoids "proactively" when the skill sets `disable-model-invocation: true` (a warning) — and then five more things:

**A declared tool surface.** `allowed-tools` is a warning rather than an error, because a skill can have a defensible reason to inherit everything. The escape hatch is `TOOLS_EXEMPT` in the script, currently empty, and joining it means writing the reason into the skill's own Notes. The field is load-bearing here rather than decorative: `researchkit` withholds Bash precisely so a host that honors the declaration cannot run a spike instead of reading sources. An undeclared surface should be a decision somebody made, not one nobody noticed. Two further warnings compare the declaration with the body: a skill that grants `Task` or `Agent` but never dispatches a subagent, and a skill that numbers `NNNN` artifacts but grants neither `Bash` nor `Glob`, so it has no way to list the directory and find the next serial.

**Reference integrity.** It builds the set of GitHub heading anchors for the document (mirroring github-slugger's rules) and checks every intra-doc `](#anchor)` link against it. A broken anchor is an error. It also flags `step N`-style cross-references as warnings, because a bare number binds to a step's *position* — reorder the steps and the reference silently points at the wrong one, with no tool able to detect it. A named anchor binds to identity instead and breaks loudly right here. Both checks run over every satellite as well as the root, since a satellite ships with the skill and a rotting pointer inside one is invisible to the reader who never opens it.

**Pointer resolution.** Every relative link, in the root and in each satellite, has to resolve on disk from the directory of the file that wrote it. This is what makes the split shape safe: a root that points at a mode file it never created is a skill that dead-ends mid-run, and the failure only shows up in the one mode nobody tested. The portability check treats the two directions differently on purpose — `](../…)` in a `SKILL.md` escapes the skill directory and breaks once installed, while the same pointer in a satellite is just the satellite reaching its own root.

**A closing hand-off section.** Every skill is required to end by recapping what it did and naming the next move. A split skill passes when the root carries that section or when every one of its `modes/*.md` does, because a per-mode hand-off belongs beside the mode body. Lint verifies that the section exists and that it names a next move or says there is none; whether the move is the right one is a review judgment. No skill is exempt: `HANDOFF_EXEMPT` in the script is empty.

**No trigger list in the body.** A `## When this fires` or `## When to use` section that quotes three or more phrases repeats the `description`, which already carries the triggers and is the only part that loads before the skill fires. Lint warns on it in the root and in every `modes/*.md`. Routing rules in the same section stay, because they carry no quoted phrases.

Full runs add four cross-file checks that a per-skill run (`make lint name=<skill>`) deliberately skips:

- **Shared-contract tables.** Two tables are duplicated across skills on purpose, because each skill must stand alone once installed and so neither pair can point at a shared source: the lifecycle and priority label maps between `issuekit` and `repokit`, and the commit-type table between `commitkit` and `issuekit`. Nothing else keeps the copies aligned, so lint diffs them.
- **The workflow map.** [`docs/wiki/workflow.md`](./workflow.md) duplicates skill facts deliberately so a reader gets one map. Lint guards the three that rot on a rename: every skill it names must exist, every `<kit> <mode>` invocation must name a mode that skill actually defines, and every lifecycle label in its vocabulary section must still live in `issuekit`. These are greps over backtick spans — a loud tripwire, not a proof.
- **The cheatsheet.** [`docs/wiki/cheatsheet.md`](./cheatsheet.md) is generated by `scripts/cheatsheet.sh` from the what-clause of each skill's `description`, so lint regenerates it into a temp file and diffs. Nothing on the page is authored, which is what makes the check unambiguous: a difference always means a description moved and nobody ran `make cheatsheet`. Deriving the page rather than writing it is the point. A hand-kept recall list goes stale in a week, and no reader can tell.
- **Collection parity.** Five facts live outside any one skill, and each used to depend on a person remembering it. The README skills table must list exactly the skills on disk (error). So must the skill links on [`index.md`](./index.md) (error), so a new skill is never unreachable from the docs. Every group on [`index.md`](./index.md) must match the `skills.sh.json` group of the same title, member for member, in any order (error); this is what finally checks placement, because the JSON is the one place the grouping is already written down. A backlog row in `IDEAS.md` naming a skill that has shipped is a warning. So is a skill that dispatches to a sibling marked `disable-model-invocation: true`, because the host refuses that call and the sibling has to be named for the user to run instead; the match is a heuristic over hand-off verbs, which is why it only warns.

Errors fail the run; warnings are reported and don't.

### `make security`

A heuristic scan that is explicitly *not* trying to be byte-identical to the scanners skills.sh runs at publish time (Gen Agent Trust Hub, Socket, Snyk). It catches the same **classes** of finding so a flag surfaces locally before it appears publicly on the directory page.

Six classes, each mapped to the scanner it mirrors, each carrying a severity. A skill's tier is the maximum severity across its findings, and the run fails when the worst tier reaches `SECURITY_FAIL_TIER` — `high` by default. In practice `Med` is the normal resting state for a skill that legitimately drives the shell, which is most of them; `High` means detection-evasion phrasing or a destructive command pattern, and is a real signal.

## How skills get published

**There is no publish step.** skills.sh discovers a repo through install telemetry: the first time anyone runs `npx skills add mimukit/skills` against a public GitHub repo containing a valid `skills/<name>/SKILL.md`, the repo gets a directory page. Publishing a change is therefore `git push`, and nothing else triggers it.

That inverts the usual dependency. Because the directory reads the repo directly, the repo's own state *is* the published state — which is why the conventions are enforced by CI rather than by a release process, and why `skills.sh.json` (which groups how skills render on the directory page, and affects nothing about how the CLI installs them) has to be updated in the same change that adds or renames a public skill. Lint checks it indirectly: every group on `index.md` has to match the `skills.sh.json` group of the same title, so a new skill filed on the index but missing from the JSON fails the run.

## Documentation layout

`docs/` holds two kinds of thing that should not be confused.

| Path | Kind | Tracked |
|------|------|---------|
| `docs/wiki/` | reader documentation — this set | yes |
| `docs/plans/`, `docs/research/`, and `docs/reviews/` today, joined by `docs/qa/`, `docs/handoffs/`, `docs/debug/`, `docs/refactor/`, `docs/prompts/`, `docs/validation/`, `docs/names/`, `docs/seo/`, `docs/retros/`, `docs/adr/` as skills write them | process artifacts written for a maintainer mid-flow; they expire | yes |
| `docs/status/`, `docs/tests/`, `docs/verify/` | disposable scratch output | no — gitignored |

Process artifacts record what was decided at a moment in time and are never read as sources of truth for reader documentation. A plan that describes a skill's intended design may have been superseded by the skill itself.

Artifacts are named `NNNN-<type>-<slug>-YYYY-MM-DD.md`. `NNNN` is a zero-padded serial counted per directory, and the date is the **creation** date. Both stay fixed when the file is edited.

_Verified against `main`@`8f90290` on 2026-12-13._
