---
id: "FEAT.668"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Player and mob context menus include a Group action that dispatches the group command"}
topic_plan: "self"
fast_check: "Focused GDScript context menu smoke test"
deep_check: "quick_gate.sh"
implementers: ["agy-ca702afd"]
landed: "b699fdec848d 2026-12-19"
stage: "live"
branch: "feat/668-group-action-menus-1219@b699fdec848de78b9b089267fcf0fd10cfe90bea"
stage_note: "Coordinator \u00b7 test-only proof unavailable, check scope and named tests in Validation"
---

# FEAT.668 — Add group action to player and mob context menus
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Player context menu includes a Group action that dispatches the group command for that player.
- Mob context menu includes a Group action that dispatches the group command for that mob.

## Validation

- `tests/thing_card_smoke.gd`
- `tests/keeper_card_smoke.gd`
- `tests/menu_registry_smoke.gd` (or focused context menu smoke test)
- `tools/quick_gate.sh --landing`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Player request
- Request `87b56c54177ea871accdbee7e639eb40` (2026-12-18T21:40:42.769Z, install `2d367134`), rooms: Lodging Foyer (117080)
  > add group action to the player menu, and mobs menu.

## Request picture

- `<keep>/finds/request-pictures/87b56c54177ea871accdbee7e639eb40.webp` (Lodging Foyer (117080))
