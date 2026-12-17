# 0422 — Hobbit-built rooms outside the Shire by their own name
Status: accepted
Date: 2026-12-17   Decided by: the user
Tags: houses, culture   Tickets: FIX.962

## Evidence
FIX.962: 103074 "Inside a Dim Hobbit Hole" (outside the Shire) was drawn as rough cut rock. The user chose "Shire hole
look (Recommended)" for it. The fix found that folk.decide() turned every hobbit word outside the Shire into mannish
(ADR 0126). A rule keyed on the room's own name ("hobbit hole", "smial", from smial.HOME_WORDS; never a plain "hole" or
"burrow") turns 19 rooms hobbit on today's map, three Bree homes (117659, 117696, 117697) and 17225 "Inside Great Smials"
among them. Asked whether to keep ADR 0126's Shire-only rule with hand entries or widen the rule, the user, 2026-12-17:

> I was wrong, it seems some hobbit holes are outside shire, too

## Decision
- Outside the Shire, a room is hobbit-built when its own name, or the name of the site row that gave its hobbit word, says
  it is a hobbit's home (smial.HOME_WORDS: "hobbit hole", "smial"). One shared test, `bake/shared/words.py home_named()`,
  read by the people step and the masonry presentation.
- Words like hole, burrow, tunnel or earthen floor alone stay not enough outside the Shire (ADR 0126 holds there).
- No hand entries are needed for such rooms.

## Why
MUME names hobbit homes outside the Shire (Bree, and elsewhere) in their own titles; a name that says hobbit hole is the
room's own word, not a guess from cave words.

## Consequences
- Revises ADR 0126 in part: its "Hobbits belong to shire only!" and "a single hobbit-like place outside the Shire is a hand
  entry" no longer hold for rooms named as hobbit homes. Its other points stand.
- 19 rooms change from mannish to hobbit at the next bake (FIX.962's handoff lists them).

## Sources
The Stabilize session, 2026-12-17; FIX.962.
