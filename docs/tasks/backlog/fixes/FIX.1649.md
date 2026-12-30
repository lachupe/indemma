---
id: "FIX.1649"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
track: "House kit track"
verification: {"visual": "From Tharbad's outside views no old zigzag wall stands where the cut-stone ring stands, and the three gems show the new stone"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Python test names not decided; HouseScans.piece_material in GemStand and placed props"
deep_check: "Bake and before/after pictures of the three gems and of the western entrance 11598, 11599, 11262, 11591"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/tharbad-rest-1224"
worktree: "mume3d-tharbad-rest"
stage_note: "Assigned to House kit on the user's word (2026-12-24); in work"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-tharbad-rest", "branch": "feat/tharbad-rest-1224", "started": "2026-12-24T21:54:26Z"}
---

# FIX.1649 — Tharbad's old zigzag wall in 28 hand-placed pieces and three gems still wear the old module and its smeared stone
## Goal and scope

Request: From the review of feat/tharbad-finish-1224 @ 7424d69905 (FEAT.633), 2026-12-24; see the note below.
Outcome: The old zigzag wall of Tharbad (28 hand-placed pieces: 12 on mume:13922832, 16 on mume:2997092 in data/overlays/layout_hand.json; and three gems through the 'grey-castle' kit: the-old-castle-of-the-lone-lands, tharbad, minhiriath-castle) wears the new cut stone parts, or the old wall goes where the ring now stands. GemStand and placed props learn HouseScans.piece_material. Excluded: the western entrance (11598, 11599, 11262, 11591) stays as it is.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Where the new cut-stone ring stands, no piece of the old zigzag wall in Town_Wall_Stone_Module is drawn; the pieces that stay wear the new stone parts.
- The three gems (the-old-castle-of-the-lone-lands, tharbad, minhiriath-castle), Tharbad's outside view among them, show the new stone in their curtain wall: before and after pictures of each.
- A part with no picture of its own is not drawn plain in GemStand and in placed props (they use HouseScans.piece_material).
- The western entrance 11598, 11599, 11262, 11591 looks as it did.

## Validation

Needs a bake and before/after pictures of the three gems and of the western entrance. Tests: not named in the ticket, not decided. Capture rooms: see the line at the end of the record.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-24

From the review of feat/tharbad-finish-1224 @ 7424d69905 (FEAT.633). The ring is now cut stone (city-wall-a/b, inner-face-a/b, gate-tower, corner-tower, low walls: assets/house_parts/tharbad, finish city_masonry through HouseScans.piece_material), but the old zigzag wall is still drawn in the old Town_Wall_Stone_Module: 28 hand-placed pieces, 12 on mume:13922832 and 16 on mume:2997092 (data/overlays/layout_hand.json), and three gems through the curtain_spec 'grey-castle' kit (bake/inputs/curtain_spec.py, data/props/wall_kits.json): the-old-castle-of-the-lone-lands, tharbad and minhiriath-castle, Tharbad's own outside view among them. Cure: give the hand pieces and the grey-castle kit the new parts, or take the old wall away where the ring now stands. First GemStand (src/runtime/world/gem_stand.gd) and the placed props must learn HouseScans.piece_material: today they take the model's own picture, so a part with no picture draws plain there. Needs a bake and before/after pictures of the three gems; the western entrance (11598, 11599, 11262, 11591) stays as it is.

## Capture rooms (House kit, 2026-12-24)

Capture rooms: 11598, 11599, 11262, 11591

## Note 2026-12-25

Not done on feat/tharbad-rest-1224, and no Fixes line names it. The 28 hand-placed pieces are not Tharbad's wall: they are the ruined parapets of room 4026 (12 pieces, mume:13922832) and room 5046 (16 pieces, mume:2997092), prop urgent_town_wall_stone_module. Their grey-castle kit (data/props/wall_kits.json: Town_Wall_Stone_Module and Town_Wall_Corner_Tower) is shared with the Old Castle (Fornost 3373), whose silhouette and place must stay. It needs a split kit (a kit for the two parapet gems, the Old Castle keeps the old one), GemStand learning piece_material so the pieces take the city stone finish, a bake, and Godot pictures.

## House kit check 2026-12-30

Stays open: 28 old wall pieces are still named in the hand layer.
