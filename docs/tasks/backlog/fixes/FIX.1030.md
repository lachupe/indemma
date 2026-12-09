---
id: "FIX.1030"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: port the test to the baked readers
Blockers / unverified: the suspected cause is the triage's reading, not proven
