#!/bin/sh
# Stop hook of the implement stage: exit 2 sends the failing output back to the agent.
set -u

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
run=.factory/run
log=$run/verify.log
mkdir -p "$run"

if sh .factory/checks.sh >"$log" 2>&1; then
	rm -f "$run/verify-rounds"
	exit 0
fi

rounds=$(($(cat "$run/verify-rounds" 2>/dev/null || echo 0) + 1))
echo "$rounds" >"$run/verify-rounds"
# The stage ends after three failed rounds; the dispatcher runs checks.sh itself and decides.
if [ "$rounds" -ge 3 ]; then
	exit 0
fi
{
	echo "Lint, types or tests fail. Fix them, then finish:"
	tail -n 40 "$log"
} >&2
exit 2
