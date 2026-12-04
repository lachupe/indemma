---
id: "FIX.866"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "46c9cb4081bc 2026-12-04"
stage: "shots"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.866 on a main checkout with a Godot slot"
prove_by: "combat_smoke"
---

# FIX.866 — After ZBLAM (thrown by the mount) the figure stays down about 15 s while the player can already walk
## Goal and scope

The user, 2026-12-04, live: "Char does not stand up after zblam. Stands up after some 15 seconds probably, while you
can move much much earlier". A knockdown from text (CombatDirector.knock_down_actor()) ended only when a Char.Vitals
message arrived more than BASH_HOLD_SECONDS later; MUME sends one only when something changes, so the figure lay
down until the next unrelated change.

Fact and owner: the player's figure's knocked-down pose: src/runtime/world/combat_director.gd:knock_down_actor().

## Acceptance

- Thrown by the mount, the figure is up after CLIMB_FALL_SECONDS (a fall: MUME lets the player walk at once).
- Any knockdown from text ends after its hold on its own timer, unless Char.Vitals says bashed; MUME's word (sitting) still wins.

## Validation

tests/combat_smoke.gd (fix16_checks: thrown, and a bash knockdown, with no further Char.Vitals).

## Handoff / resume

Updated: 2026-12-04 CET
