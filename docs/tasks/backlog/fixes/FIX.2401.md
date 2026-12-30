---
id: "FIX.2401"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ost-in-Edhil worker"
verification: {"scenario": "Water open under decks and to level banks; every dry roof under a built room closed; no rock through a floor"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell_overhead tests.test_cave_shell"
deep_check: "tests/test_cave_shell_shipped.py and an in-memory before/after of every frame with a built room over a cave"
review: {"reviewer": "edhil_c1_review", "model": "Codex GPT-6.3 Astra high", "day": "2026-12-30", "sha": "f3b2679f8876", "verdict": "land", "check": ["test_cave_shell_overhead.py", "test_cave_shell_ways.py"], "source": "storage/topics/edhil-1230/c1-resolution.md and c1.md", "held_by": ["edhil_c1_review"], "answers": "Raised low roof, kept bank bounds and clipped all 15 faces, closed south ray gap, checked each height per way, restored dry controls, corrected evidence and bake costs, tested loaded bridge facts. Original reviewer lifted all seven findings.", "topic": {}, "recorded_by": "01a2c13c-3375-7841-aaf7-c541898cc20f"}
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "mume-e7"]
stage: "handed-over"
branch: "mapedit/edhil-workshops@5a45d561bf"
worktree: "mume3d-shell-water"
stage_note: "Lands only inside the joined branch mapedit/edhil-workshops with MAPEDIT.1813, FIX.2401, FIX.2408 and FIX.2412, in the next normal package. Reviewed: land. Gate passed, handover_check ok. The look in the game after the bake is still open."
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-shell-water", "branch": "mapedit/edhil-workshops@5a45d561bf", "started": "2026-12-30T21:47:00Z"}
---

# FIX.2401 — A cave's water opens to the bridge and the banks built over it, and no rock stands through their floors
## Goal and scope

Request: the user, 2026-12-30, to "Do you agree to that workshop move, on condition that the lid can be opened?": "Yes, this
looks like exactly the right solution". The architect of the topic, 2026-12-30 (board d43d12c6fb7a): "General water opening
under decks and adjoining banks with level exits, exact plane clipping and sealed dry roofs. Prove with in-memory tests on the
trial and map-wide controls for all affected rooms. Check slivers, bank sightlines, 13385 seam and chute. No room-specific code."
Outcome: the rock shell reads what stands over it by height, not by the storey's number. A cave's water is open to the bridge
straight over it. A built room a level exit joins at nearly the same height is a neighbour at that height, whatever its storey.
Every other built room over a cave has a closed rock roof under it and no rock through its floor.
Not in it: the move of the Ost-in-Edhil workshops (its hand entries come after the review of this), the water's fall at the
chute 13379, the flight of steps, any bake.
Depends on: none. The topic's plan is docs/plan/ost-in-edhil.md.
Constraints: ADR 0095, FIX.1769 (the roof stands under the floor of the room above), the rules of the bake 1.4, 1.8, 2.6 and
3.4. The two-dimensional field, the ribs and the walked ways stay as they are.

Fact and owner: `cave.under_built` (bake/cave_shell/mesh.py:under) changes; it reads `room.bridge` (settled). New:
`cave.level_with` (which built room is beside a cave at its height) and `cave.deck_over_water`.

## Acceptance

- Under a bridge straight over a cave's water nothing of the rock stands between the deck and the water in the water's cell.
- A level exit between a cave and a built room of the next storey, less than half a storey apart in height, is an open way with
  rock closed round it, as between two rooms of one storey. Further apart it stays as it was.
- No face of the shell stands in the room of a built room above it: exact on its footprint and on the plane under its floor.
- The hollow under every built room above is closed. (That the bake's own check looks there too moved to FIX.2407: it shows an old
  gap in Moria that would stop the bake.)
- The dry half under a bridge has a rock top, so that nobody looks from the deck into a dry cave.
- Map-wide: a place with no built room over or beside a cave on another storey gives the same bytes as before.

## Validation

Fast: tests/test_cave_shell_overhead.py, tests/test_cave_shell.py. Deep: tests/test_cave_shell_shipped.py and the before and after
of every shell frame with a built room over a cave, in memory. No bake: the first picture comes with the coordinator's next bake.

## Decisions and evidence

- ADR 0610 holds the rule. Numbers and limits: <storage>/topics/edhil-1230/c1.md, scripts c1_*.py and m_*.py beside it.
- 2026-12-30, worker: a room filled with water to its roof (UNDERWATER) keeps its roof under a bridge.
- 2026-12-30, the independent review of fd4d31f10420 said HOLD (<storage>/topics/edhil-1230/c1-independent.md). Corrected: a roof
  lower than the bridge goes too; rock and hill leave a bank's room; the rock beside a bridge reaches the roof that was built, so no
  gap is left where the water falls away; nearness is asked of each way; a hall of the cave's own storey keeps its shape (the gap
  it had there is FIX.2417). The run over all 608 frames also found a false bank at a cave mouth (100838), corrected too. 13368 is a platform with no water under it, not a third bridge.
- 2026-12-30, worker: the narrower hole check went to FIX.2407; the floor strip at openings, old and new alike, to FIX.2408.
- FIX.2412: underground the game does not draw the water's storey from a bridge over it, nor the banks from the water. No picture yet.

## Handoff / resume

Updated: 2026-12-30
Commit: branch fix/2401-shell-water-under-decks
Implemented: exact cut by the floors above, open water under a bridge, banks by height, the rock step under a bank's floor.
Validation: tools/quick_gate.sh --landing on the tip; every shell frame of the map before and after, in memory.
Next action: the architect's answer to the corrected HOLD, then the coordinator's next normal bake. C2 (the workshops' hand
entries) only after FIX.2412 too.
Blockers / unverified: no picture before a bake.

Bake (rules 8.2 and 8.5), only as part of the next normal package:

- Steps that run once: 5 the land (745 s for the whole step), 6c the cave shell's members (8 s), 7k the cave shell (270 s). These
  are the full costs in docs/current/bake-steps.md, not a forecast for a kept run. 5 and 6c wake only because rooms.py is their
  code too.
- Outputs that must stay equal: all 40 land files and the store rows of 5, the `shell_room` and `shell_frame` rows of 6c, the play
  zones and the shell way kinds of 7k. What 5 and 6c take from rooms.py (the shell's floors, members and ice floors) is the same for
  old and new code on today's map.
- Outputs that change: `cave_shell.bin`, only in storeys whose rock a built room of a higher storey stands over or beside:
  43 of the map's 807.

## Independent review 2026-12-30 · f3b2679f8876 · edhil_c1_review

- reviewer: edhil_c1_review
- model: Codex GPT-6.3 Astra high
- day: 2026-12-30
- sha: f3b2679f8876
- verdict: land
- check: test_cave_shell_overhead.py, test_cave_shell_ways.py
- source: storage/topics/edhil-1230/c1-resolution.md and c1.md
- held_by: edhil_c1_review
- answers: Raised low roof, kept bank bounds and clipped all 15 faces, closed south ray gap, checked each height per way, restored dry controls, corrected evidence and bake costs, tested loaded bridge facts. Original reviewer lifted all seven findings.
- recorded_by: 01a2c13c-3375-7841-aaf7-c541898cc20f
