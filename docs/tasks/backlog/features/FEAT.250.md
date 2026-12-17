---
id: "FEAT.250"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.250 — Ents as a late batch: living side pieces, the ent-house set, Wellinghall's bay
## Goal and scope

The user, 2026-11-12 (decision 6): yes, ents as a small late batch (P3). An ent place is not a room with walls: 20 rooms are ent-built and 75 built or used by ents, nearly all in Fangorn (1,148 rooms). 13 named places first, then the 75.

No wall kit. Instead (laid by the sides system like a hedge or a field wall, never by the wall-kit rule): a trunk wall (old trunks grown close, boughs laced overhead: rowans for Quickbeam, dark pines, beeches), a turf bank with roots (the green bank an ent-house backs onto), an evergreen hedge taller than a man (Derndingle). Their ways through are the installed grown arches (`opening_grown_arch_living`, `_dead` for 21107, `opening_root_arch`). An ent-house set: great stone table six feet high, spring basin in the bank, mossy stone, stone jars. Wellinghall's bay (20478, 20477), hollowed in rock with a water curtain, is one unique piece. A graded moss coat over ent places, never an opaque sheet.

First places: 20424 Quickbeam's Ent-House, 21365 the Abandoned Ent-home (stone walls today), 20467 A Great Wall, 20389 and 20382 Derndingle, 20473, 21414, 20310. Models: model request rows 33 to 35 (trunk wall three kinds, turf bank, hedge, table, basin, mossy stone, jars, bay); Tripo for the living shapes; owned by Model generation. Existing pieces that can serve: `grove_standing_stones_mossy`, `props3-pool`, the grown arches.

## Acceptance

- The 13 named places show their own pieces (trunk wall, turf bank, hedge, stone table, spring basin, mossy stone); none wears a dungeon wall.
- Ways through ent walls use the grown arches; a fallen-in way (21107) uses the dead arch.
- The moss coat over ent places is graded over the area, like the ice coat.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule test: place to ent piece set for the 13 places.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 20, decision 6.

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: late batch; waits for ent models (rows 33 to 35) and for Fangorn to be otherwise finished
