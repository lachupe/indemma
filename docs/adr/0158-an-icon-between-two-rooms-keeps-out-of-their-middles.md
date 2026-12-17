# 0158 — An icon between two rooms stays out of their middle thirds
Status: accepted
Date: 2026-11-28   Decided by: the user
Tags: entrances, instances, icons   Tickets: MAPEDIT.1299, MAPEDIT.1300, MAPEDIT.1298

## The user's words
> 2 should be smaller. I'd in general go for 1/4 of 2 rooms, i think. If thats too little, then 1/3 of two rooms
> 3 i want the trunk to be like 1/3 of the room max and to take up to western rooms side space.
> I.e. seach room is from west to east (side, center, side)
> So trunk is like side for the other room too, and should be allowed to enter the other room up to the side limit.
> I thin this is exactly how i want it.

(Answers on the Swanfleet cabin, MAPEDIT.1299, and the huge tree's trunk, MAPEDIT.1300. On the castle of Minhiriath,
MAPEDIT.1298: "3 rooms are taken out, the others stay in the instance and build a 2 room icon for the castle", and
"place the castle next to the entrance and let me live-check".)

## Context
The cabin's two ways in drew two house models side by side on the border of Brushy Grassland 11794 and A Trail in the
Plains 11473. The trunk, a full cell across on the border of 12076 and 12075, covered half of 12075 up to where the
figure lands.

## Decision
- A room is read west to east as side, centre, side (thirds). An instance icon standing on the border between two
  rooms takes only their sides: at most a third of a cell into either room, never into a room's middle third.
- A small icon between two rooms is about a quarter of the two rooms' width (8 m of 32 m), a third (about 10.7 m)
  when a quarter is too small for what it shows.
- An icon that belongs to one room's side (the trunk, in 12076's east third) may reach into the neighbour's side up to
  its side limit.
- A place whose icon the user names by cells (the castle of Minhiriath, two cells next to its entrance) is built on
  those cells and judged live.

## Why
The middle of a room is where the figure stands and lands; an icon there swallows it (12075).

## Consequences
gem.swanfleet-cabin is 8 m on the 11794/11473 border; the trunk portal is a third of a cell, centred in 12076's east
third. Refines [0151](0151-a-hand-model-row-is-authoritative.md): the hand row is still drawn as told; its size follows
this rule.

## Sources
MAPEDIT.1298, MAPEDIT.1299, MAPEDIT.1300; data/overlays/gems_hand.json; tools/place_by_hand/hand_20261115_tree_trunk.json.
