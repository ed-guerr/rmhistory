#!/bin/sh
# Installs and starts the recorder's systemd service.
#
# The service file has to live in /etc/systemd/system, which a reMarkable
# software update wipes. So this script is installed as a Vellum hook
# (/home/root/.vellum/hooks/post-os-upgrade/rm-history-recorder), which
# `vellum reenable` runs after an update, and the package's install and
# upgrade scripts run it too. The caller makes the root filesystem writable
# first (mount-rw): `vellum reenable` does that itself.
cp /home/root/rm-history/rm-history-recorder.service /etc/systemd/system/rm-history-recorder.service
chmod 644 /etc/systemd/system/rm-history-recorder.service
systemctl daemon-reload
systemctl enable rm-history-recorder.service
systemctl restart rm-history-recorder.service
