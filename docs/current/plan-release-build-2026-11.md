---
status: design
checked: 2026-11-30
---
# Release build plan (FEAT.418), 2026-11-29

Status: proposal, for the Coordinator and the user. Nothing below is built yet.

## Goal

A release of Indemma for Linux, Windows and macOS. The release is split into small separate **packs**, each with its own
version, listed in one **manifest**. An updater added later replaces one pack without touching the others. This plan
covers the split, the manifest, the loading, and the build steps per platform. The updater itself (download, verify,
swap) is a later step.

## What exists today (measured 2026-11-29 on origin/main 5d179f32a)

- **Engine and export.** Godot 4.7.2. The export templates are installed for Linux, Windows (x86_64 and arm64) and
  macOS (`macos.zip`). `export_presets.cfg` has only `Web` and a non-runnable `Linux probe`; `tools/export_web.sh` has
  never produced a `build/web` here. A Godot export puts everything into one `.pck` today.
- **Runtime loading.** Models load through `ResourceLoader` as imported resources; only `body_model.gd` uses
  `GLTFDocument`. That means the release ships the imported files (`.godot/imported`, 5.1 GB here, textures in S3TC/BPTC),
  not the raw GLB and PNG sources. Some data is `preload()`ed by scripts (`model_textures.gd` preloads
  `data/meshy_texture_variants.json`), so it resolves when the script loads.
