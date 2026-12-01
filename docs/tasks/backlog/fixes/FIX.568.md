---
id: "FIX.568"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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
