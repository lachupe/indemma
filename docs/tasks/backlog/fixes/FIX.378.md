---
id: "FIX.378"
kind: "fix"
status: "done"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.378 — Mighty Tree Bridge drawn twice: flickers (MAPEDIT.413)
## Goal and scope

On the Mighty Tree Bridge 116166 (237,-166) flickers: the bridge appears drawn twice (z-fighting).

From the in-game requests MAPEDIT.413 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- The bridge is drawn once; a check forbids two bridge bodies on one room.
- The source tickets get their visual acceptance from the user.

## Validation

Focused check for the rule; `tools/quick_gate.sh --auto`.

## Decisions and evidence

Room ids and cells: the MAPEDIT tickets above.

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose
Blockers / unverified: none

FIX.525, 2026-11-20 (branch fix/525-bridge-flicker): the cause found and removed as a class. The Mighty Tree Bridge is drawn as the
one-trunk stand-in (ObjectBridges.build_trunk()), whose bark's flat top and worn walk lay at one height: 176 faces of two materials
fighting, "drawn twice". Not two bridge bodies (one deck, one owner since FIX.491). Fixed with every deck look (tests/deck_one_walk_smoke.gd)
and the land at the deck's ends (bake). Closes this ticket once landed and seen (two camera angles); a way's head from 11372 still meets the
deck's east end at its walk (2-4 faces, FIX.525's remainder).

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: record: one deck owner since FIX.491, fixed with deck looks (deck_one_walk_smoke.gd); closes when seen