- **The store** (`data/store.json`) has 13 asset packs, one folder each: animations 92 MB, creatures 509 MB,
  creatures_stock 34 MB, ground 37 MB, items 171 MB, mountain 8 MB, murals 50 MB, nature 60 MB, props 963 MB,
  texture_variants 1,277 MB, town 104 MB, wallkits 183 MB, weapons 15 MB (raw source sizes). It also has the baked
  `world` pack (`data/world`, 142 MB, 30 files, on the store's `world` branch). Besides those, `data/world` has 815
  tracked files (readings, hand files, `exits.json`).
- **Not in the store or git, but read at run time:** `assets/emaceart/models` (git-ignored). The release machine needs
  it from somewhere (open item, R2).
- **Native libraries** (`native/*.gdextension`): only `linux.x86_64` is listed. `mumecore_godot` (the embedded MMapper,
  ADR 0170/0172) links Qt6 Core; its file already has the commented-out Windows and macOS lines and their notes.
  `band_body` and `gag_index` have GDScript fallbacks; `mumecore_godot` has none (without it the game uses the WebSocket to a
  separate MMapper).
- **Play data.** UI fixes (FEAT.417, ADR 0175) is making `data/items/items.json`, `data/mobs/mobs.json` and
  `data/world/exits.json` a read-only shipped base, with what the player's client learns in `user://play/<store>.json`
  laid over it. Updates reach main as reviewed "update" records through the Cloudflare Worker. Agreed with UI fixes on
  2026-11-29: each of the three files carries a top-level `"version"`. The release packer writes it, so the tracked files
  on main never get one, and the client reads "dev" when it is missing. Overlays and update records carry
  `"base_version"`, and the client compares versions only for equality.
- **user://** holds settings, the map loader settings, logs, captures, caches (shaders, warm-up) and the play files. It
  is never part of any pack.

## The packs

Packs own files, not folders. A file belongs to exactly one pack, and a tool checks that (R2). All packs except
`engine` are platform-neutral, because one texture format (S3TC/BPTC) serves all three desktops; Apple Silicon's Metal
reads BC formats (to verify in R6).

| Pack | What is in it | Changes when | Rough size |
|---|---|---|---|
| `engine-<platform>` | the game's executable (export template), `mumecore_godot` with Qt6 Core, `band_body`, `gag_index`, licence texts | Godot version or native sources change | 80-120 MB |
| `code` | scripts, scenes, shaders, `project.godot`, UI art (`assets/ui`, fonts, icons), the small config data (`data/ui`, `render`, `props`, `vocab`, `profiles`, `socials`, races, weapons, zones, everything that is `preload()`ed) | any client change | tens of MB |
| `playdata` | `items.json`, `mobs.json`, `exits.json`, exactly the files reviewed updates replace | a reviewed update lands | ~10 MB |
| `world` | the bake's output the game reads (`data/world` bins, `.json.gz`, the readings the runtime opens) | a release bake | ~150 MB |
| one per store asset pack | the imported models, textures and animations of that store pack (`props`, `texture_variants`, `creatures` + `creatures_stock`, `items`, `nature`, `town`, `wallkits`, `murals`, `mountain`, `ground`, `weapons`, `animations`) | that store pack is pushed | measured in R1 |

Why this split:
- The asset packs follow the store's packs one to one. A model push changes one store pack, so one release pack.
- `playdata` is alone because it is the one pack that changes without a code change or a bake, after every reviewed
  update. It is small enough to update often.
- `world` changes only with a bake, and its size sits between code and assets.
- The executable and native libraries change rarely, and they are the only per-platform part. Everything else is built
  once for all three platforms.

Two rules come with the split:
- Anything a script `preload()`s, and anything read before the packs load, belongs to `code`. A contract test in R2
  forbids a `preload` of a path another pack owns.
- No two packs hold the same path. Load order is still fixed (code, playdata, world, assets) so a mistake cannot
  silently change which copy wins.

## Versions and the manifest

- A pack's version is `"<pack>-<YYYY.MM.DD>-<n>"`, e.g. `"playdata-2026.12.01-1"`. It is opaque: the manifest says
  which version is current, and nothing parses the string.
- Each pack also has a **format** integer, raised only when the code that reads the pack changes incompatibly
  (e.g. a new world file layout). The `code` pack lists the formats it accepts per pack. It always lists `world`
  (and `playdata`): a code change that reads the bake differently is the most likely break (the Coordinator, 2026-11-29). The updater uses this to
  refuse a pack the installed code cannot read, and to know when an update needs a new `code` with it.
- The `engine` pack records the Godot version (`4.7.2`) and the native sources' key. `code` requires that same Godot
  version.
- One manifest per platform, `packs/manifest.json`:

```json
{
  "schema": 1,
  "release": "2026.12.01-1",
  "platform": "linux.x86_64",
  "packs": [
    {"name": "engine-linux.x86_64", "version": "engine-2026.12.01-1", "godot": "4.7.2", "files": ["indemma.x86_64", "libmumecore_godot.so", "..."]},
    {"name": "code", "version": "code-2026.12.01-1", "file": "indemma.pck", "format": 1,
     "accepts": {"playdata": [1], "world": [1], "props": [1]}},
    {"name": "playdata", "version": "playdata-2026.12.01-1", "file": "packs/playdata.pck", "format": 1,
     "sha256": "...", "bytes": 9800000},
    {"name": "world", "version": "world-2026.12.01-1", "file": "packs/world.pck", "format": 1, "bake": "aefdd29fa", "sha256": "...", "bytes": 0},
    {"name": "props", "version": "props-2026.11.28-1", "file": "packs/props.pck", "format": 1, "store_sha256": "268f04d1...", "sha256": "...", "bytes": 0}
  ]
}
```

  The manifests of the three platforms are the same except for the `engine` entry. A later server can serve the same
  file per channel.

## Install layout and loading

```
indemma/                       (Windows/Linux folder; on macOS INDEMMA.app/Contents/{MacOS,Resources,Frameworks})
  indemma(.exe|.x86_64)        engine
  indemma.pck                  code (Godot loads <executable>.pck by itself)
  libmumecore_godot.*, libband_body.*, libgag_index.*   (Qt Core linked in, ADR 0182; no Qt6Core file)
  packs/manifest.json, packs/*.pck
user data (user://, per OS)   settings, play overlays, logs, caches
  packs/manifest.json, packs/*.pck   updated packs (written later by the updater)
```

- **PackLoader**, the first autoload: it reads `packs/manifest.json` from the install and from `user://packs/`, and for
  each pack takes the user copy when it exists, its format is accepted and its size matches. It then loads the packs in
  order with `ProjectSettings.load_resource_pack()` and writes one start-log line ("packs: code code-…, playdata …, world
  …, 12 asset packs; 2 from updates"). No manifest means a repo checkout: PackLoader does nothing and `res://` is the
  tree as today, so `run.sh`, tests and the bake do not change.
- **Updates go to `user://packs/`, never into the install.** Windows installs in a folder the game may not write
  (Program Files), and changing a signed macOS `.app` breaks its signature. So the updater only writes the user folder,
  and the `engine` pack is the one part that needs a reinstall or a small launcher (decided later).
- The release starts with the embedded MMapper core (`--link=embedded`, ADR 0172), so a player does not need a separate
  MMapper. The setting still allows the WebSocket.

## Building

| Step | arch (desktop) | laptop | needs other |
|---|---|---|---|
| import, all platform-neutral packs, manifests | yes (one Godot slot, no bake; the world pack is the current one) | | |
| Linux executable + native libs | yes (libraries in the Ubuntu 22.04 container, `tools/release/native.sh`) | test run on the Intel iGPU | |
| Windows executable (template) | yes | | |
| Windows native libs (`mumecore_godot` with Qt6 Core inside, two others) | yes (MinGW-w64 cross-compile in the Ubuntu 24.04 container, `tools/release/native.sh --platform=windows`) | | a Windows machine to test (a load check runs under Wine) |
| macOS `.app` (template, unsigned or ad-hoc signed with `rcodesign`) | yes | | |
| macOS native libs (universal arm64+x86_64, Qt Core framework) | no (needs Apple's SDK) | no | a Mac, or GitHub Actions' macOS runners |

The release build never bakes. It packs the world the last package baked. One release run takes one Godot slot for the
export.

## Steps (one branch each, quick gate, PLEASE LAND)

- **R0 (this branch, docs):** the plan and FEAT.418. The ADRs come with R2/R3, once the user has answered the questions
  below: 0177 the pack split, versions and manifest; 0178 the native libraries per platform and where each is built;
  0179 updates live in `user://packs` and the install is never written.
- **R1 spike, measured:** export `code` and one small asset pack (`murals`) as two `.pck` files, load the second with
  `load_resource_pack` in an exported headless run, and check that UIDs, import remaps and the script class cache work
  across packs. Choose the pack writer: (a) one export preset per pack with selected files, which risks dependencies
  being pulled in twice, or (b) a headless tool script that writes each pack with `EditorExportPlatform`'s file export
  and `PCKPacker`, keeping to "no addons" (no `EditorExportPlugin`). Measure the real `.pck` size of every pack.
- **R2 pack definitions:** a pack definitions file in tools/release (name, owned paths, format) and a check that every file the
  release ships is in exactly one pack, nothing a non-code pack owns is preloaded, and bake-only data (imports,
  `data/things`, studies) stays out. A census of what the runtime opens (one recorded play route plus the smoke tests),
  so the code pack does not carry data the game never reads. `assets/emaceart` gets into the store as a pack (not into git; the Coordinator, 2026-11-29).
- **R3 PackLoader:** the autoload, the manifest reader (a typed class, one reader), the start-log line, and a smoke
  test: user copy wins, wrong format refused, no manifest means nothing happens.
- **R4 Linux release:** `tools/release/build.sh` writes a folder outside the project with all packs and the manifest
  (results below). One off-screen start of the exported build reaches the world and draws a room (FEAT.355 fast
  screenshots), plus the laptop's start.
- **R5 Windows:** native libraries by MinGW cross-compile, the `.gdextension` Windows lines, the Windows export. Smoke
  under Wine if it works, then the user's test on Windows.
- **R6 macOS:** the CI job (or Mac) for the dylibs, the `.app` with `Frameworks/QtCore.framework`, ad-hoc signing, the
  user's test on a Mac. Check here that the BC textures draw on Apple Silicon.
- **R7 one pack alone:** the packer stamps `"version"` into the three play files (the UI agreement). Rebuild only
  `playdata` after a change: the manifest moves only its entry, and the installed game loads the new pack from
  `user://packs/` with the others untouched. This proves the split is ready for an updater.
- **Later, not in FEAT.418:** the updater (download, verify, swap), real signing and notarization, the web build on the
  same packs.

## R1 results (2026-11-29, a two-pack spike project, Godot 4.7.2 release template, headless)

A throwaway project with a code export (`--export-release`, the asset folder excluded) and a second pack
(`--export-pack`, a preset with `export_filter="resources"` naming one scene) answered the cross-pack questions:
- After `ProjectSettings.load_resource_pack()`, a scene in the second pack loads by path. Its texture, imported and
  referenced by `uid://`, resolves by path and by uid, and a `class_name` script inside the pack loads.
- The code pack's uids still resolve after the load, and its `class_name` scripts still work, including a script parsed
  only after the load that names a code class.
- **Every exported pack carries `project.binary`, `.godot/uid_cache.bin` and `.godot/global_script_class_cache.cfg`.**
  Loading a pack replaces those files in `res://`. `ProjectSettings.get_global_class_list()` then shows only the pack's
  classes (empty for a pack with no scripts). The settings themselves do not change: an older pack under a newer code
  export left the code's `config/name` and `config/version` as they were (they are read once at start).
- Consequences for the design:
  - Non-code packs hold no scripts.
  - The pack writer leaves those three files out of every pack except `code`, so nothing in `res://` depends on load
    order or on how old a pack is. (Indemma's src does not call `get_global_class_list` today, but a stale
    `project.binary` in an old pack would be a trap.)
  - That favours writer (b): a tool that writes each pack's owned files (the `.remap`/`.import`, the imported
    `.ctex`/`.scn`, the exported scene) with `PCKPacker`. Writer (a), presets with `export_filter="resources"`, also
    pulls in each selected file's dependencies, so a model's texture owned by `texture_variants` would be copied into
    `props` too.
- Not measured yet: the real pack sizes (R4 exports the real project once, with a Godot slot).

## R4 results (2026-11-30, the first Linux release)

`tools/release/build.sh <out>` exports the whole project once ("Linux release" preset) and
`tools/release/packer.py` splits that one pack by the files' sources (an `.import` or `.remap` and the `.godot` files
it names go with the source; the rest of `.godot` and `project.binary` stay in `code`). So the packs together are
exactly the export that is known to start, and only `code` carries the caches. Godot 4.7.2 writes pack format 4; its
directory entry is the same as format 3's.
- Sizes from main 6c6b36c8a: code 61 MB, playdata 1.8, world 213 (with the map), props 1,399, texture_variants 1,167,
  creatures 443, wallkits 155, items 83, ground 78, town 73, murals 49, animations 47, weapons 22, emaceart 19,
  mountain 9, nature 6; about 3.8 GB in all, plus the engine (the 74 MB executable and the three libraries).
- The native libraries come from `tools/release/native.sh` (Ubuntu 22.04 container, ADR 0182): `libmumecore_godot.so`
  10.7 MB with Qt Core inside, needing only libz, libm and libc (glibc 2.35).
- The release's override.cfg registers PackLoader as the autoload `ReleasePacks` (an autoload may not share its
  class name), names the release as `config/version`, gives it its own user folder (`indemma`) and the embedded core
  as its default link (`indemma/link/default`).
