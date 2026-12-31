# rmhistory

A day-by-day history of the documents you open on a reMarkable Paper Pro
Move. Pick a day from a week strip or a month calendar to see what you opened
and where you left off, then tap a document to reopen it at that page.

Runs on the tablet through xovi and AppLoad, installed with Vellum. Nothing
leaves the tablet.

## Features

- A clock button in the library dock opens History.
- **Day** (week strip) or **Month** (calendar) view, with dots on days you
  opened something.
- The day's documents as a **list** or a **grid** of covers, with folder,
  last page, time and minutes spent.
- **All / Read / Edited** filter. Edited means you wrote, typed or
  highlighted, not just opened.
- **Once / Every open**: each document once per day, or every opening.
- Page buttons and swipes instead of scrolling, which suits e-ink: each step
  moves about 70% of a screen in whole rows.

## Requirements

- reMarkable Paper Pro Move on software 3.29.x, in developer mode
- xovi with AppLoad, qt-command-executor, xovi-message-broker and
  qt-resource-rebuilder (all from Vellum)

## Install from source

```
./deploy              # build, install over USB, restart the interface
./deploy --build      # build only, into dist/
./deploy --no-restart # install without restarting the interface
```

Needs Docker and an SSH key the tablet accepts (`ssh-copy-id root@10.11.99.1`).
`RM_HOST` overrides the address.

After a reMarkable software update, run `vellum reenable` as usual. It also
restarts the History recorder.

## Settings

History remembers its own choices in `/home/root/.config/rmhistory/`. To show
grey boxes instead of page thumbnails, create
`/home/root/.config/rmhistory/no-thumbnails`.

## Remove

```
vellum del rmhistory rmhistory-bridge     # keeps your history and settings
vellum purge rmhistory rmhistory-bridge   # deletes them too
```

## Privacy

The history log (`/home/root/.local/share/rmhistory/`) holds document names,
folders, times and page numbers, never page contents. It stays on the tablet.

## Development

```
./tests/run.sh    # all tests (Node, plus Qt's test runner in Docker)
```

| Path | What |
|---|---|
| `src/recorder/` | the recorder: notes opens, page turns and edits |
| `src/app/` | the History app (QML); data logic in `qml/History.js` |
| `src/bridge/` | the dock button and the open-at-page bridge |
| `vellum/` | the Vellum recipe (VELBUILD) |
| `packages/` | the same packages for `./deploy` |
| `bridge/` | the bridge, hashed for each reMarkable version |
| `tools/` | build container and `qmd.py` (hashes the bridge for a reMarkable version) |
| `tests/` | tests, and a screen preview with made-up documents |

See [docs/how-it-works.md](docs/how-it-works.md) for the details.

Each reMarkable release needs the bridge re-checked and its version range
raised. The recorder works on any version.

## License

MIT
