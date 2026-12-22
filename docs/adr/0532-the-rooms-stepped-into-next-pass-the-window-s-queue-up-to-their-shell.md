# 0532 — The rooms stepped into next pass the window's queue up to their shell
Status: accepted
Date: 2026-12-22   Decided by: the Performance session, not the user
Tags: perf, streaming, rooms   Tickets: PERF.206

## Evidence
- The user's words this rests on and does not change, 2026-12-10: "prio 0 to all properties of the room I stand in, then the rest"
  (0317, carried by 0476).
- 0476 rule 4 holds two sentences that can contradict each other: "Rooms ahead of the walk stay behind the window's rooms." and
  "The body's room is at 2a before the body arrives."

## Context
An exit can lead many cells away: on the walk of `reach_preload_smoke` one jumps 32 cells (3188 to 3191). Such a room lies outside the
window. While rooms ahead waited for the whole window, the body could step into a room that was not built (PERF.206).

## Decision
Narrows 0476 rule 4. Where its two sentences conflict, "the body's room is at 2a before the body arrives" wins.
1. The body's room keeps every rung first, always. No room outside the window is begun before it is whole.
2. Only the rooms the next steps go into pass the window's queue: the moves typed ahead in their order (`lead_steps()`, 4 to 12), else the
   room behind each exit. They pass up to their shell. The props of
   one outside the window come after every piece of the window that can be made.
3. Every other room ahead stays behind the window's rooms, as 0476 says.

## Why
A room that is missing when the body stands in it is worse than a far room of the window that comes a little later.

## Consequences
- In the code the shell rung (`RoomRung.SHELL`) holds the floor and cover its plan lays with it, so 2b of 0476 comes along with 2a.
- `room_ladder_smoke` (`check_steps_into()`) checks both bounds.
- The sentence narrowed came into 0476 from 0317, an accepted decision of the user's; the user is to be told of this narrowing.
- The rest of 0476 stands.

## Sources
PERF.206; ADRs 0317, 0476; `src/runtime/world/room_ladder.gd`, `src/runtime/world/reach_preload.gd`.
