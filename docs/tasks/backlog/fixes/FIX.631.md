---
id: "FIX.631"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.631 — Flat white snow plates in the Redhorn Pass
## Goal and scope

Views of the Redhorn Pass (15247, 15251, 15243 and others) show flat white snow-plate shards on the rock. Same family as the summit snow plates: find the snow drawing that makes flat plates and fix it by rule (snow follows the ground or lies in patches).

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25: the white shapes in the showcase's Redhorn pictures are unshaded near-white lumps in rows along cliff edges:
the side kind `snow` (bake/side_compose.py, any side whose words say snow) drew its course with StandIns' `snow` drift (tint
0.95), a placeholder. The kind now lays low pale rock (bake/side_pieces.py SPEC), which the land's snow cover dusts like any
standing thing (GroundCover). Place cover's flat snow patches are unchanged; if flat white patches remain on steep rock after the
bake, they are those.

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/pictures-a
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: snow sides -> low pale rock
Validation: python side tests (186 passed); capture of 15247, 15251, 15243 after the landing bake
Next action: capture the Redhorn rooms after landing
Blockers / unverified: <explicit, or none>
Closed/marked by the wide round 2026-12-03: bake/side_pieces.py SPEC: kind snow lays low pale rock (record); capture of the Redhorn rooms 15247/15251/15243 still to see. Status needs-verification.

