---
status: current
checked: 2027-01-02
---
# Releasing Indemma: base releases, updates, bug fixes, rollback

How a change on `main` reaches players, written so that someone new can run it. Decisions behind it: ADR 0193 (one
base + one delta), ADR 0572 (both on GitHub), ADR 0207 (signed manifests), ADR 0217 (the `release` branch and `v*` tags), FEAT.424/425/426.
Procedure with checks: skill `indemma-release`. Commands below exist on `main` once FEAT.424 and FEAT.425 have landed.

## The model in one picture

```mermaid
flowchart LR
  main[main: every landing] -->|promote.py: a tested commit| rel[release branch + tag vX.Y.Z]
  rel -->|tag push| ci[GitHub Actions: native libraries into the store]
  rel -->|desktop, test machine| build[build.sh: one export, packs once, an engine per platform, sign]
  build -->|vX.0.0: publish_base.py| gh[GitHub Releases: the BASE, every pack]
  build -->|vX.Y.Z: delta.py + publish.py| d[GitHub pre-release delta: the ONE delta]
  gh -->|releases/latest/download| launcher[player's launcher]
  d -->|releases/download/delta| launcher
```

- **Base** (a "major" release): every pack, on the game repository's GitHub Releases. Free, unlimited, slow to change.
- **Delta** (a "minor" update or a bug fix): only what changed since the base, as the assets of the one pre-release
  tagged `delta` on the same repository (ADR 0572). Always against the base, never a chain (the user, 2026-11-30: "only
  one set of deltas vs base image. No chains. Old gone, new uploaded.").
- **Per platform** (ADR 0537, the user, 2026-12-23: "We need to be able to deploy separately"): each platform reads its
  own delta manifest, `manifest-<platform>.json` (`linux.x86_64`, `windows.x86_64`, `macos.universal`), so a delta can
  go to some platforms while the others stay on their release and keep working. The base is never split: GitHub's
  "latest" is one base for every platform.
- **Versions**: `vMAJOR.MINOR.PATCH`. A new MAJOR is a new base (`v2.0.0`); MINOR is an update, PATCH a bug fix, both
  deltas over the base of their MAJOR (`v1.3.0`, `v1.3.1`).
  Before 1.0 a release that adds a platform is a new base under its own version (ADR 0283: v0.1.0 brought macOS).

## Where the launcher finds the files

The manifests do not hold addresses. They name files, versions, sizes, sums and chunks, signed. The addresses are in
`launcher.cfg` beside the launcher, written by `build.sh` from its two settings:

```
[source]
base="https://github.com/lachupe/indemma/releases/latest/download"
delta="https://github.com/lachupe/indemma/releases/download/delta"
```

So: publishing a new GitHub release (not a draft) moves every launcher to it as the base; replacing the assets of the
`delta` release moves every launcher to it. Changing an address means shipping a launcher with a new `launcher.cfg` (the launcher is an
entry of the manifest and updates itself), and keeping the old address alive until players have it.

A private test release (nothing public) can be served from the test machine with any web server: a launcher.cfg
naming `http://<a private-network address>/...` (10/8, 172.16/12, 192.168/16, or 127.0.0.1) is accepted only when the
launcher starts with `INDEMMA_LAUNCHER_TEST_HTTP=1`; the manifests are still signed and checked.

What protects players: every manifest is signed (`manifest.json.sig`, the key in `keep/release-signing/`, never in a
repository); each carries a `serial` that only grows, and a launcher never installs a serial below the highest it ever
took (rollback protection); a delta made for another base is ignored; a file whose sum does not match is refused.

## Who triggers what

| Step | Who | Where | Command |
|---|---|---|---|
| a fix or feature lands on `main` | the coordinator | test machine | `tools/land_package.sh` (as today) |
| choose the commit and version | the release owner | any | map-tier result of the commit: `tools/gate_results.py` |
| move `release`, tag `vX.Y.Z` | the integrator | test machine | `python3 tools/release/promote.py SHA vX.Y.Z [--allow-reds=..] --apply` |
| native libraries into the store | GitHub Actions | GitHub | starts by itself on the tag (`.github/workflows/release.yml`) |
| build the release, signed | the release owner | test machine | `tools/release/build.sh OUT [--platforms=linux,windows,macos] [--previous=BASE] [--release=X.Y.Z]` |
| base: attach to the draft | the release owner | test machine | `python3 tools/release/publish_base.py --manifest .. --dir OUT/linux --dir OUT/windows --dir OUT/macos --tag vX.0.0 [--apply]` |
| base: make it public | **the user** | GitHub | publish the draft (it becomes "latest") |
| delta: make it | the release owner | test machine | `python3 tools/release/delta.py --base BASE/packs/manifest.json --new NEW/packs/manifest.json --chunks NEW/chunks --out DELTA` |
| delta: upload | the release owner, **after the user's go** | test machine | `python3 tools/release/publish.py DELTA [--apply]` (`gh` of the test machine) |

**Same bytes from build to build** (FIX.802): an unchanged file must come out byte-identical, or every update fetches
it again. `native.sh` links and strips without a build time (and refuses a DLL that carries one); the export is
deterministic for one import cache; Godot draws new random node ids each time it imports a model, so the packer judges
a pack by its content without them and, with `--previous`, ships the previous build's file for a pack whose content
did not change. After a change to the release tools, a builder image or Godot, build one platform twice at one commit
(the second with `--previous=` the first) and run `python3 tools/release/same_build.py A B`: it names every entry
(and every file inside a pack) whose bytes differ, exit 1. A deliberate change to `write_pck`'s layout must bump the
packs' `format`, or the next build runs once without `--previous` (else an old file of the same content is shipped).

Every publishing tool is a dry run without `--apply`. Keep each release's build folders (they are the `--previous` of
the next build): `<storage>/releases/<version>`.

