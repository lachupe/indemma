---
id: "FIX.2486"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ost-in-Edhil worker"
verification: {"visual": "From 13361 looking north and 13367 looking south the water of 13386 is seen past the rail with no wall across it"}
topic_plan: "self"
fast_check: "tests.test_open_span_sides"
deep_check: "tests.test_cave_shell_corners, open_rock_sights_smoke"
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29"]
stage: "in-progress"
branch: "fix/edhil-deck-sides-1231"
worktree: "mume3d-edhil-banks-wet"
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-edhil-banks-wet", "branch": "fix/edhil-deck-sides-1231", "started": "2026-12-31T19:08:38Z"}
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
  13361 south within 2 cm of the corner where 13362's own wall stands, which the measure leaves out.
- The walked line, links, ways out, arrows and Discovery's sights are the same as before; no hole and no fold in the three storeys' rock.
- 13385 loses 5.6 of 83.9 square units of ground at its closed north end, behind the bank; nothing nearer its middle than 2.4 changes.

## Handoff / resume

Updated: 2026-12-31
Commit: fix/edhil-deck-sides-1231 @ 055dd67115, on origin/main 7905a77fa8
Implemented: the wall half and the rock half; the narrow-overlap crash the architect found is guarded and tested
Validation: the cave shell, edge, way and room fact modules pass in Python; facts and lint pass. No landing gate, Godot run, picture or bake yet
Next action: the architect's review, then one landing gate on the tip and the hand-over for the next planned bake
Blockers / unverified: how it looks in the game; both halves land together or not at all
