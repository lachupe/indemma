---
id: "FIX.926"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "4948e2168624 2026-12-05"
asked_user: "2026-12-08 4948e2168624 9337bcf5cc888509 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# FIX.926 — Exits with several targets pair on the first target, not the one that leads back (12 of 62; 6919 up)
Area: exit pairing (`src/shared/rooms/edge_ways.gd`, the pairing of a face with its partner; Python readers that take `to[0]`)
Depends on: none
Owner: Blue Mountains
Branch / worktree: fix/exits-926-924 (on fix/exit-predicate-925; FIX.928 and FIX.927 wait for the seeded map, the user 2026-12-05)

## Goal and scope

Found by the exits audit (storage `exits-audit/FINDINGS.md`) and Fable's review (storage `exits-audit/FABLE-REVIEW.md`), on the user's word, 2026-12-05: "There seem to be muptiple issues with the exits reading, and thus also with baking. doors, connections. Please, do a 1 to 1 comparison". The map parsers lose nothing (30,035 rooms, 85,939 exits, 0 differences); the faults are in the rules that make one edge from two faces.

An exit with several targets (62 in the map) is paired on its first target (the lowest id); in 12 of them another target is the one whose exit leads back. Example: Sinister-looking Cave 6919 up -> [6923, 119854]: the bake makes a one-way climb into Dark Dip (6923) and leaves the real partner 119854:down bent (the user's MAPEDIT.1360 and 1362 are in that cave).
Fix at the source: a face pairs with the target whose exit leads back, else the first; one rule, a contract test.

## Acceptance

- Every several-target exit with a target leading back is paired with it (contract test: 0 left).
- 6919:up pairs with 119854:down.

## Validation

The contract test; tools/quick_gate.sh; an edge bake compared with today's (only the named sides change).

## Decisions and evidence

- 2026-12-05, coordinator: filed as a clear bug (no user decision needed); starts after Cities' doorfit (P0) lands, which touches the same edge files.

- 2026-12-05, Blue Mountains: one owner, ExitRule.far() (src/shared/map/exit_rule.gd; mirror bake/exit_rule.py far(), parity rows `far`
  in tests/fixtures/parity/exit_rule.*, rooms 7 and 8 the case). RoomWays.far_end() is the catalogue's view (its exits as discovery
  shows them) and asks the owner; EdgeWays._faces()/_pairs() pair through it unchanged. Facts row exit.far forbids taking the first of
  ExitRule.targets()/of_room()/exit_rule.targets(). Drawn check MapEdges.test_the_baked_edges_pair_an_exit_with_the_room_leading_back():
  on c55264ec7's edges it finds the 12 (skipped NEEDS BAKE while 6919 up pairs with 6923).
- Left for a ticket: bake/room_reading.py (readings' neighbours, mm letter graph) takes `targets[0]` of a several-target exit too;
  the readings, not the edges, and a stamp input: not changed here.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: fix/exits-926-924
Implemented: ExitRule.far() in both languages; far_end() asks it.
Validation: test_exit_rule (parity, drawn check skipped until the bake), test_fact_owners, exit_rule_smoke (gate).
Next action: the bake; then the drawn check must pass (6919:up|119854:down).
Blockers / unverified: none

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: the words ask that 6919 up pair with 119854 (whose down leads back), not a one-way climb into Dark Dip 6923; all five pictures (6919-up, play-north, play-south, overview, close) show only the cave floor of 6919 with a CLIMB marker and up arrow at its north wall; the room above is not drawn, so which target the climb reaches cannot be read
Missing view: rooms 6919 and 119854 together: side view at the north wall of 6919 with the upper storey drawn, showing the climb arriving at 119854's way down (not at Dark Dip 6923), daylight; or prove by the drawn check 6919:up|119854:down in test_exit_rule after the bake
