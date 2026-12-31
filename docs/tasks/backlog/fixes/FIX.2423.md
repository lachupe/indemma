---
id: "FIX.2423"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "Observed outcome"}
topic_plan: "self"
fast_check: "covering smoke"
deep_check: "integration check"
stage: "handed-over"
branch: "fix/cave-shell-c-1231@3d030a695d"
worktree: "mume3d-bf-2143"
stage_note: "Cure pushed, not landed; needs FIX.2412 on main (in integration/bake-1231). open_rock_sights_smoke red then green on a rented probe. Owed: gate --landing on the real branch, a view with Discovery on. Runtime only."
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2143", "branch": "fix/cave-shell-c-1231@3d030a695d", "started": "2026-12-31T09:54:24Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "3d030a695d", "verdict": "land", "check": ["open_rock_sights_smoke"], "source": "<storage>/topics/bugfixing-1230/review-348.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2423 — With Discovery on, the cave shell's mask uses one cell for a room bigger than a cell or off the grid
## Goal and scope

Found 2026-12-30 while correcting FIX.2412, not asked by the user; from reading the code and counting rooms, not seen in the game.
With Discovery on, the cave shell shows only round rooms the player has found, through a picture of cells the shader reads. For the
storey the player stands on, `CaveShellCells` marks one cell for each room (`cell_of`). Of about 3850 rooms with a shell, 135 stand on
more than one cell and 199 lie off the grid. For those the rest of the room's own cells take their state from a neighbour: rock over
part of a room already found may stay hidden, or a cell of a room not yet found may show.
Outcome: every cell a room stands on carries that room's state, on the own storey as FIX.2412 already does for a linked one
(`layout.cells_under(id)`); only truly empty cells take a neighbour's state.
Depends on: FIX.2412 (it writes the shared function).
Constraints: ADR 0011 (nothing unknown is shown), ADR 0610. With Discovery off nothing may change.

## Acceptance

- With Discovery on, a found room of two cells beside an unfound one shows whole, and no cell of the unfound room shows.
- With Discovery off the picture of cells is the same as before.

## Validation

`open_rock_sights_smoke` gets a room of two cells and one off the grid on the own storey, read from the final picture.

## Handoff / resume

Updated: 2026-12-30
Implemented: nothing yet
Next action: use the linked storey's marking for the own storey once FIX.2412 has landed
Blockers / unverified: the counts come from today's baked map; the fault has not been seen in a picture

## Independent review 2026-12-31 · 3d030a695d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 3d030a695d
- verdict: land
- check: open_rock_sights_smoke
- source: <storage>/topics/bugfixing-1230/review-348.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