**One build for every platform** (the user, 2026-12-06: "Platform specifuc should be just binaries"): build.sh exports
the project once ("Linux release" preset, `--export-pack`) and the launcher once, and packer.py splits that export
into the packs once. Each platform adds only its engine (`engine-<platform>`: Godot's release template, its copy as the
launcher, the native libraries from the store, override.cfg, CREDITS.md, LICENSE.txt), all flat in one folder beside
the packs, as the files lie flat on GitHub Releases; the macOS folder also holds `indemma-launcher-macos.zip`. One
manifest (kind base, platform "") holds every platform's engine and each pack once; compress.py and sign.py run once.
The folder is the next build's `--previous` and publish_base.py's one `--dir`. Before 2026-12-06 each platform was a
build of its own and merge.py joined them (v0.1.0 was made so; its folder was rearranged into this layout).

## CI: the release workflow and the native store

`.github/workflows/release.yml` runs on a `v*` tag and by hand (`gh workflow run release.yml --ref BRANCH
[-f libs_ref=REF]`: a dry run, no release). Per platform (linux, windows) on a GitHub-hosted Ubuntu runner (macOS: below):

1. **Key**: the builder image's registry digest (`ghcr.io/lachupe/indemma-builder:<platform>-qt6.12.0`, read without
   pulling), indemma-libs' commit (`main` unless `libs_ref`) and the bytes of the tracked native sources and release
   build files (`tools/release/native_store.py key`).
2. **Store**: if the draft `ci-native` holds `native-<platform>-<key16>.tar.gz`, it is fetched and its sums and key
   checked; nothing is pulled or built (2026-12-04: a run that builds takes about 6 minutes, a hit 37 seconds).
