---
id: "FIX.2574"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2574 — Bash on the action bar still goes out when your picked target is lost: exact_target_smoke is red on main
## Goal and scope

Request: found by the Bugfixes session on 2027-01-02 while testing FIX.2563; not reported by the user.
Outcome: with a lost pick (TargetState.lost) a slot that needs a target sends nothing, as Hit already does; or, if a bare bash at the opponent is wanted there, the test says so.
Depends on: none
Constraints: a lost pick sends nothing (the wording of exact_target_smoke, FEAT.719).

Fact and owner: none new

## Acceptance

- The picked target dies while another creature fights the player: bash on the bar sends nothing.

## Validation

exact_target_smoke, action_cutover_smoke.

## Decisions and evidence

`exact_target_smoke` fails "a slot that names the target sends nothing" on main c625f2ff3c. Likely cause, read and not run: ActionButtons.resolve_aim() answers "foe_or_obstacle" (bash, burning hands, fireball in data/ui/skills.json) with an empty word and no error when there is no target, so the bare command is sent; "foe" does the same. The branch came with FEAT.942 (0dcd9ae8ad).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
