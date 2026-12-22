---
id: "FIX.340"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.340 — Props: no house frontage where the building the words name is already drawn next door
## Goal and scope

User: props bake puts cottages/house frontages wherever a room says "building", but the building is the next room, already drawn (Backyard 15125/15124/15127 by The Huge Wooden Building 15120/15121). Cause: tools/props_bake.py hut_nearby() only knew hut/house names. Fix: tools/props_drawn.py drawn_building() (INDOORS or building/hall/tower named neighbour) suppresses the frontage.

## Acceptance

- No house/hut frontage in a room with a drawn building within NEAR_STEPS by the ways out.
- Frontages with no drawn building near are kept.

## Validation

python3 -m unittest tests.test_props_frontage_rule tests.test_props_bake tests.test_props_layer_fresh; tools/props_bake.sh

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

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: e312554d0 (2026-11-01) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Landed e312554d0 (2026-11-01); tools/props_drawn.py drawn_building() exists; a picture of the room-word props is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: ticket note: landed e312554d0 (2026-11-01); tools/props_drawn.py drawn_building() exists.
