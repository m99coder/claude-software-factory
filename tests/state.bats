#!/usr/bin/env bats

setup() {
	. "$BATS_TEST_DIRNAME/../lib/state.sh"
	. "$BATS_TEST_DIRNAME/../lib/sandbox.sh"
}

@test "slugify lowercases, joins with hyphens and trims" {
	[ "$(slugify '  The action fails early -- when no sources!  ')" = "the-action-fails-early-when-no-sources" ]
}

@test "slugify cuts at 40 characters without a trailing hyphen" {
	slug=$(slugify 'aaaaaaaaaa bbbbbbbbbb cccccccccc ddddddd eeeeeeeeee')
	[ "${#slug}" -le 40 ]
	[ "${slug%-}" = "$slug" ]
}

@test "ticket_title takes the first heading" {
	printf 'intro\n\n# Reject empty sources\n\n## Problem\n' >"$BATS_TEST_TMPDIR/t.md"
	[ "$(ticket_title "$BATS_TEST_TMPDIR/t.md")" = "Reject empty sources" ]
}

@test "ticket_title falls back to the first line" {
	printf '\nReject empty sources\nmore\n' >"$BATS_TEST_TMPDIR/t.md"
	[ "$(ticket_title "$BATS_TEST_TMPDIR/t.md")" = "Reject empty sources" ]
}

@test "config_get reads a value that contains spaces" {
	printf 'TEMPLATE=node24-pnpm:latest\nINSTALL=pnpm install --frozen-lockfile\n' >"$BATS_TEST_TMPDIR/c.env"
	[ "$(config_get "$BATS_TEST_TMPDIR/c.env" INSTALL true)" = "pnpm install --frozen-lockfile" ]
}

@test "config_get falls back to the default" {
	[ "$(config_get "$BATS_TEST_TMPDIR/missing.env" MEMORY 4g)" = "4g" ]
}

@test "guard_paths reports workflow and harness paths only" {
	result=$(printf 'src/run.ts\n.github/workflows/ts.yaml\n.factory/checks.sh\ntests/a.github/x\n' | guard_paths)
	[ "$result" = "$(printf '.github/workflows/ts.yaml\n.factory/checks.sh')" ]
}

@test "guard_paths passes a clean change" {
	[ -z "$(printf 'src/run.ts\ntests/run.test.ts\n' | guard_paths)" ]
}

@test "total_cost sums the recorded stages" {
	printf 'plan\t0.91\nimplement\t0.22\n' >"$BATS_TEST_TMPDIR/costs.tsv"
	[ "$(total_cost "$BATS_TEST_TMPDIR")" = "1.13" ]
}

@test "sandbox_name is lowercase with hyphens" {
	[ "$(sandbox_name 'DEVOPS_12')" = "factory-devops-12" ]
}
