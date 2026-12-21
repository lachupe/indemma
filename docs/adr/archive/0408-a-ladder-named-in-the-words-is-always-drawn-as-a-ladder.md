# 0408 — A ladder named in the words is always drawn as a ladder
Status: superseded by 0506
Date: 2026-12-17   Decided by: the user
Tags: ways, ladders, layout, bake   Tickets: FIX.1207, FIX.1200

## Evidence
Asked on 2026-12-17 whether a ladder the room's words name should always be drawn as a ladder (34 such ways in the kept world were drawn
as 22 stairs, 7 slopes, 2 holes and 3 trapdoors under ADR 0228's free-standing fallback, and 87 "climb" ways too), the user chose:

> Always a ladder (Recommended)

The option as asked: a ladder in the text is always drawn as a ladder, against a deck side, wall or cliff when there is one, otherwise
standing free. This reverses the fallback; the 34 change, and the climbs follow the same rule.

## Context
ADR 0228 has a climbed way stand against a support (a model, a frame front, a cliff or wall face, a tree, a deck's side). With none in the
room, it gave the way a kind that stands free: stairs where the way is worked, a slope otherwise (`branch: "no support"`). FIX.1200 found that
some supports the ADR names were never ported to the Python way bake (bake/ways/way_lean.py), so ladders the words name became stairs, slopes,
holes or trapdoors.

## Decision
- A climbed way (the words name a ladder, a rope ladder, a rope or a climb) keeps its climbed kind. It is never turned into stairs, a slope,
  a hole or a trapdoor because no support was found.
- It stands against the first support ADR 0228 lists. Every support ADR 0228 names is read by the way bake.
- With no support in the room, it stands free as the climbed kind its words name, at its spot, and its record says `branch: "free"`.
- A hand's choice or the words naming another kind (stairs, a hatch, a hole) still decide as before.

## Why
The user's choice above, in answer to their report on the exits: "Another important tickets were the exits: exits down and doors".

## Consequences
Supersedes ADR 0228's free-standing fallback (the last sentence of its first Decision bullet). ADR 0228's support order, its bridge, tree-deck and
waterfront-deck rules and its cave climb at the side stand. FIX.1207 implements this, needs a bake, and checks with a rule test that no way named
a ladder or a climb is drawn as another kind for want of a support.

## Sources
FIX.1207, FIX.1200, ADR 0228; <storage>/ticket-analysis-1216/ladder-1200.md and ladder-1200-review.md.
