---
id: "FIX.1086"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fb1d27c6634d 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1086 — tooltips_smoke red on main: icon-only controls without a tooltip 50, ceiling 49
## Goal and scope

tests/tooltips_smoke.gd fails its ratchet on origin/main (fc4dbcdaed, the test machine, 2026-12-11, run alone with
`tests/run_all.sh --no-cache --no-shared tooltips_smoke`): "icon-only controls without a tooltip: 50, ceiling 49"
(tests/hud_style_ratchet.json, ceiling set to 49 by c2082352e2 on 2026-12-06). One icon-only button came in since
without a tooltip. Owned paths: the HUD control that came in without its tooltip; not the ceiling.

Fact and owner: none (HUD words).

## Acceptance

- tooltips_smoke passes alone: icon-only controls without a tooltip at or under 49, the new one named; the ceiling is
  never raised.

## Validation

`tests/run_all.sh --no-cache --no-shared tooltips_smoke`, then the quick gate.

## Decisions and evidence

- Found by FIX.986 (exit leaks). The list the check prints starts HudLayer/UnitFrame/CharacterEffects/More,
  TargetBar Buffer, DoorRow Door/Which, Place1, Place2, VariablesLine Target and Door, SkillCells Escape; compare it with
  the list at c2082352e2 to find the newcomer. Log: <storage>/jobs/f986tipmain.log.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: none
Implemented: nothing
Validation: red on origin/main fc4dbcdaed (FIX.986 worker)
Next action: find the control added since c2082352e2 without a tooltip and give it one
Blockers / unverified: none

Fixed 2026-12-11 (bug fixes session, on fix/986-codex): DoorRow's Which button steps to the next door but had no tooltip
(its key hint is metadata, not a tooltip); it now names itself with NEXT_NOTE. tooltips_smoke: 49 unnamed, ceiling 49.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (fb1d27c663 2026-12-11 FIX.1086: the door row's Which button is named); not re-verified by picture.
