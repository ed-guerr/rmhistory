#!/bin/sh
# Inside the builder container: render the History screen with made-up data.
# Usage: run.sh OUTDIR
set -e
apk add -q --no-cache ttf-dejavu mesa-dri-gallium >/dev/null 2>&1 || true
cd /repo/tests/preview
export QT_QPA_PLATFORM=offscreen QML_IMPORT_PATH=/repo/tests/preview
for v in "day list" "day grid" "month list"; do
	set -- $v
	/usr/lib/qt6/bin/qml preview.qml -- $1 $2 "$OUT/history-$1-$2.png" 2>&1 | grep -v -E "^qt.qpa|propagateSizeHints" || true
done
ls "$OUT"
