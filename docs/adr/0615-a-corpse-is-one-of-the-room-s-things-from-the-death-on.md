# 0615 — A corpse is one of the room's things from the death on
Status: accepted
Date: 2026-12-30   Decided by: the user
Tags: corpses, containers, runtime   Tickets: MAPEDIT.1794

## Evidence
The user, 2026-12-30: "Corpses should be the same. Someone died - he fell down in animation and lies on the group. This is
the corpse. Until it decays. We enter the room, there is a corpse of a X. Take model of X, lay it down".

## Context
A body that had just fallen could not be clicked until the room was looked at again. A second path was then added for it,
with its own pick, words and click, beside the path of the corpses MUME lists.

## Decision
There is one kind of corpse. At a death the client writes the corpse at the head of the room's list of things
(`RoomContents.leave_corpse()`), as MUME's listing would have it. Everything that draws, names, clicks or opens it reads
that list. MUME's next display of the room replaces the list: a corpse it holds keeps the body that fell, in its place;
one it lacks goes. Only a room display, or leaving, takes a corpse away: when MMapper sends its last list again with a
container's new state (`entered` false), the state goes to the thing it is about, and what the client added or took away
since that list stays so, for corpses, drops and gets alike. A corpse found on entering is the model of the named creature, laid down.

- The body can be clicked from the death on, also while it falls.
- The added entry sends nothing to MUME.
- A container reply is matched by the word sent to MUME, counted in the client's list; MMapper's row number counts in its
  own older list and is translated first.
- A card, menu or tab holds its thing by the thing's row, not by its number, so it stays on it when the list is renumbered.
- The player's own corpse, a creature that disappeared, and a death with no figure drawn add no entry.

## Why
Two kinds of corpse needed two sets of rules and behaved differently for no reason the player can see.

## Consequences
The separate path for a fresh body is deleted and forbidden (`docs/contracts/facts.json`, `room.things`). Extends
[0566](0566-a-room-s-containers-stand-where-the-room-puts-them-not-where-the-playe.md). The client reads no line of decay or
butchering; a corpse goes with the next room display that lacks it.

## Sources
MAPEDIT.1794; `tests/containers_smoke.gd`; `tests/room_contents_smoke.gd`; `tests/inventory_actions_smoke.gd`.
