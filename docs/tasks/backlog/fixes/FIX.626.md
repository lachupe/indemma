---
id: "FIX.626"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "cave-shell"
stage: "user"
stage_note: "verified by shots 2026-11-27: 12546 Underground Lake now draws as a rocky cave shell with water, not a kit-walled box."
---

# FIX.626 — Underground lakes, streams and some caves still drawn as old box rooms
## Goal and scope

Rooms 12546/12547 Underground Lake (Eregion), 9447-9449 Underground River/Stream (Goblin-town), 7729 Cavern in the Grey Mountains, 8438 Dark Dry Cave and others (6785, 5114) draw as square kit-walled box rooms, some floating in fog, not as the cave shell. Find why these are outside the cave-shell waves (water terrain SHALLOW/RAPIDS/WATER, INDOORS without cave name, built-room rule) and bring natural water caves into the shell by rule.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

- `python3 -m unittest tests.test_cave_shell` (the owner rule for every kind of water, under the rock and under the sky).
- `tools/quick_gate.sh`, then an off-screen capture of 12546, 12547, 9447-9449, 8438, 6785, 5114 after the landing bake.

## Decisions and evidence

- Cause (main 5bf6e9fb5): the shell owned a room of water only for terrain WATER (bake/cave_shell/rooms.py CAVE_TERRAINS). SHALLOW,
  RAPIDS and UNDERWATER rooms fell to "built" and kept the old box walls: 12546/12547 (RAPIDS), 9447-9449 (SHALLOW), 77972/77973
  (UNDERWATER) and the like in every wave frame.
- Fix, one rule for all four (WET_TERRAINS): a room of water is the shell's where its sky (the bake's row field, the game's RoomSky)
  is underground, or its name says cave (INDOOR_CAVE, for a sky misread such as 1124 "A Watery Cave"). Water under the open sky
  stays built: Emyn's foul swamp, Ost-in-Edhil's harbour and piers, Bree's pond, 104402 the sea by a dock, and the twelve channels of
  Tharbad's catacombs between the dungeon's built walls (these were the shell's before as WATER, under an open sky).
  Every check that read "WATER" (the bed, formations, standing zones, room fields) now reads `Room.wet`.
- 8438, 6785, 5114: already in the shell on main (waves 2-4 landed after the showcase pictures); their capture confirms.
- 7729 Cavern in the Grey Mountains: its place is on the Ancient Broken Road hold list (the user, 2026-11-23, FEAT.353); it stays
  out until that study, not a fault of this rule.

## Handoff / resume

Updated: 2026-11-24 CET
Commit: branch fix/626-water-caves
Implemented: the wet rule above (rooms.py owner_of(sky), Room.wet; mesh, formations, zones, step)
Validation: unit tests pass; capture after the landing bake
Next action: hand over; capture the named rooms on the landed bake
Blockers / unverified: the look of a SHALLOW/RAPIDS/UNDERWATER bed in the shell (same bed depth as WATER) is unseen until the bake

## Re-check 2026-11-25 (Cave systems session, cave batch 1)

On main 2c4b988e9 (with FIX.640/641) 12546, 12547, 9447, 6785, 8438 and 5114 are cave-shell rooms: water in a rock bed, no box walls (rows of storage/tmp/cave-all/batch1-before/sheet.png). No code change; to shots.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 7729 and 8438 are now cave shells of natural rock, not box rooms. But a flat pale rectangular slab sticks out into the void south of 8438's shell. The underground lakes and rivers (12546/12547, 9447-9449) were not captured.

Look at: 8438 south: the pale slab beyond the shell; capture 12546 and 9447 as well

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.626/7729-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.626/7729-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.626/7729-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.626/7729-close.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.626/8438-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.626/8438-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.626/8438-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.626/8438-close.png

Capture rooms: 12546, 12547, 7729
