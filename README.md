# rmhistory

See what you read and wrote on your reMarkable, day by day. Pick a day, tap a document, and you're
back on the page where you left off.

| A day | As covers | A month |
|---|---|---|
| <img src="docs/day.png" width="260" alt="A week strip above a list of the day's documents, with page, time and minutes"> | <img src="docs/grid.png" width="260" alt="The same day as a grid of covers"> | <img src="docs/month.png" width="260" alt="A month calendar with dots on the days something was opened"> |

*The real screen, drawn with made-up documents. On the tablet, grey boxes are covers.*

Made for the Paper Pro Move with software 3.29. Everything stays on the tablet.

## What it does

- **Opens from the library.** A clock button in the dock takes you to History.
- **Day or month.** Dots show the days you opened something, with more dots for busier days.
- **Where you left off.** Each document shows its folder, last page, time and minutes spent. Tap it to
  open it at that page.
- **Read or edited.** Filter by what you only read and what you wrote in. Edited means you wrote, typed or
  highlighted, not just opened it.
- **Once or every open.** See each document once per day, or every time you opened it.
- **Made for e-ink.** Lists move in steps with buttons or swipes, with no smooth scrolling. In landscape,
  the calendar sits beside the documents.

## Install

You need:

- a Paper Pro Move with software **3.29.x** and developer mode
- [Vellum](https://github.com/vellum-dev/vellum-cli), with xovi, AppLoad, qt-command-executor,
  xovi-message-broker and qt-resource-rebuilder
- a computer with Docker, Python 3 and an SSH key the tablet accepts
  (`ssh-copy-id root@10.11.99.1`), connected by USB

Then:

    ./deploy

It builds the packages, installs them with Vellum and restarts the interface. History starts recording
from then on, so the first days look empty.

| Option | |
|---|---|
| `./deploy --build` | only build, into `dist/` (after one normal run) |
| `./deploy --no-restart` | install without restarting the interface |
| `RM_HOST=root@… ./deploy` | use another address |

**After a reMarkable software update,** run `vellum reenable` as you would for other mods. Recording then
continues. The clock button needs a version of rmhistory made for the new software.

To remove it:

    vellum del rmhistory rmhistory-bridge     # keeps your history and settings
    vellum purge rmhistory rmhistory-bridge   # deletes them too

## How it works

```mermaid
flowchart LR
    X[reMarkable's<br>document files] -->|read every 15 s| R[Recorder]
    R --> L[(log.jsonl)]
    L --> H[History app]
    X -->|names, covers| H
    D[Clock button] --> H
    H -->|open at page| B[Bridge]
    B --> O[Your document]
```

- **The recorder** is a small background script. Every 15 seconds it looks at the reMarkable's own document
  files and notes what was opened, which page you're on and whether you wrote something. It never changes
  those files.
- **The History app** turns that log into days and visits. It runs through AppLoad.
- **The bridge** adds the clock button, and asks the reMarkable's own library to open a document at a
  page. It's the only part tied to a software version, so recording goes on while it waits for an update.

[docs/how-it-works.md](docs/how-it-works.md) has the details: the log format, how minutes are counted, and
how packages are built.

## Privacy

Nothing is sent anywhere. The log holds document names, folders, times and page numbers, never what's on
the pages. It's one readable file, `/home/root/.local/share/rmhistory/log.jsonl`.

To show grey boxes instead of covers, create an empty file:

    ssh root@10.11.99.1 'mkdir -p /home/root/.config/rmhistory && touch /home/root/.config/rmhistory/no-thumbnails'

## Development

    ./tests/run.sh    # the data logic in Node, the screen in Docker

The screen tests use the `rmhistory-builder` image, which `./deploy` makes. To make it yourself:
`docker build -t rmhistory-builder tools/builder`.

| Path | What |
|---|---|
| `src/recorder/` | the recorder (shell and awk) |
| `src/app/` | the History app (QML); its data logic is in `qml/History.js` |
| `src/bridge/` | the clock button and opening at a page, in readable form |
| `bridge/` | the same, hashed for each reMarkable version |
| `vellum/`, `packages/` | the Vellum recipe, and the same packages for `./deploy` |
| `tools/` | the build container and the hashing script |
| `tests/` | tests, and a screen preview with made-up documents |

Each reMarkable release needs the bridge checked and its version range raised.

## Licence

[MIT](LICENSE)
