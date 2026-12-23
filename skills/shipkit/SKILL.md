---
name: shipkit
description: >-
  Show what is merged but not live yet, for one project or every project beside it, and cut a release from the Conventional Commits a repo already writes. Use when the user asks "what's not deployed yet", "how far behind is production", or "which projects need a deploy", or says "cut a release", "what's the next version", "generate a changelog", or "/shipkit".
license: MIT
allowed-tools: Bash, Read, Write, Edit, AskUserQuestion, Skill
metadata:
  internal: false
---

# shipkit

Two modes:

- **`status`.** Report the live commit, what is pending behind it, and one verdict. `status all` ranks every project in the same directory. A bare `shipkit` runs `status`.
- **`release`.** Derive the version and the changelog, then tag and publish a GitHub release behind a preview. `release preview` stops at the preview.

## Pick the mode

- mode `status` → read [modes/status.md](modes/status.md), then follow it.
- mode `release` → read [modes/release.md](modes/release.md), then follow it.

A request to deploy belongs to the project's own deploy skill, runbook, or deploy command. Run `status`, then name that owner and stop.

## Shared rules

- **Live means deployed.** The base branch is never evidence of what is live. The evidence is, in order: the newest `deploy-*` or `rollback-*` tag, a successful GitHub production deployment, then the newest release tag of a repo that has no deploy command. Name the evidence you used. With none, the live commit is unknown.
- **The project's runbook wins.** A project's deploy skill, `docs/runbook-deploy.md`, or deploy script owns its commands, gates, and documents. Name it and follow it.
