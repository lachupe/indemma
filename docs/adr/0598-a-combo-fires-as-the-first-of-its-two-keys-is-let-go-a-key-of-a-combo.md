# 0598 — A combo fires as the first of its two keys is let go; a key of a combo runs alone only
Status: accepted
Date: 2026-12-29   Decided by: the user; items 3 and 4 are Claude's reading, told to the user
Tags: ui, input, hud, client   Tickets: FEAT.901

## Evidence
2026-12-29, the user:
- "I do NOT want to add modifier. I want to bind W to fire on release and clean only, with no other keys pressed."
- "I want to bind W+E (W holding) to fire on release or E, and not trigger W on further release of W, because WE already fired. This is the only option."
- "At the same time Alt+1 should fire on holding alt and pressing repeatedly 1 - on every press"

## Decision
1. A key a bound combo names (with exactly its modifiers) runs its own binding on release, and only if no other key was pressed while it was down.
2. A combo runs when one of its two keys is let go while the other is down. The other key then gives nothing of its own. Tapped again beside the key still held, the combo runs again.
3. Which of the two is let go first does not matter.
4. Of two such keys no combo joins, the one pressed over runs nothing and the later one runs its own.
5. A key in no combo runs on every press, its modifier held or not (Alt+1). A cut-off release runs no combo and no waiting key.

## Why
Waiting for both keys up made a held W useless: the combo could not be repeated, and came late.

## Consequences
- Replaces the second half of ADR 0483 item 1 (the combo once all its keys are up; an unbound set running each key's own binding). The rest of 0483 stands.
- `press:W` still walks at once, and the combo still runs.

## Superseded in part
ADR 0625 (2027-01-02) replaces item 1's "only if no other key was pressed while it was down" and item 4: another key that is not the combo's other key sends the waiting key at once.

## Sources
FEAT.901; src/runtime/hud/key_presses.gd.
