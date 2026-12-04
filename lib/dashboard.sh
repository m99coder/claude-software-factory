#!/bin/sh
# The board of all tickets as one HTML page. Functions only; they read ticket state and write to stdout.

# ticket_row <dir> <now>: the ticket as one line of
# id, column, state, label, seconds in the stage, cost, fix rounds and title, separated by tabs.
ticket_row() {
	status=$(cat "$1/status" 2>/dev/null || true)
	stage=$(cut -f1 "$1/stage" 2>/dev/null || true)
	since=$(cut -f2 "$1/stage" 2>/dev/null || true)
	case $stage in
	plan | '') column=plan ;;
	install | implement) column=implement ;;
	checks | fix-checks-*) column=checks ;;
	*) column=review ;;
	esac
	seconds=0
	if is_running "$1"; then
		state=running
		label=${stage:-starting}
		seconds=$(($2 - ${since:-$2}))
	else
		state=stopped
		label=${status:-interrupted}
		case $status in
		planned)
			column=gate-a state=waiting label="plan to read"
			;;
		approved)
			if [ "$column" = plan ]; then
				column=gate-a state=waiting label="approved, build next"
			else
				label="interrupted in $stage"
			fi
			;;
		ready)
			column=gate-b state=waiting label="diff to read"
			;;
		published)
			column=published state="done" label="draft PR open"
			;;
		esac
	fi
	fixes=$(awk '/^fix/ { n++ } END { print n + 0 }' "$1/costs.tsv" 2>/dev/null || echo 0)
	title=$(ticket_title "$1/ticket.md" 2>/dev/null | tr '\t' ' ')
	printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(basename "$1")" "$column" "$state" "$label" "$seconds" \
		"$(total_cost "$1")" "$fixes" "$title"
}

