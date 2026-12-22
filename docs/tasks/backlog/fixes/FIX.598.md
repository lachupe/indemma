---
id: "FIX.598"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.598 — Verifier red: Readings not drawn: rooms the layers call hewn drawn natural, orcs' caves lose their walls
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

- readings_places_smoke: `Every room the layer gives a masonry is drawn in it (158 are not: The End of the Tunnel (101452): natural, the layer's hewn; The Cave Crossing (101455); Dead End Tunnel (117196); ...)`; `A side of a room said to be natural rock is rock from both rooms (4 are not: Rocky Hole (9477) sides 0-3, its own)`.
- orcish_set_smoke (23 checks): `A cave of living rock orcs live in keeps the cave's walls, or the hacked ones where a reading says it was cut: 9268 A Tunnel ()`, 9270, 9273, 9294, 9330, 9372, 9380, ...; `and its pillars the dwarven one or the one wound with chain, by the room: 2`.

Landing guess: the builder-kit/masonry rules (0a85e982c builder kits follow who built a room) or the desolation kits' STATE_KITS (de69b11b4); unsearched.

## Acceptance

- readings_places_smoke and orcish_set_smoke green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

Fix 2026-11-22 (fix/598-readings): still red on main a74195e05. One cause for all 158 + 22 rooms: FIX.476 (859d001ef,
e25d5f281, 2026-11-13) lays walls the room's own words say uncut (living rock, earth, rough stone; how stated/desc; no cut
word) over every masonry, a place reading's `hewn` and `worked` included (recorded rule, the user 2026-11-13: "words decide
the look"); the two smokes still asked for the reading's masonry. Census on main: hewn->natural 150 (living_rock 98, earth
52), worked->natural 6, hewn->worked 1 (rough stone), natural->worked 1 (Rocky Hole 9477). The last is a real fault:
rough stone laid worked over a cave the place reading calls natural ("the walls are naturally shaped"). Fix:
MaterialRule.uncut_masonry() is the one rule (natural rock stays natural), used by lay_uncut() and both smokes.
Not re-recorded: the smokes compare against the rule, not a list.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: fix/598-readings (see stage line)
Implemented: MaterialRule.uncut_masonry(); lay_uncut() uses it; readings_places_smoke and orcish_set_smoke check a reading's masonry through it
Validation: quick_gate readings_places_smoke orcish_set_smoke room_materials_smoke green on arch; plain quick_gate green
Next action: land; the next landing bake redraws Rocky Hole (9477) natural (the bake's edges/sides)
Blockers / unverified: Rocky Hole's drawn walls unseen until the landing bake

## Re-check 2026-11-25 (Cave systems session, cave batch 1)

On main 2c4b988e9 readings_places_smoke and orcish_set_smoke pass uncached (2 of 2, storage/tmp/cave-all/batch1-598.log). Pictures of 101452, 9268, 9477 in storage/tmp/cave-all/batch1-before/sheet.png. No code change.
