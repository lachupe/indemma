---
id: "FIX.2487"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Combat"
verification: {"test": "The fog line is read as a dodge with a target and no actor"}
topic_plan: "self"
fast_check: "TestCombatLines"
deep_check: "combat_smoke"
---

# FIX.2487 — Combat: 'A torrent of murky fog surrounds X as he steps just out of reach' is not read
## Goal and scope

Request (the user, 2026-12-31, on evasion gear in combat): "A torrent of murky fog surrounds *X* as he steps just out of reach. ...
This one too, i guess".
Outcome: the client shows this as somebody getting out of the way, as it does for a shimmering tunic. Today the parser
(`CombatLines.cpp` in indemma-libs) does not read the line, so the figure does nothing.
Constraints: the line names no attacker and no verb. Leave both out, do not guess them.
Background: [Equipment](../../client-language/equipment.md#gear-that-makes-a-blow-miss), FEAT.913.

## Acceptance

- The line gives a `dodge` with the one named as `target`, a detail of its own, and no `actor`. He, she and it are all read.
- The figure dodges and a word says so. Without an attacker nobody swings.
- The three tunics and keeping at bay read as before.

## Validation

TestCombatLines with the line in its three pronouns; combat_smoke with an event that has no actor.

## Decisions and evidence

- Two cases in the saved logs, 2026-02-03 and 2026-09-12. In both the logger's bash was pending and no other bash result
  came, so it looks like a bash avoided. Not proven: two cases only.
- Unknown: what causes it (a cloak, another item, a skill), and the line the wearer sees.

## Handoff / resume

Updated: 2026-12-31
Implemented: nothing.
Next action: add the pattern and its test.
Blockers / unverified: the source and the wearer's own line. Neither blocks reading this one.
