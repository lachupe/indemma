---
id: "FIX.816"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.816 — Hewn rooms drawn as the owner says: straight lines, rough flat floor, rough ceiling; one wall per side
## Goal and scope

The user (2026-12-02, masonry, FIX.803): "If the rooms are read and peoven to be caves - dress them as caves, though in BM likely
hewn, very straight lines, rough but flat floor and rough ceiling. Manual overrides may correct that". The user (2026-12-03, on the
picture of room 35): "hewn-35 seems to have double walls".

MasonryRule.of() (FIX.803, ADR 0218) answers {masonry, hewn, cut_kit} for every room, but the drawers do not draw that answer
(pictures: `<storage>/houses-sides-1202/slot-w5/hewn-*.png`):
- 17658, 18093, 18094 and 18095 (Blue Mountains, in the cave shell): rough rock, but the shell's rounded natural walls; hewn
  changes nothing in the shell's form.
- 35 In a Mine Shaft (TUNNEL, not in the shell, frame `space:the-dwarven-halls-of-the-blue-mountains`, hewn true, natural,
  side kit `dwarven_cut`, whose wall piece `hewn/wall` is a block 4 x 4.15 x 2.1): straight but smooth plain tan, and
  two walls on each side, a tan inner wall and a grey outer rim. The room's own view holds no wall mesh
  (tools/room_nodes_probe.gd --room=35), so both come from window-level layers. Which two draw it is the first step.

Fact and owner: room.masonry (src/shared/map/masonry_rule.gd:of). The cave shell (bake/cave_shell/, CaveRoomField) and the
side pieces read it; neither may decide hewn again.

## Acceptance

- A room the owner answers hewn is drawn with straight wall lines, a rough but flat floor and a rough ceiling, in the shell and
  out of it; a natural room keeps the cave's form.
- One wall per side: no room is walled by two layers (a check over the drawn rooms, not one room id).
- First-person wall views of 35 and 18093 (the coordinator's next picture slot) read as hewn.

## Validation

The shell's own smokes and the map tier on the drawn walls; NEEDS BAKE (cave shell and side pieces).

## Decisions and evidence

Price (2026-12-03): one session (Opus), no worker, about 3-4 hours. Step 1 (find the two wall layers at 35, about 45 min);
step 2 (the shell's form reads hewn: straight runs along the cell lines, flat floor with rough texture, about 2 h); step 3
(the check, 30 min). A package bake.
## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

### Slice 1: one wall under the rock (2026-12-03, fix/hewn-816, UI Fixes)

Step 1: 35's two walls are one drawer's, not two (not FIX.793's class). data/world/side_pieces.bin: every side of 35 is an edge
with nobody across (`35:<dir>|`), laid by bake/side_kits.py as 4 slots x 2 faces of `wallkits/hewn/wall`, back to back on the line,
the second the outer face of a wall with nobody across. Each face is the model at FACE_DEPTH (0.5 of its depth): the hewn
module is 2.1 deep, so a 2.1 m wall of two bevelled blocks, which the overhead camera shows as a tan inner wall and a grey rim.
Approved by the coordinator 2026-12-03: under the rock (side_frames' `underground`) a wall with nobody across lays one block,
the room's own; its outer face is marked `rock_behind` and lays no module and no spur. Test: tests/test_side_kits.py RockBehind
(fails without the change). Changes every underground room's walls at a side with nobody across: NEEDS BAKE and a look.
