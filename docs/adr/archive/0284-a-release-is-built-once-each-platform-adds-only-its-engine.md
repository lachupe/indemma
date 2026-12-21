# 0284 — A release is built once; each platform adds only its engine
Status: superseded by 0474
Date: 2026-12-06   Decided by: the user (via the coordinator)
Tags: release, tooling   Tickets: none

## The user's words
> But why each platform holds full files? Platform specifuc should be just binaries

> Check uf github really only had a files once. And fix release building

## Context
tools/release/build.sh ran once per platform: each run exported the whole project, split it into packs, compressed and
signed them in its own folder, and merge.py checked the platforms' packs were the same bytes. On v0.1.0 that cost 6.5 GB
of disk and a full export per extra platform, and Godot's fresh node ids per export made the launcher pack differ
between Linux and Windows (merge.py refused it). GitHub held every file once already (the merged manifest names each
chunk once).

## Decision
One build.sh run makes the release for every platform: the project and the launcher are exported once ("Linux
release" preset, as the macOS release already did, ADR 0278), packer.py splits the export into the packs once and
writes one manifest (kind base, platform "") with an `engine-<platform>` entry per platform; each engine is Godot's
release template, its launcher copy, the native libraries from the store, override.cfg, CREDITS.md and LICENSE.txt,
flat in the one folder beside the packs. compress.py and sign.py run once. merge.py is deleted.

## Why
Only the engine differs between platforms; one set of packs cannot come out different, and a platform costs only its
engine.

## Consequences
The build folder `<storage>/releases/<version>` is the next build's `--previous` and publish_base.py's one `--dir`;
v0.1.0's per-platform folders were rearranged into it (the same 66 assets). An unchanged engine keeps its version.
The engine stopped shipping the export's backup copy of project.godot. Refines ADR 0278 (macOS's packs from the
Linux preset now hold for every platform).

## Sources
tools/release/build.sh, tools/release/packer.py, tools/release/update.sh, docs/manual/releasing.md; the coordinator's
notes, 2026-12-06.
