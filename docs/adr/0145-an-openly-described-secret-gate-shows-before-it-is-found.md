# 0145 — A secret gate its room's words describe openly is drawn before it is found; the way opens only after
Status: accepted, narrowed by 0297 (applies with Discovery on; with Discovery off every door is drawn as it is)
Date: 2026-11-27   Decided by: the user
Tags: doors, secrets, discovery   Tickets: FIX.569   Amends: 0039

## The user's words
> Show, but exit works only after discovery.

(The question, 2026-11-26: Birch Gate 10332 east is a HIDDEN door; its room describes a trellised white-birch gate openly. Under 0039 and
D4/FIX.475 a hidden door is drawn as itself only once found, so no gate showed at all.)

## Decision
- A HIDDEN door whose own room's words describe the gate or door openly (the words name it as a thing standing there) is drawn as that gate
  or door from the start, by the same look rule as a found one.
- The way through stays closed until the door is found: the player cannot pass it, and the client treats it as unfound in every other
  respect (no exit hint, no path through it), exactly as before.
- A HIDDEN door the words do not describe keeps 0039: concealed-looking until found.

## Consequences
One function decides "described openly" and is read by the drawing and its test; passability is unchanged (the found state).
0039 stays in force for every other secret door.
