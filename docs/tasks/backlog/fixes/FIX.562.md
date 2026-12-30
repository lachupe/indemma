---
id: "FIX.562"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
landed: "6cc0c8073423 2026-12-17"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "98eadd96-ad25-5797-8023-ee0843e66119", "Fixer FIX.562", "House kit"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.562 — Three elven tower fronts are unlaid: 1647 north, 1732 south, 1838 east ('the room has no plate on the land'), so the elven tower model never stands there
## Goal and scope

Three tower ways in that the room words make elven towers are never stood by the bake: data/world/mouth_seats.json `buildings`
holds them with `"laid": false, "why": "the room has no plate on the land"`:

- `1647:north` (piece tower, 8 x 8, a hand front: along 0, inside false)
- `1732:south` (piece tower, 8 x 8, a hand front: along 0, inside false)
- `1838:east` (piece tower, 8 x 8)

So bake/building_fronts.py never lays their land or gives them a model (TOWER_PICKS elven -> `ks2_tower_small_elven`, the
user's kept model); the game falls back to the edge's own model (Elven_Lighthouse) or EntranceModels' look. Of the elven tower
fronts only Elostirion (1191) gets the elven tower today. Owned paths: bake/building_fronts.py (lay_all, the plate lookup),
bake/mouth_land.py (the plates), whatever stage writes a room's plate.

## Acceptance

- Every building front whose room is drawn on the land gets a plate, or its unlaid reason names a real cause (the room is
  inside a space, under a roof, on water), never "no plate" for a room that stands on the land.
- 1647 north, 1732 south and 1838 east stand an elven tower model on their side line, door to the room, no spike, the whole
  room judged in a picture.

## Validation

`python3 -m pytest tests/test_building_fronts.py`; one preview bake of the fronts' steps with `--then=capture:1647,1732,1838`
(never while a package runs); quick_gate before hand-over.

## Decisions and evidence

- Found by the Models session's worker on fix/numenorean-after-bake (2026-11-19) while counting tower fronts per culture after
  package m1119h (main 65de2f5fa): elven intact 1 (1191), these three unlaid.
- Why these rooms have no plate is not known yet: check whether they are rooms of a space or a miniature (a tower whose rooms
  are an instance), or rooms the plate stage skips.

## Handoff / resume
1838 east is already cured in the committed bake (reading of 2026-12-24); 1647 north and 1732 south are still open.

Updated: 2026-11-19 (Europe/Berlin)
Commit: none
Implemented: nothing (ticket only)
Validation: none
Next action: find why the three rooms have no plate (mouth_land plates), then fix the class at its source
Blockers / unverified: none

## Narrowed (2026-12-17)

Old-bugs batch 8, narrowed after review: 1647 and 1732 are done (below); 1838 stays open.

- All 20 building rows that main's data/world/mouth_seats.json leaves unlaid with "the room has no plate on the land" are
  rooms of spaces drawn in their own frame (found.json and layout_hand.json spaces). 1647 Light Jetty is in
  space:the-grey-havens, 1732 Windblown Jetty in space:the-grey-havens and space:lighthouse-2, and 1838 Mindon Eldalieva in
  space:valinor. surface.json's plates are the world land's rooms only, so the reason names the real cause: the room is not
  on the world's land. tools/entrance_report.py already leaves such fronts out ("a building entered from a room that is not
  on the world's land: the game stands it at that room's side").
- What stands (edges.json.gz `portal`): at 1647 N (into space:inside-the-lighthouse) and 1732 S (into space:lighthouse-2) the
  elven model Elven_Lighthouse; at 1838 E (into space:inside-the-mindon) the white_tower look of the elven regions
  (bake/edges/portal_look.py). For the two lighthouses the models drawn now are the right ones.
- Open: 1838 E. The review found the user's words of 2026-10-10 (A.18, the thirteen Meshy imports): "new tower to
  replace most of our white towers", then "Take all of them, assess where to use", with the census naming "white tower 2
  (Mindon, Elostirion)". Elostirion took the small elven tower; the Mindon still draws the generic white_tower look.
  Next action: the Mindon's way-in (1838 E into space:inside-the-mindon) draws the new elven tower, by the way-in look's
  rule (bake/edges/portal_look.py), not a hand line; needs a bake.

## Slice 1 (2026-12-17, old bugs batch 9)

- Cause: the look the edge bake gives the Mindon's way in (1838 E, Valinor, a WHITE_TOWER_REGIONS region) is `white_tower`, and that
  look's pool (data/props/imported_pieces.json `entrance.looks`, read by DoorLook.pieces_of() and model_pool.pieces_of()) held only
  the grey Stone_Watchtower. The culture pick of bake/planes/building_fronts.py (TOWER_LOOK elven -> tower_elven) only runs for fronts
  laid on the world's land, and the game draws a front in a space's own frame by the way's `entrance_piece`, so 1838 E drew the grey tower.
- Fix: the user's words of 2026-10-10 (A.18: "new tower to replace most of our white towers") applied to the look's pool: the small
  elven tower (ks2_tower_small_elven) is the `white_tower` look's piece; the grey Stone_Watchtower keeps the plain `tower` look.
  No hand line, no special case.
- Ways of the `white_tower` look on main's edges: 1838 E (the Mindon, gets the elven tower), 1191 N (Elostirion: already the elven
  tower by its laid row's culture pick), 112849 N (a hand model), 87 E (the Dwarven Guard Tower: drawn by its gem, GemStand), 1645 S
  and 113169 N (window looks, Grey Havens and the Tower Hills).
- Needs a bake: the edge bake re-picks `entrance_piece` (bake/edges/portal_look.py). Until then tests/test_entrance_fronts.py
  RealWorld test_every_look_way_has_its_piece_or_no_piece_of_its_look is red on the stale edges (87:east still names the grey tower).
- Picture after the bake: Mindon Eldalieva 1838 from the east, its way in east.

Next action: land with a bake, then a picture of 1838 east (the whole room).

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: rooms unchanged in the landing. 1647 north (1647-side-north, -overview): a lighthouse-type tower on a rock islet in the water, apart from the paved pier, no laid land; 1732 south (1732-side-south, -play-south): the same lighthouse on a rock in the water beyond the pier end; 1838 east (1838-close, -overview): a squat round grey tower on a bare green plate half over the water, not the elven tower. The elven tower model stands at none of the three fronts.

Look at: 1838 east side at eye height

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1647-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1647-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1647-side-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1647-side-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1647-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1647-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1732-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1732-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1732-side-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1732-side-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1732-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1732-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1838-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1838-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1838-side-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1838-side-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1838-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.562/1838-close.png

## Refresh 2026-12-22

The landing 6cc0c80734 left all three fronts unchanged by the verdict of 2026-12-19: 1838 east still shows a grey tower, 1647 north and 1732 south the lighthouse. Next: find which look reaches the way-in pieces of these three; "land with a bake" is over.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: 6cc0c80734. That is the landed commit. Verdict: LAND. The picture check of 2026-12-19 failed after it. Original: <storage>/ticket-analysis-1216/oldbugs-9-review.md.

## Reading 2026-12-24 (no runs, no pictures)

1838 east: already cured in the committed bake. data/world/edges.json.gz has portal entrance_model white_tower, entrance_piece ks2_tower_small_elven, and mouth_seats.json entrances names the same for 1838:east (also in the release bakes from dcf1f2a697, 2026-12-21). At 6cc0c80734 it was entrance_stone_watchtower, so the grey tower in the 2026-12-18 pictures was the old bake; the 2026-12-22 refresh repeats that verdict. By reading, the game draws it: the row is unlaid and in a space frame, so BuildingFront.stand_front() falls back to add_icon() and with_entrance() hands the piece to PortalIcon. Unrun: the game, tests, pictures. Next: a picture of 1838 east. 1647 north and 1732 south: no look reaches them. Both ways carry the hand model res://assets/town/meshy-elven/Elven_Lighthouse.glb (data/overlays/layout_hand.json, space:inside-the-lighthouse and space:lighthouse-2, FIX.57, 2026-10-04), which wins over any look. The acceptance line asks for the elven tower there; the 2026-12-17 review says the lighthouses are right. Question for the user: should the two lighthouses (1647 north, 1732 south) keep the lighthouse model, or get the small elven tower? No code changed; branch fix/562-refix-1224 has no commits.

## Seen on main 2026-12-30 (Bugfixing)

Picture of main bfe3f8e1bf from 1838 looking east (pics-main-bfe3f8e1bf/mindon.png): a white marble tower with arched door and steps, no grey watchtower. This answers the failed look of 2026-12-19 for 1838. The two lighthouses keep their elven lighthouse model (ruled right in the note of 2026-12-17). Left: an independent review with a named check.

## House kit check 2026-12-30

Fix 6cc0c80734 is on main. A picture of 30 December shows the white tower at 1838 east; the lighthouses were ruled right.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
