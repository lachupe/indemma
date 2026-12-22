---
id: "FIX.409"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.409 — 105399 east: the bake frames a secret door, the game builds an ordinary door of growth
## Goal and scope

Room 105399's east side is an ordinary door of growth in the game (the room's leaves hung in the gap), but the bake
composes it as a secret door (no frame: posts and lintel left out). Seen by the FEAT.67 reds worker (FIX.402,
fix/67-reds-399-404). One rule should decide whether a side is a secret door, read by both (the bake's entrances and the
client's door classing). Owned: bake entrances for growth doors, the client's door kind for that side.

## Acceptance

- The bake and the game agree on 105399 east (and any other side) being secret or not, from one rule.

## Validation

growth_doors map test; a rule test over the bake entrances vs the client classing.

## Decisions and evidence

- The user, 2026-11-08 (D4, secrets; via the coordinator): a found secret on a natural face opens as a natural door with a leaf
  of the surround's own material (branches, a rock or boulder, sometimes a stone door); before it is found the leaf is
  invisible and the surround looks whole. Never a built frame on a natural face. Verbatim: "It should still be natural, but a
  door with a leaf. Branches, rock, boulder, sometimes a stonedoor, which was invisible before."
- Filed 2026-11-08 by the arch P2.2 developer at the coordinator's word.

## Handoff / resume

Updated: 2026-11-08 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: diagnose after the reds-1108 package's bake
Blockers / unverified: none

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 105399.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: FIX.775 0d823166b8 secret per face in bake; FIX.794 owns doors; no commit names 105399
