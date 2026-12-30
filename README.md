<p align="center"><img src="docs/brand/indemma-emblem.png" alt="Indemma in Tengwar" width="160"></p>

# Indemma

Indemma is a 3D client for [MUME](https://mume.org/), a text-based multiplayer game set in Middle-earth.
MUME runs the game. Indemma shows its text, sends your commands and draws the room you are in and the land around it.
You can also explore the map offline.

The project is in **alpha**. You can play with it, but some models are missing and some places do not yet match their
descriptions. Work now goes into [stability, unfinished features and release preparation](docs/plan/goals.md).

## Play

1. Download the launcher for your system from
   [GitHub Releases](https://github.com/lachupe/indemma/releases/latest) and extract it.

   | System | File | Start |
   |---|---|---|
   | Linux x86_64 (glibc 2.35+) | `indemma-launcher-linux.tar.gz` | `launcher.sh` |
   | Windows x86_64 | `indemma-launcher-windows.zip` | `launcher.exe` |
   | macOS 13.3+ (limited testing) | `indemma-launcher-macos.zip` | `Indemma.app` |

2. Start it. It downloads the game (about 3.5 GB; keep 10 GB free) and keeps it up to date.
3. Press **Play Indemma**. Choose **Play online** to log in with your MUME account, or **Play offline** to explore.

Windows and macOS warn about the program the first time. [Installing Indemma](Installing.md) explains how to open it,
what your computer needs, how the parts work together and how to play alongside MMapper or another MUD client.

The [player guide](docs/current/player-guide.md) covers the screen, the controls and the settings.

## Report a problem

- **In the game:** press the flag at the top right, or type `#createticket` and what is wrong. The report includes the room you are in.
  The game first asks whether you want to share your tickets;
  [the player guide says what is sent](docs/current/player-guide.md#reporting-a-problem).
- **Installing or starting:** [open an issue on GitHub](https://github.com/lachupe/indemma/issues).

## Build and contribute

The client uses Godot 4.7.2, typed GDScript and C++ extensions. The code and the
[text map](docs/current/map-seed.md) are public. The models, textures and prepared world are in a private store, so a
complete build needs access to it. [Build from source](Installing.md#build-from-source) lists the repositories, and
[development setup](docs/setup.md#setting-up-the-second-machine) has the steps.

Start with the [documentation](docs/README.md) and the [project index](docs/project-index.md). The project uses AI
tools for development, room analysis and asset production; [AGENTS.md](AGENTS.md) describes the workflow for automated
sessions.

## Licence

Indemma's own code, shaders, tools and documentation are free software under the
[GNU General Public License, version 3](LICENSE). MMapper's libraries are GPL-2.0-or-later. The source of a release
is this repository at the release's tag, together with [indemma-libs](https://github.com/lachupe/indemma-libs).

The art, music, map and MUME-derived data each keep their own terms, and some may be shipped only inside the game.
[NOTICE.md](NOTICE.md) lists them.

## Credits

- **MUME** and its builders, **MMapper** and the map contributors.
- **[Khazdul](https://github.com/Khazdul)** and **[MUME Cockpit](https://github.com/Khazdul/webcockpit)** for inspiration, ideas, proofreading our network code and support.
- Area paintings by **Freyja**. Music by **Lewis Buckingham** (CC BY-SA 4.0).
- **ME-DEM** and **ME-GIS** (the Outerra/ME-DEM team): Middle-earth's heights and land.
- **Kenney** and **Quaternius** (CC0), **KayKit**, **EmacEArt**, **Kevin Iglesias**, **ambientCG**, **mesh2motion**
  and the Meshy community's CC0 models. Emoji by OpenMoji (CC BY-SA 4.0).
- Item statistics from **Faine**'s lists and MUME wiki contributors.
- **Godot Engine** (MIT).
- Meshy and Tripo for model generation, OpenAI (gpt-image-2) for the wall paintings, Claude for room analysis.

See [asset provenance](data/asset-provenance.json) for pack sources and terms.
