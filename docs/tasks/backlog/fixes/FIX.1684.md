---
id: "FIX.1684"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "After Loading, drawing a cave or a mural on rock reads no picture from disk"}
topic_plan: "self"
fast_check: "kit_load_smoke"
deep_check: "the next laptop session: no mural in models_late, no disk wait in the first cave frame"
implementers: ["Performance", "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40"]
landed: "c6b529dd6b9f 2026-12-25"
landed_work: "c6b529dd6b9f"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1684 — Mural rock pictures are read after the Loading step: missing from the preload list
## Goal and scope

Request: the laptop's start logs of 2026-12-24 and 12-25 (models_late: murals read after Play opened); widened by Performance on 2026-12-25 to the cave stone and rock pictures, the same gap, after the user reported stutter in a cave.
Outcome: Loading reads every picture the caves, rocks and murals on rock use, and keeps it. Not here: other disk waits in play (kit.poll, fill.warm, after.other), the game in swap.
Depends on: none
Constraints: ADR 0469 rules 1 to 3 (everything the world uses is in before Play and kept).

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `ModelPreload.listed()` holds every picture of `CaveShellDraw.pictures()`, `RockMass.pictures()` and `CaveWallArt.pictures()`.
- In the next laptop session no mural is named in `models_late`, and the first cave frame waits on no disk read of these pictures.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

- Logs: `<storage>/perf/bree-1225/`. Frame 3924 of the 01:38 start (12-25 01:43:33): 1,408 ms, cave_shell 1,135 ms, 1,124 ms of disk wait on the main thread. `CaveShellDraw.stone_arrays()` reads two files of 22 MB with `load()` there and no list named them: the likely cause, by reading, not proven by the log.

## Handoff / resume

Updated: 2026-12-25, local time
Commit: 1c505d1265e4ccbddbfb53454051e2a0030fcdfe (fix/pictures-before-play-1225)
Implemented: the owners of the cave, rock and mural pictures name them; `StartupWatch.played_files()` lists them for Loading.
Validation: kit_load_smoke, tile_store_smoke, architecture_smoke 3 of 3; quick_gate --landing passed (rented machine), both on this SHA.
Next action: land, then read the next laptop session's logs.
Blockers / unverified: that this read was the freeze. Cost, by the reviewer's reading: about 200 MB more held for the session, 144 MB of it the 63 lossless murals.

## Independent review 2026-12-25 · 1c505d1265 · fresh Sonnet reviewer

Verdict LAND, no must-fix; by reading, notes in `<storage>/perf/bree-1225/review-1684.md`. Follow-ups, pictures no list names that are first read in play: way_material.gd:75 (scree), world_terrain.gd:278 (LandTable.GROUND_MAPS), room_ceiling.gd:955, room_trees.gd:66-67, cave_formations.gd:199, town_kit.gd:178. The murals are read on the Compatibility renderer too, which never draws them on rock.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
