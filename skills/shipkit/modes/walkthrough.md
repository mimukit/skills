## Mode: `walkthrough`

A walkthrough is one document that the user reads, alone and at any time, to see each new feature of a release. **Never turn it into a series of questions**, and never ask for the result of a check.

### 1. Read the setting

**The runbook comes first.** When it already makes a walkthrough or a test guide for this release, use that document. Ask nothing, and write no second one.

Otherwise the project's setting decides. It lives in the local git config, so every worktree and every agent on this machine reads the same value, and the tree stays clean:

```sh
git config --local --get shipkit.walkthrough    # none, checklist, markdown, or pdf
```

| Value | What each deploy leaves |
|---|---|
| `none` | No document. |
| `checklist` | A short Markdown list, one tick box for each feature or fix. |
| `markdown` | A step-by-step guide in Markdown. |
| `pdf` | The same guide as a PDF. |

**With no value, ask one time for the project.** A bare `shipkit` or a `hotfix` asks this beside the go-ahead, so that nothing waits for the user after the deploy. Ask which document each release of this project gets, offer the four values with `none` first, and say that the answer is saved and can change later. Save the answer:

```sh
git config --local shipkit.walkthrough <value>
```

When the user gives no answer, treat this run as `none` and save nothing. When the user declines the deploy but picks a value, save the value.

**The user can change the value at any time** in plain words, such as "stop making a walkthrough for this project". Save the new value, confirm it in one line, and stop there unless the user also asks for a document. A request for one document in one format does not change the setting.

This step is done when the setting has a value, or the user gave no answer.

### 2. Write the document

Skip this step when the value is `none`, unless the user asked for a document now. With `none` and no format in the request, write a `checklist`.

**Cover every feature and fix in the deployed version that a user can see.** Take them from the commits between the previous live commit and this one, and take the steps from the QA plans in `docs/qa/` for that work. When nothing in the deploy is visible to a user, write no file and say so.

- Put the version, the date, and the live URL of each changed app at the top.
- Give each item its page, the action, the expected result, and the role that can see it. Take each label from the code. In a `checklist`, an item is one tick box of one or two lines. In a guide, it is a short section with one tick box for each step.
- Mark an item that reaches a real customer, sends a real message, or moves real money. Put those items last.
- Name data that is not complete yet, and when it will be.
- Write for a person who does not know the code: no commit hashes, scopes, or file paths.

Save it in the project's main checkout, because a hotfix worktree is removed later. Name it `docs/walkthroughs/NNNN-walkthrough-v<version>-YYYY-MM-DD.md`, with the short SHA in place of the version when there is no release. `NNNN` is the highest four-digit serial in that directory across every worktree plus one, and starts at `0001`. For the same version, update the file in place.

The file is a local copy that nobody commits, and an untracked file would block the next release. Before the first one, when `git check-ignore -q docs/walkthroughs/x.md` fails, add the directory to the local exclude file:

```sh
printf 'docs/walkthroughs/\n' >> "$(git rev-parse --git-common-dir)/info/exclude"
```

For `pdf`, write the Markdown first, then convert it with a tool the machine already has, such as `pandoc` or a headless browser that prints to PDF. Keep the same file name with `.pdf`. With no such tool, keep the Markdown and say why there is no PDF. Install nothing.

This step is done when each visible feature and fix has an item, and the file exists. With no filesystem, print the document as a code block.

### 3. Hand off

- **What changed.** Name the document and the number of items, or the new value of the setting.
- **Where it landed.** Give the path, and say that the file is local and not committed.
- **Next.** The user reads the document when they want to. Say that there is no next step.
