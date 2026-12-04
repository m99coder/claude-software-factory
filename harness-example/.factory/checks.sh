#!/bin/sh
# The checks a change has to pass. The exit status is the verdict.
pnpm exec biome check . &&
	pnpm exec tsc --noEmit &&
	CI=true pnpm test
