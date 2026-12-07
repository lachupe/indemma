---
id: "FIX.924"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "4948e2168624 2026-12-05"
stage: "shots"
prove_by: "test_exit_rule.py"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.924 — One-sided edge record takes the far side's portal: Rivendell doorways on moor-to-moor sides (edge_ways _own_face/_portal, EdgeRules.portal_way)
Area: edges (`src/shared/rooms/edge_ways.gd` _own_face() ~:629, _portal() ~:1033; `src/shared/rooms/edge_rules.gd` portal_way() :225-244)
Depends on: none
Owner: Blue Mountains
Branch / worktree: fix/exits-926-924 (with FIX.926, on fix/exit-predicate-925)

## Goal and scope

Found by the exits audit (storage `exits-audit/FINDINGS.md`) and Fable's review (storage `exits-audit/FABLE-REVIEW.md`), on the user's word, 2026-12-05: "There seem to be muptiple issues with the exits reading, and thus also with baking. doors, connections. Please, do a 1 to 1 comparison". The map parsers lose nothing (30,035 rooms, 85,939 exits, 0 differences); the faults are in the rules that make one edge from two faces.

A side whose exit is on one face only (a one-way, or a bent pair whose far face points elsewhere) is drawn with the FAR room's portal, by two sources: `_own_face()`/`_portal()` keep the face-b portal on a one-sided record (43 records, 25 drawn), and `EdgeRules.portal_way()` looks across to the far room's portal and sets `passage = into-space` (8 more drawn, with no portal on them). About 30 drawn wrong. The user's report MAPEDIT.1363 (High Moors 7491): "N and N W are still High Moors rooms ... I think this is some room data reading issue here": 7488:south and 7487:east, moor to moor, are drawn as Rivendell's way in.
Fix at the source: a side's portal and `into-space` come only from its own faces' exits; one rule, both sources changed, a contract test.

## Acceptance

- No edge carries a portal or `passage = into-space` that none of its own faces' exits gives (contract test over the baked table: 0).
- 7488:south and 7487:east are open moor sides.

## Validation

Proven by test_exit_rule.py (its drawn check MapEdges.test_a_one_face_record_takes_no_portal_of_another_face runs on the baked edges since the bakes after c55264ec7; arch worker, 2026-12-07).
The contract test; tools/quick_gate.sh; an edge bake compared with today's (only the named sides change).

## Decisions and evidence

- 2026-12-05, coordinator: filed as a clear bug (no user decision needed); starts after Cities' doorfit (P0) lands, which touches the same edge files.

- 2026-12-05, Blue Mountains: both sources changed. EdgeWays._portal() takes face b's Portal only for a paired record (a BENT or LOOP
  record, kept as face a's own, reads face a alone). EdgeRules.portal_way() looks across to the far room's Portal or side model only
  where the far room's exit back leads here or it has none (a bent face across: no). Baked edges of c55264ec7: 43 one-face records
  with face b's Portal (7487:east| from 7488 west, 7488:south| from 7491 north, both into space:rivendell-2). Facts row
  edge.portal_faces; drawn check MapEdges.test_a_one_face_record_takes_no_portal_of_another_face() (skipped NEEDS BAKE until then).
- Not changed: a bent exit into a room of another space or frame stays `into-space` (portal_way()'s "room across of another space"):
  that exit does lead into the place.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: fix/exits-926-924
Implemented: _portal(paired) and portal_way()'s look across, both sources.
Validation: test_exit_rule (drawn check skipped until the bake), test_fact_owners; gate to follow.
Next action: the bake; then 7487 east and 7488 south open moor sides, the drawn check 0.
Blockers / unverified: none