- A headless start of the split build (XDG_DATA_HOME in scratch) loaded every pack, opened the map shipped in the world
  pack (30,035 rooms), built the first rooms and chose the embedded core, with no error.
- Still open: a start on a screen (the laptop), and R7's one-pack rebuild (`--previous` keeps an unchanged pack's
  version already).

## R5a results (2026-11-30, the Windows native libraries)

`tools/release/native.sh --platform=windows <out>` builds `band_body.dll`, `gag_index.dll` and `mumecore_godot.dll` in the
image `indemma-windows-builder:qt6.12.0` (`tools/release/windows/Dockerfile`): Ubuntu 24.04, MinGW-w64 gcc 13 with
posix threads, CMake 3.28, godot-cpp 10.0.0-stable, a host qtbase for Qt's tools and Qt 6.12.0 Core built static for
MinGW with the Linux reduced configure; zlib is MinGW's static `libz.a` (its import library removed). Image 2.0 GB,
first build about 10 minutes at JOBS=4 on arch; the three DLLs then take under two minutes.
- Sizes (stripped): band_body.dll 1.6 MB, gag_index.dll 1.3 MB, mumecore_godot.dll 13.8 MB.
- Imports: band_body and gag_index only KERNEL32 and msvcrt; mumecore_godot ADVAPI32, AUTHZ, KERNEL32, msvcrt, NETAPI32,
  ntdll, ole32, SHELL32, api-ms-win-core-synch-l1-2-0, USER32, USERENV, VERSION, WINMM, WS2_32: Windows' own DLLs
  only, no Qt6Core.dll, zlib1.dll, libstdc++, libgcc_s or libwinpthread. native.sh refuses a DLL that imports one.
