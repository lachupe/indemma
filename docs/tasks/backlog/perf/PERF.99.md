---
id: "PERF.99"
kind: "perf"
status: "in_progress"
priority: "P1"
area: "perf"
renamed_from: []
owner: "mapper drawing session"
---

# PERF.99 — Long frames on a play walk: side_draw.index 474 ms + shell 235 ms in one frame; room.attach 306 ms
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Seen 2026-12-12 (the user, playing main ca67ec5aba)

    Long frame 135: 1018 ms (work 1004 ms): side_draw.index 474 ms, side_draw.shell 235 ms, surround 87 ms, place_cover 40 ms, minimap 32 ms, place_particles 24 ms; memory +71 MB; main thread ran 920 ms, blocked 96 ms, longest on lock_mm_and_find_vma 72 ms
    Long frame 145: 513 ms (work 504 ms): room.attach 306 ms, side_draw.kits 86 ms, room.ground 76 ms, render.shader_warmup 18 ms; nodes +100; blocked 109 ms on futex_do_wait 92 ms
    LandBake: the shader variants compiled in 4749 ms

room.attach overlaps PERF.36 (stand-in renew); side_draw.index/shell are new here.

## Slice 1 (2026-12-12): map-wide work moved off the first play frame

Measured on the test machine (headless probe, real map, 712,924 side records): side_draw.index built the room -> tiles
index of the whole side table on the main thread the first frame SideDraw saw the table, 322 ms there (474 ms in the
user's frame). Cave formation shapes (17 kinds, kit model reads) were made the first frame the shell drew, 77-228 ms.
Both now come from their owner while the map loads, on the loader thread: SidePieces.index_rooms() at read
(tiles_of_room()), CaveFormations.shapes_of(store), memoised on the cave shell store and warmed in the edges stage.
SideDraw keeps no index of its own. Not measured: the rest of side_draw.shell (shell cells, first shell tiles);
side_draw.kits 86 ms; room.attach stays with PERF.36.
