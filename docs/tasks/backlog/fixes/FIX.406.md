---
id: "FIX.406"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-10"
---

# FIX.406 — Red on main: big_places_smoke, the River Bottom cave is laid out as a miniature, not a hand-made instance
## Goal and scope

`tests/big_places_smoke.gd` is red on main (01ae84349, run alone, uncached, 16 s, 2026-11-08); it failed the same way in the
FEAT.181 measurement earlier that day, so it is not a test-runner effect. Log: `storage/reds-main-2026-11-08/big_places/big_places_smoke.log`.

Failing check(s):

- `the ten larger caves the user chose are instances by hand: [["space:the-river-bottom", "miniature", "fit under its front room"]]`

Reading: space:the-river-bottom, one of the ten larger caves the user chose as hand-made instances, is laid out as a miniature ("fit under its front room"): the instance choice is lost or overridden for it.

## Acceptance

- `big_places_smoke` green on main, with the rule it checks kept (no lowered limit or removed check without the user's word).

## Validation

`tests/run_all.sh --jobs=1 --no-cache big_places_smoke` on the branch, then the plain quick gate.

## Decisions and evidence

Cause: MAPEDIT.460, the user on 2026-11-07 viewing Between Two Hulls (116555): "this all is still an instance". c73731d58 took the
River Bottom's rejection out of tools/place_by_hand/tharbad.json and b10f06a6c out of data/overlays/layout_hand.json, but nothing said
"instance" in its place, so the rules laid its 27 rooms as a compact space and storeys.gd made it a miniature ("fit under its front
room", 11270). Fix (fix/406-river-bottom): `space:the-river-bottom` {display: instance, origin: hand} in the spec and the layer, with
MAPEDIT.460's words as its evidence, the shape of the other larger caves the user chose. The entry is written into the layer by hand in
the tool's own form: `place_by_hand.py apply` refuses a new space of an applied spec (FIX.256's rule reads it as removed by a hand
since) and `--force` would also take space:the-inner-yard's newer hand work; `check --drift` reports no drift after it.

Found by the FEAT.181 follow-up session (nine map reds rerun on main, 2026-11-08); results `storage/reds-main-2026-11-08/results.txt`.

## Handoff / resume

Landed on main cb87302e9 (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08 (Europe/Berlin)
Commit: fix/406-river-bottom
Implemented: the hand entry above
Validation: big_places_smoke green on the branch (16 s, storage/tmp/fix406-bp); needs the bake (layout_hand feeds the layout)
Next action: ride the next bake package (coordinator); then look at the River Bottom in game
Blockers / unverified: none

- 2026-11-11: the user confirmed it on the retaken pictures (gallery, verify-shots-1111).
