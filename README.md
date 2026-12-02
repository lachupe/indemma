<p align="center"><img src="docs/brand/indemma-tengwar-round.png" alt="Indemma, written in tengwar" width="200"></p>

# Indemma

A graphical client for [MUME](https://mume.org), the Middle-earth MUD, that changes nothing about the game. You play
MUME exactly as today, and Indemma draws the room you stand in and the land around it in 3D. Everything it draws comes
from MUME's own data: the map with its rooms and exits, and the words of each room's description. **Exits decide
where you can walk; the words decide what you see.** Nothing is invented that the text contradicts, and nothing on the
server has to change.

Indemma is in **alpha**: friends and testers first. Expect rough places, missing models and the odd wrong wall, and
please report them (below).

## Playing

### What you need

- **Linux** (x86_64) today. **Windows** is next; macOS comes later.
- A MUME character. Indemma connects to MUME itself: it carries MMapper's core inside, so you need no separate mapper.
- A graphics card with Vulkan is best. On integrated graphics Indemma picks a lighter renderer by itself.
- A few GB of disk space for the models and the world.

### Install and start

1. Download the release from the link you were given, and unpack it anywhere.
2. Start `play.sh` in the unpacked folder (on Windows, when it comes: `indemma.exe`). The first start may restart once while it picks a renderer.
3. Log in with your MUME account as usual. Your password goes only to MUME. Indemma never writes it to its logs or
   captures.

The release is not signed yet. Windows may warn about an "unknown publisher"; choose *More info*, then *Run anyway*.

Settings, logs and play data live in your own user folder (`~/.local/share/indemma/` on Linux). Updates also go
there; the install folder is never written.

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
[lachupe/indemma-libs](https://github.com/lachupe/indemma-libs).

A checkout alone does not start the game yet. The map, the baked world and the art packs are kept in separate store
repositories, and only part of them may be published (several art packs forbid sharing their files). The open stores
are being split out ([ADR 0193](docs/adr/0193-the-store-splits-into-a-library-and-a-release-store-flagged-by-code-pa.md));
until then a full build needs access to the private store. With it ([setup](docs/setup.md)), and Godot 4.7.2 (`GODOT_BIN`,
else `machine.conf`, else `godot`/`godot4` on PATH):

```bash
./run.sh                                # the game, with the map named in map.conf
./run.sh --editor                       # the Godot editor on the project
./run.sh --no-fast-rooms                # without the C++ library and worker threads (native/README.md)
tools/release/build.sh <out_dir>        # a Linux release: engine, code pack, packs/ and their manifest
```

| Path | What it holds |
|---|---|
| `src/`, `scenes/`, `native/` | The game's GDScript, its one scene, the C++ libraries ([native/README.md](native/README.md)) |
| `data/` | Overlays, world bakes, readings, mob/item/exit databases, UI data; `data/store.json` lists the files kept in the store |
| `tools/` | The land bake, readings, the gate (`run_all`), the landing scripts, `task_index.py`, `store.sh` |
| `tests/` | Godot smokes and Python tests ([testing and tools](docs/current/testing-and-tools.md)) |
| `services/` | The small Cloudflare Worker that receives players' `mrequest`s ([its README](services/requests-worker/README.md)) |
| `assets/` | Art packs; `data/asset-provenance.json` records each one's source and licence |
| [docs/](docs/README.md) | What the code does now, the ADRs, task records and the agent workflow |

The project is developed with AI agents: [AGENTS.md](AGENTS.md) and the [agent workflow](docs/agent-workflow.md)
are where they, and human contributors, start; [TODO.md](TODO.md) is the priority list and
[CHANGELOG.md](CHANGELOG.md) the landed changes.

## Licence

Indemma's own code, shaders, tools and documentation are free software under the
[GNU General Public License, version 3](LICENSE). MMapper's libraries are GPL-2.0-or-later.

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
  docs and map edits are done by AI agents. The author, Idwar in MUME, writes the requests and makes the decisions.

Every pack and its licence is in [data/asset-provenance.json](data/asset-provenance.json).
