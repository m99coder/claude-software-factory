#!/usr/bin/env bats

setup() {
	. "$BATS_TEST_DIRNAME/../lib/state.sh"
	. "$BATS_TEST_DIRNAME/../lib/dashboard.sh"
	root=$BATS_TEST_TMPDIR/factory/
	dir=${root}T-1
	mkdir -p "$dir"
	printf '# Reject <empty> titles\n' >"$dir/ticket.md"
}

# column_and_state: the second and third field of the ticket's row.
column_and_state() {
	ticket_row "$dir" 1000 | cut -f2,3 | tr '\t' ' '
}

@test "set_stage records the stage and a start time" {
	set_stage "$dir" implement
	[ "$(cut -f1 "$dir/stage")" = implement ]
	[ "$(cut -f2 "$dir/stage")" -gt 0 ]
}

@test "is_running follows the process in the pid file" {
	! is_running "$dir"
	echo $$ >"$dir/pid"
	is_running "$dir"
	echo 999999 >"$dir/pid"
	! is_running "$dir"
}

@test "a running ticket sits in its stage's column with the time in the stage" {
	echo approved >"$dir/status"
	printf 'fix-checks-1\t940\n' >"$dir/stage"
	echo $$ >"$dir/pid"
	[ "$(column_and_state)" = "checks running" ]
	[ "$(ticket_row "$dir" 1000 | cut -f5)" = 60 ]
}

@test "a planned ticket waits at gate A and a ready one at gate B" {
	printf 'plan\t1\n' >"$dir/stage"
	echo planned >"$dir/status"
	[ "$(column_and_state)" = "gate-a waiting" ]
	printf 'fetch\t1\n' >"$dir/stage"
	echo ready >"$dir/status"
	[ "$(column_and_state)" = "gate-b waiting" ]
}

@test "a ticket that stopped stays in the column of its last stage" {
	echo needs-human >"$dir/status"
	printf 'review\t1\n' >"$dir/stage"
	[ "$(column_and_state)" = "review stopped" ]
}

@test "a build whose process is gone shows as interrupted" {
	echo approved >"$dir/status"
	printf 'implement\t1\n' >"$dir/stage"
	[ "$(column_and_state)" = "implement stopped" ]
	[ "$(ticket_row "$dir" 1000 | cut -f4)" = "interrupted in implement" ]
}

@test "ticket_row counts fix rounds and sums the cost" {
	printf 'plan\t0.5\nimplement\t0.25\nfix-checks-1\t0.25\n' >"$dir/costs.tsv"
	[ "$(ticket_row "$dir" 1000 | cut -f6,7 | tr '\t' ' ')" = "1.00 1" ]
}

@test "dashboard_html escapes ticket titles and lists every column" {
	echo planned >"$dir/status"
	page=$(dashboard_html "$root")
	echo "$page" | grep -q 'Reject &lt;empty&gt; titles'
	[ "$(echo "$page" | grep -c '<section')" -eq 7 ]
	[ "$(echo "$page" | grep -c '<article')" -eq 1 ]
}

@test "dashboard_html says so when there are no tickets" {
	mkdir -p "$BATS_TEST_TMPDIR/empty"
	dashboard_html "$BATS_TEST_TMPDIR/empty/" | grep -q 'No tickets yet'
}
