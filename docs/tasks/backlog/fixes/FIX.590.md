---
id: "FIX.590"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.590 — Verifier red: Engine error `Dictionary is in read-only state` from LayoutPipeline.drop_no_exits() on every map load
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

exit_teardown_smoke is red on `the land loaded and drawn: no engine error (2: Dictionary is in read-only state.)`; the error prints in found_equivalence, found_fresh, hand_edits_hold, hand_lines_fresh, height_invariants, local_spaces, meshy_looks, miniature_ground, space_shell and way_kit too. Backtrace: `erase` under LayoutPipeline.drop_no_exits() (src/shared/map/layout_pipeline.gd, `exits.erase(...)`) from load(): the catalogue's room dictionaries are read-only there, so the ways meant to be dropped are probably not dropped either (check the reds that read exits: vertical_entrance, local_spaces).

Landing guess: 219515da2 `no_exits folded into LayoutPipeline (the bake reach ceiling)`, 2026-11-17.

## Acceptance

- exit_teardown_smoke green; no `read-only state` line in the map tier.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-21 CET
Commit: 147b2466b (branch fix/590-drop-no-exits)
Implemented: LayoutPipeline.drop_no_exits() no longer erases in place; a room that loses a way is a copy in a rooms table of the catalogue's own (and its layout's when it reads the same table); the shared table is never written
Validation: quick_gate exit_teardown_smoke no_exits_smoke green; found_fresh, hand_edits_hold, found_equivalence, hand_lines_fresh: no `read-only state` line, their other reds the same as 69ae7bd64's (FIX.592, FIX.593); plain quick_gate passed
Next action: land (tools/land.sh --gate), then the verifier's map tier
Blockers / unverified: none

## Outcome

Cause: 219515da2 (2026-11-17) folded no_exits into LayoutPipeline; drop_no_exits() erased the ways from the parsed room dictionaries in place. In a test run the parse is kept read-only for the process (shared_parse(), _keep_parsed()), so every load printed `Dictionary is in read-only state` (twice: load() and relayout()) and the ways were not dropped there; sibling() catalogues share the same table, so a drop in one also changed the others. The game and the bake (no shared parse) dropped them as meant, so the bake's output is unchanged.

Fix at the source: drop_no_exits() copies (room and exits) only what it changes and gives the catalogue its own rooms table when anything changes. no_exits_smoke now drops over read-only rooms through a sibling() and checks the shared rooms keep the way, the layout reads the dropped one, and nothing to drop keeps the table.
