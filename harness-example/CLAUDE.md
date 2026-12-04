# example-slugify

A TypeScript library that turns a title into a URL slug. `src/index.ts` exports the public API; `src/slugify.ts` holds the logic; `tests/slugify.test.ts` covers it.

## Commands

- `pnpm install --frozen-lockfile` installs dependencies.
- `pnpm exec biome check .` lints and checks formatting; `pnpm exec biome check --write .` fixes what it can.
- `pnpm exec tsc --noEmit` checks types.
- `CI=true pnpm test` runs the tests once.
- `pnpm build` bundles to `dist/`, which stays out of git; the release workflow builds it.

## Rules

- A change to behaviour comes with a test in `tests/`.
- A new or changed export or option is documented in `README.md`.
- Dependencies change through `pnpm` with the lockfile committed in the same commit.
- Workflows under `.github/` change only when the task says so.
