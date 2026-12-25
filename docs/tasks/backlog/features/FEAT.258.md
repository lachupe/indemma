---
id: "FEAT.258"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.258 — Instance land 1: the Grey Havens coast (waterfront records and flow, side intents and hand water bodies, frame sea only inside bodies)
## Goal and scope

Steps 1-3 of the study's order (the coast diagnosis C1, storage-notes/coast/coastal-cities-2026-11-12.md).
1. Frame waterfront and flow (bake/readings, S): map readings_place `waterfront` (fp: keys) to the numeric rooms of the frames; flow
   precedence words > hand > exits; `opens` dropped as a flow source (Tharbad 11594 "Dirty water flows westwards"; `opens` gave opposing
   arrows).
2. Side intents and water bodies (bake, M): a per-edge-segment intent with its source (FEAT.257's precedence); a hand file (e.g.
   data/overlays/frame_sides_hand.json) with hand bodies (centreline or polygon plus width), the Grey Havens first; written into
   frame_land.bin. Land is the default.
3. Coast (bake, M-L): frame sea only inside bodies and seeds; no world sea mask in frame_land; sea about 0.8 under quays and 0.5 under
   decks, beaches sloping to it; the basin merge; a wandering shore and a sloping bed. Then ONE trial bake of the Grey Havens and a re-shoot of
   1732, 1618 and 1651.
The flood rule (decided by Fable; the leak lesson of mockups/the-grey-havens-before-after.png, where a seed-flooded sea fenced by a 1-cell
ring made the Grey Havens two islands, 684 of 910 cells sea): land is the default; a flood fills only inside a declared body; a waterfront
seed grows only seaward, about 4 cells, unless it meets a hand body; the Gulf of Lhun is one hand body (centreline plus width profile), at
least 8-10 cells wide between Forlond and Harlond, open to the west; the Sparkling Pond "lake" bodies that touch it merge in as harbour
basin; each city keeps land behind it. Owned: bake/frame_land.py, the readings mapping, the new hand file.

## Acceptance

- Step 1: every frame room named pier/jetty/dock/quay/wharf/landing has a waterfront record or a written reason; every river body has a
  flow; no two flows in one body oppose.
- Step 2: every edge segment has an intent and a source; sea/cliff only from hand or waterfront; every water cell traces to a body or a
  seed; rooms joined by land exits stay land-connected (no island without a hand "island" entry).
- Step 3: no dry room floor coplanar (within 0.3) with a water level it does not stand in (today the Grey Havens has floors and sea at 0.0);
  every pier/jetty has water under its deck; every sea segment reaches water; the gulf's minimum width holds; no coast or face runs along a
  cell line or a 45-degree stair for more than 2 cells; no instance room floor under land or water it does not name; no world sea mask read
  in frame_land (ratchet).

## Validation

tools/preview_bake.sh (edges,sides rebuild frame_land.bin) with one capture of 1732/1618/1651 (the study's views); the checks above as
bake verify rules or python tests on frame_land.bin; quick_gate before hand-over.

## Decisions and evidence

Source: the instance land study `storage-notes/instance-land-2026-11-12/REPORT.md` (ThinkPad worker, 2026-11-12; design calls by Fable, user asleep), its BEFORE captures
`storage-notes/instance-land-2026-11-12/captures/<room>-play.png` and `-wide.png` (1732, 1618, 1651, 11530, 11595, 7989, 13246, 37364, 37571) and its plan-view mock-ups
`storage-notes/instance-land-2026-11-12/mockups/*.png` (sketches from frame_land.bin, mockups/mockup.py: not bakes; no heights, levels or look).
Room needs (study §1): piers, jetties and docks need water under the deck; quays water along their water side; water rooms a level a drop
under the dry floors next to them. Gap (study §3): no Grey Havens room has a numeric-id waterfront record; most pier/dock readings are fp:
keys not mapped to frame rooms. Reuse: water_bake lake_bodies(), bank_levels/bank_floors, sea_shore_floors, the docks/decks DOCK_OVER rule.
Mock-ups: mockups/the-grey-havens-before-after.png, the-grey-havens-after-hand.png (today, a first flood rule, a hand entry: 423 sea cells,
the gulf thin). Open: which side is sea south of Harlond (FEAT.257). Outside this ticket: the coast diagnosis' C2 (world mask on Harlond's
city), C3 (110683 reach with no points), C4 (world piers).

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: step 1, the waterfront mapping and the flow precedence
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
