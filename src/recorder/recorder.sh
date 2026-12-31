#!/bin/sh
# rm-history recorder: every few seconds, compare each document's metadata
# (last opened, last modified, page) with what was seen before, and append
# a line to the log when something changed. Reads xochitl's files only.

DATA=${RM_HISTORY_DATA:-/home/root/.local/share/remarkable/xochitl}
DIR=${RM_HISTORY_DIR:-/home/root/.local/share/rm-history}
INTERVAL=${RM_HISTORY_INTERVAL:-15}
LOG=$DIR/log.jsonl
STATE=$DIR/state.tsv

mkdir -p "$DIR"
[ -f "$STATE" ] || : >"$STATE"

poll() {
	set -- "$DATA"/*.metadata
	[ -e "$1" ] || return 0
	now=$(date +%s)000
	# Edits: page files (<id>/<page>.rm hold ink, typed text and highlights)
	# that changed since the last poll, whose time is the state file's.
	edited=""
	if [ -s "$STATE" ]; then
		edited=$(find "$DATA" -name '*.rm' -newer "$STATE" 2>/dev/null |
			sed -n 's#.*/\([0-9a-f-]\{36\}\)/[^/]*$#\1#p' | sort -u | tr '\n' ' ')
	fi
	awk -F'"' -v now="$now" -v statef="$STATE" -v newstate="$STATE.new" -v logf="$LOG" -v edited="$edited" '
	function flush(   ev, lo_, lm_, pg_) {
		if (id == "") return
		if (t_type == "DocumentType" && !t_del && t_parent != "trash") {
			lo_ = (t_lo == "" ? "0" : t_lo)
			lm_ = (t_lm == "" ? "0" : t_lm)
			pg_ = (t_pg == "" ? "0" : t_pg)
			print id "\t" lo_ "\t" lm_ "\t" pg_ > newstate
			ev = ""
			if (!(id in lo)) ev = "seen"
			else if (lo_ != lo[id]) ev = "open"
			else if (lm_ != lm[id]) ev = "change"
			else if (pg_ != pg[id]) ev = "page"
			if (ev != "")
				printf "{\"t\":%s,\"ev\":\"%s\",\"id\":\"%s\",\"lo\":%s,\"lm\":%s,\"p\":%s,\"name\":\"%s\",\"parent\":\"%s\"}\n", \
					now, ev, id, lo_, lm_, pg_, t_name, t_parent >> logf
			if (id in ed)
				printf "{\"t\":%s,\"ev\":\"edit\",\"id\":\"%s\",\"lo\":%s,\"lm\":%s,\"p\":%s,\"name\":\"%s\",\"parent\":\"%s\"}\n", \
					now, id, lo_, lm_, pg_, t_name, t_parent >> logf
		}
		id = ""
	}
	BEGIN {
		n = split(edited, e_, " ")
		for (i = 1; i <= n; i++) ed[e_[i]] = 1
		while ((getline line < statef) > 0) {
			split(line, a, "\t"); lo[a[1]] = a[2]; lm[a[1]] = a[3]; pg[a[1]] = a[4]
		}
		close(statef)
		printf "" > newstate
	}
	FNR == 1 {
		flush()
		id = FILENAME; sub(/.*\//, "", id); sub(/\.metadata$/, "", id)
		t_lo = ""; t_lm = ""; t_pg = ""; t_type = ""; t_del = 0; t_name = ""; t_parent = ""
	}
	/"lastOpened"/ { t_lo = $4 }
	/"lastModified"/ { t_lm = $4 }
	/"lastOpenedPage"/ { v = $3; gsub(/[^0-9]/, "", v); t_pg = v }
	/"type"/ { t_type = $4 }
	/"deleted": *true/ { t_del = 1 }
	/"parent"/ { t_parent = $4 }
	/"visibleName"/ { n = $0; sub(/^[^:]*: *"/, "", n); sub(/" *,? *$/, "", n); t_name = n }
	END { flush() }
	' "$@" && mv "$STATE.new" "$STATE"
}

if [ "$1" = "--once" ]; then
	poll
	exit
fi

while :; do
	poll
	sleep "$INTERVAL"
done
