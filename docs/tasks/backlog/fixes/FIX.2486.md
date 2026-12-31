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
Constraints: ADR 0610 (the sides of the cut are rock, open only where the hollow goes on); FIX.1700 (a roofed span keeps its walls); the next planned bake only.

Fact and owner: the side's closure, bake/room_rules/side_records/boundary.py open_span(); the rock beside the deck, cave.deck_over_water

## Acceptance

- From 13361 looking north and from 13367 looking south the water of 13386 is seen past the rail, with no wall across it.
- From 13386 looking north and south no flat wall stands across the channel over the decks.
- No look from the decks ends on nothing, and none reaches the grotto 13385 or a hidden way.
- Every other bridge keeps its sides (112622 over a flooded corridor among them).

## Validation

Capture rooms: 13361, 13367, 13386

tests.test_open_span_sides; tests.test_cave_shell_corners and open_rock_sights_smoke once the rock changes; a look in the baked game.

## Decisions and evidence

- The decks get the walls of an ordinary closed room side: open_span() opens a bridge's long sides only under the open sky.
- Taking the walls off is not enough. Rays from both decks through the landed rock (storage/topics/edhil-1230/decks_sides_rays2.py, 700 a side):
  82 to 98% end within 1 unit past the side, at most 2% meet the water, 1.1 to 2.7% end on nothing, nearly all in the top 0.2 units.
- Reach of the wall rule on the landed world: 13361 and 13367 only.
- OPEN, the architect's: whether the rock beside a deck opens where the water goes on. It changes ADR 0610, decision 2.

## Handoff / resume

Updated: 2026-12-31
Commit: fix/edhil-deck-sides-1231 @ 2cd39a6153, WIP
Implemented: the wall half, open_span() over open water underground
Validation: test_open_span_sides (9) and seven neighbouring edge and room fact modules pass; no gate, no bake, no picture
Next action: the architect decides on the rock
Blockers / unverified: the wall half alone shows rock instead of masonry; do not land it alone
