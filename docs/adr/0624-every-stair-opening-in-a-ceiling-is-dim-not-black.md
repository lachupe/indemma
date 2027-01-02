# 0624 — Every stair opening in a ceiling is dim, not black
Status: accepted
Date: 2027-01-02   Decided by: the user
Tags: rendering, caves, houses   Tickets: FIX.2545, FEAT.897

## Evidence
The user, 2027-01-02, on room 3863: "Dim, not black. Soften the opening and fix the pale strip beside it". The same day, asked where stair openings should be dim instead of black: "Everywhere. One rule: every such opening turns dim, caves and mines included".

## Context
Since 2027-01-01 (FEAT.897) the shaft over a stair faded to 6 % of its foot's brightness where the way up leads under a roof. In 3863 it read as a black hole in the ceiling. Up to 964 rooms meet that condition.

## Decision
The shaft over a way up that leads to roofed or underground rooms fades to a dim tone that still shows its walls. It is never black. One rule covers every such opening, in houses, caves and mines, with no list of rooms and no exception. An opening into the open air stays lit, and a way not yet found stays untold.

## Why
A dim opening reads as a way up, and a black one as a hole.

## Consequences
Replaces the dark opening of FEAT.897 (4ea791f8d0, 15c5398433); no earlier ADR held it. The height of the shaft does not change. `tests/ceiling_shaft_smoke.gd` holds the rule.

## Sources
FIX.2545, FIX.2533 (fault list of 2027-01-02), `src/runtime/rooms/ceiling_shaft.gd`.
