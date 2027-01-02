# 0625 — Only a combo's other key holds a waiting key back; any other key pressed over it sends it at once
Status: accepted
Date: 2027-01-02   Decided by: the user; item 3 is Claude's reading, told to the user
Tags: ui, input, hud, client   Tickets: FEAT.901

## Evidence
2027-01-02, the user, on direction keys that felt lost when pressed fast ("I have a two key combination bound to W+E ...
And I spammed not only W, but other keys too."), offered "only the combination's partner cancels W. W held and E pressed
runs W+E and W gives nothing more ... W held and any other key pressed (A, S, D, a keypad key) sends W at once, then that
key, in the order pressed":
- "Of course go for recommended option. That was the intent originally"

## Decision
1. A key a bound combo names still waits for its release, and the combo's other key pressed beside it still runs the combo
   with nothing more from either key (ADR 0598 items 2, 3 and 5 stand).
2. Any other key pressed while it waits sends the waiting key's own binding at once, before that key's own command. Let
   go afterwards, the waiting key gives nothing more. This replaces ADR 0598 item 1's "only if no other key was pressed
   while it was down" and item 4.
3. A modifier key (Shift, Ctrl, Alt, Meta) pressed over a waiting key is not such a key: the waiting key is dropped as
   before, since the pair may be the start of another chord.

## Why
Keys rolled over each other while walking fast (W, then A before W is up) silently lost the W step whenever W was in a
combo. Nothing the player presses is to be lost.

## Consequences
- A lone tap of a combo's key still runs on release, a few milliseconds after a key in no combo would.
- tests/key_presses_smoke.gd holds the rule, with a rolled run of W, A, W, D, W losing no step.

## Sources
src/runtime/hud/key_presses.gd (`_overtaken`); ADR 0598.
