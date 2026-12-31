# rm-history

A History view for the reMarkable Paper Pro Move: which documents you opened
each day, shown under a week strip or a month calendar. Tap a document to
reopen it at the page you were on.

It runs on the tablet itself, alongside the reMarkable software, through the
xovi mod system and packages installed with Vellum (the package manager
reManager uses). Nothing leaves the tablet.

## What it looks like

A clock button in the library's bottom dock opens History.

- **Day | Month** (top right). Day shows a week strip, Monday to Sunday: the
  chevrons step a week, the selected day is filled black, today is ringed, and
  dots under a day show how much was opened. Month shows a calendar with the
  same dots.
- **The day's documents** come below: a list with name, folder, last page,
  time and minutes, or a grid of covers. Tap one to open it at that page.
- **List | grid** buttons beside the day's heading.
- **All | Read | Edited** filters the day. "Edited" means you wrote, typed or
  highlighted something, not just that you opened it.
- **Once | Every open**. Once (the default) shows each document a single time
  per day, with the number of opens, total minutes and the latest page. Every
  open lists each opening.
- **Paging instead of scrolling.** E-ink redraws on every scroll step, so the
  list doesn't scroll. Top, Up, Down and End buttons on the right move it, as
  does a swipe up or down. Up and Down move about 70% of a screen in whole
  rows, so the last couple of rows you saw stay in view, and a position line
  ("6–12 of 15") shows where you are. Under the month calendar only Up and
  Down fit, and the buttons hide when the day fits on one screen.

The dots, counts and lists all follow the filter and Once/Every open
settings. All settings are remembered.

## How it works

Two Vellum packages:

| Package | What it does |
|---|---|
| `rm-history-recorder` | A background service that notes when documents are opened, read and edited. Works on any reMarkable version. |
| `rm-history` | The History app, the dock button, and the bridge that opens a document at a page. Built for one reMarkable version: 3.29.x now. |

### The recorder

`src/recorder/recorder.sh` is a BusyBox shell and awk script, run by the
systemd service `rm-history-recorder`. Every 15 seconds (`RM_HISTORY_INTERVAL`)
it reads the reMarkable's own document files, in
`/home/root/.local/share/remarkable/xochitl`, and never changes them:

- **`<id>.metadata`** gives the name, folder, when the document was last
  opened and changed, and its last page. Folders, trashed and deleted
  documents are skipped.
- **`<id>/<page>.rm`** holds a page's strokes, typed text and highlights.
  When one of these files changes, that's an edit.

It appends one JSON line per event to
`/home/root/.local/share/rm-history/log.jsonl`:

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

### The History app

An AppLoad app (`src/app/`): QML compiled into `resources.rcc`, installed to
`/home/root/xovi/exthome/appload/rm-history/`. When it opens, it reads the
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

### The dock button and the bridge

`src/bridge/rmHistory.qmd` is a qmldiff mod, loaded by qt-resource-rebuilder,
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
That's why `rm-history` declares `remarkable-os>=3.29.1.0 remarkable-os<3.30`,
and why each new reMarkable version needs the bridge checked and the range
raised.

### Surviving reMarkable updates

A software update wipes `/etc`, including the recorder's service file. The
recorder package installs `enable-service.sh` as a Vellum hook,
`/home/root/.vellum/hooks/post-os-upgrade/rm-history-recorder`. After an
update, running `vellum reenable` (which you need anyway for xovi and the
other mods) puts the service back and starts it. The install and upgrade
scripts run the same file.

## Install from this repo

```
./deploy              # build both packages, install on the Move, restart the interface if the app changed
./deploy --build      # build only, into dist/
./deploy --no-restart # install without restarting the interface
```

What `deploy` does:

1. Reads the tablet's reMarkable version and fetches its hash table.
2. Hashes the bridge with `tools/qmd.py`.
3. Builds the packages in Docker: Alpine's `abuild`, image
   `tools/builder/Dockerfile`, script `tools/build-in-container.sh`. The script
   checks the QML for syntax errors and compiles `resources.rcc`.
4. Signs the packages with a key kept in `~/Library/Caches/rm-history/keys/`
   (made on first use, never in the repo), names your git identity as their
   maintainer,
   and adds that public key to the tablet's Vellum keys the first time.
5. Copies the packages over and runs `vellum add`.
6. Restarts the interface with `/home/root/xovi/start`, so xovi and your mods
   come back. A plain `systemctl restart xochitl` would start it without them.

It needs Docker, the tablet in developer mode with xovi running, and an SSH
key the tablet accepts (`ssh-copy-id root@10.11.99.1`). `RM_HOST` overrides
the address. Each deploy raises the release number, so `vellum add` always
upgrades.

## Settings

All settings live in `/home/root/.config/rm-history/` on the tablet. The app
writes them itself, except `no-thumbnails`.

| File | Meaning |
|---|---|
| `doc-view` | `list` or `grid` |
| `grouping` | `once` or `every` |
| `filter` | `all`, `read` or `edited` |
| `no-thumbnails` | If this file exists, grey boxes show instead of page thumbnails |

## Remove

