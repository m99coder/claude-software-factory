#!/bin/sh
# Ticket state on the host. Functions only; narration goes to stderr.

die() {
	echo "factory: $*" >&2
	exit 1
}

# state_dir <id>: the folder that holds a ticket's state.
state_dir() {
	echo "${XDG_STATE_HOME:-$HOME/.local/state}/factory/$1"
}

# slugify <text>: a kebab-case slug of at most 40 characters.
slugify() {
	printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9]\{1,\}/-/g' -e 's/^-//' -e 's/-$//' | cut -c1-40 | sed 's/-$//'
}

# ticket_title <file>: the text of the first heading, or of the first line.
ticket_title() {
	title=$(sed -n 's/^#\{1,\} *//p' "$1" | head -n 1)
	if [ -z "$title" ]; then
		title=$(sed -n '/[^[:space:]]/{p;q;}' "$1")
	fi
	echo "$title"
}

# config_get <file> <key> <default>: the value of KEY=value in a config file.
config_get() {
	value=$(sed -n "s/^$2=//p" "$1" 2>/dev/null | head -n 1)
	echo "${value:-$3}"
}

# guard_paths: reads changed paths on stdin and prints those the factory may not touch.
guard_paths() {
	grep -E '^(\.github|\.factory)/' || true
}

# record_cost <dir> <stage> <result-file>: appends the stage's cost to costs.tsv.
record_cost() {
	printf '%s\t%s\n' "$2" "$(jq -r '.total_cost_usd // 0' "$3" 2>/dev/null || echo 0)" >>"$1/costs.tsv"
}

# total_cost <dir>: the sum of all recorded stage costs.
total_cost() {
	awk -F '\t' '{ sum += $2 } END { printf "%.2f\n", sum }' "$1/costs.tsv" 2>/dev/null || echo 0.00
}

# set_stage <dir> <stage>: records the stage a running ticket is in and when it began.
set_stage() {
	printf '%s\t%s\n' "$2" "$(date +%s)" >"$1/stage"
}

# is_running <dir>: succeeds while a factory process works on the ticket.
is_running() {
	[ -s "$1/pid" ] && kill -0 "$(cat "$1/pid")" 2>/dev/null
}
