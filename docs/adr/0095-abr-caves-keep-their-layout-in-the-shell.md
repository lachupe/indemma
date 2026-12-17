# 0095 — The Ancient Broken Road caves keep their instance layouts and join the cave shell; orc and carved kits are cave rock
Status: accepted
Date: 2026-11-25   Decided by: the user via the coordinator (the cave-shell session decided the details, the user away)
Tags: caves, layout, kits   Tickets: FEAT.353, FEAT.212

## The user's words
> Do whatever you want with the caves - re-layout, move, put all in one instance etc. Most of the time instance design makes sense, i guess, so do not overdo on stretching rooms, as we did in moria.

> Wait, orc wall kit - that's also caves, isn't it?

## Context
ADR 0084 held 36 caves near the Ancient Broken Road out of the shell until studied. The study (FEAT.353): a census of their
layouts (no stretched room, no two rooms on one cell, one exit drawn the wrong way) and a reading of every room's text, cave by
cave, through the Batches API (mume3d-knowledge prompts/abr-caves-study-2026-11-25.md). The reader kept 34 of 35 layouts; its
one "relayout" and most contradictions were its own misreading of the grid's north. 73 rooms of the Troll Caves wore an orc kit
and would have stayed walled boxes inside the shell.

## Decision
- The ABR caves keep their instance layouts and are the shell's wave 5 (data/cave_shell_waves.json); the bandit camp's path is
  open land and stays out.
- Only rooms whose words say vast grow, to 2 x 2 at most, and their neighbours keep their size: a way the growth pulls apart is a
  short tunnel the shell carves (tools/cavern_space.py --keep-sizes). Grown: the Troll Caves' Luminous Cave, Expansive Cavern and
  Lofty Cavern, the mine's Abandoned Mine Workings. Kept: the entrance Cavernous Maw and the dwarves' Stone Hall (built; FEAT.268).
- A cave room with an orc kit, or a kit cut into the rock (the bake's kit facts: hewn, or a natural family), is the shell's: rough,
  and finished for the dwarves' cut rock. Only real walls keep their kit: masonry, timber, houses. Orcs living in another people's
  halls keep the halls' walls: a pocket of at most four orc-kit rooms joined to built rooms and to no other cave room is built
  (rooms.hold_with_the_hall(): nine of Moria's rooms, the Dingy Passage and the Temple of the Red Eye among them; a lone patch of
  rock between dwarven halls looked wrong).

## Why
The texts fit the instance layouts; stretching rooms to close gaps is what the user did not want after Moria. The orcs' caves are
caves ("signs of crude toolwork", the Troll Caves' Low Roofed Tunnel).

## Consequences
Supersedes 0084. Refines 0056 for caves: a people's kit on rock gives the shell's finish, not built walls. The kit rule reaches every
wave (Goblin-town's and Moria's orc and cut-rock rooms become shell rock). Left as noted, not changed: two slopes drawn level
(15932, 16178) and two ways down that land a few cells off (118674 to 119328; 118688 north to the Hovel 119357).

## Sources
FEAT.353; storage notes of the study (census.json, study.json); tools/place_by_hand/cavern-abr-troll.json, cavern-abr-mine.json.
