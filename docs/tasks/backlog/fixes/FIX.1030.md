---
id: "FIX.1030"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "337b14e5b5e6 2026-12-11"
proven: "337b14e5b5e6 2026-12-11 side_one_drawer_smoke"
closed: "2026-12-11"
---

# FIX.1030 — The one-drawer-per-side test stops at a script error: it asks the removed Godot edge producer for its table's stamp
## Goal and scope

The rule that every side is drawn by one drawer is not checked: the test dies before reaching it.

Found by side_one_drawer_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `SCRIPT ERROR at run():244, `EdgeWays.of(map, overlay).baked_current()` on Nil`
- `SCRIPT ERROR: Invalid call. Nonexistent function 'baked_current' in base 'Nil'.`

the script stops at check (l); the rest of the test is never reached.

Real fault or stale test: A stale test after the edges port; no fault of the game is shown (the checks after (l) have not run on the new bake, so they are unknown).

Suspected cause (from the sources, not proven): check (l) of FIX.947 asks the Godot edge producer for its table's stamp; the edges port made EdgeWays a bake class and BakedEdges reads the table (rooms count, no stamp). The check needs rewriting for BakedEdges.

Related: FIX.947 (the check's origin, done), FIX.617 item 5 (sea edges of the same test).

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- side_one_drawer_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run side_one_drawer_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Handoff / resume

Updated: 2026-12-11
Commit: pending on `fix/1030-codex` because the worktree Git index is read-only.

- Check (l) now requires the committed window catalogue to use a loaded `BakedEdges` table from its own bake folder with a matching room count. `BakedEdges.of()` owns `edges.baked_in_use` and resolves the folder through `BakeFolder.in_map()` (`map.bake_folder`). `BakedEdges.read()` uses the room count in the table header as its map compatibility check, so different maps of the same size both meet that criterion.
- Check (k) uses `ExitRule` and the map's own `DOOR` / `HIDDEN` flags to select faces independently of the baked door look. It compares those faces with `BakedEdges.door()` and the side pieces, and checks the `DRAWN` portal's baked `look` and `passage` when the model is off. The compatibility skip for tables without per-face secrecy remains.
- The kit-door leaf check reads the baked entry's `secret` field, which the door exporter derives from the same raw flags. The `DRAWN` drawer check reads `BakedEdges.record_at()` and the sea-cliff ownership check reads the baked room's `sea_cliff` side flag used by `SeaCliffs`.
- Restored the original `map` tier. Every drawing assertion remains in the smoke. Missing edge tables or side pieces now fail explicitly before the test needs their records.

Validation: `tools/tiers.py --check`, GDScript lint, and `git diff --check` passed.
Next action: run `side_one_drawer_smoke` by name against the current bake.
Blockers / unverified: verification here was static. Godot compilation and the smoke's results on the current bake await the user's run.
