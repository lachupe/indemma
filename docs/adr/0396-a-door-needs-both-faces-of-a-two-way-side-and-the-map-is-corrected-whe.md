# 0396 — A door needs both faces of a two-way side; the map is corrected where older maps show it
Status: accepted
Date: 2026-12-16   Decided by: the user (via the coordinator)
Tags: doors, map, bake   Tickets: FIX.928

## Evidence
The user 2026-12-05 (FIX.928): "This does not exits, unless a oneway, really. That place i reported - there is no door, for sure."
Then, asking for the sources to be checked: "Double, tripple check the source maps. There is no door, i know it for sure."
After the study storage/one-face-doors-1216 (23 map sources; the loading chain is clean, the flags are in Faine's map lineage), the user 2026-12-16:
"Remove the door at the 5 sides where the independent maps show none, 6919 among them. Restore the missing face at the 9 sides where older maps have a door on both faces. Leave the rest to the FIX.928 rule: a one-face door is no door and no secret, and the true one-way doors stay."

## Context
173 door faces of the seed have a way back without a door; 104 are true one-way doors. The rest are one-face doors on two-way sides (6919 west first), flagged in the map data, not by our loading.

## Decision
- A door of a two-way side exists only where both faces flag DOOR; a one-way's (no way back) from its own face. A one-face door on a two-way side is no door and no secret. Its name stays as the word to type (ExitRule.map_door()).
- The seed is corrected where independent older maps agree: the door removed at 6919 W, 15605 U, 110545 D, 105893 W, 17474 W; the missing face restored at 60846 D, 116335 U, 5211 W, 20712 E, 116037 D, 112397 N, 17317 W, 119700 E, 113334 U (evidence per side in FIX.928, Slice 3).
- The rule is applied once where the map is read (ExitRule/exit_rule.door_face(), facts row door.faces).

## Why
The user: a door belongs to both sides; a one-face flag is a map inconsistency, and the older independent maps show where the door was lost or never was.

## Consequences
17 one-face sides are left to the rule. A seed `door_kept` face (the Thorny Brush, FIX.927, the user 2026-12-05) stays a door; whether that exception stands is open with the user. Refines ADR 0265 (the seed is edited as text, `door_kept` read by the rule).

## Sources
FIX.928 record (Slices 2 and 3); storage/one-face-doors-1216/FINDINGS.md and TABLE.md; docs/contracts/facts.json door.faces.

## Amendment 2026-12-30 (the user, FIX.2143)
Asked whether the hidden ways whose door stands on one face only may be hidden until found, still without a door ("Hide them until found"), the user answered: "1 hide".
- A one-face door stays no door. But a way the map flags hidden is a secret until found, with or without a door: "no secret" above no longer holds for it. Going through from either end finds it. This agrees with ADR 0504 (secret and hidden are one thing).
- A way whose hidden flag looks like a map error stays open and is listed in FIX.2143.
