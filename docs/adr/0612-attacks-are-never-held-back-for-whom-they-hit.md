# 0612 — Attacks are never held back for whom they hit
Status: accepted
Date: 2026-12-30   Decided by: the user (points 1 and 2); the interface session (points 3 to 6)
Tags: hud, input, combat   Tickets: FEAT.916

## Evidence
- The user, 2026-12-30: "Remove the friend and do not anger sistem completely".
- Until then an attack at a friend, a keeper, a guard or a neutral player waited for a second, deliberate press (TODO 8.13 step 2b,
  the user's own request of 2026-10-01).

## Decision
1. An attack goes at the first press, whoever is picked: by button, action bar cell, key, a follower's order or quick action.
2. The client says of nobody that he is a friend or not to be angered: not on the fight bar, not on a card, not beside a typed attack.
3. Which side somebody is on stays, as a fact and not as a judgement (`FightSides.whose()`): the battle line (FEAT.756), the room list's
   colours, the window's palette and ornaments (0489) and whom a help spell is aimed at read it. It holds nothing back.
   A help spell is aimed at anyone of the player's own side who is picked. Before, one marked "do not anger" (a town's guard, a
   keeper) was left out and the spell went to the player himself; with the mark gone he is like any other of that side.
4. The mob database keeps side, race, aggro group and mount; `do_not_anger` is gone from it and from the tool that writes it.
5. An armed quick action is still never one against a player, a member of the group included. That rule comes from MUME's rules on
   robots, not from friendship.
6. The other checks of the action rules stay: what MUME itself would refuse (asleep, sitting, stunned) is dimmed and held as before.

## Why
Not recorded beyond the request.

## Consequences
- Quick actions, where switched on, offer an attack at whoever is picked, an innkeeper too.
- `#target friend` is gone; `#target ally` (the group) stays.
- A profile's old `friends` list is no longer read or copied; it is left in the file.
- Replaces the friend guard of TODO 8.13 step 2b.

## Sources
FEAT.916; `docs/current/session-and-protocol.md` (Sides and exact targets); `tests/first_press_smoke.gd`, `tests/fight_sides_smoke.gd`.
