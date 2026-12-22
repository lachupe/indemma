---
id: "FIX.73"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.73"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1759-1797"
closed: "2026-11-28"
---

# FIX.73 Piers, jetties, quays and docks drawn as paved walled yards

## Current triage

Quay/pier work partly implemented; remaining waterfront kit/boat/steps and presentation need focused follow-up.

Evidence: ["TODO.md:1759 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1759–1797

- **FIX.73 Piers, jetties, quays and docks drawn as paved walled yards** (F M · U H · I M · C M) *the user, screenshot
  2026-10-04 at Fishing Pier (#1618, Grey Havens)*: "it totally does not look like a pier. What can we do? Do we have
  models for that? Special flag for such rooms? No output of the room description reading on such special rooms?"
  Reading, proposal, agreed split, built (47206d2c; second step branch fix73-decks2) and the open questions with what was seen, 2026-10-04..08: history in docs/history/todo-done-2026-10.md
  **Approved by the user (2026-10-04):** "Yes, please do at least this two things": piers, jetties, docks and landings
  as plank decks over water, quays as a stone edge with the water along one side. Map Editing builds it together with
  FIX.69(a)'s sea edge, reading the place kind and ground from the readings (agreed with Map Analysis).
  Agreed with Map Analysis: the place kind and the ground come through a small generated layer of Map Editing's own,
  tools/readings_place.py -> data/overlays/readings_place.json (a `place` field), modelled on tools/readings_mist.py
  (quoted rows only, evidence per room, OverlaySchema constant and validator, MapOverlay.DEFAULTS entry under
  readings.json, a python test).
  **Built, landed 47206d2c (Map Analysis, 2026-10-04), with FIX.69(a):** a pier, jetty, dock or
  landing on land under the sky is a deck over water (14 rooms: "bridge:pier" planks on pilings with no rail, or
  "bridge:jetty" a mole of dressed stone; no walls but doors, no house fronts, water under the deck across the cell); a
  quay keeps its street floor and gets a stone face, coping and bollards along its open water sides (Grand Quay 1651
  west). readings_place.json's water sides now include the sides with no room across and no way through (the Grey
  Havens' gulf has no rooms); 37 waterfronts. Nothing looked at yet: a capture needs the user's OK.
  Open questions (answered below): (1) 12 of the 18 quays read planks as their ground (the Grey Havens' Fish Quays 1660/1664/1723/1724,
  Ferry Quay 1661, Herb Quay 1662, Textile Quay 1726, Grand Quay 1727, Small Ship Dock 1721, Broad Pier 110637; Upon the
  Lamplit Quay 95764; Tharbad's On the Docks 119659): they get the stone edge as approved; should a plank quay be a
  timber wharf (planks to the edge on pilings) instead? (2) Landings and docks that are rooms of water (The Natural Pier
  on Celebrant 17143, A Small Pier 113467, A Ruined Log Dock in the River 105885, Small Landing 118302) keep their water
  and get no deck: want a deck standing over the water there too? (3) Indoor or underground waterfronts (By the
  Stinking Pool 4015, Tharbad's A Landing 11653, the cave's Landing 110036) keep their walls, no deck or edge: leave
  them? (4) Left out of the data as no waterfront: 8 landing places with no built ground (6220, 6221, 8557, 11640,
  12825, 13448, 21601, 105269), On a Landing 5615 (a stair's landing), The River Bank 11553 (its quay is south of it):
  right?
  **Seen 2026-10-08 (branch havens, off screen):** the Fishing Pier reads as a plank pier on posts, the Fish Quays as
  timber wharves (/home/aza/mume/captures-2026-10-08/havens/FIX73-1618-before.png, FIX73-1724-before.png). Seen and
  fixed: the water under the pier drew its bank along the pier's water sides, a straight green strip under its east
  edge; MapPresentation.water_edges() now counts a waterfront deck's sea-edge sides as water (FIX73-1618-after.png).
  The strip on its west side stays: a room stands there (Rocky Crag 1619), and a bank against land is the rule.
  **Answered by the user (2026-10-04):** (1) "Timber wharf where it says planks": the 12 plank quays become timber
  wharves (planks to the water's edge on pilings, no stone face); the stone edge stays where the words say stone or name
  nothing. (2) "Yes, a deck over the water" for the four rooms of water. A ruined log dock looks ruined by its words.
  (3) "Give them a small landing": a short plank or stone landing at the water inside, walls kept, no sea outside.
  (4) Left as is: the 8 natural landing places, the stair landing 5615, The River Bank 11553.
  **Second step built (branch fix73-decks2, 2026-10-04; headless, nothing rendered or looked at):**
  open sky. (4) unchanged. Left: the reeds and stumps the words put in 17143 stand on its deck; the look is unseen.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Branch: mume-da/night-waters
Commit: on this branch (records only; nothing of this record's code changed tonight)
State: open, with the diagnosis; what is left is props and ground-shader work outside tonight's water package.
Checked headless tonight (MapRoomView children after a build, the shipped layers): every deck of the record is built
(Fishing Pier 1618 "pier", the four rooms of water 17143, 113467, 105885, 118302 as decks; the quays, wharves and inside
landings by waterfront_smoke, green). What is still wrong:
1. Things of the land standing on a deck over water. The Natural Pier on Celebrant (17143) has `stumps` and `reeds`
   on its planks at the deck's height (Props/stumps at (-5.7, 0, 6.4), Props/reeds at (-5.5, 0, 4.1)); A Ruined Log
   Dock in the River (105885) has `ruins` on its deck. Cause: the word rules of data/props/rules.json seed them from the
   room's words: `stumps-desc` matches "Formed by a mossy fallen tree, this pier extends into the River Celebrant" (its
   `not` spares a fallen tree that is a bridge, not one that is a pier), and `reeds-desc` matches "A light boat made of
   reeds" in the contents (its `not` names "made of reeds", apparently not applied to the contents); the placement
   (MapProps) puts an "edge" prop on the deck's floor as on land. Options: (a) in rules.json, `stumps-desc`'s `not` also
   spares a fallen tree that forms a pier (`\bfallen (?:tree|trunk|log)\b[^.]{0,40}\bpier\b`) and `reeds-desc`'s
   `not` is applied to the contents; (b) MapProps leaves land props off a waterfront deck over water (deck_front set,
   terrain WATER/SHALLOW) or puts them on the water across a side, as it does a boat (water_slot()). Recommendation:
   (b), a rule for the class, plus (a) for the words. Both are in data/props/ and MapProps, owned by the props workers
   tonight (off limits to this package): for them.
2. Dark strips along a deck's water sides. Off screen tonight (storage/captures-2026-10-15-waters/FIX74-1707-after.png)
   the stone jetty At the End of the Pier (1707) shows an olive-to-dark band along its north and south edges, the water
   sheet under the deck drawn with a bank there, although MapPresentation.water_edges() counts both sides as water
   (sea_edge, nobody across). Likely cause, not proven: the floor's nine-cell grounds (GroundEdges.cell_grounds(), the
   shader's water_field()/land_cells) take the empty cells beyond the jetty's water sides for land. That is src/ground
   (off limits tonight): for the ground owner, with a capture of 1707 and 1618 before and after.
3. "waterfront kit/boat/steps" of the triage: nothing more specific is recorded; the open look items are 1 and 2.
Rooms to look at: 17143 (stumps and reeds on the planks), 105885, 1707 (strips).

Capture rooms: 1618
