---
id: "FIX.257"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.257"
owner: "unassigned"
closed: "2026-10-22"
---

# FIX.257 — ground_model_fixture_smoke red: FEAT.83 step 4 renamed the fixture's spaces, input hashes not refrozen
## Goal and scope

ground_model_fixture_smoke green again on main. Owned path: tests/ground_model_fixture_smoke.gd (the two `input` hashes).

## Acceptance

- The ground the fixture draws is unchanged: mask, grounds, roads and offsets digests identical, paths off and on.
- Only the two `input` hashes are refrozen.

## Validation

`tools/quick_gate.sh ground_model_fixture_smoke` on the desktop, on the branch tip.

## Decisions and evidence

- Bisect on main (first parent, 2c24a0513..6768e2ad0, desktop): first bad db674881c "FEAT.83 step 4: the found rules
  emit the new shape". Its space ids are minted from names (the fixture's cave is now `space:a-cave-mouth`), and the
  fixture's input hash covers the layout's spaces.
- On db674881c the printed digests match the frozen ones in every field but `input`: paths off 5ec6169d9f4bd861e6c4192ca9735454
  -> 8816c44e3b39abc1eae1cfd87f1edecb, paths on 5be3092585c49071bab62f37f69d65c4 -> fc52a621c31116cc3855e9a90db592a8.
  The change is intended (step 4's rename); nothing drawn moved, so refreezing is right.

## Handoff / resume

Updated: 2026-10-22 (CEST)
Commit: fix/ground-fixture-refreeze
Implemented: the two `input` hashes refrozen; the other digests unchanged.
Validation: see the landing commit (quick gate on the desktop).
Next action: none
Blockers / unverified: none
Proposed TODO / changelog text: ground_model_fixture_smoke refrozen for FEAT.83 step 4's space ids; ground unchanged.
