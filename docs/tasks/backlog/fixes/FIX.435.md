---
id: "FIX.435"
kind: "fix"
status: "done"
priority: "P2"
area: "tools/hand-layer"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.435 — Re-applying a hand placement spec deleted a space another spec made (Elven Village 1699 lost its frame)
## Goal and scope

Verifier red on 3892be7b1: hand_edits_hold_smoke "newly lost: Elven Village (1699): frame_undefined [mume:8358962]". The landing of
feat/67-block4 (a3a4dfde9) re-applied the spec hand-20261101-legend-homes. tools/place_by_hand.py strip_own() first takes out what
an earlier apply of the spec wrote: every space whose evidence ENDS with the spec's tag. space:elven-village was made by the
grey-havens spec and amended by the legend homes, so its evidence ended with the legend homes' tag, and it was deleted.

Fix: strip_own takes out only a space whose evidence names this spec alone; space:elven-village is restored as it was.

## Acceptance

- Re-applying a spec never deletes a space another spec made.
- hand_edits_hold_smoke: 1699 is not lost.

## Validation

tests/test_place_by_hand.py StripOwn (fails on the old strip_own); hand_edits_hold_smoke.

## Decisions and evidence

Follow-up session, 2026-11-09, from the verifier's red. FIX.414's revert (fix/414-revert) touches the same legend-homes spec: land
this first, or check the revert's re-apply keeps space:elven-village.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: fix/1699-elven-village
Implemented: strip_own fix; space:elven-village restored in layout_hand.json; StripOwn rule test
Validation: test_place_by_hand passes
Next action: land before fix/414-revert
Blockers / unverified: none
