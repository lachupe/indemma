---
id: "FIX.408"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.408 — A Shack 108324: east and south sides drawn as hedge and fence, walls only west and north
## Goal and scope

A Shack (108324, a half-cell town shack on a beach) shows built walls only on its west and north; its east and south
sides are drawn as a hedge and a fence, so the hut reads as two walls in a garden. Seen by the FEAT.67 reds worker (FIX.399,
fix/67-reds-399-404). Owned: whichever drawer owns those sides (SidePieces.drawer_of(); bake side_compose or the room's kit).

## Acceptance

- A Shack has built walls on all four sides (or the open sides its words and exits ask for), drawn by one drawer.

## Validation

Capture 108324 orbit before/after; side_one_drawer_smoke; town_sides.

## Decisions and evidence

- Filed 2026-11-08 by the arch P2.2 developer at the coordinator's word.

## Handoff / resume

Updated: 2026-11-08 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: diagnose after the reds-1108 package's bake
Blockers / unverified: none

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, /home/db/mume/storage/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 108324.
