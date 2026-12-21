# 0451 — A walked path across a canyon dips a little, it does not drop to the canyon's floor
Status: accepted
Date: 2026-12-21   Decided by: the user
Tags: land, canyons, bake, heights   Tickets: FIX.1400, MAPEDIT.769, MAPEDIT.955, MAPEDIT.1341

## Evidence
The user, 2026-12-21, asked whether a short canyon with a walked way should still sink by its whole depth: "the path should
\"react\" and go down some. [...] It shouldn't be the deepest room of the canyon for sure. So, i would per default rule: drop the
height by some, but not awfully much."

## Context
`canyon_clamps()` in bake/land/landform_field.py holds a walled canyon member at the depth its words give, "the canyon wins"
(the user, 2026-11-12). A road that crosses a canyon in one or two rooms therefore falls by the whole depth and climbs out
again: Greenway 120469 stands at 5.0 between road neighbours at 10.7 and 7.7. Of 119 one-room canyon bodies, 23 stand more
than 4.6 under every level way they have.

## Decision
By default, a room where a walked path crosses a canyon goes down some, but not much, under the path's rooms outside the
canyon. It is never the canyon's deepest room. The cliffs beside it give the canyon its height.
This replaces "the canyon wins" of 2026-11-12 for those rooms only. A canyon's other rooms stay as deep as their words.

## Why
A canyon is low ground, so the path reacts to it; people pick close to the best way across, not its deepest point.

## Consequences
- FIX.1400 builds the rule. The size of the dip is not decided: 0.5 to 1.5 units is the proposal to start from, and the first
  pictures get the user's look.
- A room that is the path's destination, such as the quarry 120760, is not a crossing. Its depth stays a matter of its words
  and hand lines.
- A hand line for a single place still wins over the default.
- 0054 stands: the canyon's walls stay sharp.

## Sources
MAPEDIT.769, 955 and 1341; FEAT.227; FIX.596; bake/land/landform_field.py `canyon_clamps()`, `walled_members()`.
