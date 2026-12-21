# 0482 — Hobbit looks belong to the Shire and to rooms named as hobbit homes; elsewhere a building wears its own place's culture
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-09-26 to 2026-12-17)   Decided by: the user
Tags: houses, culture, walls   Tickets: FIX.962
Replaces: 0086, 0126, 0422

## Evidence
- 2026-09-26: "this area is blue mountains. Elven, men or dwarven culture. Hobbits belong to shire only!"
- 2026-10-04, on the Grey Havens: "randomly placed huts in the elven city. We'd better replace them with something elvish later".
- 2026-11-24, on the old hobbit models: "Replace the hand set as well".
- 2026-12-17: "I was wrong, it seems some hobbit holes are outside shire, too".

## Decision
1. Hobbit-style buildings (smials, round doors, Shire village models) stand in the Shire region. Elsewhere a building takes its region's culture and its own house type. (from 0086, 0126)
2. Outside the Shire a room is hobbit-built when its own name, or the name of a site row it belongs to, says it is a hobbit's home ("hobbit hole", "smial"). One shared test reads it (`home_named()` in bake/shared/words.py), and no hand entry is needed. (from 0422)
3. Words like hole, burrow, tunnel or earthen floor alone are not enough outside the Shire. (from 0126, 0422)
4. A hobbit-like place outside the Shire whose name does not say so (Staddle was the candidate) is a hand entry the user asks for, not a rule. (from 0126)
5. Many Shire houses have no MMapper area; their region is found from the rooms around them (the lane outside). (from 0126)
6. No two-storey Men's houses in the Shire unless the words say so. (from 0086)
7. No old hobbit model stays, hand-set ones included. (from 0086)
8. Elven places get no rough Mannish huts or hovels as filler; the spot stays empty until an elvish piece exists. (from 0126)
9. Every open-world building on kit walls or door-only panels gets a model the project owns, and a bake check keeps kit walls from returning on open land. (from 0086; made concrete in 0134)

## Why
MUME names hobbit homes outside the Shire in their own titles; a name that says hobbit hole is the room's own word, not a guess from cave words. (0422) Kit walls on open land kept breaking. (0086)

## Consequences
The order in which a room's people are decided is 0231's; its line that a hobbit's room outside the Shire is Men's unless the hand says so gives way to rule 2.

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0086 | 1, 6, 7, 9 | Nothing. |
| 0126 | 1, 3, 4, 5, 8 | "Only in the Shire region" for rooms named as hobbit homes: 0422. |
| 0422 | 2, 3 | The 19 rooms of that day's map: a map state. |