- `loadcheck.exe` (built in the same container, `tools/release/windows/loadcheck.c`) LoadLibrary()s each DLL and
  finds its entry symbol under Wine 11 (band_body_init, gag_index_init, mumecore_godot_init): all three load.
- MMapper's core (exp/core-backend) compiled for MinGW unchanged.
- The `.gdextension` files name `res://native/bin/<name>.dll` for windows.x86_64; a checkout has no Windows build.
- Still open (R5b): the Windows export and its packs, and a start on a real Windows machine.

### R5b results (2026-12-01, the Release build session)

`tools/release/build.sh --platform=windows` on fix/launcher-leftovers (0e49b9910) in 320 s: indemma.exe, indemma.pck,
the three DLLs, launcher.exe/.pck/.cfg, override.cfg, 17 packs, 3.9 GB; the manifest signed (openssl verifies it), kind
base, a serial, 19 entries, its engine `engine-windows.x86_64`. Under Wine 11 in a throwaway prefix:
- headless (`--headless --quit-after 900`): exit 0; "packs: release 2026.12.01-1; code, playdata, world; 14 asset packs;
  0 from updates"; the three native libraries loaded (band_body, the native highlights engine, the embedded MMapper
  core); the world built.
- on a virtual screen (xvfb, `--rendering-driver opengl3`, Mesa llvmpipe): the start screen and its shader step (140
  shaders), then with `-- --no-profile` the room Kizdin Crafts drawn whole (figure, carvings, torches, minimap, HUD) at
  19 fps on software graphics. Pictures: ~/mume/storage/tmp/release-win-1201/win-room2.png, win-shot-60.png.
