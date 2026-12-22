---
id: "FIX.482"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.482 — Cave-named rooms drawn as a house because MUME terrain is INDOORS (17827 A Small Cave; 217 rooms): the words decide the look

## Goal and scope

In work: branch fix/cave-not-house (ThinkPad worker). Mapedit 6737afb4 (MAPEDIT.575), the user, angry: "this is a fucking cave, not an indoors building."

17827 A Small Cave (instance space:a-small-cave-2, reading type cave/natural) is drawn as a house room: paved floor, built walls. Cause: MUME terrain INDOORS (map adra-2026-09-20) decides the room look; the room name and the instance reading (cave) lose. Count: 217 rooms whose NAME says cave/cavern/grotto/crack/tunnel/den/lair have terrain INDOORS (e.g. 797, 860, 862, 2154, 2906, 3776, 5102-5121).

Fix at the cause: words decide the look. A room whose name (first) or the instance reading says cave draws rock floor and rock walls, never paved/built; tunnels are built only when the words say built/carved/dwarven. Queue: after the 709/99150 piers and the 12815 floor, before the grey slab door class (FIX.483).

## Acceptance

- 17827 draws rock floor and rock walls.
- Count of cave-named rooms drawn as built: 217 -> 0 (or named exceptions with quotes).

## Validation

A contract test over all rooms (name says cave/cavern/grotto/crack/tunnel/den/lair and not built-worded -> not drawn as a built interior), `tools/quick_gate.sh`.

## Decisions and evidence

Mapedit ticket: MAPEDIT.575. Special case of the words-first rule FEAT.274 (S1) and counted by FEAT.275 (S2). Source: HANDOVER-2026-11-13.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: finish and hand over branch fix/cave-not-house (ThinkPad worker); record its SHA here
Blockers / unverified: not landed

## Fix 2026-11-25 (Cave systems session, cave batch 1)

Census on main: 438 rooms MUME calls INDOORS whose names say cave; 244 the shell draws; 120 in places no wave held, mostly one-room caves
(17827 A Small Cave, Warm Cave, Mossy Den, the Troll Hole); 68 in shell places with a built kit (Weathertop's deep tunnels in Men's
masonry, left as built: a people's worked tunnels); 6 world rooms. Fix: wave 6 of the cave shell (data/cave_shell_waves.json): every frame
outside waves 1-5 where at least half the rooms are the shell's by its own owner rule and one room is a cave by terrain or name, and one
underground lake alone: 37 places. Decided: hobbit holes and smials stay houses (a home dug in a hill, not a cave); built halls, a forest
chapel, crypts, barrows and cairns stay out. Preview pictures storage/tmp/cave-all/batch1-after/sheet.png (17827, 7593, 7725, 17282,
116048, 110131): rock shells, no house walls. Needs the bake.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 923a382b2 (2026-11-25) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 17827.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: data/cave_shell_waves.json wave 6; record: landed 923a382b2 (11-25), needs bake
