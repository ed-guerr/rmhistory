#!/bin/sh
# Runs every test: the data logic (Node) and the screen's touch handling
# (Qt's test runner, in the builder image, with made-up documents).
set -e
cd "$(dirname "$0")/.."
node tests/history.test.js
docker run --rm -v "$PWD":/repo:ro rm-history-builder sh -c '
	cd /repo/tests/preview &&
	QT_QPA_PLATFORM=offscreen QML_IMPORT_PATH=/repo/tests/preview \
	/usr/lib/qt6/bin/qmltestrunner -input tst_swipe.qml 2>&1 |
	grep -E "^(PASS|FAIL|Totals|   Actual|   Expected|   Loc)"' | tee /dev/stderr | grep -q "0 failed"
echo "all tests passed"
