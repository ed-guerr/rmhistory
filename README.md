# rm-history

A History view for the reMarkable Paper Pro Move: which documents you opened
each day, as a day list or a month calendar. Tap one to reopen it at the page
you were on.

Two Vellum packages:

| Package | What it does |
|---|---|
| `rm-history-recorder` | A small service that notes when each document is opened, its page and when it changed. It reads the reMarkable's own files only, and keeps its log on the device in `/home/root/.local/share/rm-history/`. It doesn't depend on the reMarkable version. |
| `rm-history` | The History app (AppLoad), a clock button in the library dock that opens it, and a bridge mod that opens a document at a page. The bridge is built for one reMarkable version (3.29.1 now). |

## Deploy

```
./deploy              # build both packages, install them on the Move, restart the interface if the view changed
./deploy --build      # build only, into dist/
./deploy --no-restart # install without restarting the interface
```

Needs Docker, and an SSH key the Move accepts (`ssh-copy-id root@10.11.99.1`).
`RM_HOST` overrides the address.

Each deploy raises the package release number, so `vellum add` always upgrades.
The first deploy adds this repo's signing key to the Move's Vellum keys.

## Remove

```
vellum del rm-history rm-history-recorder     # keeps the history log
vellum purge rm-history rm-history-recorder   # deletes it too
```

## Thumbnails

To hide page thumbnails (grey boxes instead), create
`/home/root/.config/rm-history/no-thumbnails` on the Move.

## Layout

- `src/recorder/`: the recorder script and its systemd unit
- `src/app/`: the History app (QML). `qml/History.js` holds the data logic, tested by `node tests/history.test.js`
- `tests/preview/`: renders the screen off-screen with made-up documents: `docker run --rm -v "$PWD":/repo:ro -v /tmp/out:/out -e OUT=/out rm-history-builder sh /repo/tests/preview/run.sh`
- `src/bridge/rmHistory.qmd`: the bridge mod in readable form. `tools/qmd.py` hashes its names with the device's table at deploy time
- `packages/`: the package recipes (APKBUILD)
- `tools/`: the build container, the in-container build script, and the QMD converter
