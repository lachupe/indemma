---
id: "FIX.479"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.479 — 3988 Below the Drawbridge stands under Fornost's drawbridge
## Goal and scope

The user (2026-11-13, at the Old Castle's drawbridge 3986 in the Fornost instance): "Just actually draw 3988 below the bridge."
Below the Drawbridge (3988, the dry dike) stood one cell south of the deck, so the pit the deck spans ran beside the room, not under
the bridge. It now stands right under On the Castle's Drawbridge (3986): the same cell, one storey down. Its way north into The
Guards' Quarters (3987) now meets across the side (it jumped a cell before).

## Record

Coded on branch feat/ridges-b, awaiting the ridges preview (the preview shows the deck over the dark dike and 3988's floor at the
bottom; nothing is baked yet). Done: a hand line for 3988 in data/overlays/layout_hand.json (its `local` in
space:the-old-castle, at (207,-13) storey -1, `was` (207,-14); undo: drop the line), and the rule in bake/frame_land.py
lay_bridge_dikes() read for the room right under the deck (it owns those points as the lowest room; the deck's other points sink to
its floor), with a test in tests/test_frame_land.py.

## Done when

- A capture at the drawbridge (3986) from the west shows the deck standing over the dike, with 3988's floor under it, castle towers
  above.
- 3988's north door into 3987 works (the two meet across the side).

Ridges preview 2026-11-13: the hand line took effect (the frames table puts 3988 at the deck's cell, storey -1; the frame land under the
deck is 3988's floor). The 3988 capture shows the Guards' Quarters (3987) north with its arch door: the client cuts the frame at the
shown storey, so the deck (storey 0) over 3988 is not drawn there. Fixed: with 3988 owning the deck's points (the lowest room wins), its
floor spread two cells west of the drawbridge into the dike, where the land the deck lands on stood at the deck's floor; a deck's
footprint now spreads the deck's level and storey (frame_land.make(), decks_over_dikes()). The brown slabs the wide capture shows are the
frame land's own storey faces (the 5 -> 1 and 1 -> 0 terraces round the castle), the same in main's frame_land.bin.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 3988.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: coded on feat/ridges-b (deck footprint spreads level, decks_over_dikes); awaiting preview; landing not confirmed
