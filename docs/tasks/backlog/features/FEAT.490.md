---
id: "FEAT.490"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"test": "pk_switch_smoke: PK switch toggles by hand and on player fight, shows on HUD while on, and turns off client-computed actions (Save pick, heard-call rescue)"}
topic_plan: "self"
fast_check: "tests/pk_switch_smoke.gd"
deep_check: "tests/quick_strip_smoke.gd"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "pro", "day": "2026-12-25", "sha": "03b0543bdd0a", "verdict": "land", "check": ["pk_switch_smoke", "rescue_call_smoke"], "source": "storage/small-fixes-1225/review-490.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/490-pk-switch-1225@03b0543bdd0a0e6dff79227850e1ae1c7a9f9ec9"
worktree: "mume3d-pk-switch-490"
stage_note: "reviewed LAND, quick_gate --landing PASSED (4/4 + rescue_call_smoke + 11 Python modules)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-pk-switch-490", "branch": "feat/490-pk-switch-1225@03b0543bdd0a0e6dff79227850e1ae1c7a9f9ec9", "started": "2026-12-25T23:01:19Z"}
---

# FEAT.490 — PK switch: in a fight with players, turn off client-computed actions (Save's pick, heard-call rescue, pursue helpers) per MUME's rules

## Goal and scope

The user, 2026-12-03 (exact words): "Ignore the PK rules for now, we will likely implement a "in case of PK this that and that other thing turn off""
MUME's rules (https://mume.org/rules/actions, example 4; rules robots) forbid client-computed reaction in fights with players
(the audit: <storage>/mume-docs-audit/GAPS.md, "A rule that shapes every quick action"). One PK switch, on by hand or by a
detected fight with a player, turns off every client-computed action: the Save key's pick (it falls back to MUME's bare
`rescue`), the heard-call Rescue X pill (FEAT.483), and any helper that answers what was said or perceived. Each such
feature registers with the switch in one place (one owner), so the list cannot drift.

## Acceptance

- One switch, shown on the HUD while on; every client-computed action asks it.
- A detected fight with a player turns it on; off again when the fight ends.

## Validation

- check: pk_switch_smoke
- check: quick_strip_smoke
- check: hud_corners_smoke

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: later, the user's word; until then the features are built without it
Blockers / unverified: what counts as a player fight from GMCP (Room.Chars type, Char.Vitals opponent)

## Independent review 2026-12-25 · 03b0543bdd0a · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: 03b0543bdd0a
- verdict: land
- check: pk_switch_smoke, rescue_call_smoke
- source: storage/small-fixes-1225/review-490.md
- recorded_by: unregistered
