---
id: "FIX.328"
kind: "fix"
status: "done"
priority: "P1"
area: "bake"
legacy_id: "FIX.328"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.328 — BAKE.17 One freshness answer: main's gate result by tree, the world pack by its sums, a stale note on landing
## Goal and scope

Draft BAKE.17 of the 2026-10-28 review (umbrella FEAT.133; `mume3d-knowledge/proposals/review-2026-10-28/bake/tickets.md`):
places guessed whether data/world and main's test results are current, each by its own rule. BAKE.2's manifest already
made `manifest.status()` (`world_bake.py --status`, `manifest.py status`) the one answer for the bake and `gate_auto.kind_of`
its triggers (parts 1-2 of the draft). This record does the rest that is small and safe beside landings all day
(the coordinator, 2026-10-29):

- `tools/gate_results.py`: main's map-tier result is kept by commit and by `tree_key()` (the commit's top tree but the
  text: docs/, .claude and the top *.md), so a docs-only or CHANGELOG commit finds its parent's result; else the nearest
  stored first-parent ancestor (200 back) stands in, said ("reds main gained since count as new"). `tools/verifier.sh`
  stores every whole map tier it runs on origin/main (`main-put --sha=$head`), so the gate has a reference.
- `tools/quick_gate.sh`: exit 3 of compare (nothing stored of main or an ancestor) no longer fails the trial-bake gate; its
  reds are said as uncompared (a WARNING line). New reds against a reference still fail it.
- `tools/store_check.py world-ready` (one line and exit 3, or nothing): data/world holds every file of the world pack
  data/store.json names, by sha256 through the Sums cache; `tools/worktree_setup.sh --check` uses it for the world pack
  instead of the 95 % file count (the other packs keep their counts).
- `tools/land.sh`: after the merge, a branch that changes the bake's inputs or code (manifest.py kind) and carries no
  release (no data/world/manifest.json) prints one advisory line with `manifest.py status`. Never a refusal (the
  coordinator: advisory for now).

Not here, with reasons: `release.sh --out` with the found passes and `--promote` (part 4) belongs with FEAT.163's
incremental release, which rebuilds the recipe; found_bake() checking the rules (found.json's `rules` hash is the Godot
found tool's, which Python cannot recompute; found_fresh_smoke holds it); a stale refusal in land.sh (advisory first).

## Acceptance

- `tests/test_gate_results.py`: a result stored for commit X is found for commits after X that change only docs/ or
  CHANGELOG.md; a code change takes the nearest stored ancestor and says so; nothing stored is unknown.
- `tests/test_store_check.py` `test_world_ready_holds_the_files_to_the_pack_not_the_count`: another grid fails, whatever
  the count; the pack's files back, it passes.
- `tests/test_gate_auto.py` compare with the new return.

## Validation

Quick gate (see Handoff). No bake code changed (no trial: nothing a bake reads or runs changed).

## Decisions and evidence

`main-get` on this checkout found no exact result (3 stored, the last 131 commits back): the nearest-ancestor fallback is
what the gate has until the verifier's next whole map tier stores one.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: fix/bake17-freshness
Implemented: as above
Validation: quick gate PASSED (16 Python modules: test_gate_results, test_gate_auto, test_store_check, test_worktree_setup, test_quick_gate, test_remote_gate, test_project_audit ...); land.sh's advisory line tried by hand on this branch (tools/massifs.py: printed with the status); worktree_setup.sh --check ready here
Next action: land; then FEAT.163
Blockers / unverified: the verifier's main-put runs only on its next whole map tier (not run here: the verifier is the
machine's own loop)
Proposed TODO / changelog text: BAKE.17: main's gate result found by tree; the world pack checked by its sums; a stale note on landing

Done (2026-10-31, bake tails): Shipped: 29443e8af (+ follow-ups 7ee01d37e); acceptance held at 2026-10-31: tests/test_gate_results.py and test_world_ready_holds_the_files_to_the_pack_not_the_count exist.
