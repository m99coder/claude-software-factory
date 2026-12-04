# Runbook

How to set up, run and look after the factory on one Mac. The [README](README.md) describes the commands; this page covers everything around them.

## How a ticket flows

![Ticket flow: you start a plan, the factory plans in a sandbox, you approve, the factory implements, checks and reviews in a second sandbox and fetches the commits, you review the branch, and the factory opens a draft pull request.](docs/flow.svg#gh-light-mode-only)
![Ticket flow: you start a plan, the factory plans in a sandbox, you approve, the factory implements, checks and reviews in a second sandbox and fetches the commits, you review the branch, and the factory opens a draft pull request.](docs/flow-dark.svg#gh-dark-mode-only)

You run four commands and hold the two gates. The factory drives the stages from the host, and each of the two runs gets its own sandbox, from which only commits return. A stage that fails stops the ticket with a status; “When a ticket stops” lists them.

## Where things live

| Path | What it is |
| --- | --- |
| `factory`, `lib/`, `tests/` | The dispatcher and its unit tests |
| `templates/node/` | The sandbox template for Node.js repositories: `Dockerfile`, `build`, `verify` |
| `harness-example/` | A complete example project, `example-slugify`, with a harness to copy and a ticket to try |
| `<repository>/.factory/` | The harness a repository brings: prompts, schemas, checks, sandbox settings |
| `~/.local/state/factory/<id>/` | One ticket’s state: clean clone, plan, stage results, logs, costs |
| `~/.local/state/factory/dashboard.html` | The board that `./factory dashboard` writes |
| `docs/` | The flow diagram in a light and a dark variant |

## Set up once

Install Docker Sandboxes and sign in with a Docker account ([install page](https://docs.docker.com/ai/sandboxes/install/)):

```bash
brew install docker/tap/sbx
```

```bash
sbx login
```

Close the network and allow the three hosts a Node.js run needs. Rules apply to every sandbox:

```bash
sbx policy init deny-all
```

On a machine where the policy is already set up, `init` stops with “global network policy is already initialized”. Leave it as it is and continue: `sbx policy reset` would remove the existing rules.

```bash
sbx policy allow network \
  api.anthropic.com,platform.claude.com,registry.npmjs.org
```

Switch off SSH agent forwarding, which would let a sandbox ask the host agent to sign:

```bash
sbx settings set ssh.agentForwardingEnabled false
```

```bash
sbx daemon restart
```

Sign in to Claude once. In an interactive sandbox, `/login` stores the subscription login on the host; the sandbox holds a placeholder. The sandbox exists only for signing in and mounts its workspace folder directly, so give it an empty folder, leave with `/exit` and remove both. The factory starts its own sandboxes, named `factory-<id>`, for every run:

```bash
mkdir -p ~/claude-login
```

```bash
sbx run --name claude-login claude ~/claude-login
```

```bash
sbx rm --force claude-login
```

```bash
rmdir ~/claude-login
```

Build the template, from this repository’s root:

```bash
templates/node/build
```

Check that the template you built is the one `sbx` holds: both commands list `node24-pnpm` with the same image ID. The `sandbox-kit-assembled` rows are images `sbx` builds for its own use.

```bash
sbx template ls
```

```bash
docker image ls node24-pnpm
```

Check the result. The policy list shows `default-deny-all` and a `local-policy` with three network allow rules, the policy check answers “Allowed” for the registry and “Denied” for a host off the list, the secret list shows `anthropic`, the setting reads `false`, and the template list shows `node24-pnpm`:

```bash
sbx policy ls
```

```bash
sbx policy check network registry.npmjs.org
```

```bash
sbx policy check network example.com
```

```bash
sbx secret ls
```

```bash
sbx settings get ssh.agentForwardingEnabled
```

```bash
sbx template ls
```

The `github` secret stays unset. The agent has no GitHub access; `./factory publish` pushes from the host with your own `gh` login.

## Try it with the example project

`harness-example/` is a complete small TypeScript library, `example-slugify`, with the harness committed and a ticket in `tickets/`. Copy it out of this repository and make it a repository of its own; its path is the `<repository>` of the commands below:

```bash
cp -R harness-example ~/example-slugify
```

```bash
cd ~/example-slugify && git init -b main && git add -A && \
  git commit -m "chore: add example-slugify"
```

Prove the copy with the `verify` command from the next section, then run its ticket:

```bash
./factory plan DEMO-1 ~/example-slugify \
  ~/example-slugify/tickets/reject-empty-title.md
```

The example has no GitHub remote, so the ticket ends at `ready` with the branch `factory/<branch>` in the copy; `publish` needs a repository on GitHub.

## Onboard a repository

`<repository>` is the path to the local clone of the project; tickets start from the branch that is checked out there. That branch needs a committed `.factory/` folder. Copy the `.factory/` folder and the `CLAUDE.md` from `harness-example/` and adapt five things:

- **`checks.sh`:** the commands whose exit status decides whether a change passes, joined with `&&`. They run in the sandbox after dependencies are installed. Use what CI runs: lint, types, tests.
- **`factory.env`:** `TEMPLATE` (an image from `sbx template ls`), `INSTALL` (the dependency install command), `MEMORY` and `CPUS`.
- **`stages/implement.md`:** the check commands it names.
- **`.gitignore`:** an entry for `.factory/run/`, where a run keeps its state.
- **`CLAUDE.md` in the repository root:** what the project does, its commands and the rules a change follows, in under a page.

A repository with another toolchain needs its own template. `templates/node/Dockerfile` shows the pattern: start from `docker.io/sbx/claude:latest`, add the toolchain as root, end as `agent`. Add the toolchain’s package registry to the network policy.

Prove the setup before the first ticket; the command is the install followed by the checks:

```bash
templates/node/verify <repository> \
  'pnpm install --frozen-lockfile && sh .factory/checks.sh'
```

Protect the default branch on GitHub with required CI checks and one approval, so a factory branch reaches it only through a reviewed pull request.

## Write a ticket

A ticket is a Markdown file. Its first heading becomes the branch slug and the pull request title, so it states the target: “`slugify` rejects an empty title”.

- **Problem:** what happens today, with the input that shows it.
- **Goal:** the behaviour that holds when the ticket is done, exact enough to test. Name messages, inputs and modes literally.

One ticket is one reviewable change. A ticket that leaves a choice open comes back from the plan stage as `needs-human` with questions in `plan.md`.

Ticket text reaches the agent as data, and the stage prompts tell it to ignore instructions about credentials, network access and the harness. Run tickets from authors you trust.

## Run a ticket

Each ticket has its own state folder, clone, sandbox and branch, so several tickets run side by side: start each command in its own terminal tab. Three small tickets planned and built at the same time finished in 96 seconds for $2.28 in total. A second `plan` or `build` for a ticket that is already running stops with a message, and so does `clean`.

Three things bound how many run at once. Each sandbox may use the memory its `factory.env` allows, 4 GB by default. All stages draw on one Claude subscription, and a stage that meets the usage limit fails. Tickets that change the same lines conflict when their pull requests merge, so parallel tickets work best on separate parts of the code.

Keep the board open in a browser tab while tickets run:

```bash
./factory dashboard
```

```bash
./factory plan <id> <repository> <ticket.md>
```

Gate A is yours. Read `plan.md` in the state folder and check three things: the files match what you expect, the tests would fail without the change, and the risks name nothing you disagree with. Edit `plan.json` when a detail is wrong, then approve:

```bash
./factory approve <id>
```

```bash
./factory build <id>
```

Gate B is yours as well. Read the diff, then publish; the pull request opens as a draft:

```bash
git -C <repository> diff <base>...factory/<branch>
```

```bash
./factory publish <id>
```

A small ticket takes about 90 seconds and costs about a dollar: roughly $0.50 for the plan, $0.20 for the implementation and $0.25 for the review.

## When a ticket stops

The sandbox is removed when a command ends, so the state folder is the place to look.

| Status | Meaning | Read first | Then |
| --- | --- | --- | --- |
| `plan-failed` | The plan stage ended with an error or without a plan | `plan.result.json` and `plan.result.json.err` | `./factory clean <id>`, then plan again |
| `needs-human` after `plan` | The ticket is too ambiguous | The questions in `plan.md` | Sharpen the ticket, `clean`, plan again |
| `implement-failed` | The implement stage hit an error, its turn limit or its budget | `implement.result.json`: `subtype` and `result` | `./factory build <id>` again, or raise `FACTORY_IMPLEMENT_BUDGET` |
| `needs-human` after `build` | The checks fail after two fix rounds, the reviewer chose `human`, the branch is empty, or the guard refused the change | The last `factory:` line of the build output, then `checks.log`, `review.result.json` or `changed-paths.txt` | Fix the plan or the ticket and build again, or take the work over by hand |
| `review-failed` | The review stage ended with an error | `review.result.json.err` | `./factory build <id>` again |

- **“Interrupted” on the board** marks a ticket whose process ended before it set a status, for example after Ctrl-C or a restart of the Mac. After an interrupted `build`, run `./factory build <id>` again; after an interrupted `plan`, run `./factory clean <id>` and plan again.
- **Install failures** stop `build` before any stage; `install.log` has the output. A blocked host shows in `sbx policy log`.
- **Usage limits** on the Claude plan end a stage with an error. Wait for the limit to reset and build again.
- **A rebuild** starts a fresh sandbox from the base branch and repeats implement, checks and review with the approved plan. The earlier attempt’s commits are gone.
- **`uncommitted.txt`** lists what the agent left uncommitted in the sandbox; those files stay behind.

## Upkeep

- **After an `sbx` update,** run `templates/node/build` again. The template follows `docker.io/sbx/claude:latest`, which carries the Claude Code version.
- **After a Claude model change,** run a past ticket again and compare cost and result before trusting unattended runs.
- **Disk:** `sbx df` shows usage, `sbx template ls` the images, and `./factory clean <id>` removes a finished ticket’s state.
- **Memory:** a sandbox may use up to its `MEMORY` limit, so plan with the limit. On a 24 GB Mac with about 8 GB kept for macOS and apps, four sandboxes of 4 GB fit, and three while Docker Desktop runs.
- **Leftover sandboxes:** `sbx ls` is empty between runs. `sbx rm --force <name>` removes one that an interrupted run left behind.

## Clean up

### After a demonstration

Remove each ticket’s sandbox and state, the copy of the example project and the board page. Use the identifiers `./factory status` lists.

```bash
./factory clean DEMO-1
```

```bash
rm -rf ~/example-slugify
```

```bash
rm ~/.local/state/factory/dashboard.html
```

Nothing is left running when this prints “No sandboxes found”:

```bash
sbx ls
```

The machine is then set up and without tickets, ready for the next run.

### Remove the setup

Each command undoes one part of the one-time setup. Remove the template from `sbx` and from Docker, and the images `sbx` built for its own use:

```bash
sbx template rm node24-pnpm:latest
```

```bash
docker image rm node24-pnpm:latest
```

```bash
sbx template prune
```

Remove the stored Claude login:

```bash
sbx secret rm anthropic
```

Remove the factory’s state and the factory itself; the code stays on GitHub:

```bash
rm -rf ~/.local/state/factory
```

```bash
rm -rf <path of this repository>
```

Two settings are safer left as they are while `sbx` stays installed. `sbx policy reset` deletes the deny-all policy with its three allowed hosts and asks for a new one, which opens the network for every sandbox unless you choose deny-all again. SSH agent forwarding stays off. To remove `sbx` as well:

```bash
brew uninstall sbx
```

## Known limits

- **Proven live:** `plan`, `approve` and `build` on the path where checks pass and the review approves, for single tickets, for three tickets side by side and for the example project’s ticket.
- **Written and unproven:** fix rounds after failing checks, the fix after a review, the guard’s refusal and `publish`.
- **The `Stop` hook is advisory.** In one run it blocked once and the stage still ended with failing checks. The dispatcher’s own run of `checks.sh` is the gate.
- **Missing:** polling a tracker, scheduling, a limit on concurrent tickets, a daily spend ceiling and retry with backoff on usage limits.
- **Rework after review comments** on the pull request happens by hand or in an interactive session.