```
vellum del rm-history rm-history-recorder     # keeps the history log and settings
vellum purge rm-history rm-history-recorder   # deletes them too
```

## License

MIT. See `LICENSE`.

## Privacy

The log stays on the tablet, in `/home/root/.local/share/rm-history/`. It
holds document names, folders, times and page numbers, never page contents.
Nothing is sent anywhere.

## Development

```
./tests/run.sh    # all tests
```

- `tests/history.test.js` (Node) covers the data logic: parsing,
  sessions, Once, filters, covers and day labels.
- `tests/preview/tst_swipe.qml` (Qt's test runner, in the builder image) uses
  simulated touches to check that swipes page the list and grid and that taps
  open documents.
- **Screen previews.** These render the real screen off-screen with made-up
  documents. A stub `net.asivery.CommandExecutor` serves the made-up data, and
  reMarkable's icons don't exist off the tablet, so the drawn stand-ins show.

  ```
  docker run --rm -v "$PWD":/repo:ro -v /tmp/out:/out -e OUT=/out rm-history-builder sh /repo/tests/preview/run.sh
  ```

- The recorder can be tried in a `busybox` container against made-up metadata
  with `RM_HISTORY_DATA`, `RM_HISTORY_DIR` and `recorder.sh --once`.

### Layout

| Path | What |
|---|---|
| `src/recorder/` | recorder script, systemd unit, the enable/after-update hook |
| `src/app/` | the History app: `qml/History.qml` (screen), `History.js` (logic), `DocRow`, `Tile`, `PageButtons`, `Segmented`, `Icon` |
| `src/bridge/rmHistory.qmd` | the bridge and dock button, readable form |
| `packages/` | package recipes (APKBUILD) and install scripts |
| `tools/` | build container, in-container build script, `qmd.py` |
| `tests/` | tests and the screen preview |
| `deploy` | build, install, restart |

## Known limits

- **Edits before 30 Dec 2026 aren't known.** Until then, "edited" was judged
  by the last-changed time, which the reMarkable also moves on plain reading.
  Older entries show as read.
- **History only knows what happened while the recorder was running.** It
  starts with what it found at install (`seen`) and notes everything after.
- **One reMarkable version at a time.** A new version needs the bridge
  re-hashed and checked, and the version range raised. Until then,
  `rm-history` won't install there. The recorder keeps working.
- **The dock is crowded** with dock-buttons installed. Making the button's
  place configurable is a possible next step.

## Publishing to Vellum (reManager)

Not done yet. What's left:

- **A public repo**, with a tagged release (`v0.1.0`). Vellum's recipes fetch
  a tag's tarball, or files pinned to a commit.
- **VELBUILD recipes** in place of the APKBUILDs (plan below).
- **A PR opened by you, described in your own words.** Vellum closes PRs and
  comments that read as AI-written, and doesn't accept assistant co-author
  trailers. One package per PR (the recorder first), then test from their
  testing repo before `/ready-for-review`.

### How other Vellum packages do it (checked 30 Dec 2026)

- **About 20 AppLoad apps** are in Vellum already. Plain-QML apps (reTaskable,
  Saver) compile `resources.rcc` in Vellum's build: image
  `ghcr.io/toltec-dev/rust:v4.0` or `base:v4.0`, `apt-get install
  qt6-base-dev`, then `rcc --binary`. Every package that uses an image is
  arch-specific, so History would say `arch="aarch64"` rather than `noarch`.
- **Bridges are published hashed**, one file per reMarkable version: 14 of 14
  sampled, including dock-buttons, which keeps them as `3.29/dockButtons.qmd`.
  So the repo should commit the hashed output of `tools/qmd.py` for each
  supported version (e.g. `bridge/3.29/rmHistory.qmd`) next to the readable
  source. Saver is the one exception seen: it publishes readable code.
- **Apps with a bridge** put the bridge in a subpackage with the OS range, so
  the app itself installs on any version (reTaskable `-capture`, Saver
  `-capture`). History could be `rm-history` (app + recorder) plus
  `rm-history-bridge` (3.29 only).
- **Services** (standalone-rm-sync, entware) keep their files in
  `/home/root/.vellum/share/<package>/`, and put their install, upgrade and
  remove steps, plus `postosupgrade()`, in the VELBUILD itself. They skip the
  systemd steps when `SKIP_SYSTEMD_HANDLING=1`. vbuild turns `postosupgrade()`
  into the hook file, so the recorder's hand-installed hook becomes that
  function.
- **Fields everyone sets**: `maintainer`, `upstream_author`, `category` (most
  use `ui`, `utilities` or `apps`), `url`, `readmeurl`, `license`, `depends`
  with `!rm1 !rm2` for Paper Pro family only. `donateurl` is optional.
- **No overlap**: nothing in Vellum logs opened documents per day. Nearest
  are nav-history (page back/forward) and four-finger-swipe-for-last-doc.
- **Devices**: History has only run on the Move so far. Plan: `!rm1 !rm2
  !rmppure`, i.e. the Move and the Paper Pro, with a test on a Paper Pro
  before the PR. The Paper Pure stays excluded until someone tests it.
