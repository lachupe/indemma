---
id: "FIX.813"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "9ded4304fd67 2026-12-17"
stage: "user"
branch: "fix/813-pit-platform-1217"
stage_note: "verified by shots 2026-12-19: yes: 752 (752-close, 752-overview, both play views) is drawn as a railed plank platform across the pit with a lava sheet under it to the north and south and an"
---

# FIX.813 — Platform over the Fiery Pit (752) is not drawn as a platform over lava: no deck, no lava sheet under it, no glow
## Goal and scope

Room 752, Platform over the Fiery Pit (CAVERN). Its words: "Perhaps climbing down from the hole above was not a very good idea. At the
moment, you are standing on a frail-looking platform suspended above a large and deep pit. The area is illuminated by the red glow of
the lava which fills the bottom of the pit, several yards below. You can barely breathe, since the heat and the billowing fumes of
the lava make this a very uncomfortable place."

tests/lava_smoke.gd checks a bridge over lava (38167 and 752) for its lava sheet under the deck and its glow, but only when the view is
built as a bridge over lava (view.bridge and MapPresentation.over_lava()). For 752 neither holds, so the check is skipped with the info
line "lava_smoke: 752 Platform over the Fiery Pit is not built as a bridge over lava here (bridge false)" (seen 2026-12-02 on main
bd4482804, fix/lava-746). The room's words say a platform above lava; it is drawn as a plain cavern floor.

Find which decider says "a deck over a pit or lava" (the bridge reading, MapPresentation.over_lava()) and why 752's words do not reach
it; fix it there, for every room whose words say a platform or deck suspended over a pit or lava, not for 752 alone.

Fact and owner: look up `tools/facts.py who bridge` / `who lava` first; a room's deck over lava may need its own row.

## Acceptance

- 752 is drawn as a platform with the lava sheet under its deck and its red glow (lava_smoke's bridge check runs and passes for it).
- The info line becomes a check: a room the words make a deck over lava that is not built as one fails, not prints.

## Validation

lava_smoke (map tier); pictures of 752.

## Decisions and evidence

- The coordinator, 2026-12-02: "An info line nobody reads is a bug that waits."

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none
Implemented: filed
Validation: none
Next action: find the deck-over-lava decider and why 752 misses it
Blockers / unverified: none

## Fix 2026-12-17 (old bugs batch 16, branch fix/813-pit-platform-1217)

Still open on main df13338e84: lava_smoke printed the info line, 752's baked `bridge` false. The decider: the room facts'
`bridge` (bake/room_rules/room_facts/presentation.py is_bridge()) is true where a room shows a span prop; spans come
from the curated span reading in data/overlays/readings.json (`add: bridge...`, catalogued in data/props/bridges.json),
since the word rules fill no props (bake/props/decide.py, Q1 "reading only + features"). That reading chose rooms
whose words say bridge, causeway, walkway or gangway; 752 ("a frail-looking platform suspended above a large and deep
pit") says none, so it was never read; its general reading (rr-6) says `aloft_built` and "frail platform suspended over
the pit". Census of the map, every room whose sentence holds a platform, deck, ledge, catwalk or scaffold and a
suspended/above/over a pit, chasm, lava, magma, gorge or void: 5 rooms; 107120 and 108046 (Mirkwood platforms) and
118677 are decks already, 109664 is a ledge along a cave wall (not a deck); 752 is the only deck the reading missed.
- 752 gets its span reading (`bridge`, no axis: every way off it is a drop) and its catalogue row (plank, role platform,
  condition frail; plank's count 33).
- tests/lava_smoke.gd: the two named rooms and the info line are gone; the rule runs over every room of the map: a room
  the words make a deck over lava (a span among its overlay props, over_lava, not a pool) is built as a bridge with the
  lava sheet under its deck and its glow, else the smoke fails.
NEEDS BAKE (the room facts and props are baked from readings.json): until the package bake 752 fails the smoke's new
check (bridge false). Pictures wanted after the bake: 752 Platform over the Fiery Pit from above and from its up exit,
the deck with the lava sheet several units below and the red glow.

## Verification 2026-12-19: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.813/2026-12-19-752-play-north.png
- <keep>/finds/after-pictures/FIX.813/2026-12-19-752-play-south.png
- <keep>/finds/after-pictures/FIX.813/2026-12-19-752-overview.png
- <keep>/finds/after-pictures/FIX.813/2026-12-19-752-close.png
