---
id: "MAPEDIT.78"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.78"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.78 — The Hillmen Village (7573): drawn in place, its six rooms fit their own cells; no portal block

Request: the user, 2026-10-20: "7573 - really, just use a village size for the instance, or actually just draw it as is - all fits
on the map here."

Rooms / stable keys (MMapper x,y,z from adra.xml; area the Ettenmoors):
- 7573 Entrance to the Hillmen Village mume:1400291 (392,-53,0), FIELD; north -> 7574 is a DOOR (the wooden gate), east -> 7572;
- behind the gate (6 rooms, reached only through it): 7574 Inside the Gate mume:8875886 (392,-52), 115998 Inside the Village
  mume:796343 (392,-51, FIELD), 7576 Town Hall mume:7910088 (392,-50), 7578 Hillmen House mume:9844192 (391,-51),
  116009 Stables mume:14232660 (393,-51), 115999 Watchtower mume:14112993 (393,-50; up from 115998, down back to it).

Found (2026-10-20, adra.xml and origin/main 94facae12; nothing changed yet):
- found.json draws the village as `enclosed:mume:1400291`, display "portal", a 2x2 entrance block on (391..392,-52..-51) north of
  7573; and the Watchtower as `house:mume:796343` (depth 2, a building over 115998).
- MMapper's cells (391..393,-52..-50) hold only these six rooms; nothing else of the map lies there, and every exit inside is one
  step except 115998 up -> 115999 Watchtower, which MMapper set one cell north-east.
- The words: 7573 "a wooden gate that blocks the entrance to the hillmen village. The village is surrounded by a wooden stockade.
  A small tower is built above the gate for the guards on watch. Evil signs are painted on the gate."

Expected result: the village drawn in place at MMapper's cells as a small walled place (the small-places-drawn-in-place rule): a
wooden stockade round the six rooms, the gate with its painted signs in the stockade between 7573 and 7574, the houses as
buildings in their cells, 115998 an open yard; no portal block or instance. The Watchtower stands over the yard as up/down says
(one stair per vertical way); where it is drawn (over 115998, or at the gate as the 7573 words say) is the processor's call by the
words, recorded with the reason. Fallback only if drawing in place fails: a village-sized miniature, not the 2x2 portal.

Provenance / undo: a hand overlay entry citing this ticket replacing `enclosed:mume:1400291`'s portal display, removable on its own.

Acceptance: walking 7573 north through the gate into the yard with no portal step; no arrows among the seven rooms.

## Handoff (map-edit batch, 2026-10-23)

Updated: 2026-10-23 (CEST), branch mapedit/batch-1023 (worktree mume3d-mapedit-1023; batch MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78)
What changed: Written (tools/place_by_hand/mapedit78_hillmen_village.json): space:inside-the-gate (the enclosed rule's instance, a 2x2 gate block) and space:watchtower (the house rule's tower at MMapper's (393,-50), outside the village) rejected by hand; 7574 (391,-52), 115998 (391,-51), 7576 (391,-50), 7578 (390,-51), 116009 (392,-51), each in its own cell one cell west of its MMapper cell as 7573 and the trail beside it (the Bruinen shift, the user 2026-10-08: "the whole area up to hillman village all the west and north"), so the gate stays north of 7573; the Watchtower 115999 a storey over the yard 115998 (391,-51,1): up is directly above and the stack is the way, no stair. The 7573 words' "small tower above the gate" is read as the gate's guard tower, not this room. Undo: drop the lines tagged (tools/place_by_hand.py, mapedit78-hillmen-village).
Checks: check: 0 (the seven rooms meet; 7573 north to 7574 through the gate). Not added: the wooden stockade and the gate's painted signs, which are a look (walls/props) beyond a hand layout line; the gate is the door the map already has on 7573 north.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: not needed
Visual acceptance: not inspected; the user should look at walking 7573 north through the gate into the yard with no Portal step; the houses in their cells; how the Watchtower a storey over an open yard is drawn; whether a stockade is wanted round the village.
Next action: the user's look in the game.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
