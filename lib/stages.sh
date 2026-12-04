#!/bin/sh
# The stages of one ticket. Each reads its prompt and schema from the clean clone
# on the host, so they come from the base branch whatever the agent changed.

# stage_plan <name> <dir>
stage_plan() {
	sandbox_claude "$1" "$2/plan.result.json" "$2/clone/.factory/stages/plan.md" "$2/clone/.factory/schemas/plan.json" \
		--model "${FACTORY_PLAN_MODEL:-opus}" --permission-mode plan \
		--max-turns 40 --max-budget-usd "${FACTORY_PLAN_BUDGET:-3}"
}

# stage_write <name> <dir> <stage> <result-name>: an implement or fix stage, which may edit and commit.
stage_write() {
	sandbox_claude "$1" "$2/$4.result.json" "$2/clone/.factory/stages/$3.md" "$2/clone/.factory/schemas/implement.json" \
		--model "${FACTORY_IMPLEMENT_MODEL:-sonnet}" --permission-mode bypassPermissions \
		--settings .factory/settings.json \
		--max-turns 80 --max-budget-usd "${FACTORY_IMPLEMENT_BUDGET:-10}"
}

# stage_checks <name> <dir>: runs the base branch's checks in the sandbox; the exit status is the verdict.
stage_checks() {
	sandbox_sh "$1" "$(cat "$2/clone/.factory/checks.sh")" >"$2/checks.log" 2>&1
}

# stage_review <name> <dir> <base>
stage_review() {
	sandbox_sh "$1" "git diff 'origin/$3...HEAD' >.factory/run/diff.patch" || return 1
	sandbox_claude "$1" "$2/review.result.json" "$2/clone/.factory/stages/review.md" "$2/clone/.factory/schemas/review.json" \
		--model "${FACTORY_REVIEW_MODEL:-opus}" --agents .factory/agents.json --agent reviewer \
		--permission-mode dontAsk --max-turns 40 --max-budget-usd "${FACTORY_REVIEW_BUDGET:-3}"
}

# plan_markdown <plan.json>: the plan as Markdown for the human who approves it.
plan_markdown() {
	jq -r '
		def list: map("- \(.)") | join("\n");
		"# Plan\n\n\(.summary)\n\n## Files\n\n"
		+ (.files | map("- `\(.path)`: \(.change)") | join("\n"))
		+ "\n\n## Approach\n\n\(.approach)\n\n## Tests\n\n\(.tests | list)\n\n## Risks\n\n\(.risks | list)"
		+ (if (.questions | length) > 0 then "\n\n## Questions\n\n\(.questions | list)" else "" end)
	' "$1"
}

# review_feedback <review.result.json>: the important findings as a list for the fix stage.
review_feedback() {
	jq -r '.structured_output.findings[] | select(.severity == "important")
		| "- \(.file):\(.line): \(.summary) Failure: \(.failure_scenario)"' "$1"
}

# pr_body <dir>: the pull request body from the ticket's state.
pr_body() {
	if [ -s "$1/closes" ]; then
		cat "$1/closes"
		echo
	fi
	echo "## Plan"
	echo
	jq -r '.summary' "$1/plan.json"
	echo
	echo "## Evidence"
	echo
	echo "- Lint, types and tests pass in the sandbox; the last lines of the run:"
	echo
	echo '```text'
	tail -n 6 "$1/checks.log" | sed 's/\x1b\[[0-9;]*m//g'
	echo '```'
	echo
	echo "- Review verdict: $(jq -r '.structured_output.verdict' "$1/review.result.json")"
	jq -r '.structured_output.findings[] | "  - \(.severity): \(.file):\(.line): \(.summary)"' "$1/review.result.json"
	echo
	echo "## Cost"
	echo
	echo "| Stage | USD |"
	echo "| --- | --- |"
	awk -F '\t' '{ printf "| %s | %.2f |\n", $1, $2 }' "$1/costs.tsv"
	echo
	echo "🤖 Generated with [Claude Code](https://claude.com/claude-code)"
}
