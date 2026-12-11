---
id: "FIX.929"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "wide6/caves"
---

# FIX.929 — A space's front that is only its way out draws nothing outside (7268 N, the Lonely Hill)
## Goal and scope

The user's Windows log (v0.0.1): `CaveMouth: mouth_seats.json has no `drawn` word for 7268:north`. 7268 north is the front of
space:a-lonely-hill. The space has no way in, only a way out: 99973 south, door "rock", leads out to 7268. The layout stands the front
across that way out (SpaceEntries.resolve_entry(): "Only a way out of the space leads to the front room"). The bake's word table lists
only ways in, so this front had no word, and the game warned and drew the plain inset.

Rule (the user, MAPEDIT.83: "Remove the instance 'entrance', its a one way out. This may be a general rule btw"; and tonight's door rule,
FIX.928: a door needs both faces, or a one-way's one face): a space's front that leads into none of its rooms draws nothing outside, and
the door of the way out keeps its inside face. The writer gives it the word `none`, with the reason "a way out only (MAPEDIT.83)". Paths:
- bake/steps/bake_edges.gd mark_fronts() puts each space's `front` {room, dir, in} on its frames row;
- bake/mouth_choice.py way_out_fronts() and drawn_table();
- tests/test_wayin_drawn.py.

Fact and owner: wayin.drawn, owner bake/mouth_choice.py:drawn_table (unchanged); the fronts are an input to it.

## Acceptance

- Every front the layout draws has a word in mouth_seats.json `drawn`; a front leading into no room of its space has `none`.
- After the bake: no `has no drawn word` warning for 7268:north, and nothing is drawn outside the Lonely Hill at 7268 north.

## Validation

tests/test_wayin_drawn.py (made edges and frames); quick_gate on wide6/caves. NEEDS BAKE.

## Decisions and evidence

- Count (2026-12-05, space_dump --all on dab6a89ba plus the map's exits): 1391 spaces have a front room, and 21 fronts lead into no room
  of their space. 19 are way-out-only spaces: a-lonely-hill 7268 N, a-precarious-ledge 6383 up, damp-tunnel 112397 N, dol-guldur
  116022 N, escape-passage-2 7642 down, and 14 more. 2 have no way there at all: the-dungeons-of-tharbad 11532 N and the-old-castle
  116642 N. All take `none`. Note: storage/caves/wide6/MOUTH-7268.md.
- Not stale data: settle_front() is unchanged, and the layout's rule for these fronts stays. The Coordinator's yes, 2026-12-05.

## Handoff / resume

Updated: 2026-12-05 (Europe)
Commit: wide6/caves (this commit)
Implemented: the fronts on the frames rows, the word `none` for the way-out ones, a rule test.
Validation: tests/test_wayin_drawn.py 9 passed; gate pending.
Next action: gate wide6/caves, hand over; acceptance after the bake: 7268 N and two others from the list.
Blockers / unverified: the game side is unchanged (CaveMouth already draws NONE for the word); not seen in a picture yet.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 7268.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: f7f653fc93 and c46e4a1f70 on main (word none, rule test 9 passed); not yet seen in a picture
