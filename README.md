<p align="center"><img src="docs/brand/indemma-tengwar-round.png" alt="Indemma, written in tengwar" width="200"></p>

# Indemma

A graphical client for [MUME](https://mume.org), the Middle-earth MUD, that changes nothing about the game. You play
MUME exactly as today, and Indemma draws the room you stand in and the land around it in 3D. Everything it draws comes
from MUME's own data: the map with its rooms and exits, and the words of each room's description. **Exits decide
where you can walk; the words decide what you see.** Nothing is invented that the text contradicts, and nothing on the
server has to change.

Indemma is in **alpha**: the first releases are test releases. Expect rough places, missing models and the odd wrong
wall, and please report them (below).

This repository holds the game and its [map seed](docs/current/map-seed.md).
See [where files go](docs/manual/store-and-machine.md#where-a-file-goes) for the development setup.

| Repository | What it is |
|---|---|
| [lachupe/indemma-libs](https://github.com/lachupe/indemma-libs) | The shared C++ core: MMapper's core without its GUI, MUME's text parsing and the frontend protocol. Built into the game, and into our MMapper fork |
| [lachupe/MMapper](https://github.com/lachupe/MMapper), branch `mume3d` | Our fork of [MUME/MMapper](https://github.com/MUME/MMapper) with the endpoint Indemma connects to. Needed only to play beside your own client |
| `indemma-store` (private) | Asset packs, map exports for import, terrain inputs and the baked world |
| `indemma-knowledge` (private) | The studies behind the data: readings of MUME's rooms, censuses, proposals and the prompts that made them |
| `indemma-status` (private) | Development board events, messages and machine snapshots |

## Playing

### What you need

- **Linux** (x86_64, glibc 2.35 or newer), **Windows** (x86_64) or **macOS** 13.3 or newer (Apple Silicon or Intel;
  one app for both). macOS is new and untested on a real Mac so far: tell us how it goes.
- A MUME character. Indemma connects to MUME itself: it carries MMapper's core inside, so you need no separate mapper.
- A graphics card with Vulkan is best. On integrated graphics Indemma picks a lighter renderer by itself.
- A few GB of disk space for the models and the world.

### Install and start

You download only the launcher; it fetches the game, checks it and keeps it up to date.

1. From the latest release on [GitHub Releases](https://github.com/lachupe/indemma/releases), download the launcher's
   files into a new, empty folder of their own: `launcher.pck` and `launcher.cfg`, with `launcher.x86_64` and
   `launcher.sh` on Linux or `launcher.exe` on Windows. The other files on the release page are the game in pieces,
   which the launcher fetches itself.
2. Start `launcher.sh` (Linux; make it and `launcher.x86_64` executable first) or `launcher.exe` (Windows). It
   installs the game into its own folder, then offers Play. The first start of the game may restart once while it
   picks a renderer.
3. Log in with your MUME account as usual. Your password goes only to MUME. Indemma never writes it to its logs or
   captures.

On macOS, download `indemma-launcher-macos.zip`, open it and move `Indemma.app` to your Applications folder. Start it:
it installs the game into `~/Library/Application Support/indemma-game/` and offers Play. Every later start of
`Indemma.app` checks for an update the same way.

The programs carry no publisher's signature yet. Windows may warn about an "unknown publisher"; choose *More info*,
then *Run anyway*. macOS refuses the app the first time ("Apple could not verify Indemma is free of malware"): choose
*Done* (not *Move to Trash*), open System Settings › Privacy & Security, scroll to Security, click *Open Anyway* next
to the line about Indemma and confirm with your password; from then on it opens normally. (The app is signed ad hoc,
not by an Apple developer account, so Apple has not checked it.)

At each start the launcher looks for an update and fetches only what changed. When the update server cannot be
reached it starts the game you have, and *Go back* returns to the release installed before the last update.
The launcher writes only its own folder. Settings, logs and play data live in your user folder
(`~/.local/share/indemma/` on Linux, `~/Library/Application Support/indemma/` on macOS).

### What a release holds

- **Packs.** The game is split into versioned packs: an engine pack per platform (the executable and the native
  libraries), the launcher, the code, the play data (items, mobs, exits), the baked world with its map, and one pack
  per set of models, textures, paintings and music ([the list](tools/release/packs.json)).
- **A signed manifest.** `manifest.json` names every file with its version, size and sha256, and
  `manifest.json.sig` signs it. The launcher refuses a manifest whose signature does not verify, a file whose sum
  does not match, and a release older than the one it has.
- **Updates.** A base release, with every pack, is on GitHub Releases. Later updates are one delta against that
  base, holding only the files that changed; the launcher takes it at its next start.
  [Releasing](docs/manual/releasing.md) has the whole procedure.

### Two ways to play

- **Indemma alone.** Indemma is your only window: it connects to MUME itself (MMapper's core is inside it), and you
  log in, play, fight and trade in it. No other client can connect through Indemma.
- **Beside your own client.** Your client connects to MMapper as today, MMapper to MUME, and Indemma to MMapper:
  1. Run our MMapper fork (branch `mume3d` of [lachupe/MMapper](https://github.com/lachupe/MMapper)). Its endpoint for
     Indemma is on by default, on this computer only, port 4243: MMapper › Preferences › General › Local Proxy
     ("Let Indemma … connect on this computer"; a change takes effect after restarting MMapper).
  2. Connect your usual client to MMapper as always.
  3. Start Indemma and choose MMapper on its start screen (another address: `--mmapper=ws://127.0.0.1:PORT`).
  Indemma draws its own map; it does not use MMapper's coordinates or layout. It only needs to know which MUME room
  you are in, and MMapper tells it from MMapper's map, so keep a normal MUME map loaded in MMapper (any version).
  In a room MMapper's map does not know, Indemma cannot place you until you reach a known one.

**Play offline** walks the whole map in free travel without any connection.

### What you will see

- Three views: high view, third person, first person. Sky and weather follow MUME's clock and reports.
- Mobs, fights, exit and danger marks, the room's info with a Details window, the Log with gags and highlights.
- **Discovery mode** shows only the rooms your character has entered; the rest lies under fog until explored.
- The [player guide](docs/current/player-guide.md) and [HUD and input](docs/current/hud-and-input.md) explain the
  windows and keys.

### Reporting problems

Type `mrequest` followed by what is wrong, standing in the room it is about, for example
`mrequest the bridge is missing here`. The request carries the room's keys and what is drawn there. Requests become
fixes in batches. Data collection is optional: it sends only your `mrequest`s, never what you say or hear and never
your password.

## How it works

- **The map.** MMapper's map and grid are the base. Indemma's own layout sits on top, keyed only by room id and never
  written back to MMapper. Complex places, places that do not fit the grid and everything underground are drawn as
  **instances** (a place of its own, seen from outside as an entrance) or **miniatures** (a few rooms sharing one
  cell). See [map layout](docs/current/map-layout.md).
- **Heights and land.** Heights come from ME-DEM and the background land (coast, rivers, roads, forests) from ME-GIS,
  fitted to MUME's grid through named places and solved room by room from the exits' rises and the rooms' words.
- **Room readings.** A language model read every room's text, name, flags and exits and answered with verdicts, each
  backed by a quote that a checker finds in the room. MMapper's flags always win
  ([map knowledge](docs/current/map-knowledge.md)).
- **The bake** turns all of it into world data ahead of time: height field, land and cover, rivers and lakes, roads,
  cliffs, the sides between rooms, doors, entrances, and caves as one rock shell per cave system
  ([bake pipeline](docs/current/bake-pipeline.md)).
- **All map editing is done by AI agents**, from players' and the author's `mrequest`s
  ([map-edit process](docs/current/mapedit-process.md)).

Godot 4.7.2, typed GDScript and a small C++ library (`native/`). Decisions are recorded as ADRs
([docs/adr/INDEX.md](docs/adr/INDEX.md)); what the code does now is in [docs/current/](docs/current/).

## Building from source

The source of the game is this repository. MMapper's libraries (the core, the text parser, the protocol) are in
[lachupe/indemma-libs](https://github.com/lachupe/indemma-libs), checked out beside this one.

The text map is tracked in `data/map/`. The baked world and large art packs come from the private store.
The public asset split is planned ([ADR 0198](docs/adr/0198-the-open-release-assets-go-to-a-public-repository-closed-packs-to-a-pr.md)).
For now a full build needs access to the private store. With it ([setup](docs/setup.md)), and Godot 4.7.2 (`GODOT_BIN`,
else `machine.conf`, else `godot`/`godot4` on PATH):

```bash
./run.sh                                # the game, with the map named in map.conf
./run.sh --editor                       # the Godot editor on the project
./run.sh --no-fast-rooms                # without the C++ library and worker threads (native/README.md)
tools/release/build.sh --platform=linux|windows <out_dir>   # a release: engine, launcher, packs and their manifest
```

A release build also needs the manifest's signing key, which is in no repository, and the release's native libraries:
`tools/release/native.sh` builds them in a container, or takes the ones GitHub Actions built for the same sources
([.github/workflows/release.yml](.github/workflows/release.yml)). Every step is in
[releasing](docs/manual/releasing.md).

| Path | What it holds |
|---|---|
| `src/`, `scenes/`, `native/` | The game's GDScript, its one scene, the C++ libraries ([native/README.md](native/README.md)) |
| `data/` | Overlays, world bakes, readings, mob/item/exit databases, UI data; `data/store.json` lists the files kept in the store |
| `tools/` | The land bake, readings, the gate (`run_all`), the landing scripts, `task_index.py`, `store.sh` |
| `tests/` | Godot smokes and Python tests ([testing and tools](docs/current/testing-and-tools.md)) |
| `services/` | Two small Cloudflare Workers: one receives players' `mrequest`s ([its README](services/requests-worker/README.md)), one serves the launcher its updates |
| `assets/` | Art packs; `data/asset-provenance.json` records each one's source and licence |
| [docs/](docs/README.md) | What the code does now, the ADRs, task records and the agent workflow |

## Contributing

The project is developed with AI agents: [AGENTS.md](AGENTS.md) and the [agent workflow](docs/agent-workflow.md)
are where they, and human contributors, start. Work is tracked as tickets (`FEAT.n`, `FIX.n`, `MAPEDIT.n`), one
record each under [docs/tasks/backlog](docs/tasks/backlog); `python3 tools/task_index.py show ID` prints one,
[TODO.md](TODO.md) is the generated priority list and [CHANGELOG.md](CHANGELOG.md) the landed changes. The current
goals are in [docs/plan/goals.md](docs/plan/goals.md). Changes reach `main` as tested branches through the project's
landing scripts ([landing](docs/manual/landing.md)), never by a direct push.

## Licence

Indemma's own code, shaders, tools and documentation are free software under the
[GNU General Public License, version 3](LICENSE). MMapper's libraries are GPL-2.0-or-later. The source of a release
is this repository at the release's tag, together with indemma-libs.

The art, music, map and MUME-derived data each keep their own terms, and some may be shipped only inside the game.
[NOTICE.md](NOTICE.md) lists them.

## Credits

- **MUME** and its builders, whose world this draws; **MMapper**, MUME's mapper, and MUME's map as MMapper exports it.
- **Freyja**: MUME's area paintings. **Lewis Buckingham**: music, CC BY-SA 4.0.
- **ME-DEM** and **ME-GIS** (the Outerra/ME-DEM team): Middle-earth's heights and land.
- **Kenney** and **Quaternius** (CC0), **KayKit**, **EmacEArt**, **Kevin Iglesias**, **ambientCG**, **mesh2motion**
  and the Meshy community's CC0 models. Emoji: all emojis designed by OpenMoji, the open-source emoji and icon
  project, licence CC BY-SA 4.0.
- Item stats from the players of MUME: **Faine**'s lists and the MUME wiki's editors.
- **Godot Engine** (MIT).
- 3D models are generated with Meshy and Tripo from reference pictures; room readings are by Claude; code, bake,
  docs and map edits are done by AI agents. The author, Azazello in MUME, writes the requests and makes the decisions.

Every pack and its licence is in [data/asset-provenance.json](data/asset-provenance.json).