# dashboard_html <root>: the page for every ticket folder under <root>, which ends in a slash.
dashboard_html() {
	cat <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="refresh" content="3">
<title>Factory board</title>
<style>
:root {
  --bg: #f3f5f7; --surface: #ffffff; --ink: #17222e; --muted: #586979; --rule: #d3dae2; --tint: #e9eef3;
  --run: #0a6a94; --run-bg: #e1f1f8; --gate: #b9520a; --gate-bg: #fdebd8; --stop: #b3261e; --stop-bg: #fbe9e7;
  --done: #2c6e49; --done-bg: #e3f3ea;
  --sans: -apple-system, "Segoe UI", Helvetica, Arial, sans-serif; --mono: ui-monospace, Menlo, Consolas, monospace;
}
@media (prefers-color-scheme: dark) {
  :root {
    color-scheme: dark;
    --bg: #0f151b; --surface: #18212a; --ink: #e3e9ef; --muted: #94a4b3; --rule: #2c3946; --tint: #1d2832;
    --run: #62c1e8; --run-bg: #12303d; --gate: #f29a52; --gate-bg: #3a2614; --stop: #f2a09a; --stop-bg: #3a1c1a;
    --done: #7fd0a2; --done-bg: #16301f;
  }
}
* { box-sizing: border-box; }
body { margin: 0; padding: 28px 24px 48px; background: var(--bg); color: var(--ink); font: 400 14px/1.45 var(--sans); }
header { display: flex; flex-wrap: wrap; align-items: baseline; gap: 6px 20px; margin-bottom: 20px; }
h1 { margin: 0; font-size: 22px; font-weight: 600; }
.sum { color: var(--muted); font-variant-numeric: tabular-nums; }
.sum b { color: var(--ink); font-weight: 600; }
.board { display: grid; grid-template-columns: repeat(7, minmax(168px, 1fr)); gap: 10px; overflow-x: auto; padding-bottom: 8px; }
section { background: var(--tint); border: 1px solid var(--rule); border-radius: 8px; padding: 10px; min-height: 180px; }
section.gate { border-color: var(--gate); border-style: dashed; }
h2 { display: flex; justify-content: space-between; margin: 0 0 10px; font-size: 12px; font-weight: 600; letter-spacing: .07em; text-transform: uppercase; color: var(--muted); }
section.gate h2 { color: var(--gate); }
h2 span { font-variant-numeric: tabular-nums; }
article { background: var(--surface); border: 1px solid var(--rule); border-left: 3px solid var(--muted); border-radius: 6px; padding: 9px 10px; margin-bottom: 8px; }
article.running { border-left-color: var(--run); }
article.waiting { border-left-color: var(--gate); }
article.stopped { border-left-color: var(--stop); }
article.done { border-left-color: var(--done); }
.id { font: 500 12px var(--mono); color: var(--muted); }
.title { margin: 2px 0 8px; font-weight: 600; overflow-wrap: anywhere; }
.chip { display: inline-block; padding: 1px 8px; border-radius: 10px; font-size: 12px; font-weight: 600; }
.running .chip { color: var(--run); background: var(--run-bg); }
.waiting .chip { color: var(--gate); background: var(--gate-bg); }
.stopped .chip { color: var(--stop); background: var(--stop-bg); }
.done .chip { color: var(--done); background: var(--done-bg); }
.meta { margin-top: 6px; font-size: 12px; color: var(--muted); font-variant-numeric: tabular-nums; }
.empty { color: var(--muted); }
code { font: 400 13px var(--mono); }
</style>
</head>
<body>
EOF
	now=$(date +%s)
	for ticket in "$1"*/; do
		[ -f "${ticket}ticket.md" ] || continue
		ticket_row "${ticket%/}" "$now"
	done | awk -F '\t' -v updated="$(date '+%H:%M:%S')" '
		function esc(s) {
			gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); gsub(/>/, "\\&gt;", s); gsub(/"/, "\\&quot;", s)
			return s
		}
		function clock(s) { return sprintf("%d:%02d", s / 60, s % 60) }
		{
			n++
			id[n] = $1; column[n] = $2; state[n] = $3; label[n] = $4; seconds[n] = $5; cost[n] = $6; fixes[n] = $7; title[n] = $8
			count[$2]++; states[$3]++; total += $6
		}
		END {
			printf "<header><h1>Factory board</h1><span class=\"sum\"><b>%d</b> running · <b>%d</b> waiting for you · <b>%d</b> stopped · <b>$%.2f</b> spent · updated %s</span></header>\n", \
				states["running"], states["waiting"], states["stopped"], total, updated
			if (n == 0)
				print "<p class=\"empty\">No tickets yet. Start one with <code>./factory plan &lt;id&gt; &lt;repository&gt; &lt;ticket.md&gt;</code>.</p>"
			split("plan gate-a implement checks review gate-b published", keys, " ")
			split("Plan|Gate A · you|Implement|Checks|Review|Gate B · you|Published", names, "|")
			print "<div class=\"board\">"
			for (k = 1; k <= 7; k++) {
				printf "<section%s><h2>%s <span>%d</span></h2>\n", (keys[k] ~ /^gate/ ? " class=\"gate\"" : ""), names[k], count[keys[k]]
				for (i = 1; i <= n; i++) {
					if (column[i] != keys[k]) continue
					meta = "$" cost[i]
					if (state[i] == "running") meta = clock(seconds[i]) " in stage · " meta
					if (fixes[i] > 0) meta = meta " · " fixes[i] (fixes[i] == 1 ? " fix round" : " fix rounds")
					printf "<article class=\"%s\"><div class=\"id\">%s</div><div class=\"title\">%s</div><span class=\"chip\">%s</span><div class=\"meta\">%s</div></article>\n", \
						state[i], esc(id[i]), esc(title[i]), esc(label[i]), meta
				}
				print "</section>"
			}
			print "</div>"
		}'
	echo "</body>"
	echo "</html>"
}
