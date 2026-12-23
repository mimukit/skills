# shipkit trigger cases

Run each prompt in a fresh session and record whether shipkit fired and which mode ran. A near-miss that fires shipkit is an overtrigger.

## Should fire

**status**

- "What's not deployed yet?"
- "How far behind is production?"
- "Which of my projects need a deploy?" (`status all`)
- "/shipkit"

**release**

- "Cut a release"
- "What's the next version?"
- "Generate a changelog"

## Should not fire

- "What should I do next?" (statuskit)
- "Commit this" (commitkit)
- "Merge PR #34" (mergekit)
- "Deploy to production" in a project with its own deploy skill (that skill)
