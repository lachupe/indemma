# 0273 — A release bakes into its own folder; NEEDS BAKE has one answer, and a Godot-code change always bakes
Status: superseded by 0517
Date: 2026-12-06   Decided by: the user (via the coordinator), on Fable's design
Tags: bake, landing, process   Tickets: FEAT.517

## The user's words
> We have code in bake folder and shared folder. Any change to THIS code shall bake.

> a small map edit costs a small bake

> Steps start clean from clean inputs

> it is NOT HAPPENING IN TWO PLACES

> One at the end

## Context
Two change detectors decided one bake: bake/stale.py's manifest plan (with release keep folders, `--from-stage` restarts and the
Godot probe) and the piece store. A failed stage 2 left a half-written `data/world` (front_stairs.json without its twin), because the
bake wrote into the checkout while it ran. Fable's design: storage/bake-model/switch/FABLE-BAKE-FLOOR-DESIGN.md, slice A1a.

## Decision
- `bake/release.sh` bakes every step into one scratch folder; the verified release folder is placed into `data/world` (or `--out`)
  by `bake/place.py`, `manifest.json` and `verified.json` last. Nothing under `data/world` is written while the bake runs.
- Every step runs in every release and replays from the piece store what its inputs did not move. No keep folders, no `--from=N`,
  no `--keep/--full/--probe`, no stage plan.
- NEEDS BAKE is `bake/needs.py` alone: the bake's manifest against the tree, as the steps a change wakes and why.
- A change in the Godot steps' reach needs a bake; the probe is deleted.
- One warm trial bake at the end of the bake-floor work is its only bake proof.

## Why
The user's words above: one detector, clean inputs, the cost of a bake in the store's replay rather than in a second planner.

## Consequences
Deleted: bake/stale.py, bake/stage_bisect.py, bake/snapshot_retention.py, tools/bake_from.py and the topic mode (`--bake-from`),
the release keeps (`<storage>/release-keep/`), the probe in land.sh, quick_gate.sh and gate_auto.py, publish_pending's in-place verify.
Stage 2 still starts from stage 1's snapshot inside one release until the stage hand-over in one process (A1b).
Open: the desolation record both stages read is still the last release's (`--desolation-of data/world`).

## Sources
storage/bake-model/switch/FABLE-BAKE-FLOOR-DESIGN.md (A1a, section 5 decision 1); storage/bake-model/switch/FLOOR-A.md.

## Confirmed 2026-12-17

Asked whether a branch that changes bake code but proves its bake output unchanged may land without a bake
(`tools/land.sh --defer-bake`; advice storage/advice-2026-12-17/landing-and-spool-race.md, change 3), the user:

> No, might be expensive. Better hand over and build a bake batch

Bake-input changes keep riding a bake package; `--defer-bake` is not a hand-over path.
