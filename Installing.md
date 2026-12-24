# Installing Indemma

Most players need two things: the Indemma launcher and a [MUME](https://mume.org/) account.
The launcher installs the rest. You do not need MMapper or another MUD client.

- [How the parts fit together](#how-the-parts-fit-together)
- [What you need](#what-you-need)
- [Install the game](#install-the-game)
- [First start](#first-start)
- [Play through a separate MMapper](#play-through-a-separate-mmapper)
- [Updates](#updates)
- [Files, reset and removal](#files-reset-and-removal)
- [If something goes wrong](#if-something-goes-wrong)
- [Build from source](#build-from-source)

## How the parts fit together

MUME is a text game that runs on its own server. Indemma is a client for it: it shows the text, sends your commands
and draws the room you are in. Between the two sits a mapper core, which reads MUME's text and tells Indemma which
room you are in, who is there and what is happening. You can use the core built into Indemma or a separate MMapper.

```text
Integrated MMapper core (default):

  MUME server  <-- internet, TLS -->  Indemma, with the core inside


Separate MMapper (optional):

  MUME server  <-- internet, TLS -->  MMapper  <-- this computer only -->  Indemma
                                         ^
                                         +------ this computer only ---->  another MUD client
```

| Part | What it does | Do you need it? |
|---|---|---|
| **MUME** | Runs the game at `mume.org`, port 4242. Your account and characters are kept there. | To play online |
| **Launcher** | Downloads the game, checks the files, keeps them up to date and starts the game. | Yes |
| **Indemma** | Shows the text, the interface and the 3D world. It has its own map of MUME. | Yes, installed by the launcher |
| **Integrated MMapper core** | Connects to MUME from inside Indemma and reads its text. | Included in the game |
| **Separate MMapper** | A mapping program with its own window. It connects to MUME in place of the core and can serve another MUD client too. | Only if you want to use MMapper or another client alongside Indemma |

Indemma draws the world from its own map in both cases. A separate MMapper supplies your position and the game's
messages; the map you load there does not change what Indemma draws.

## What you need

| | |
|---|---|
| **Linux** | 64-bit x86 (x86_64) with glibc 2.35 or newer |
| **Windows** | 64-bit x86 (x86_64) |
| **macOS** | 13.3 or newer, Apple Silicon or Intel. Limited testing: the project has no Mac of its own. |
| **Memory** | 16 GB recommended |
| **Graphics** | A Vulkan driver on Linux and Windows. 4 GB of graphics memory recommended. |
| **Disk** | About 6 GB for the installed game. Keep 10 GB free for the first installation. |
| **Download** | About 3.5 GB the first time. Updates fetch only the parts that changed. |
| **Account** | A MUME account to play online. Exploring offline needs none. |

The weakest computer the project aims to support is an Intel MacBook Pro with a Radeon Pro 5300M (4 GB) and 16 GB of
memory, on the lowest graphics preset. The game also starts on weaker computers with its lightest settings, but it may
run slowly or fail.

## Install the game

Download the launcher from [GitHub Releases](https://github.com/lachupe/indemma/releases/latest). Each release also
lists many data files. The launcher fetches those itself, so you need only the one file for your system.

### Linux

1. Download `indemma-launcher-linux.tar.gz`.
2. Extract it where you want to keep the game. This creates a folder named `indemma`.
3. Run `launcher.sh` in that folder:

   ```sh
   tar xzf indemma-launcher-linux.tar.gz
   cd indemma
   ./launcher.sh
   ```

### Windows

1. Download `indemma-launcher-windows.zip`.
2. Extract the whole archive where you want to keep the game. Choose a folder you can write to, not `Program Files`.
3. Open the `indemma` folder and run `launcher.exe`. Do not run it from inside the zip file.

The program has no publisher signature, so Windows may show a SmartScreen warning the first time. If you downloaded it
from the page above, choose **More info**, then **Run anyway**.

### macOS

1. Download `indemma-launcher-macos.zip` and extract it.
2. Move `Indemma.app` to Applications and open it. macOS refuses the first time because Apple has not notarized the app.
3. Open **System Settings › Privacy & Security**, find the message about Indemma and choose **Open Anyway**.
   You do this once.

### The first download

The launcher starts downloading the game. When it finishes, press **Play Indemma**. If the download is interrupted,
start the launcher again: it continues with what is missing.

On Linux and Windows the game is installed in the launcher's own folder, so keep that folder together.

## First start

The launcher chooses graphics settings for your computer. To change them, press **Graphics…** in the launcher, or
open **Settings › Graphics** in the game.

In the start window:

- **Play online** connects to MUME. Leave **Proxy** on **Built-in core**, enter your account name and pass
  phrase, then pick a character. Indemma does not save your pass phrase.
- **Play offline** lets you walk around the map without an account or a connection.

The [player guide](docs/current/player-guide.md) covers the screen, the controls and the settings.

## Play through a separate MMapper

Choose this if you want MMapper's own window, or want to use another MUD client alongside Indemma.

**You need the project's version of MMapper.** Indemma talks to MMapper through an interface that exists only in the
`mume3d` branch of [this fork](https://github.com/lachupe/MMapper/tree/mume3d). The regular MMapper from mume.org or
an app store does not have it, and neither does the beta download on the fork's releases page. For now you have to
build it yourself:

1. Get the source:

   ```sh
   git clone --recurse-submodules --branch mume3d https://github.com/lachupe/MMapper.git
   ```

2. Follow the steps for your system in the fork's
   [build guide](https://github.com/lachupe/MMapper/blob/mume3d/BUILD.md), skipping its own `git clone` step.
   You need a C++20 compiler, CMake, Ninja and Qt 6.4 or newer with its WebSockets module.
3. Start MMapper and load a map. In its preferences, on the **General** page, check that
   **Let Indemma (and other frontend clients) connect on this computer** is on. It is on by default.
4. In Indemma's start window set **Proxy** to **Separate MMapper**, check the **Address** and **Port** under it (127.0.0.1 and 4243 unless you changed them), then press **Play online**.

To use another MUD client as well, connect it to MMapper at `localhost`, port 4242, before you press **Play online**.
One program at a time sends the commands: the first to connect. If that is the other client, Indemma shows the text and
the world but sends nothing. The link mark in Indemma says **Connected** when Indemma sends the commands and
**Watching** when it only follows.

| Connection | Default | Where to change it |
|---|---|---|
| Indemma's core to MUME | `mume.org`, port 4242, TLS | Indemma: **Settings › Connection & Proxy** |
| Indemma to MMapper | `127.0.0.1`, port 4243 | Both programs: Indemma's **Settings › Connection & Proxy** and MMapper's **General** preferences |
| Another MUD client to MMapper | `localhost`, port 4242 | MMapper's preferences and the other client |

MMapper accepts Indemma only from the same computer. Disconnect from MUME before you change the connection.

## Updates

The launcher checks for updates each time it starts and installs them before you play. Turn off **Update
automatically** to be asked first. **What's New** shows what changed. If the update server cannot be reached, you can
still play the installed release.

The base release comes from GitHub and the updates after it from the project's own update server. The launcher installs
only files that match a list signed by the project.

If a new release does not start, choose **Tools › Go back to** the earlier release in the launcher. This is possible only
until the new release has started once.

## Files, reset and removal

| | Game files | Settings, profiles and logs |
|---|---|---|
| **Linux** | The launcher's folder | `~/.local/share/indemma` |
| **Windows** | The launcher's folder | `%APPDATA%\indemma` |
| **macOS** | `~/Library/Application Support/indemma-game` | `~/Library/Application Support/indemma` |

Your characters are on MUME's server. Nothing you delete here affects them.

- **Start fresh:** choose **Tools › Reset to a fresh start…** in the launcher. It lists what it will delete: your
  settings, profiles, key bindings and logs. The downloaded game stays unless you tick the box for it.
- **Move the game** (Linux and Windows): close it and move the whole launcher folder.
- **Remove Indemma:** delete both folders for your system. On macOS also delete `Indemma.app`.

## If something goes wrong

| Problem | What to do |
|---|---|
| The launcher reports too little disk space | Free the amount it names, then press **Retry**. |
| The download stops or a file fails its check | Press **Retry**. The launcher fetches only what is missing or damaged. |
| "Update server not reachable" | Check your connection. You can play the installed release meanwhile. |
| The game is slow | Press **Graphics…** in the launcher and choose a lower preset. |
| The game does not start, or closes by itself | Start the launcher again: it says what happened and where the log is. Try a lower preset. After an update, see [Updates](#updates) for going back. |
| Indemma cannot find MMapper | Start MMapper first. Check that it is the `mume3d` build and that port 4243 matches in both programs. |
| Your position is unknown with a separate MMapper | Load a map in MMapper and walk a few rooms until it recognizes where you are. |

If that does not help, [open an issue on GitHub](https://github.com/lachupe/indemma/issues). Say which system and
graphics card you have, which release the launcher shows, and attach the log. Read the log before you attach it:
issues are public. For a problem with a place in the game world, use
[the report button in the game](docs/current/player-guide.md#reporting-a-problem).

## Build from source

You do not need this to play.

| Repository | Contents | Access |
|---|---|---|
| [indemma](https://github.com/lachupe/indemma) | The game, the launcher, the text map and the tools | Public |
| [indemma-libs](https://github.com/lachupe/indemma-libs) | The C++ core shared by Indemma and the MMapper fork | Public |
| [MMapper, branch `mume3d`](https://github.com/lachupe/MMapper/tree/mume3d) | The separate mapper | Public |
| `indemma-store` | Models, textures and the prepared 3D world | Private |

The store is private because some of its art may be shipped only inside the game. Without it you can read and change
the code, but you cannot build the complete game.

You need Godot 4.7.2, Python 3, a C++ compiler and CMake. [Development setup](docs/setup.md#setting-up-the-second-machine)
has the steps.
