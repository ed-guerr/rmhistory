# How rmhistory works

Two Vellum packages:

| Package | What it does |
|---|---|
| `rmhistory` | The History app, and the recorder: a background service that notes when documents are opened, read and edited. Works on any reMarkable version. |
| `rmhistory-bridge` | The dock button, and the bridge that opens a document at a page. Built for one reMarkable version: 3.29.x now. |

Keeping the bridge separate means that after a reMarkable update, the
recorder keeps logging while the bridge waits for an update of its own.

The release recipe is `vellum/VELBUILD`. `packages/rmhistory/APKBUILD` builds
the same packages for `./deploy`, using the install scripts vbuild generates
from the VELBUILD.

## The recorder

`src/recorder/recorder.sh` is a BusyBox shell and awk script, run by the
systemd service `rmhistory-recorder`. Every 15 seconds (`RMHISTORY_INTERVAL`)
it reads the reMarkable's own document files, in
`/home/root/.local/share/remarkable/xochitl`, and never changes them:

- **`<id>.metadata`** gives the name, folder, when the document was last
  opened and changed, and its last page. Folders, trashed and deleted
  documents are skipped.
- **`<id>/<page>.rm`** holds a page's strokes, typed text and highlights.
  When one of these files changes, that's an edit.

It appends one JSON line per event to
`/home/root/.local/share/rmhistory/log.jsonl`:

```
{"t":…,"ev":"open","id":"…","lo":…,"lm":…,"p":32,"name":"…","parent":"…"}
```

| `ev` | Meaning |
|---|---|
| `seen` | First time the recorder saw this document (the state when it was installed) |
| `open` | The document was opened (its last-opened time moved) |
| `page` | You moved to another page |
| `change` | The reMarkable updated its last-changed time. This also happens about 10 s after any open, so it doesn't count as editing. |
| `edit` | A page's ink file changed: real writing, typing or highlighting |

`t` is when the recorder noticed (ms), `lo` and `lm` are the reMarkable's
last-opened and last-modified times, and `p` is the page (0-based). The
previous state lives in `state.tsv`, next to the log.

## The History app

An AppLoad app (`src/app/`): QML compiled into `resources.rcc`, installed to
`/home/root/xovi/exthome/appload/rmhistory/`. When it opens, it reads the
log, the metadata, each document's `.content` and the thumbnail lists through
qt-command-executor.

`src/app/qml/History.js` holds the data logic, with no Qt in it, so Node can
test it:

- **Sessions.** Each open becomes a session: one per document and open time.
  Its minutes run up to the last page turn or edit, capped at the next open.
- **Once.** Sessions are merged per document per day.
- **Covers.** A cover follows the reMarkable's own rule (the document's cover
  page setting, the first page, or the last page visited). It falls back to a
  page that has a thumbnail, and otherwise shows a label (PDF, EPUB,
  Notebook). Both the old and new `.content` formats are read.

## The dock button and the bridge

`src/bridge/rmhistory.qmd` is a qmldiff mod, loaded by qt-resource-rebuilder,
that changes two of the reMarkable's own screens:

- **The library's dock** (`CreateMenu.qml`) gets a clock button, which
  launches the app through AppLoad.
- **`Navigator.qml`** gets a xovi-message-broker listener. History asks it to
  open a document by writing `urmHistoryOpen:<id>,<page>` to `/run/xovi-mb`.
  The listener sets the last-opened page, then opens the document with the
  library's own `explorer.open`.

qmldiff refers to the reMarkable's code by hashed names, and those differ
between versions. The repo keeps the readable form. `tools/qmd.py` hashes it
at build time with the table from the tablet (`/home/root/xovi/hashtab`).
That's why `rmhistory` declares `remarkable-os>=3.29.1.0 remarkable-os<3.30`,
and why each new reMarkable version needs the bridge checked and the range
raised.

## Surviving reMarkable updates

A software update wipes `/etc`, including the recorder's service file. The
recipe lists the service in `systemdunits`, so vbuild keeps the unit in
`/home/root/.vellum/share/rmhistory/` and installs a hook,
`/home/root/.vellum/hooks/post-os-upgrade/rmhistory`. After an update,
running `vellum reenable` (which you need anyway for xovi and the other mods)
puts the service back and starts it.

## Building and deploying

`deploy`:

1. Reads the tablet's reMarkable version and fetches its hash table.
2. Hashes the bridge with `tools/qmd.py`.
3. Builds both packages in Docker with Alpine's `abuild` (image
   `tools/builder/Dockerfile`, script `tools/build-in-container.sh`). The
   build checks the QML for syntax errors and compiles `resources.rcc`. Your
   git identity becomes the packages' maintainer.
4. Signs the packages with a local key in `~/Library/Caches/rmhistory/keys/`
   (made on first use, never in the repo), and adds its public half to the
   tablet's Vellum keys the first time.
5. Copies the packages over and runs `vellum add`.
6. If the app changed, restarts the interface with `/home/root/xovi/start`.
   A plain `systemctl restart xochitl` would come back without xovi.

## Screen preview

Renders the real screen off-screen with made-up documents. A stub
`net.asivery.CommandExecutor` serves the data, and drawn icons stand in for
reMarkable's own:

```
docker run --rm -v "$PWD":/repo:ro -v /tmp/out:/out -e OUT=/out rmhistory-builder sh /repo/tests/preview/run.sh
```

The recorder can be tried in a `busybox` container against made-up metadata
with `RMHISTORY_DATA`, `RMHISTORY_DIR` and `recorder.sh --once`.
