---
id: "FIX.631"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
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

## Note 2026-12-11 (Track C triage)

FIX.583 (superseded here): snow pieces at 7649 stood as flat bright-white blocks (distance-dial check 2026-11-20); recheck 7649 with this ticket's rooms.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: fix/pictures-a: snow side kind now low pale rock (bake/side_pieces.py); capture after landing not recorded
