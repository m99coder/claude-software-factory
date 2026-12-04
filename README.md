# factory

A dispatcher that takes one ticket through plan, implement, checks and review with Claude Code in a [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) micro-VM. The agent works in the sandbox on a clean clone; commits are the only thing that comes back, and a human approves the plan and merges the pull request.

![Ticket flow: you start a plan, the factory plans in a sandbox, you approve, the factory implements, checks and reviews in a second sandbox and fetches the commits, you review the branch, and the factory opens a draft pull request.](docs/flow.svg#gh-light-mode-only)
![Ticket flow: you start a plan, the factory plans in a sandbox, you approve, the factory implements, checks and reviews in a second sandbox and fetches the commits, you review the branch, and the factory opens a draft pull request.](docs/flow-dark.svg#gh-dark-mode-only)

## Requirements

- `sbx`, signed in, with a stored `anthropic` secret and a deny-all network policy that allows the model API and the package registry
- a template image loaded into `sbx`; `templates/node/build` builds one for Node.js repositories
- `git`, `jq` and, for `publish`, `gh`
- a repository whose base branch has the `.factory/` harness committed: stage prompts, result schemas, `checks.sh`, `settings.json`, `agents.json` and `factory.env`; `harness-example/` is a complete example project with a working one

## Run a ticket

Plan the ticket. The dispatcher clones the repository’s current branch, starts a sandbox, runs the plan stage and removes the sandbox:

```bash
./factory plan DEMO-1 <repository> ticket.md
```

Read the plan in `~/.local/state/factory/<id>/plan.md`; `plan.json` next to it is what the agent receives, and it can be edited before approval. Approve it:

```bash
./factory approve DEMO-1
```

Build it. The dispatcher starts a fresh sandbox, installs dependencies, runs the implement stage, runs the checks, runs the review and fetches the branch into the repository as `factory/<branch>`:

```bash
./factory build DEMO-1
```

Review the branch, then push it and open a draft pull request:

```bash
./factory publish DEMO-1
```

`./factory status` lists every ticket with its status and cost, and `./factory clean <id>` removes a ticket’s sandbox and state.

Watch every ticket move through the stages on a board. The command writes `dashboard.html` into the state folder, opens it in the browser and keeps it current until you stop it with Ctrl-C; the page reloads itself every three seconds:

```bash
./factory dashboard
```

The board has one column per stage and one per gate. A card shows the ticket, the stage it is in and for how long, its fix rounds and its cost; cards that wait for you sit in the gate columns, and a stopped ticket stays in the column of its last stage. `FACTORY_DASHBOARD_INTERVAL` sets the seconds between updates (default 2), and `./factory dashboard --once` writes the page a single time.

[RUNBOOK.md](RUNBOOK.md) covers the one-time setup, onboarding a repository, writing a ticket and what to do when a ticket stops.

## What decides

- **Checks:** the dispatcher runs the base branch’s `.factory/checks.sh` in the sandbox after every implement and fix stage. Its exit status is the verdict; the agent’s own report and the `Stop` hook are advisory. Failing output goes to a fix stage twice at most.
- **Review:** a read-only agent returns `approve`, `fix` or `human`. `fix` gets one fix stage followed by the checks.
- **Guard:** a change that touches `.github/` or `.factory/`, or that exceeds `FACTORY_MAX_DIFF_LINES` (800), stops as `needs-human`.
- **Approval:** `build` runs only on a plan whose hash matches the approved one.

Prompts, schemas and checks are read from the clean clone on the host, so they come from the base branch whatever the agent changed in its work tree.

## Statuses

`planned` waits for approval, `approved` waits for `build`, `ready` waits for review and `publish`, and `published` has a pull request. `needs-human` and the `*-failed` statuses stop the ticket; the state folder holds each stage’s result and log. `build` runs again on a ticket that stopped during a build, with the same approved plan.

## Settings

| Variable | Default | Purpose |
| --- | --- | --- |
| `FACTORY_BASE` | the repository’s current branch | base branch for the clone and the pull request |
| `FACTORY_TICKET_URL` | none | puts `Closes [<id>](<url>).` on line 1 of the pull request body |
| `FACTORY_PLAN_MODEL`, `FACTORY_REVIEW_MODEL` | `opus` | model for the plan and review stages |
| `FACTORY_IMPLEMENT_MODEL` | `sonnet` | model for the implement and fix stages |
| `FACTORY_PLAN_BUDGET`, `FACTORY_REVIEW_BUDGET` | `3` | budget cap in USD per stage |
| `FACTORY_IMPLEMENT_BUDGET` | `10` | budget cap in USD per implement or fix stage |
| `FACTORY_MAX_DIFF_LINES` | `800` | largest change the guard lets through |
| `FACTORY_DASHBOARD_INTERVAL` | `2` | seconds between two updates of the board |
| `XDG_STATE_HOME` | `~/.local/state` | parent of the `factory/` folder that holds every ticket’s state and the board |

The template, the install command and the sandbox size come from the repository’s `.factory/factory.env`.

## Layout

| Path | What it is |
| --- | --- |
| `factory`, `lib/`, `tests/` | The dispatcher and its unit tests |
| `templates/node/` | The sandbox template for Node.js repositories, with `build` and `verify` scripts |
| `harness-example/` | A complete example project, `example-slugify`: a small TypeScript library with the `.factory/` folder and `CLAUDE.md` a repository brings and a ticket to try |
| `docs/` | The flow diagram in a light and a dark variant |
| `RUNBOOK.md` | Setup, onboarding, tickets, failures, upkeep, clean-up |
| `LICENSE` | The MIT licence |

## Develop

```bash
shellcheck -x factory lib/*.sh \
  templates/node/build templates/node/verify
```

```bash
shfmt -d factory lib/*.sh templates/node/build templates/node/verify
```

```bash
bats tests
```
