---
id: "FIX.928"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "926ecf006f8a 2026-12-19"
requests: ["MAPEDIT.1362"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.928 — A door needs both faces (or a one-way's one face): a door flagged on one face of a two-way passage is no door (6919 west; 56 sides)
Area: edges (`src/shared/rooms/edge_ways.gd` door ~:974, `tools/found_gd/rooms/map_presentation.gd` ~:1536: a door where either face flags one)
Depends on: none
Owner: unassigned
Branch / worktree: records/exits-1205 (this record only)

## Goal and scope

The user's decision, 2026-12-05, verbatim (asked "How should a one-sided door flag be treated?"): "This does not exits, unless a oneway, really. That place i reported - there is no door, for sure. Either the map is wrong or our reading procedure places a door where there is none."
Their report (MAPEDIT.1362, Sinister-looking Cave 6919): "West for sure has no door. None at all. The western room confirms it."

Today a side is a door when EITHER face flags DOOR (the rule above). In MUME a door belongs to both sides; a door flag on one face of a two-way passage is a map inconsistency, not a door. 56 such sides in the map (21 hidden), all baked as doors (storage `exits-audit/FINDINGS.md` F8, `FABLE-REVIEW.md`).
Rule: a two-way side is a door only where BOTH faces flag DOOR; a one-way exit (no exit back) takes its door from its one face. One rule in one place (with FIX.925's exit predicate), the either-face path deleted, a contract test.

Known consequence (to look at, not a reason to keep the old rule): 30 of the 56 are the Thorny Brush belt along the Old East Road, flagged DOOR + DELAYED + DAMAGE on the brush face only; they stop being doors and keep their other flags. Whether the brush should be drawn as such is its own look question.

## Acceptance

- No two-way side is a door unless both faces flag DOOR; a one-way's door from its face (contract test over the map: 0 one-face doors on two-way sides).
- 6919:west|116313:east is no door.

## Validation

The contract test; tools/quick_gate.sh; an edge bake compared with today's (the 56 sides change, nothing else).

## Decisions and evidence

- 2026-12-05, the user, on the Thorny Brush: "exits back are "oneways" in you enter and there is a door back, closed and hard to open. Bushes only let you in, but not out. Your reading is correct". The brush's north faces are doors the map records on one face; under this rule they are one-way doors from that face (the road's south exits are the one-ways in).

- 2026-12-05, the user (above): one-face doors on two-way passages are no doors. Against Fable's review's D1 (keep them), which the user's word replaces.
- 2026-12-05, the user, on a one-way's door (one face only, no exit back): "If there is such a situation, we can probably move the door a bit more into the room, where the door is present. But hnestly there is no godo way". An option for the look of a one-way door (set inside the room that has it, not on the shared side), not a requirement; decide with a picture.
- 2026-12-05, the user, on a one-way door they remember (verbatim): "I mean, i remember there is a case west of neni bridge, if you go like some west then south into a weird zone, there will be a room with a door to the north, i think bushes. And this exit leads as one way right 1n of the door. When you go north, there is no exit back south" and "Neni i sul bridge all west south i think 2west all south and then on the map some west some north." That is 4602 In Front of a Big Cliff (the one-way cliff zone south of the Old East Road, 17 cells west of the Bridge over the Nen-i-Sul 5012): north HIDDEN DOOR -> 3431 Old East Road, no exit back. The map has it right and the bake draws it as a door with a thicket leaf on both faces: a true one-way door, which keeps its door under this rule.
- Open, separate: the Thorny Brush belt west of the Last Bridge (5174, 5203, 5206, 5207, 5210, 5211, 97466 ...): north DOOR + DELAYED + DAMAGE onto the Old East Road, and the road rooms have a plain south exit back. Under this rule they are no doors unless the road's south exits are wrong rows (then corrections, FIX.927, and the brush doors become one-way doors). To check in the game.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: after FIX.925 (one exit predicate), the door rule beside it; starts after Cities' doorfit lands (same edge files)
Blockers / unverified: none

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 6919.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 4948e21686 FIX.926/924 one-face record; 49bc72a80d seed edits; rule itself unverified

## Reopened 2026-12-16 (branch cleanup)

Status set back from done to open. The user's rule (2026-12-05): a door on one face of a two-way side is no door. The closure of 2026-12-11 was a bulk close of maybe-covered bugs, "not re-verified by picture". Evidence that main does not apply the rule: bake/edges/doors.py door_entry() (lines 127-144) still takes a door where either face flags DOOR (its else branch walks `step.layout.beside(rid, side)` and accepts a door flagged on the other room's back face, `said_by=[other, back]`) and returns `flags_both` and `shown_face`; src/shared/map/exit_rule.gd has no side_door / door_face.

Branch origin/fix/door-faces-928 (reviewed 2026-12-16): ExitRule.door_face() / side_door() plus a Python mirror, finish_doors() in MapCatalogue.load_xml and the facts row door.faces, with tests; its code targets the old readers (exit_rule.gd, map_catalogue.gd, bake/exit_rule.py, now bake/shared/exit_rule.py) and does not port as is. Left: verify room 6919 west on a current picture; if it still draws a door, redo the rule in bake/edges/doors.py door_entry() (both faces on a two-way side, one-way from its own face) with the branch's tests and rule text as the spec; small (one function, one contract test).

### Slice 2 (2026-12-16, fix/928-door-faces-1216)

Re-done at the source on main's readers, one owner: `exit_rule.door_face()`/`seed_doors()` (bake/shared/exit_rule.py, mirror of ExitRule.door_face()/finish_doors()) answer once, where the seed is read: bake/shared/mapxml.py, room_facts/catalogue.py, layout_py/map_catalogue.py and map_seed.neutral() take the DOOR flag off a face that is none (name and door flags stay; `map_door` marks it, ExitRule.map_door() is what the word/command/hearing readers ask); MapCatalogue.load_map() does the same through ExitRule.finish_doors(). Every later reader of a DOOR flag sees the cleaned flags; no per-reader fix. Facts row door.faces; fixture rooms 5 and 6; tests/test_exit_rule.py (parity rows, read-map contract, MapDoors on the shipped map, a drawn check that skips NEEDS BAKE). Bake: needed. No picture check (6919 west).

### Slice 3 (2026-12-16, fix/928-door-faces-1216): the user's decision and the seed corrections

Decision, the user 2026-12-16, verbatim, after "Double, tripple check the source maps. There is no door, i know it for sure." and the study storage/one-face-doors-1216 (FINDINGS.md: the loading chain is clean, the flags come from the map data of Faine's lineage): "• Remove the door at the 5 sides where the independent maps show none, 6919 among them. • Restore the missing face at the 9 sides where older maps have a door on both faces. • Leave the rest to the FIX.928 rule: a one-face door is no door and no secret, and the true one-way doors stay. Agree"

Seed edits (data/map, script storage/branch-review-1216/d-928-seed-edits.py, each checked against the seed before applying): the door (DOOR, door flags, door name) removed from 6919 W, 15605 U, 110545 D, 105893 W, 17474 W (Pandora 2016, Barliman 2022-12-25 and MMapper's arda.xml 2025-05 show those sides plain on both faces). The missing face restored on 60846 down (door; Faine 2022-12, MMapper 2025-05), 116335 up (door, HIDDEN, "tombstone"; Barliman 2022-12-25), 5211 west (door; Barliman, MMapper 2025-05, Faine 2022-12/2024-03; 5210 east's door_kept line dropped, both faces now flag it), 20712 east (way back to 100921 restored and UNMAPPED dropped, its door kept; Faine 2022-12, MMapper 2025-05), 116037 down (new exit to 116036, door; Barliman 2022-12-25), 112397 north (way back to 112398, UNMAPPED dropped; Faine, MMapper 2025-05), 17317 west (way back to 3129; Faine, Barliman, MMapper 2025-05), 119700 east (new exit to 7580, door; Faine 2022-12, MMapper 2025-05), 113334 up (way back to 113316, UNMAPPED dropped; Barliman 2022-12-25). Not restored (older maps listed a second target): 20712 east to 20771, 17317 west to 3129+17317, 112397 north to 112394.
Rule: a one-face door on a two-way side is no door and no secret (the secret hint of those faces is gone; only a real door is a secret). The name stays for typing through ExitRule.map_door(). A `door_kept` face (the Thorny Brush, the user 2026-12-05) stays a door, as ADR 0265 and FIX.927 recorded. 17 one-face two-way sides are left to the rule.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 6919-side-west looks down the west passage to a grey door slab labelled '◇ rock' standing in the opening, i.e. a named door is still drawn on the west side the user says has 'no door. None at all.' (the note says nothing was implemented).

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.928/6919-play-west.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.928/6919-side-west.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.928/6919-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.928/6919-close.png

## Checked 2026-12-19 (Laptop stabilization round 2): the rule holds on main; the picture shows the next door

The door in 6919-side-west.png is not on 6919 west. It is the next side, 116313 west / 6921 east, seen through the open 6919 west doorway across 116313 Dreadful Cave. That side is a true door: both faces flag DOOR, 116313 west is named "rock" and HIDDEN, and the ◇ in the label marks a secret.
- Seed (data/map, main 4171ecc092): 6919 west -> 116313 and 116313 east -> 6919 have no DOOR, door name or door flags (slice 3's correction). 116313 west -> 6921: DOOR, doorname rock, HIDDEN, DELAYED. 6921 east -> 116313: DOOR.
- Bake on the test machine (data/world/edges.json.gz, 2026-12-18 16:39, the bake the pictures were taken from): `6919:west|116313:east` kind open ("exit with nothing on the line"), closure door false on both faces, no doors row. The way row has leaf none and states ["open"]. `6921:east|116313:west` kind opening, door true on both faces, secret_b, hidden.
- In 6919-overview.png and 6919-close.png nothing stands in 6919's west opening.
So FIX.928's acceptance holds on main: 6919 west / 116313 east is no door, and the contract test (tests/test_exit_rule.py) guards the rule. No code change.
Verification note: stand in 116313 Dreadful Cave facing east (no door: open to 6919) and west (the hidden "rock" door to 6921, which stays). A side-west picture from 6919 sees through to 116313's west door, which is what misled the verifier.
Capture rooms: 116313

## Independent review

Reviewer: a fresh Claude Opus 5.5 subagent, round 4, 2026-12-16. Judged SHA: f37f704791. That is older than what landed: the landed commit 926ecf006f was made on top of it. Verdict: LAND-WITH-NOTES. The hand-over of round 5 says that the notes were fixed. Original: <storage>/branch-review-1216/review-928c.md.

## Request link 2026-12-22

the user's report this ticket answers (west of 6919 has no door) (requests MAPEDIT.1362)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the check says the rule holds on main and nothing needed to change, and the pictures agree: 116313-side-west shows the secret rock door (labelled '◇ rock') on 116313 west toward 6921, a true two-faced door, not on 6919 west; no picture shows 6919's west opening at eye height or 116313's east side toward 6919, and the room did not change in the landing so a pass is refused.
Missing view: room 116313, east side at eye height facing 6919 (open, no door), and room 6919's west opening at eye height, in light

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
