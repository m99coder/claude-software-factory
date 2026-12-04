# sbx template: Node.js 24 with pnpm

A [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) template for unattended Claude Code runs on Node.js repositories. It adds Node.js 24 and pnpm 10.33.0 to Docker’s Claude Code image, so a sandbox under a deny-all network policy can install, lint, build and test with `registry.npmjs.org` as its only extra host.

## Requirements

- `sbx`, signed in, with a stored `anthropic` secret
- Docker on the host, to build the image
- network policy: `api.anthropic.com`, `platform.claude.com` and `registry.npmjs.org` allowed

## Build

Build the image and load it into the `sbx` image store:

```bash
./build
```

`./build <tag>` uses another tag than `node24-pnpm:latest`. `NODE_VERSION`, `PNPM_VERSION` and `BASE` in the environment override the Dockerfile’s defaults:

```bash
NODE_VERSION=22 ./build node22-pnpm:latest
```

`sbx template ls` lists the loaded templates. Rebuild after an `sbx` update, since `BASE` follows `docker.io/sbx/claude:latest` and brings the Claude Code version with it.

## Verify

Run a repository’s install and tests in a fresh sandbox:

```bash
./verify <repository>
```

The script clones the repository’s current branch into a temporary folder, creates a clone-mode sandbox from it with 4 GB and 2 CPUs, runs the command and removes the sandbox. A second argument replaces the default command, `pnpm install --frozen-lockfile && pnpm test`.

## Use

A repository selects the template with `TEMPLATE=node24-pnpm:latest` in its `.factory/factory.env`; the dispatcher creates each ticket’s sandbox from it.

## Constraints

- The tag exists in no registry, so sandboxes are created with `--pull never`.
- The sandbox mounts the source folder read-only with its untracked and ignored files, so the source is a clean clone.
- `CI=true` makes test runners such as vitest run once and exit.
- The image holds the toolchain alone. Dependencies install per sandbox from the lockfile, which takes about 8 seconds for a small repository.
