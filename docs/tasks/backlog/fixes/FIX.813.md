---
id: "FIX.813"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
