---
id: "FIX.2486"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "From 13361 looking north and 13367 looking south the water of 13386 is seen past the rail with no wall across it"}
topic_plan: "self"
fast_check: "tests.test_open_span_sides"
deep_check: "tests.test_cave_shell_corners, open_rock_sights_smoke"
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29"]
landed: "494983432e16 2027-01-01"
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2486 — A bridge over a cave's open water stands between full walls: its long sides hide the water (13361, 13367)
## Goal and scope

Request: the user, 2026-12-31, asked "may I start on the bridge walls, on a separate branch and without an extra bake?" answered "Continue".
Outcome: from the decks of 13361 and 13367 the water of 13386 is seen as one stretch. Silverwork, chains, lamps and the panel are not in it.
Depends on: MAPEDIT.1813 (landed, its visual acceptance waits on this).
Constraints: ADR 0610 as revised by ADR 0617 (the sides of the cut are rock, open only where the hollow goes on); FIX.1700 (a roofed span keeps its walls); the next planned bake only.

Fact and owner: the side's closure, bake/room_rules/side_records/boundary.py open_span(); the rock beside the deck, cave.water_past
(bake/cave_shell/rooms.py water_past()) and cave.deck_over_water

## Acceptance

- From 13361 looking north and from 13367 looking south the water of 13386 is seen past the rail, with no wall across it.
- From 13386 looking north and south no flat wall stands across the channel over the decks.
- No look from the decks ends on nothing, and none reaches the grotto 13385 or a hidden way.
- Every other bridge keeps its sides (112622 over a flooded corridor among them).

## Validation

Capture rooms: 13361, 13367, 13386

tests.test_open_span_sides, tests.test_cave_shell_overhead, tests.test_cave_shell_corners, open_rock_sights_smoke; a look in the baked game.

## Decisions and evidence

- The decks get the walls of an ordinary closed room side: open_span() opens a bridge's long sides only under the open sky.
- Taking the walls off is not enough. Rays from both decks through the landed rock (storage/topics/edhil-1230/decks_sides_rays2.py, 700 a side):
  82 to 98% end within 1 unit past the side, at most 2% meet the water, 1.1 to 2.7% end on nothing, nearly all in the top 0.2 units.
- Reach of the wall rule on the landed world: 13361 and 13367 only.
- The architect, 2026-12-31 (board d3dfda8e0f5d): the rock opens toward the connected water, up to the bridge's ceiling, by geometry and
  connectivity, never by a room list. Recorded as ADR 0617.
- Reach of the rock rule: of 629 cave frames 16 have a bridge, and only 13361 (north) and 13367 (south) match, both toward 13386.
- In memory, before and after, 700 looks a side (tools and results in storage/topics/edhil-1230): rock within 1 unit past the side 82 to 20%
  (13361) and 90 to 20% (13367). The architect's own measure on the final rock: 14 of 14 looks to the other bridge clear, no rock in any of
  70 looks to the water, 7 of them meet the rail. The outer sides stay closed.
- Looks that end on nothing, up to the real ceiling at 4.5: one on each open side, both diving under the far bridge into its water, and one at
  13361 south. The reviewer showed that this one meets the hewn corner of 13362 0.6 units before the side, so the next bake must keep that corner.
- The same as before: links, ways out, the walked line, arrows and Discovery's sights; no hole and no fold in the three storeys' rock.
- Changed: the rock, the two sides, and the grotto's play zone. 13385 gains one standing cell in each of two rows and loses none; its stand
  point stays. With the southern route cut, the ground a body reaches from its middle goes from 79.06 to 74.38 square units (-5.9%), the nearest
  lost point 2.88 from the middle; the channel 13386 goes from 128.25 to 225.75. The two share no point, at least 1.75 units of rock between.
- Reviewed by a fresh reviewer and the architect (storage/topics/edhil-1230/2486-final-review.md): cleared for one landing gate.
- Fault found after the first hand-over (022ced99e1): these checks took the ceiling at 4.5, but the client draws flat boards at 3.93 whose trim
  ends at 4.28. The rock's lip met the side at 4.5, so 97 of 600 looks from the water passed through the slit, at each bridge. Fixed in
  5b2239d823: the lip starts at 4.0 (MOUTH_ROOF) and ends behind the ceiling's face. With the drawn ceiling 0 of 600 looks are lost at either
  bridge. One of 1400 looks in all directions from the water meets a 0.01 hairline at the east bank, the same in the unchanged rock.
- The rule it rests on, in every ceiling finish: an open side is closed outward from the common edge, 3.93, up by at least 0.35.
  ceiling_opening_smoke holds it (1805 checks).

- Landed with package bake0101b. The look in the baked game, 2027-01-01, five views (storage/topics/edhil-1230/2486-after-bake/look.md): no walls;
  each bridge sees the other over the water, and both are seen from the water. Fault left: a dry trench in the bank beside 13361's water, FIX.2522.

### What the bake does (bake rules 8.2 and 8.5)

- Steps woken (python3 -m bake.needs): 3l, 3, 3r, 5, 6e, 6c, 6w, 7k, 8s, 8. In package bake1231b these took about 400 s, 7k 256 of them, 8 70
  and 8s 67. A later step runs again only where its input changed; the side pieces (7s, 143 s there) read the changed sides. It goes with the
  next planned bake, so it asks for no bake of its own.
- Must stay equal: every way, link and arrow, Discovery's sights, all other caves and all other sides.
- Changes: the sides 13361 north and 13367 south (no wall); the cave shell of storeys 0 round 13386 and the ground maps of its rooms; the play
  zone of 13385.

## Handoff / resume

Updated: 2027-01-01
Commit: fix/edhil-deck-sides-1231 @ 521554661a, on origin/main 7905a77fa8; replaces 022ced99e1
Implemented: the wall half and the rock half; the narrow-overlap crash is guarded and tested; the lip ends behind the drawn ceiling
Validation: the landing gate passed on the tip (40 Python modules; ceiling_opening, architecture, overlay_source and scripts_compile smokes).
No picture or bake yet
Next action: House Kit New joins it to integration/shared-bake-0101, which holds 022ced99e1; then the look in the baked game
Blockers / unverified: the joined rock with FEAT.925 and FIX.2246 is not tested; how it looks in the game; both halves land together or not at all

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
