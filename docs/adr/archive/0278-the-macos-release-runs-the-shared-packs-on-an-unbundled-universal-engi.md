# 0278 — The macOS release runs the shared packs on an unbundled universal engine; the CI Mac signs the launcher app ad hoc
Status: superseded by 0474
Date: 2026-12-06   Decided by: the macOS worker, on the user's task (technical calls left to the worker)
Tags: release, launcher, native, tooling   Tickets: FEAT.426, FEAT.425, FEAT.424

## The user's words
> "Send one agent to work on getting macos release to work"

Earlier (FEAT.426, 2026-12-02): "I'll get someone with mac hardware, no worries. Just thought a quick test if the
launcher starts and applocation starts wouldn't hurt". The Apple Developer Program (99 USD a year) is the user's call and
not bought: ad-hoc signing only.

## Context
ADR 0177 ships one engine per platform and every other pack once. Godot 4.7.2 refuses a universal or arm64 macOS export
without ETC2/ASTC textures (run 47412450396), which would make the macOS packs differ from Linux's and Windows'; a Linux
editor cannot bake Metal shaders (ADR 0269). `codesign` runs only on a Mac, and the release is assembled on the test
machine (Linux). The launcher installs into the folder of its executable, and a signed `.app` must not be written.

## Decision
1. **Packs:** the macOS release ships the same code and data packs as Linux and Windows. `tools/release/build.sh
   --platform=macos` exports the pack with the "Linux release" preset (S3TC/BPTC; Apple GPUs sample BC textures under
   Metal) and merge.py's same-pack check stands.
2. **Shaders:** no Metal bake for now (no `shaders-macos` pack, ADR 0269 decision 4 stays open). On Metal the code
   pack's Vulkan set is unused and Godot compiles at first use, as every platform did before ADR 0269; an Intel Mac on
   Vulkan (MoltenVK) can use it.
3. **Engine `engine-macos.universal`:** unbundled, like Linux: `indemma` (Godot 4.7.2's universal release template as
   shipped in macos.zip; both halves carry the linker's signature), `launcher` (its copy, which loads launcher.pck),
   the three universal dylibs from the ci-native store (ad-hoc signed on the CI Mac), override.cfg, CREDITS.md,
   LICENSE.txt. Nothing in it needs signing on the test machine.
4. **Install root on macOS:** `~/Library/Application Support/indemma-game` (the game's user folder is `.../indemma`;
   APFS is case-insensitive, so not `Indemma`). The launcher platform name on a Mac is `macos.universal`.
5. **What a player downloads:** `indemma-launcher-macos.zip` with `Indemma.app` (the template binary as
   `Contents/MacOS/Indemma`, the launcher's pack as `Contents/Resources/Indemma.pck`, `launcher.cfg`, the credits and
   licence), made and signed ad hoc by the release workflow's `macos-launcher` job, stored on the `ci-native` draft as
   `launcher-macos-<key16>.zip` under a key of its sources (`tools/release/macapp/launcher_app.py`); build.sh fetches it
   into the macOS build folder and publish_base.py attaches it as it is.
6. **The app is a starter:** it copies its `launcher.cfg` into the install root; when the root holds an installed
   launcher it starts that one and quits, so the launcher updates itself as on Linux; the first time it installs the
   release itself and then starts the installed launcher (its restart).
7. **Unsigned for testers:** ad hoc only, no notarization; a tester opens it once through System Settings › Privacy &
   Security › "Open Anyway" (docs: README, docs/manual/releasing.md).

## Why
One set of packs keeps one manifest, one download per pack and merge.py's check (ADR 0177). An unbundled engine in a
folder the launcher owns keeps the launcher's install, switch and Go back the same on every platform and never writes
a signed bundle; files the launcher downloads carry no quarantine flag, so only the app the player downloaded meets
Gatekeeper.

## Consequences
- A macOS release needs the tag's (or the branch's) workflow run: it stores the app under the key build.sh asks for.
- Gatekeeper refuses the app until the tester allows it; notarization waits for the user's Apple account.
- Real Macs still have to show: rendering under Metal (Apple Silicon) and MoltenVK (Intel), the BC textures, the
  window and keyboard (FIX.912), first-start shader compile time.
- Refines ADR 0207 (the install root on macOS) and ADR 0269 (no Metal bake yet).

## Sources
FEAT.426, FEAT.425, FEAT.424; tools/release/build.sh, tools/release/macapp/, .github/workflows/release.yml; the release
workflow runs named in FEAT.426.
