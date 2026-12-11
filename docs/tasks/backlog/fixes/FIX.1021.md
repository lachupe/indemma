---
id: "FIX.1021"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "fix/1021-codex"
stage_note: "Round 2 is uncommitted. The current-bake containers smoke passed all 146 checks."
---

# FIX.1021 — A hand prop written into the live overlay never reaches the drawn room once baked looks are held
## Goal and scope

A prop placed by hand in a room at run time (`hand: [{prop: chest}]` in the overlay's room data) is not built: the room is drawn from its baked look only. If the #place and hand edits go the same way, a player's or editor's run-time edit of a room shows nothing until the next bake.

Found by containers_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `a room whose words hold the wooden chest, built with it  (matched_checks, tests/containers_smoke.gd:554)`

1 check red on the new bake (m3-map); the other 600 lines pass.

Real fault or stale test: Not settled: a real fault if run-time edits of a room do not reach the drawn room at all (a product bug for #place and hand edits); a stale test if only the way the test plants the prop is outdated. One look with a real run-time edit decides.

Suspected cause (from the sources, not proven): the check writes into app.overlay.data["rooms"][id] at run time; MapOverlay.resolve() answers the baked look (rooms.json.gz) and never reads data once looks are held, so the edit is not seen (edges port, baked looks).

Related: none found.

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- containers_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).
- The record says which it was: a fault of the game (fixed in the bake or the game) or a stale check (rewritten for the baked readers).

## Validation

Run containers_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Diagnosis (2026-12-09, the after-bake worker)

Class C, a stale test; no fault of the game. Fact overlay.merged (owner bake/layout/overlay_merge.gd:merge_layer, settled) says the game merges no layers: its overlay editor saves the edits into its own layer and the map shows that layer after the next bake. MapOverlay.resolve() (src/shared/map/map_overlay.gd) answers the baked look and never reads `data` once looks are held, by design. The test planted its chest in overlay.data["rooms"]; it now plants it in the baked look (overlay.looks), where a hand prop reaches the game, and the rule it guards (an observed container finds the built prop of its line) is unchanged.

Done: tests/containers_smoke.gd on fix/after-bake-faults. Left: un-park it in tests/tiers.txt once it is seen green by name (see the branch's hand-over).

## Handoff / resume

Updated 2026-12-11. Round 1 is in WIP commit `fa831930f0` on `fix/1021-codex`.

This was a stale fixture. `overlay.merged` belongs to `bake/layout/overlay_merge.gd:merge_layer`.
The matched case saves the hand prop in a fixture layer, bakes the two-room map through `BakedFixture`,
and loads the result through the explorer. `MapOverlay.resolve()` reads the baked look supplied by
`BakedRooms`. The smoke checks that the room whose contents name the chest builds the authored node
and reuses it when MUME lists the chest. The menu, open model, placement, and disconnect checks still
run. The smoke's header and `tests/tiers.txt` are back in the `map` tier.

217 Python tests passed with writable scratch. The Python rooms fixture step preserved the chest's
evidence and placement in the baked look, and left the hand prop out of the control variant.
GDScript lint, the tier check, and `git diff --check` passed.

Round 1 passed the matched-fixture check on the current bake. The sole failure among 143 checks
was the turn. The test aimed away from the chest's temporary position after listing. `ContainerView.refresh()`
restores the chest's authored transform in `clear_shown()` before testing whether it is behind the
player. The test therefore turned away from a different position than the one the refresh tests.

Round 2 sets the initial facing from the authored chest and checks that the player starts clear of
it. The test turns away from that same spot, checks that the spot is behind the player, and verifies
that refresh moves the same open chest ahead. Facing the chest again must restore the exact authored
placement. `tests/run_all.sh --no-cache --no-shared containers_smoke` passed all 146 checks on the
current bake.
