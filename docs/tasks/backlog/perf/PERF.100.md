---
id: "PERF.100"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.100 — The fill paces itself to the machine: rooms take 10-25 s to draw at 200 fps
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

## Seen 2026-12-12 (the user, playing on the edit machine's Windows, RTX 5060 Ti; logs in `<storage>/perf/windows-1212/`)

    Building The Dwarven Halls of the Blue Mountains: 34 rooms, over the next frames...
    Long frame 2325: 7520 ms (work 7508 ms): room.build 4955 ms, other 1527 ms, body_room 500 ms, land 252 ms, step.panel 101 ms, readback.source 32 ms; nodes +88, memory +0 MB

"over the next frames" is what the client says, yet one frame took the whole build: room.build ran without the fill's
time slice. Split off PERF.99 (long frames on a play walk) at the coordinator's word, 2026-12-12.

## Found 2026-12-12: the 7.5 s frame was release 0.0.1

The user's zip holds two runs. The 7.5 s frame (room.build 4955 ms) is in `godot2026-12-12T11.03.45.log`, release 0.0.1
(code of 2026-12-05), before PERF.88's room ladder (2026-12-10) built rooms in pieces and removed room.build. In the
0.2.0 run (`godot.log`, code of 2026-12-12) the same entry has no such frame: its long frames are step.land 685 ms,
view.minimap 175 ms, side_draw.index 524 ms (PERF.99, fixed), room.props 312 ms, kit.load 284 ms. What stays is the
pace: "Built The Dwarven Halls of the Blue Mountains: 35 rooms in 17889 ms", "Built the land: 243 rooms in 24568 ms",
at about 200 fps on an RTX 5060 Ti: the fill does not use what the machine has (the user's question of 2026-12-12,
"Drawing the room fully takes about 10-15 seconds ... The machine at the same time pushes 200fps").

## Re-scoped 2026-12-12 (coordinator's word)

PERF.100 is now the fill's pace: the stream slice follows the machine's measured frame headroom instead of the fixed
4-12 ms, the count caps (side_draw TILES_PER_FRAME and ASKED_PER_TILE, map_filler ASKED_AT_ONCE, cover_clutter
PLANS_AT_ONCE and the like) become the time budget, and fill jobs are not held to the worker pool's low-priority
share while a place fills. The 7.5 s frame this record opened with was release 0.0.1's and is gone in 0.2.0 (above).
The other 0.2.0 long frames are PERF.101. First step: measure a drawn fill on the test machine.
