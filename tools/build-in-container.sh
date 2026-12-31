#!/bin/sh
# Runs inside the builder container. Builds every package in /repo/packages
# into /out, signed with the key in /keys (made on first use).
# Usage: build-in-container.sh PKGREL
set -e
PKGREL=${1:-0}
: "${PACKAGER:?set PACKAGER to \"Name <email>\" (deploy uses your git identity)}"

mkdir -p /root/.abuild /out
if [ ! -f /keys/rm-history.rsa ]; then
	openssl genrsa -out /keys/rm-history.rsa 4096 2>/dev/null
	openssl rsa -in /keys/rm-history.rsa -pubout -out /keys/rm-history.rsa.pub 2>/dev/null
	chmod 600 /keys/rm-history.rsa
fi
cat >/root/.abuild/abuild.conf <<EOF
PACKAGER="$PACKAGER"
PACKAGER_PRIVKEY="/keys/rm-history.rsa"
REPODEST=/build/repo
EOF
cp /keys/rm-history.rsa.pub /etc/apk/keys/

# QML syntax errors stop the build. (Imports only the tablet has, like
# net.asivery.*, are reported as warnings and ignored.)
if [ -d /repo/src/app ]; then
	for f in /repo/src/app/qml/*.qml; do
		out=$(qmllint "$f" 2>&1 || true)
		if echo "$out" | grep -q -i -E "syntax error|Expected token|Unexpected token"; then
			echo "$out"; echo "QML error in $f"; exit 1
		fi
	done
fi

# The History app's QML becomes one resources.rcc for AppLoad.
if [ -d /repo/src/app ]; then
	(cd /repo/src/app && rcc --binary -o /tmp/resources.rcc application.qrc)
fi

for dir in /repo/packages/*/; do
	name=$(basename "$dir")
	work=/build/$name
	rm -rf "$work"
	mkdir -p "$work"
	cp -r "$dir"/. "$work"/
	# Each package lists the source files it needs; they come from src/.
	cp -r /repo/src/recorder/. "$work"/ 2>/dev/null || true
	[ -f /tmp/resources.rcc ] && cp /tmp/resources.rcc "$work"/
	cp -r /repo/src/app/manifest.json /repo/src/app/icon.png "$work"/ 2>/dev/null || true
	[ -d /build/bridge ] && cp /build/bridge/*.qmd "$work"/ 2>/dev/null || true
	sed -i -e "s/^pkgrel=.*/pkgrel=$PKGREL/" -e "s|^# Maintainer:.*|# Maintainer: $PACKAGER|" "$work/APKBUILD"
	(cd "$work" && abuild -F checksum >/dev/null && abuild -F -d -P /build/repo >/dev/null)
done

find /build/repo -name '*.apk' -exec cp {} /out/ \;
ls /out
