# 0531 — A door owns the stretch it hangs in, and a room's own wall goes before an open place's
Status: accepted
Date: 2026-12-22   Decided by: the user, on the proposal of the House kit workers' session with the fix of FIX.1443
Tags: sides, walls, bake, kits, houses   Tickets: FIX.1443

## Evidence
The hall Deeds, Writs and Maps (114396, Rivendell) has a closed south side with kit facts and no piece of its own. The path 8045 runs 96 units along
it. Its door to 99000 hangs in the middle, 32 units from the hall, and owned the whole line. The study 99001 lost its south side the same way.
The user's words in 0505, whose second sentence this narrows: "there might be a miniature or instance logo behind. In this case the miniatore or
instance should always take ownership though".

The user, 2026-12-22, asked whether a door may own only the stretch of wall it hangs in: "I'd say yes."

## Context
0505 lets a miniature or instance behind a stretch own it "always", before any wall kit. The plan applied that to every portal into a space, and put
every way with a leaf first too, each for the whole side of its room. For a front or a model that is right: it stands along the side. A plain door
stands in one place of it, whatever place lies behind.

## Decision
- A way with a leaf, or a portal into a space whose look is not `model`, comes first only on the stretch it hangs in: its opening and the wall either
  side that its frame stands between (`ENTRANCE_RUN_LEAST`, the length check T8 asks for). On any other stretch of the line the ordinary order decides.
- The portal's look decides, not its icon. 8045's portal has the icon `legend_home` and the look `door`: an instance lies behind, and still it counts as a
  door, for a door is what stands in the wall. This is where the rule departs from "always", and what the user is asked.
- A miniature's land side, plot, gem line or open front, and a way-in model, own their whole stretch as 0505 says.
- Two keys the order of 0505 holds equal are told apart by whose wall it is: the kit wall of a roofed room, or of a way where that way stands, goes
  before an open place's kit wall. Only after that does the lower key decide.

## Why
A door needs the wall it hangs in and no more. A house has its own walls (0505, "Every building has its own walls"), so its wall is not left to a path
that happens to have the lower number.

## Consequences
- Refines the precedence clause of 0505, which is marked there.
- On the bake of 21 December two stretches change their owner: 114396 south and 99001 south, both from 8045 north.
- The release check `own_walls` fails on a closed kit side whose stretch a way elsewhere on the line took, or that has neither a piece nor a stated
  reason. It keeps no second list of who may own a whole line: the bake writes those ways into the header (`line_owners`).
- Open: a room that cedes its whole line still has no wall under its own key for the game's lookups.

## Sources
FIX.1443; bake/side_pieces/side_pieces.py `owners_before()`, `own_wall()`; bake/side_pieces/side_stretches.py `plan()`; docs/contracts/facts.json
`side.stretch_owner`.
