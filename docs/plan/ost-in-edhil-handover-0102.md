# Ost-in-Edhil • handover of the Arch worker • 2 January 2027

The user, 2 January 2027: "Please, update the track, place a handover. We will archive you and pause for some time". The track is paused. The plan, the
order of work and the decisions stay in [the track page](ost-in-edhil.md); the architect is the Codex session Ost-in-Edhil (01a2c13c).
This session was dc73de77 (board name "Ost-in-Edhil worker").

## Where it stands

- **On main:** the workshops on both banks of the water (MAPEDIT.1813, FIX.2401, FIX.2408, FIX.2412), the stream bed (FIX.2474), the silver bridges
  (FEAT.937) and the view over the water from both bridges (FIX.2486, ADR 0617). The last two came with package bake0101b (0821cb0411).
- **Seen in the baked game, 1 January:** each bridge sees the other over the water, no walls; both are seen from the water.
- **Waiting to land:** `feat/edhil-dry-bank-0101` @ 5921236edc, FIX.2522: fills a dry trench in the bank at the north-east of bridge 13361,
  which FIX.2486 left. Handed to the coordinator (board 2303ad53ea03) for the next planned bake, no bake of its own. Reviewed: LAND. Its landing
  gate FAILED, only in old_kit_smoke and test_old_kit_list for room 101801, which bake0101b's log shows too (MAPEDIT.1857). Merges cleanly with
  main as of 2 January. Not baked, not seen in the game.

## First steps on resuming

1. Is the branch on main? `git merge-base --is-ancestor 5921236edc origin/main`. If not, ask the coordinator which bake takes it.
2. After its bake, one batch of three views: 13361 looking north, 13361 from above, 13386 looking south. Expected: the bank reaches the bridge's side
   whole, no black slivers, the view over the water as before. A small dark patch at the very corner (x 7.5 to 8) is known and stays.
   Views and commands: storage/topics/edhil-1230/2486-after-bake/ (run.sh, views.txt, look.md with the pictures before the mend).
   Nobody holds this look while the track is paused; FIX.2522 stays open for it.
3. Ask the architect for the next released part (below). Nothing below may be started without that.

## Held for the architect's design

- Lamps and the light ball; the stone vault; the ceiling finish of 14 rooms.
- The hidden panel of 13386: still a black hole with loose splinters round it.
- The gap at the grotto, the ceiling of the spiral 13374, the openings at the hill's foot, foam and unjoined patches at the stream's south end.
- The track page's parts D to H (forge and House, citadel, entrances, bluffs and harbour, kit and final walk) are not started by this worker.

## Open or uncertain

- The record of MAPEDIT.1813 still says handed-over although its work is on main; the look "one stretch of water from both banks" was not signed off.
- FIX.2486 and FEAT.937 were closed by the user on 1 January ("Close all tickets in the verify category"). The cost of the silver bridges on a
  weak graphics card was never measured.
- FIX.2522 leaves pits where an opening runs over solid rock, or where a dry room ends short of the side; no such place is on the map today.
- No reply from the architect to the report of 1 January (board e8c0acdd01b8).

## Tools and places

- storage/topics/edhil-1230/ on arch holds all studies, reviews and pictures. gap_build.py builds the rock in memory in seconds, gap_down.py maps its
  ground from above, gap_look.py and gap_rays.py look from the bridges. They read the worktree `mume3d-edhil-silver` by name.
- That worktree is clean and pushed, and its lock is taken off, so the automatic sweep may remove it. Recreate it from the branch under the same name.
- Lesson: the hole check (loose_edges) missed both the trench and a gap in the mend's first version. Also scan the ground straight down, and ask
  whether a hollow is drawn with water.
