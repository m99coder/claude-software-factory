# Factory harness

The files an unattended Claude Code run uses in this repository. A dispatcher on the host runs one `claude -p` process per stage inside a sandbox and passes state through `.factory/run/`, which git ignores.

| Stage | Prompt | Result schema | Mode |
| --- | --- | --- | --- |
| Plan | `stages/plan.md` | `schemas/plan.json` | `--permission-mode plan` |
| Implement | `stages/implement.md` | `schemas/implement.json` | `--settings .factory/settings.json`, whose `Stop` hook runs `hooks/verify.sh` |
| Fix | `stages/fix.md` | `schemas/implement.json` | as implement |
| Review | `stages/review.md` | `schemas/review.json` | `--agents .factory/agents.json --agent reviewer`, a read-only agent |

The dispatcher writes these files before a stage starts:

- `.factory/run/ticket.md`: the ticket text, for every stage
- `.factory/run/plan.json`: the approved plan, for implement, fix and review
- `.factory/run/feedback.md`: failing check output or review findings, for fix
- `.factory/run/diff.patch`: the diff against the base branch, for review

`checks.sh` runs lint, types and tests; its exit status is the verdict. The dispatcher runs the base branch’s copy after every implement and fix stage and decides on that result alone. `hooks/verify.sh` runs the same checks as a `Stop` hook, which gives the agent the failing output for three rounds at most.

`factory.env` names the sandbox template, the install command and the sandbox size.
