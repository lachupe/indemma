---
id: "FIX.534"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "98eadd96-ad25-5797-8023-ee0843e66119", "House kit", "Tickets Verification"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.534 — Wall follow-ups after FIX.532
## Goal and scope

What FIX.532 (walls of towns and places) traced and left. The two-layer walls redesign (branch fix/two-layer-walls, Fable worker) may absorb
parts of this: check it before starting any item.

1. Arch flanks in a place's kit (FIX.532 root cause 3; Gabil Felak 68, Zaram Durinul 66: "even non dwarven one"): the flank of an arch is
   `town_wall` plain stone (35 flanks), not the place's kit. `bake/side_compose.py entrance_rule()` (R2) names it; the edge bake gives a
   street's way no kit facts (`KitFace.of()` closure `none` returns {}), so `side_kits.decide()` never asks the kit's gate. An edge-bake
   change: a way with an arch in a built place gets the place's kit facts.
2. 107 unmeasured city sides: the `city` bucket of tools/place_walls_census.py, sides with no exit the room's own builders draw (Tharbad's
   stated town wall 82 of them); no census measures them. One drawer (the bake lays the stated town wall like every other side) would let
   the census hold them.
3. 51 low-course sides (`course_gap`, a course lower than 1.0 over 2 units or more): Bree's tower top 117647 (four sides, a tuft and
   nothing else, floor 13.8, no parapet), Fornost 104228 east and 104206 west, the Bruinen path 111186 south; other places 39 (ruins
   38006-38008, a space in Rohan 8).
4. MAPEDIT.818 and MAPEDIT.822 (Tharbad 11511 west, 11566 north and south): the `city` list's stated wall; FIX.532 found walls standing
   round 11566 from above, the holes not found: needs a look at eye level, likely part of item 2.

## Acceptance

- A way with an arch in a built place is flanked by the place's kit wall with its gate, not `town_wall`.
- The `city` sides are measured by the census and held by its ratchet (tests/place_walls_ratchet.json); `course_gap` falls from 51.
- MAPEDIT.818 and MAPEDIT.822 are checked at eye level and closed or given their own fix.

## Validation

tools/place_walls_census.py before and after; tests/test_place_walls.py; preview bake (edges for item 1, sides for the rest); captures off
screen of 66 west, 68, 117647 and 11566.

## Decisions and evidence

Source: docs/tasks/backlog/fixes/FIX.532.md ("Left over"). No decision taken here.

## Handoff / resume

Updated: 2026-11-15 CET
Commit: none
Implemented: nothing; the ticket collects FIX.532's left-overs.
Validation: none
Next action: check fix/two-layer-walls for what it absorbs, then item 1 (edge bake).
Blockers / unverified: none

## Triage 2026-11-30

Verdict d (still open, never worked): Never worked (Commit: none). FIX.535 measured part of item 2 (the city bucket 107 to 11); items 1 (arch flanks in a place's kit) and 3 (51 low-course sides) untouched; MAPEDIT.818/822 eye-level look still owed. Owner: cities/walls. Table: docs/tasks/triage-stale-1130.md.

## State (2026-12-17, old-bugs batch 8)

Measured on main's world (`python3 -m bake.tools.place_walls_census --world data/world`, main 7f49e8f56a):
- Item 2 is done. The `city` bucket is 0 in every group, and the ring rows (ring_missing, ring_inner, ring_on_exception,
  gate_missing, exit_bare, town_no_ring) are all 0.
- Item 3 meets its acceptance: course_gap is down from 51 to 47 (towns 10 + 1, other places 32 + 4). Bree 117647 has one
  side left (west 2.5) of four, Fornost 104228/104206 are gone, the Bruinen path 111186 south has 2.75 left and Rohan has 7.
- Item 4 is done: MAPEDIT.818 and MAPEDIT.822 are closed.
- Item 1 is left. The edge bake now gives a street's way kit facts (kit_a/kit_b; bake/side_pieces/side_kits.py decide()).
  But bake/side_pieces/side_compose.py entrance_rule() R2 still flanks an arch named in the words with `town_wall` (or a
  wall the words name), never the place's kit. Six archways in kit places draw a free arch frame: 17283-17286 (mannish),
  1685 N and 8050 N (elven). These come from the `entrances` rows of side_pieces.bin's header. The Blue Mountains cases
  (66, 68) are now natural rock with no kit (ADR 0166). A kit flank needs the kit's modules beside a street way, but kit
  layouts are whole sides only (side_kits.layout()). That makes it a design across the sides stage. The ticket stays open
  for item 1 only.

## Item 1 checked 2026-12-24: needs the user's decision

No code changed; fix/534-refix-1224 stays at 95d38da78b. Nothing run (no Godot, tests, bake, screenshots); read from this worktree's data/world (edges.json.gz, side_pieces.bin). Of the six archways, 17283-17286 (mannish) now lay the mannish kit wall and gate (frame kit_doorway, inside_only under a building model). 1685 north and 8050 north (elven, open sky, stone sides) still draw a client arch in a course of town_wall pieces. The edge bake already gives both the elven gate doorway and kit facts; side_kits.decide() does not lay it because a stone side of the open land is a course (ADR 0135, FEAT.271 step 5; tests/test_open_world_kits.py). The first acceptance line asks for kit walls there, against that rule, so it needs the user's word, not a sides-stage design.

## Question for the user

- The elven archways at rooms 1685 (north) and 8050 (north) stand in open air, with plain town-wall stone beside the arch. Your rule of 2026-11-25 says no kit walls in the outside world. Keep that rule and close this item as is (recommended), or make an exception so these two get elven kit walls and the elven gate?

## Note 2026-12-24

The user to the verification session, 2026-12-24, on the archways at 1685 north and 8050 north: "They should be elven. Send to house kit anyways. He is reworking the city". So both get elven walls and gate (an exception to the open-world kit rule, ADR 0135), and House kit does it. Rooms: 1685 (Grey Havens, "an open space lies north through a small arch") and 8050 (Rivendell, "A white, graceful archway leads towards another section of the Last Homely Home").

## House kit, 24 December: the user has answered item 1

The user: 'They should be elven. Send to house kit anyways. He is reworking the city'. The block on the user is lifted. Rule and exception built on fix/elven-arches-534-1224 @ a8e82dca6c (gate passed, needs a bake, not yet reviewed). It lays the old grey elven kit; before it lands it gets the new elven wall and gate models of FEAT.748, a low small arch for Crab Lane and a carved arch at 105212.

## House kit check 2026-12-30

Fixes a8e82dca6c and 7d1d431d78 are on main. In tonight's world 1685 north and 8050 north wear elven walls and gates, which the review of 29 December still missed. MAPEDIT.818 and MAPEDIT.822 are done, test_place_walls passes. No new picture.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
