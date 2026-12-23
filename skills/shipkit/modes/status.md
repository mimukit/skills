## Mode: `status`

`status` fetches from `origin` and reads refs. The fetch updates remote branches and tags. It changes no working tree and no local branch.

### 1. Count

Run `pending.sh`, or `pending.sh --all` for `status all`. When the user names a directory, pass it.

This step is done when the script has printed a verdict for the project, or a row for each project that has a release or deploy history.

### 2. Resolve an unknown

For one project with the verdict `UNKNOWN`, look for the live commit in the project's deploy runbook and in a read-only platform query that the runbook names. When you find it, run `pending.sh --live <sha>`. Otherwise report the live commit as unknown and say what would record it, such as a `deploy-<UTC yyyymmdd-hhmm>` tag after each deploy.

`status all` skips this step and leaves each unknown row as it is.

### 3. Summarize the pending work

Turn the script's commit list into short summaries of what each group of people gets. Read a commit's body or diff when its subject does not say what changes for them.

- Group by who gets the change: **Customers**, **Staff**, and **System**, or the names that fit the project, such as **Users** and **Developers**. Leave out an empty group.
- Write a maximum of three bullets for each group, with the largest change first. Combine related commits into one bullet, and keep each bullet under 12 words.
- Write the result, not the commit: "Reset a password from the login page", with no hash, type, or scope. Put changes that only a developer of the project sees last, or leave them out.

This step is done when every listed feature, fix, and commit with no type is in a bullet, or you left it out as minor. `status all` skips this step.

### 4. Hand off

Print the layout below as Markdown, not in a code fence. The script's raw output and its commit list stay out of the reply. Print the commit list only when the user asks for it.

```markdown
### 🟡 Deploy: 20 features and 10 fixes are not live

**<project>** · live `v0.14.0`, 2 days ago · 47 commits pending · 1 open PR

**Customers**
- Reset a password from the login page
- Trace an API request to its messages

**Staff**
- Organization detail page, with role and API key changes

**System**
- Failing SMS providers stop and recover automatically

**⚠️ 5 migrations:** `0058` to `0062` (request ID, SMS provider health, message expiry)

**Note:** <each note from the script>

**Next:** `/shipkit`
```

- The headline is the mark, the verdict, and the reason. Take each number from the script.
- Name the evidence after the live version when it is not a deploy tag, such as `live v1.2.0 (release tag)`.
- Leave out a line that has nothing to say: no migrations, no notes, or no open PRs. Write "open PRs not checked" when the script says so.
- `LIVE` is the headline, the project line, and any note.

Carry every note into the reply. A `stale` note means that the count is old. A `rolled back` note means that a repair seems to be on the base, so name the commit and ask the user to confirm the repair before a deploy.

| Verdict | Headline | Meaning | Next move to crown |
|---|---|---|---|
| `STUCK` | 🔴 Stuck | A release tag exists that no deploy carries. | Finish it: `shipkit` resumes that version. |
| `HOLD` | 🔴 Hold | The live version is a rollback, and the base still ships the work that failed. | Revert or fix that commit on the base. Do not deploy yet. |
| `DEPLOY` | 🟡 Deploy | A feature, a fix, a migration, or a commit with no type is pending. | `shipkit`. |
| `UNKNOWN` | ⚪ Unknown | No evidence names the live commit. | Find or record the live commit. |
| `MINOR` | 🟢 Minor | Only docs, tests, refactors, or chores are pending. | Wait for the next feature or fix. |
| `LIVE` | 🟢 Live | Nothing is pending. | There is no next step. |

**`status all`** prints one Markdown table with a row for each project, in the script's order. Its columns are the project, the headline word with its mark, the live version with its age, the pending features and fixes, the migrations, and the note. Put the script's count of repositories below it. Then crown the first row as the next move, and give its path.

`status` writes no file, so the reply has no line for what changed or where it landed.
