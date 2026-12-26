# 0564 — F looks, the spacebar flees, and L is free
Status: accepted
Date: 2026-12-26   Decided by: the user; leaving L unbound and keeping Shift+F for escape are Claude's, told to the user
Tags: ui, input, hud, client   Tickets: FEAT.806

## Evidence
2026-12-26, the user: "We have to move L look to a different button closer to wasd, so F is the only one we can take instead of L. So flee is on the spacebar."

## Decision
1. F sends `look`. The spacebar flees (`hold:Space=#aim flee`, as before); keypad 0 still flees.
2. L has no shipped binding. Keypad 9 still sends `look`.
3. Shift+F still escapes.
4. A key the player's own files bind keeps their binding.

## Why
Look is needed close to the walking keys.

## Consequences
Revises ADR 0556 items 1 and 2 where they put flee on F and look on L. The rest of 0556 stands.

## Sources
FEAT.806; data/config/system/keys.txt.
