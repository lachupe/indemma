---
id: "FIX.568"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.568 — White boulder rings: rock side bands and high-country groups strew pale low-poly boulders (22650 On Top of the Huge Rock)
## Goal and scope

The user, 2026-11-20, at 22650 On Top of the Huge Rock (Northern Anduin Vale), picture
`keep/finds/user-pictures/2026-11-20-huge-rock-22650-white-boulders.webp`: "The white rocks problem is really puzzling me.
Where do they come from? Why? They likely fix some other problems, but they provide new ones instead". The picture: a
heap of dozens of pale rounded boulders ringing the rock's top and lying around its foot, and a line of them along the
river bank; they read as white blobs, out of the game's look.

Where they come from (coordinator's reading of the code, 2026-11-20; to be confirmed for 22650 first):
1. Rock side bands: src/runtime/rooms/band_growth.gd draws on a closed side whose border kind is `rock` "a bank of boulders
   with its rubble" (BAND_BIG_ROCKS / BAND_ROUND_ROCKS: boulder_round_a-c, cobble_b/c, rock, boulder). A huge rock
   with sheer sides on three sides has three rock sides: a ring.
2. River banks: a rocky bank's stones (border_site.gd, NatureKit "bank" pool) line the water.
3. High country: terrain_dressing.dress_high_country() puts one or two groups of 3-5 boulders in every hill/mountain room,
   plus 4-6 boulders twice along each side the words call a boulder slope.
None of these is in the props layer (22650 has no baked props).

Why they exist: a closed side must show it cannot be crossed (land follows passability; blockers beat hills), and where
the land does not rise enough for a cliff the boulder bank is the blocker; FEAT.91 package 19 replaced crag trios that
read as obelisks with these groups. The new problems: too many, too round and too pale (naturekit low-poly pieces with
flat light colour), and a sheer rock that should stand as a cliff gets a boulder heap instead.

## Acceptance

- At 22650: the rock stands as a rock (sheer faces, the west descent), not a heap of boulders; no white blobs.
- Rock bands and high-country groups use textured rock in the current look (decisions "Model look": not low-poly), darker
  and fewer; a closed side between a high rock and its foot is a face, not a boulder bank.
- A rule, not a per-room fix: count rooms where boulder pieces exceed N per side before/after.

## Validation

Client pictures (no bake if client-only) of 22650, a mountain room, a river bank and a hedge/rock side elsewhere.

## Handoff / resume

Updated: 2026-11-20 02:00 CET
Commit: none
Implemented: nothing
Next action: confirm which of 1-3 draws the boulders at 22650 (a capture with each switched off), then a worker
Blockers / unverified: the attribution above is from reading code, not a capture

## Map edits of this class (intake 2026-11-20, linked 2026-11-21)

MAPEDIT.1123, MAPEDIT.1126, MAPEDIT.1127, MAPEDIT.1132, MAPEDIT.1133: white rocks block an exit / do not read as one. Fixing the class should close them; check each room when this lands.

## Diagnosis (UI Fixes, 2026-12-04, lane 6; the laptop's development pictures storage/wide-1203/lane6/laptop/rock568-a..c.png)

Still as reported: a ring of pale grey round boulders and some black blocky ones round the top of 22650. What draws it, read from main:
- 22650 On Top of the Huge Rock is MOUNTAINS on storey 1, the top over 9108 (a climb up). Its words: "The sides of the rock are sheer except
  the western edge where descent seems possible."
- The edge table (data/world/edges.json.gz) gives it the opposite: west closed as kind `rock` (the client's band, band_growth.gd's
  BAND_BIG_ROCKS/BAND_ROUND_ROCKS: a bank of boulders on the one side the words open), north, east and south closed as kind `none`.
- The rest of the ring is terrain_dressing.dress_high_country() for a mountain room: two groups of 3 to 5 boulders 2.8-4.0 wide with stones
  at their feet, plus loose stones, wherever the room stands: on a sheer rock's top that is a crown of boulders.
So two causes, both rules: (1) a room's words "sheer" on its closed sides are not read as faces (the sides should be cliffs, the west a
descent), the same class as FIX.499 and FIX.798's face statements; (2) the high-country groups do not ask whether the room is a summit or
a ledge with sheer sides (a top has no boulder field round it).
The look half (pale low-poly boulders, "darker and fewer", textured rock) is a taste call for the user or Fable; no code changed here.
Next action: a design call (Fable): (a) read "sheer" sides into side kinds as cliff faces at the side-kind stage (one owner: the words'
side kinds), (b) dress_high_country leaves a room whose closed sides are faces without boulder groups, (c) the band's boulder pools
darkened or swapped. Then pictures of 22650, 15257 and a mountain room before and after.

## After bake1204 (UI Fixes, 2026-12-04)

Cause (1) landed (bake/side_facts.py whole_sides()). On the laptop's development pictures (storage/dev-1204/fix568/): 22650 unchanged, as it
is stacked over 9108 with no land of its own: follow-up FIX.892 (a rock's top over its foot as a tor, a question for the user). 110597's
face is plausible, not proven; 109190 is a local space, outside the rule. Cause (2) and the look: the user's call at the acceptance.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 22650.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: cause 1 landed (4a07fcdd7e, 76d2a668a1 whole_sides); cause 2 and look wait for user; 22650 moved to FIX.892