3. **Build** on a miss: pull the builder, `tools/release/native.sh --no-fetch` (Windows: with wine, so `loadcheck.exe`
   loads each DLL), then the checks (`native_store.py check`: x86_64 ELF/PE, the entry symbols the `.gdextension` files
   load, a DLL's COFF stamp 0, no Qt/libstdc++/MinGW runtime imported).
4. **Results**: the workflow artifact `native-<platform>` (30 days: the libraries, SHA256SUMS, key.json, the build
   logs, the tarball); the `store` job adds a missing tarball to `ci-native` (the newest 20 per platform kept). Nothing
   is attached to the tag's release (the libraries ship inside the engine's chunks; the user, 2026-12-05: "Why are
   there .so files in release area?"); `publish_base.py` makes the draft (it uploads into one that is there).

Why a draft release for the store: CI, the tag run and the test machine all read it with the tokens they already have
(`GITHUB_TOKEN` with `contents: write` reads drafts; `gh` on the test machine), a draft has no tag and never shows as a
release to players or the launcher, and assets need no extra tool (an OCI artifact in the registry would need `oras`
on both sides and the package-access grant below). `actions/cache` is not used for the libraries: its entries are
scoped to a branch (a tag run cannot read a branch's) and nothing outside Actions can read them; the build itself is a
few minutes in a fresh container by design (FIX.802: the same bytes from build to build), so there is no build tree
worth caching — the expensive part, Qt Core, is in the builder image.

`tools/release/native.sh` (and so `build.sh`) asks the store first: a checkout whose key is stored (committed native
sources, indemma-libs clean at the same commit, the builder pulled from the registry) gets CI's libraries, checked, and
builds nothing; else it builds as before (`--no-fetch` forces the build). CI's libraries and the test machine's are the
same bytes for one key (checked 2026-12-04). The builders live in ONE private package, `indemma-builder`, connected to
the game repository, which has Actions read access (package settings, "Manage Actions access"; there is no API for it:
a new builder package needs that click again).
`tools/release/push_builders.sh --apply` pushes a rebuilt image into it.

### macOS (FEAT.426)

The `native-macos` job runs on GitHub's Apple Silicon runner `macos-15` (macos-14 is retired) with Xcode pinned in
`native_store.py` (XCODE, with QT and MACOS_MIN, the deployment target mumecore sets). A Mac has no container, so the
**macOS builder** is a folder made by `tools/release/macos/builder.sh`: Qt 6 Core built from source, static, ONE universal
build (`CMAKE_OSX_ARCHITECTURES=arm64;x86_64`), Core alone (no GUI, network, SQL, XML, test, concurrent), prefix
`/opt/qt` as on Linux; with godot-cpp, glm and immer. Its key (`native_store.py qt-key`): Qt's version, the Xcode pin, the
deployment target and builder.sh's bytes. A run takes it from `actions/cache` (this branch), else from the store
(`qt-macos-<key16>.tar.gz` on `ci-native`, newest 3 kept: tag runs and other branches), else builds it and stores it
at once (`qt-store`). The libraries' key uses the builder key where Linux and Windows use the image digest; every part
of it is in the repository, so the test machine can key and fetch the macOS libraries on Linux.

`native.sh --platform=macos` (on a Mac; elsewhere only the store's copy) builds `libband_body.dylib` and
`libmumecore_godot.dylib`, each one universal file, stripped and ad-hoc signed, with
`-ffile-prefix-map` (no build folder in the bytes), SOURCE_DATE_EPOCH, QT_RCC_SOURCE_DATE_OVERRIDE and ZERO_AR_DATE
(FIX.802). Apple's linker has no `--exclude-libs`, so each CMakeLists exports the entry symbol alone
(`-exported_symbol`): no Qt or godot-cpp symbol meets Godot's. `native_store.py check --platform=macos` reads Mach-O
in Python: both halves, only `/usr/lib` and `/System/Library` loaded, no rpath, the entry symbol alone exported, signed,
no build folder. CI then loads them in the official Godot 4.7.2 macOS editor, headless, natively and under Rosetta 2
(`tools/release/macos/loadcheck.sh`). `gh workflow run release.yml --ref BRANCH -f rebuild=true` builds even when the
store holds the libraries and compares the bytes.

### The macOS release (ADR 0278)

The packs are the same bytes on every platform, from the one "Linux release" export (Godot refuses a universal macOS
export without ETC2/ASTC, and a Linux editor bakes no Metal). The macOS engine `engine-macos.universal` is unbundled,
like Linux's: `indemma` (Godot 4.7.2's universal release template
from `macos.zip`, both halves signed by Apple's linker), `launcher` (its copy), the three universal dylibs from the
store, override.cfg, CREDITS.md and LICENSE.txt; beside it `indemma-launcher-macos.zip`, the app a player downloads.

The app (`Indemma.app`: the template binary, the launcher's pack as `Contents/Resources/Indemma.pck`, launcher.cfg,
credits, licence) can only be signed on a Mac: the workflow's `macos-launcher` job exports the launcher's pack, makes
the app, signs it ad hoc (`codesign --sign -`), starts it headless natively and under Rosetta 2 and stores it on
`ci-native` as `launcher-macos-<key16>.zip` (`tools/release/macapp/launcher_app.py`; the key covers the launcher
preset's files, project.godot, export_presets.cfg, data/services.json, the credits' sources and the tool). build.sh
fetches it by key; with no stored app for the checkout's key it stops: run the workflow on that commit
(`gh workflow run release.yml --ref BRANCH`; a `v*` tag runs it anyway).

On a Mac the launcher installs into `~/Library/Application Support/indemma-game` (never into the signed app); the app
copies its launcher.cfg there and, once an installed launcher is there, starts it and quits, so the launcher updates
itself as on Linux.

`gh workflow run release.yml --ref BRANCH -f macos_check=true` proves the chain on the runner
(`tools/release/macapp/release_check.sh`): the CC0 part of the store (`app_data.py`), a headless export of the packs and
the launcher, a test signing key (`sign.py keygen` on the runner, its public half added to the runner's launcher), a
macOS release through build.sh (`--platforms=macos`) and publish_base.py's staging, served on 127.0.0.1; then the app
installs it, starts the installed launcher, a second start fetches nothing, a second release that changes one pack
fetches that pack alone, and the installed game loads its map headless, natively and under Rosetta 2.
`-f macos_app=true` also exports the whole game as one test `Indemma.app` (ETC2/ASTC, the dylibs in
Contents/Frameworks) and starts it headless.

Testers open the unsigned app once through System Settings › Privacy & Security › "Open Anyway" ([Installing.md](../../Installing.md#macos)).

## A pack's unpacking instructions

ADR 0221: a delta carries, for each pack that changed since the base, what rebuilds the new pack from an installed older
one. `tools/release/patch.py` makes them (`make BASE.pck NEW.pck OUT.patch`) and is the reference for reading them
(`apply INSTALLED.pck IN.patch OUT.pck --sha256 SUM`); delta.py calls it for every changed pack.

**In the manifest**: the pack's entry keeps its fields (`file`, `bytes`, `sha256`: the whole new pack; `chunks`: its
whole-file download) and gains `patch`, an object of the same shape as a file:

```
"patch": {"file": "world.pck.patch", "bytes": B, "sha256": S,
          "chunks": [{"file", "bytes", "sha256", "raw_bytes"}, ...]}
```

`bytes` and `sha256` are the instructions file's, unpacked; the chunks are fetched, checked and joined as a pack's are.
An entry without `patch` is fetched whole: an engine, a pack the base lacks, or one whose instructions would not be a
smaller download. No base sum is named: entries are matched by content, so any installed pack will do that holds them.

**The file**: every number is little-endian and unsigned, nothing is aligned.

| At | Size | What |
|---|---|---|
| 0 | 4 | the letters `IPAT` |
| 4 | u32 | version, 1; refuse any other |
| 8 | u64 | P, the new pack's size |
| 16 | u64 | H, the head's size |
| 24 | u64 | D, the directory's size |
| 32 | H | the head: the new pack's first H bytes, its header included |
| 32+H | D | the directory: the new pack's last D bytes |
| 32+H+D | 8 x N | a u64 per directory entry, in the directory's order: where its bytes start in this file, 0 when they come from the installed pack |
| then | | the travelling entries' bytes, end to end, in the order they have in the new pack |

The head starts with Godot's pack header: u32 magic `GDPC` (0x43504447), u32 format (3 or 4), u32 major, minor, patch, u32 flags, u64
file base, u64 directory offset (P - D). The directory, here and in an installed pack, is a u32 count N and then per
entry: u32 name length, that many bytes of UTF-8 name padded with zero bytes (an optional `res://` in front is not part
of the name), u64 offset, u64 size, 16 bytes md5, u32 flags (0). An entry's place in its pack is its offset, plus the
file base when the header's flags hold 2.

**Rebuilding**, always into a new file, never in place:
1. Read the installed pack's directory; index its entries by (name, size, md5).
2. Every entry with a size above 0 and a 0 in the table must be in that index. If one is not, fetch the whole pack.
3. Write the head. Then take the entries with a size above 0 by rising offset in the new pack (the directory of a pack
   Godot wrote is in another order): write zero bytes up to the entry's place, then its bytes, from the instructions or
   from the installed pack.
4. Write zero bytes up to P - D, then the directory. The file now has P bytes.
5. Its sha256 must be the manifest entry's `sha256`. If it is not (damaged bytes in the installed pack), fetch the whole
   pack. The entries' md5 are only compared, never computed.

A player on the base can always rebuild; one on an earlier delta can unless an entry went back to the base's bytes after
that delta had changed or dropped it (the instructions count on the base holding it): step 2 then fetches the whole pack.

**The launcher** (`src/runtime/launcher/launcher_rebuild.gd` reads the packs, `launcher_installer.gd` decides) plans the
instructions for every pack that carries them and has a file installed. It reads the installed pack's directory before it
downloads anything, and every entry's place before it writes anything. A pack that cannot be rebuilt (step 2, step 5, an
installed file that is no Godot pack, another version of the instructions) is said in the log and fetched whole from
`chunks`; the whole download's `.part` in `.update/` marks that choice, so a later run goes on with it and says so. The
new pack is written to `.update/<file>.<sha12>.rebuilt`; one left by a killed run is deleted and written again, the
instructions kept. The log says `rebuilt` for such a pack and `fetched` for a whole one.
A disk that fills while it is written, seen by a failed write or a file shorter than P, refuses the update and keeps the
instructions. Instructions that cannot be had (missing on the server, a wrong chunk sum) refuse it like any other file;
they do not turn to the whole pack.

## What one launcher run does

ADR 0468 holds the rules (folders, signatures, an unreachable server, the switch, Go back); `launcher_installer.gd` runs
them in this order: take `.update/lock`, finish a switch broken half way, read and verify the manifests, plan, adopt the
files already in place (size and sha256 match), fetch the rest, switch.

- A file goes to `.update/<file>.<sha12>.part`, named by its sum, so a part of another release is never resumed; parts
  and staged files no plan names are deleted at the start. A short part stays for the next run; a longer one, or a whole
  one with the wrong sum, is deleted. A checked file is renamed to `.update/<file>.<sha12>`. Nothing is switched unless
  every file arrived.
- A file with chunks is fetched chunk by chunk, each to its own part named by the chunk's sum, checked, unpacked and
  added to the file's `.part`. A broken run resumes at the first chunk that part does not hold whole.
- Free space is counted before anything is downloaded: a plain file needs twice what is still to come; a chunked one the
  chunks still to come plus the unpacked bytes still to write; a pack rebuilt from instructions the instructions' room
  plus the whole new pack. It is counted again when a rebuild turns to the whole pack.

## The release notes ("What's new")

Every named release has a text for players, one markdown file named by its version in `data/release-notes/` (ADR 0296, FEAT.558), shown by the launcher while
it offers, downloads and has installed the release. It rides in the signed manifest (`notes`; a delta carries the new
release's), so it is built in, never a separate download.

1. `python3 tools/release/notes.py draft X.Y.Z [--since vA.B.C]` writes the skeleton: the CHANGELOG lines and the tickets
   closed since the last tag, as comments, with the three sections to fill.
2. A person rewrites it once, in plain words for players of any background: the main changes (a short list ending in
   "and some small changes and bug fixes"), In more detail (a paragraph per topic, then everything that was fixed), Thank
   you (the map edits and reports closed, the people who reported them, the main contributors). Ticket numbers stay in
   `<!-- comments -->`, which are cut. A reporter is named only through the ticket's `credit_name` (the player's own
   choice, FEAT.559), else "a player"; never a character name or install id.
3. Delete the `<!-- DRAFT -->` line. `python3 tools/release/notes.py check X.Y.Z` must pass: `build.sh --release=X.Y.Z`
   (so `update.sh`) runs it first and stops on a missing file, the marker, a TODO, a missing section or a ticket number.

## The six cases

### 1. First release (v1.0.0, a base)
1. Pick a `main` commit with a recorded map-tier result; name its reds or fix them.
2. `promote.py SHA v1.0.0 --apply`: `release` and the tag go up together; CI builds (or finds) the native libraries in
   the store, which build.sh then fetches.
3. `build.sh <storage>/releases/v1.0.0 --release=1.0.0` (every platform; no `--previous`).
4. `publish_base.py --manifest OUT/packs/manifest.json --dir OUT --tag v1.0.0 --apply`: chunks, manifest, signature, SHA256SUMS and the two launcher downloads
   (`indemma-launcher-linux.tar.gz`, `indemma-launcher-windows.zip`, `indemma-launcher-macos.zip`: what a player
   fetches) on the draft.
5. Check: install from the draft's files into an empty folder (launcher, local folder source), start the game.
6. The user publishes the draft. Players' launchers now install v1.0.0.

### 2. Update (v1.1.0, a delta)
1. Promote a newer `main` commit: `promote.py SHA v1.1.0 --apply`.
2. `build.sh <storage>/releases/v1.1.0 --previous=<storage>/releases/v1.0.0 --release=1.1.0`: unchanged packs and
   engines keep the base's versions and bytes.
3. `delta.py --base v1.0.0's packs/manifest.json --new v1.1.0's`: the changed files, and for each changed pack its
   unpacking instructions (below), with a signed delta manifest. Both build folders must stand whole: the instructions
   are made from the packs beside the manifests. It refuses a build not made against this base or a dropped pack, and
   prints what a launcher that rebuilds packs downloads and what an older one does.
4. `publish.py DELTA --apply`: the `delta` pre-release made when there is none; chunks first (an upload that broke goes
   on where it stopped), then each signature and manifest (uploaded under `.next` names, then renamed), then the old
   delta's chunks deleted; read back. When it stops half way, run it again with the SAME delta folder before anything
   else: until then a platform may have no manifest or no signature.
5. Every launcher sees the new delta at its next start and fetches only what it lacks.

### A release for some platforms (ADR 0537)
When one platform cannot be built (a CI runner missing, a broken engine), the others go out alone:
`delta.py ... --platforms=linux,windows` (or `update.sh vX.Y.Z --base=.. --platforms=linux,windows`). The delta folder
then holds `manifest-linux.x86_64.json` and `manifest-windows.x86_64.json` only; `publish.py` leaves every other
platform's manifest, and the chunks it names, as they are.

### The switch from R2 to GitHub (once, ADR 0572)
The next release is a base for every platform (case 6), not a delta: launchers from before it read their delta on the
releases Worker, ignore it because it is for the old base, and install the new base with a launcher that reads the
`delta` release. A player whose launcher cannot reach Cloudflare downloads the new launcher from the release once; the
release notes say so. They also say not to use "Go back" on that base: the restored launcher would stay on the old
release until a newer base. The releases Worker and the R2 bucket stay until the user says to take them down, and the
address keeps answering (a 404 is enough): old launchers stop updating when it cannot be read.

Steps 2-3 in one command, ending in the upload's dry run: `tools/release/update.sh vX.Y.Z --base=vA.B.C
[--from=<checkout at the tag>] [--platforms=..]`. It builds into `<storage>/releases/vX.Y.Z` against
`<storage>/releases/vA.B.C` under the release name `X.Y.Z` (a signed build there already is kept), makes the delta (for
`--platforms`) and runs `publish.py` without `--apply`. The upload stays a separate step after the user's go.

**Quick fix after a GitHub base** (ADR 0572), for example 0.5.1 over 0.5.0, on the test machine after the fix landed:
`promote.py SHA v0.5.1 [--untested] --apply`, `tools/release/update.sh v0.5.1 --base=v0.5.0 [--platforms=..]` (builds,
makes the delta, dry run), and after the user's go `python3 tools/release/publish.py <storage>/releases/v0.5.1/delta
--apply`. A bad update is mended by publishing a newer one; a launcher never goes back to a lower serial by itself.

**If a base went out before ADR 0572's change** its launchers read their delta on R2, and switching does not need
another base: the launcher updates itself from a delta. Publish one delta that carries the new launcher to GitHub with
today's `publish.py`, then the same folder to R2 with the `publish.py` of a checkout from before ADR 0572. Not tried
yet: prove it on one install first.

**Quick-fix release** (the user, 2026-12-06: "Build tools for quick fixes release. Do a release without the test."):
`promote.py SHA vX.Y.Z --untested --apply` promotes a main commit without a map-tier result; every other rule holds,
and the tag's message says the map tier was not run. Run the map tier on that commit afterwards
(`tools/quick_gate.sh --record-main` at it) and fix forward in the next update.

### 3. Another update (v1.2.0)
The same as 2, still against v1.0.0 (cumulative). It replaces v1.1.0's delta. A player on v1.0.0 or v1.1.0 gets
v1.2.0 directly. When what a rebuilding launcher downloads passes half of the base (delta.py says so): next MAJOR.

### 4. Bug fix (v1.2.1)
The fix lands on `main` like any change, then the same as 2 with a PATCH version. `release` only moves forward from
`main`: whatever else landed on `main` since v1.2.0 ships too. (A fix branch off the tag is not built yet: see
"Gaps".)

### 5. Rollback (a bad v1.2.1)
- **One player**: the launcher's "Go back" returns to what was installed before (`.previous/`).
- **Everyone**: a launcher never goes back to a lower serial, so taking the delta down does not roll anyone back
  (players keep what they have). Instead publish the good content again as a NEW release: rebuild the last good
  commit (`promote.py` refuses an older commit on `release`: see "Gaps"), version v1.2.2, new serial, same base;
  `delta.py` + `publish.py`. Launchers take it as an update.
- **A bad base**: publish a fixed base as the next MAJOR, or a delta over the bad base that repairs it.

### Re-living a fresh start (testing a new release)
The launcher's "Reset to a fresh start…" (FEAT.510) deletes everything a first start depends on and lists it first:
the user folder's contents (settings, theme, wizard state, profiles, layouts, keys, connection, caches, logs; `indemma`
under the system's data folder, shared by the launcher and the release's game), the folder's pre-rename copy
(`mume3d`), and the launcher's `launcher-settings.cfg`. The downloaded game stays unless "Also delete the downloaded
game (re-download everything)" is ticked: then the release's packs, its installed manifest, `.previous/` and
`.update/` go too, and the next check downloads the release again (the launcher's own program files stay). Scripted:
`./launcher.sh --wipe-settings` (or `--wipe-game` for the game too) wipes without asking, prints each path, then the
launcher goes on as usual. A running game refuses the wipe.

### 6. Major release (v2.0.0, a new base)
1. Promote, build WITHOUT `--previous` (or with it: unchanged packs keep their versions, which only helps players).
2. `publish_base.py --tag v2.0.0 --apply`; the user publishes the draft: it becomes "latest".
3. Launchers fetch the v2.0.0 base; the old v1.x delta names the old base, so it is ignored.
4. Take the old delta down (`publish.py` of v2.0.0's first delta replaces it; or leave it until then).
5. From now on deltas are built against v2.0.0.

## Gaps (to build; each a ticket)
- **One command for a base**: `tools/release/update.sh` covers an update; a base release still runs its steps one by one.
- **Rollback to an older commit**: `promote.py` only moves `release` forward; a re-release of an old commit under a new
  version needs a `--rerelease` path (the tag on the old commit's tree, a new serial).
- **Bug fix without what else is on `main`**: a fix branch off a tag is not supported; decide whether it is needed.
- **indemma-libs is not pinned**: CI builds the core from indemma-libs `main` (or `libs_ref`), the test machine from
  its checkout; a release should name its libs commit (a pin file the landing moves) so a tag rebuilds the same core.
- **macOS**: signing beyond ad hoc (notarization needs an Apple Developer Program membership, the user's call); a
  Metal shader bake (`shaders-macos`, ADR 0269/0278); a run on a real Mac.
- **Licences before a public release**: `python3 tools/assets.py release` must show no "no provenance row" and no
  UNRECORDED licence (2026-12-04: the user's own models recorded, the treant and town/hi3d out). Every build ships
  CREDITS.md (tools/release/credits.py: attributions, the source offer, Godot's notice) and LICENSE.txt.

## Handing this job to someone
They need: commit access to `lachupe/indemma` and `indemma-libs`; `gh auth login` with `write:packages`; the signing key file from the user's password storage
copied to `keep/release-signing/manifest-key.pem` (never into a repository); this page and skill `indemma-release`.
