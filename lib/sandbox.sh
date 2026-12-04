#!/bin/sh
# Thin wrappers around the sbx CLI. Functions only.

# sandbox_name <id>: the sandbox that belongs to a ticket.
sandbox_name() {
	echo "factory-$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9\n' '-')"
}

# sandbox_create <name> <clone> <template> <memory> <cpus>
sandbox_create() {
	sbx create --no-input --no-progress --name "$1" --pull never -t "$3" \
		--clone -m "$4" --cpus "$5" --skills off -e CI=true claude "$2" >&2
}

# sandbox_sh <name> <command line>: runs a shell command in the sandbox's workspace.
sandbox_sh() {
	sbx exec --no-progress "$1" sh -c "$2" </dev/null
}

# sandbox_put <name> <path>: writes stdin to a file in the workspace.
sandbox_put() {
	sbx exec -i --no-progress "$1" sh -c 'mkdir -p "$(dirname "$1")" && cat >"$1"' sh "$2"
}

# sandbox_claude <name> <result-file> <prompt-file> <schema-file> [claude args...]
# Runs one headless stage; succeeds when it ended without error and returned structured output.
sandbox_claude() {
	sc_name=$1
	sc_result=$2
	sc_prompt=$(cat "$3")
	sc_schema=$(cat "$4")
	shift 4
	sbx exec --no-progress "$sc_name" claude -p "$sc_prompt" --output-format json \
		--json-schema "$sc_schema" "$@" </dev/null >"$sc_result" 2>"$sc_result.err" || return 1
	jq -e '.is_error == false and .structured_output != null' "$sc_result" >/dev/null
}

# sandbox_remove <name>: removes the sandbox when it exists.
sandbox_remove() {
	sbx rm --force "$1" >/dev/null 2>&1 || true
}