- Still open: a start on a real Windows machine (the user's), D3D12/Vulkan there; the launcher.exe's install and its
  renames on Windows (ADR 0207's own check).

## The user's answers (2026-11-29, through the Coordinator; ADRs 0177-0179)

1. Friends and testers first, by a private link. The licence check and the GPL source offer come before any public
   release.
2. Skip macOS for now: Linux and Windows first, and R6 later.
3. The first-start warnings are fine: no signing.
4. Download size: "We will see how the updates idea works out". No small texture set now; the split keeps room to add
   one later as one more pack.
5. Not asked explicitly. The default holds: a new engine means downloading the game again (the Coordinator told the
   user).

The questions as they were asked:


1. **Who gets this build: friends and testers, or a public download?** A public download needs the licences checked:
   the paid model and animation packs (emaceart, Kevin Iglesias), Meshy and Tripo models, and, because the game links
   MMapper (GPL), a source offer with every download.
2. **macOS: is there a Mac to build and test on?** If not, may the macOS part be built on GitHub's Mac machines (free
   for a public repository, minutes count for a private one)?
3. **Warnings on first start: OK for now?** Without paid signing, Windows shows "unknown publisher" (SmartScreen) and
   macOS asks the player to right-click and choose Open. Removing that costs an Apple developer account (99 USD a year)
   and a Windows code-signing certificate.
4. **Download size.** All models and textures are a few GB (R1 measures it). Is one big first download fine, or should
   a smaller texture set exist for weak machines and slow connections?
5. **Updates into the player's own data folder.** Updated packs live next to the settings, and the install folder is
   never changed. A new engine (a Godot upgrade or a new MMapper core) then means downloading the game again. Fine?
