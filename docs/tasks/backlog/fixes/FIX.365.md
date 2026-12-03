---
id: "FIX.365"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.365 — The land code (room_planes, planes_faces) depends on Python's hash seed; make it order-independent
## Goal and scope

The land code (`bake/room_planes.py`, `bake/planes_faces.py`) gives the same result only under PYTHONHASHSEED=0:
`planes_faces.py` asserts the pin, and every bake entry sets it. Make the code order-independent (sort where a set or dict
of unordered keys is walked) so the seed no longer matters. It may move bake bytes, so it needs its own trial.
Found by the test audit (2026-11-03); `tools/py_tests.sh` now gives the tests that skip without the seed the bake's seed.

## Acceptance

- The land code's output is identical under several different hash seeds.
- Any change to the bake's bytes is trialled and accepted before landing; then the pin and the runner's seed can go.

## Validation

A bake trial; tests/test_shores.py and tests/test_updown_steps.py under a random seed.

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

## Raised to P0, the floors' one owner (the coordinator, from Fable's review of 2026-12-03)

A room's floor is the bake's most contested fact and had no registry row: the first solve, the story, FIX.841's exact pass, the fine
stage's keep and water levels, the frames' land, a miniature's seat and the planes solve all write it, and a later pass undoes an earlier
one's guarantee (HS.706 in the doors package: the water's bank took a hand's floor down). Done on fix/floor-guarantees (UI Fixes):
row `room.floor` (owner bake/story.py, the later writers listed, state open) and ONE read-back at the end of the bake
(bake/verify.py guarantee_faults(): every bound the story gave, heights.json story.guarantees, read back from the final floors, listed by
kind). This ticket's own cause (the land code's order depends on the hash seed) is the first thing that read-back makes visible bake to
bake. Acceptance, as kinds of that list: FIX.533 (the ledges' notch lost to later passes), FIX.607 (prior relief rising in a room's own
cell), FIX.618 (the planes solve's ground peaks), FIX.366 (miniature rooms off the land). Each is closed when its kind reads 0 broken on a
release, and the writers the row lists are folded into the owner one by one (Fable: then delete the step rounds for the exact pass).
