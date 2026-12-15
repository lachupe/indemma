# Indemma

Indemma is a 3D client for [MUME](https://mume.org/), a text-based multiplayer game set in Middle-earth.
MUME runs the game. Indemma displays the text, sends player commands and renders a view of the current
room and its surroundings. You can also explore the map offline.

The project is in **alpha**. Its goal is to represent MUME's rooms and exits in 3D while keeping text
commands and game messages available during play. The map, room descriptions and authored corrections
inform the layout. Some models are missing and some locations differ from their descriptions.

Current priorities are [stability, unfinished features and release preparation](docs/plan/goals.md).

## Playing

Download the launcher for your platform from [GitHub Releases](https://github.com/lachupe/indemma/releases).
The launcher downloads the game and its data, verifies the files and checks for updates on subsequent starts.

| Platform | Installation |
|---|---|
| Linux x86_64 (glibc 2.35+) | Put `launcher.sh`, `launcher.x86_64`, `launcher.pck` and `launcher.cfg` in one empty folder. Run `chmod +x launcher.sh launcher.x86_64` and then `./launcher.sh`. |
| Windows x86_64 | Put `launcher.exe`, `launcher.pck` and `launcher.cfg` in one empty folder. Run `launcher.exe`. |
| macOS 13.3+ (Apple Silicon or Intel) | Extract `indemma-launcher-macos.zip` and move `Indemma.app` to Applications. This build has limited testing. |

Allow several GB for the installation. Windows builds lack a publisher signature and the macOS app is signed ad hoc.

- **Play online** with **Integrated MMapper core** connects directly to MUME. You need a MUME account.
- **Play online** with **MMapper** connects to a separate [MMapper fork](https://github.com/lachupe/MMapper/tree/mume3d)
  on the same computer. Use this mode to keep playing through another client connected to that mapper.
- **Play offline** lets you explore without a server connection.

See the [player guide](docs/current/player-guide.md) for controls and connection settings.
To [report a problem](docs/mapedit-requests.md) with the room in view, enter `#createticket` followed by a description.
Sending a report requires opting in to the data collection program.

## Building from source

The client uses Godot 4.7.2, typed GDScript and C++ extensions. A full build requires
[indemma-libs](https://github.com/lachupe/indemma-libs) and access to the private asset store.
This repository contains the [text map](docs/current/map-seed.md). The store supplies the baked world
and large asset packs. Players using the launcher do not need store access.

Follow [development setup](docs/setup.md#setting-up-the-second-machine) to install dependencies,
restore the packs, build the native libraries and import the project. Then run `./run.sh` to start the
client or `./run.sh --editor` to open the project in Godot.

## Contributing

Start with the [documentation](docs/README.md), [repository and storage guide](docs/manual/store-and-machine.md#where-a-file-goes)
and [project index](docs/project-index.md). The project uses AI tools for development, room analysis
and asset production. [AGENTS.md](AGENTS.md) describes the workflow for automated sessions.

## Licence

Indemma's own code, shaders, tools and documentation are free software under the
[GNU General Public License, version 3](LICENSE). MMapper's libraries are GPL-2.0-or-later. The source of a release
is this repository at the release's tag, together with indemma-libs.

The art, music, map and MUME-derived data each keep their own terms, and some may be shipped only inside the game.
[NOTICE.md](NOTICE.md) lists them.

## Credits

- **MUME** and its builders, **MMapper** and the map contributors.
- Area paintings by **Freyja**. Music by **Lewis Buckingham** (CC BY-SA 4.0).
- **ME-DEM** and **ME-GIS** (the Outerra/ME-DEM team): Middle-earth's heights and land.
- **Kenney** and **Quaternius** (CC0), **KayKit**, **EmacEArt**, **Kevin Iglesias**, **ambientCG**, **mesh2motion**
  and the Meshy community's CC0 models. Emoji by OpenMoji (CC BY-SA 4.0).
- Item statistics from **Faine**'s lists and MUME wiki contributors.
- **Godot Engine** (MIT).
- Meshy and Tripo for model generation, Claude for room analysis.

See [asset provenance](data/asset-provenance.json) for pack sources and terms.
