---
id: "FIX.806"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fd895d71ed7d 2026-12-04"
stage: "shots"
branch: "fix/lane7-figures"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.806 on a main checkout with a Godot slot"
prove_by: "keeper_in_view_smoke,room_mobs_smoke,test_fact_owners.py"
---

# FIX.806 — Where a mob or keeper stands: one floor rule and one keeper spot, not two placers
## Goal and scope

One fact, one writer. The player sees the fact below; more than one code path decides it today, and the drift counts show each side being fixed alone when something breaks (the user, 2026-12-02: "I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.").

Done looks like: one owner (named below), every copy deleted or calling it, and a forbid test in docs/contracts/facts.json that fails when a copy comes back.

From the one-writer sweep 2, 2026-12-02; registry row figure.spot (state open, copies listed as `known`). Source: storage/one-writer-1202/SWEEP2.md, finding S6.

Fact and owner: figure.spot (new row in docs/contracts/facts.json; `python3 tools/facts.py who figure.spot`)

## Sweep finding S6 (copied from SWEEP2.md)

- Fact (player): where a shopkeeper, guard or animal stands in a room, whether on a road, in a doorway, behind or in front of
  its counter; the spot changes when MUME's live "who is here" replaces the theoretical mobs (RoomMobs.yields).
- Candidate owner: one floor rule `FigureFloor.allows(view, point, radius)` + one `keeper_spot()` (today the live one:
  RoomOccupantsFloor.clear_floor + RoomLayout.keeper_spot via NotableMobs.anchors_for), used by both RoomMobs and
  RoomOccupants. (Ground height under the spot is FIX.792 / AUDIT F12; this is the spot on the floor.)
- Copies:
  - src/runtime/world/room_mobs.gd:363 stands(): wall margin 1.6 (:57 WALL_MARGIN), roads (MapTerrain.fits_road), stairwells
    by the mob's radius, props (PropSlots.unoccupied). No door clearance, no active-area test here.
  - src/runtime/world/room_occupants_floor.gd:274 clear_floor(): active area, obstacles + PROP_CLEARANCE 0.6, doors
    DOOR_CLEARANCE 1.5, role spots 1.2, wells + STAIRWELL_CLEARANCE 0.3; WALL_MARGIN 1.0 (room_occupants.gd:42). No road test.
  - keeper at a counter: src/runtime/world/room_mobs.gd:424-432 behind the counter (at - front*(back + COUNTER_GAP 0.7)),
    front only against a wall; src/runtime/features/notable_mobs.gd:446-461 anchors_for() + RoomLayout.keeper_spot
    (src/shared/map/room_layout.gd:958): always in front (at + front*reach). Same counter, opposite sides.
  - what is taken: room_mobs.gd:521 taken_in() and :537 counters_in(), notable_mobs.gd:466 taken_in() (the miniature-scale fix,
    "the crowd stood in them", only here), room_mobs.gd:561 band_pieces_in() and notable_mobs.gd:502 band_pieces() with
    BAND_PIECE_HEIGHT/RADIUS/WIDEST copied at room_mobs.gd:554-556 and notable_mobs.gd:493-496 ("as the live crowd's").
  - KEEPER_ANCHORS (notable_mobs.gd:40, by role, guild pieces too) vs COUNTERS (room_mobs.gd, counter/stall only).
- Drift: room_mobs.gd vs notable_mobs.gd 15 lone / 21 lone / 6 together; vs room_occupants_floor.gd 18 / 6 / 3. The miniature
  scale fix and the band pieces' transform landed on one side each.
- Proposed row: {"id": "figure.spot", "sees": "where a mob or person stands on a room's floor, and a keeper at its counter",
  "owner": "src/runtime/world/room_occupants_floor.gd:clear_floor + src/shared/map/room_layout.gd:keeper_spot", "readers":
  ["src/runtime/world/room_mobs.gd", "src/runtime/features/notable_mobs.gd"], "forbid": [{"pattern":
  "const (BAND_PIECE_HEIGHT|BAND_PIECE_RADIUS|BAND_PIECE_WIDEST|COUNTER_GAP|WALL_MARGIN)\\b", "allow":
  ["src/runtime/features/notable_mobs.gd", "src/runtime/world/room_occupants.gd"], "known": ["src/runtime/world/room_mobs.gd"]},
  {"pattern": "func taken_in\\(", "allow": ["src/runtime/features/notable_mobs.gd"], "known": ["src/runtime/world/room_mobs.gd"]}]}.

## Acceptance

- The owner above is the only place that decides the fact; the copies listed are deleted or read it.
- The forbid pattern of row figure.spot has an empty `known` list and passes.
- A drawn check (a test that reads what is drawn) for the fact is named in the row's `drawn_check`.
- Rooms the player sees: pictures of the rooms named above before and after, read by the picture verifier.

## Validation

Named: `python3 tools/facts.py check`, tests/test_fact_owners.py, plus the guards the owner file already has; quick_gate; a picture check on the rooms that show the fact. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Who deletes: new ticket (figures; FIX.792 owns only the height). Game only, no bake.

Proposed fix: one owner, the copies deleted, the forbid test above. Evidence: storage/one-writer-1202/SWEEP2.md (S6); main at fdebc2276.

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none (filed from the one-writer sweep 2)
Implemented: nothing yet; the registry row figure.spot lists the copies.
Validation: none
Next action: a session takes the ticket, reads the owner and the listed copies, and moves them one at a time (delete the copy, drop its `known` line).
Blockers / unverified: the counts and line numbers are from the read-only sweep at fdebc2276; re-read before editing.

Slice 1 (2026-12-04, branch fix/lane7-figures, Lane 7 group B worker):
- Owner: src/runtime/world/figure_floor.gd (new, FigureFloor): free() the one floor rule (active area or its ways, off what
  stands on the floor via PropSlots.unoccupied, DOOR_CLEARANCE off the ways in, out of the wells); taken()/band_pieces()/
  anchors()/doorways() the one reading of the props, scatter, band pieces, counters and doorways, in any frame (the
  miniature's scale fix now for both). Keeper at a counter: RoomLayout.counter_spot() (in front, facing the room), used by
  keeper_spot() and RoomMobs.plan().
- Copies: RoomMobs WALL_MARGIN 1.6, COUNTER_GAP, COUNTERS, BAND_PIECE_*, taken_in, counters_in, band_pieces_in, the road
  test and the behind-the-counter spot deleted (walls now RoomOccupants.WALL_MARGIN); NotableMobs KEEPER_ANCHORS,
  BAND_PIECE_*, band_pieces, placed_circle deleted (taken_in/anchors_for call FigureFloor); clear_floor calls
  FigureFloor.allows (STAIRWELL_CLEARANCE and RoomOccupants.DOOR_CLEARANCE deleted; the wells keep the person's
  PROP_CLEARANCE). Forbid entries in figure.spot: `known` empty; row settled with drawn_check.
- Decided by the worker: the shared rule has no road test (the live crowd never had one; FEAT.303's area sits on the
  road), and theory mobs no longer spill outside the area and its ways (the live crowd never did).
- Tests: room_mobs_smoke (each drawn theory mob passes FigureFloor.allows; the keeper at counter_spot), keeper_in_view_smoke.
- Unverified: pictures of the rooms (no captures for workers); the theory keeper now stands in front of the counter.

Confirmed by the user, 2026-12-04 (relayed by the Coordinator), of Fable's taste calls in the lane 7 review: the keepers stand in front of their counter (the theory keeper moved there from behind it). The user's words:
"Agree, i thought second was already done".
