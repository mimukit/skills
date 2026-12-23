## Mode: `status`

`status` fetches from `origin` and reads refs. The fetch updates remote branches and tags. It changes no working tree and no local branch.

### 1. Count

Run `pending.sh`, or `pending.sh --all` for `status all`. When the user names a directory, pass it.

This step is done when the script has printed a verdict for the project, or a row for each project that has a release or deploy history.

### 2. Resolve an unknown

For one project with the verdict `UNKNOWN`, look for the live commit in the project's deploy runbook and in a read-only platform query that the runbook names. When you find it, run `pending.sh --live <sha>`. Otherwise report the live commit as unknown and say what would record it, such as a `deploy-<UTC yyyymmdd-hhmm>` tag after each deploy.

`status all` skips this step and leaves each unknown row as it is.

### 3. Hand off

Print the script's block or table unchanged in a code fence. For one project, add up to three sentences that say what the pending work gives the users. Carry every note into the reply. A `stale` note means that the count is old. A `rolled back` note means that a repair seems to be on the base, so name the commit and ask the user to confirm the repair before a deploy.

| Verdict | Meaning | Next move to crown |
|---|---|---|
| `STUCK` | A release tag exists that no deploy carries. | Finish it: `shipkit` resumes that version. |
| `HOLD` | The live version is a rollback, and the base still ships the work that failed. | Revert or fix that commit on the base. Do not deploy yet. |
| `DEPLOY` | A feature, a fix, a migration, or a commit with no type is pending. | `shipkit`. |
| `UNKNOWN` | No evidence names the live commit. | Find or record the live commit. |
| `MINOR` | Only docs, tests, refactors, or chores are pending. | Wait for the next feature or fix. |
| `LIVE` | Nothing is pending. | There is no next step. |

- **What changed.** Say that nothing changed except the fetched refs.
- **Where it landed.** The reply is the only output. `status` writes no file.
- **Next.** Crown one move from the table. For `status all`, crown the first row, and give its path.
