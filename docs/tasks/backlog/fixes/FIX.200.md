---
id: "FIX.200"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.200"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.200 — eye_height_smoke red on main: the test's bodies were Standout 7 paths that load nothing
## Goal and scope

`eye_height_smoke` (fast tier) is red on main (`/home/aza/mume/storage/long-6525a62f2/base-fast/eye_height_smoke.log`): "the hobbit's eye is in its head: eye
1.00 of a body 0.00 tall", the same for the troll and the person. Owned path: `tests/eye_height_smoke.gd`.

## Acceptance

- Every figure is drawn with a real body (drawn height > 0) and its eye sits in its head; the test green.

## Validation

`./run.sh --headless --script tests/eye_height_smoke.gd`: 9 checks, "eye height smoke OK", exit 0.

## Decisions and evidence

First bad commit (bisect --first-parent 2eec44c91..414237e1e): **e6447014f** "The townsfolk are Bree-land folk, not
Standout 7" (TODO A.18), which set `EntityView.MODEL_ROOT` from `res://assets/creatures/standout7/` to
`res://assets/creatures/meshy/`. The test built its bodies as `MODEL_ROOT + "villager/Hunter.fbx"` and
`MODEL_ROOT + "orc/Ironbound_Marauder.fbx"`, which no longer exist, so every figure fell back to a capsule (a
MeshInstance3D the test does not measure: "a body 0.00 tall"). 7931a76a1 then removed the Standout 7 packs and
moved "every test and tool that loaded them" to Meshy bodies, but missed this test because it went through
MODEL_ROOT rather than a literal path.

Verdict: **stale test**. It now uses the replacements 7931a76a1 gave tests/figure_pool_smoke.gd for the same two
bodies: `meshy/players/Man_Scout_Male_Meshy.glb` (the hunter) and `meshy/Orc_Warrior_Meshy.glb` (the orc), at
the same heights. Every check is as it was.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/fast-reds2 (the commit named "FIX.200")
Implemented: test only; no game code changed.
Validation: `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/eye_height_smoke.gd`: 9 checks, exit 0; the branch's quick gate.
Next action: none
Blockers / unverified: none; nothing drawn or shown changes.
Proposed TODO / changelog text: "eye_height_smoke green again (FIX.200): its bodies are the Meshy ones the Standout 7
removal (7931a76a1) gave the other tests; since e6447014f its paths loaded nothing and every figure was a capsule."
