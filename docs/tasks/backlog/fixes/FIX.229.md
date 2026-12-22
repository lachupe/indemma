---
id: "FIX.229"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
legacy_id: "FIX.229"
owner: "unassigned"
closed: "2026-10-16"
---

# FIX.229 — The room info panel keeps the previous room's description (Low Rise 110631 shown with Ice Mound's text)
## Goal and scope

The user's screenshot, 2026-10-16, after `mgoto 34276`, `mgoto 60221` and `mgoto 110683` in the offline
explorer: the room info panel names "Low Rise #110631" (FIELD, 52,-89), but its description is Ice Mound's (60221:
"The trail comes to a sudden end at a mound of ice. The temperature, well below freezing, ..."). Low Rise's own words
("The land rises a short distance above its surroundings ... A small path runs to the north, where a clusters of
houses can be seen.") are not shown. The exits line (north, east, south, west) is Low Rise's. Find why the
description lags behind the name (a cache keyed by something else, an mgoto that sets the view's room but not the
panel's text, a description fetched once). Fix it so the panel always shows the shown room's own description.

## Acceptance

- After any sequence of mgoto and walking, the panel's name, description and exits all belong to the same room.
- Online (MMapper's room) and offline both.

## Validation

A smoke reproducing mgoto A, mgoto B, then walking to C, checking the panel's description each time;
tools/quick_gate.sh with the touched smokes.

## Decisions and evidence

Filed by the coordinator from the user's screenshot (the screenshot was in the conversation, not saved).

2026-10-16, the cause: the same bug as FIX.225 (landed on main at 14:00), in a game that ran an older build. The
user's checkout (/home/db/mume/mume3d) fast-forwarded from 3f5f2d3a8 (no FIX.225) to f36ce4bff only at 14:50:13
(`git reflog`); the game whose log rotated at 14:47:45 (godot2026-10-16T14.47.45.log in the user data's logs/) ran
the older build, and this task was filed at 14:59 from that game's screenshot. Before FIX.225, InfoBar.show_room()
set the words, the tooltip and the Details window but cut the flow's label (`description.text`) only on a toggle or a
resize: the label kept the last room it was cut for (Ice Mound here) under every later name and exits line, as seen.
No other path writes the description: Navigator.take_room() and the mgoto both reach
MapExplorer.update_room_details(), which hands show_room() the room's name, catalogue.field(id, "description"),
its id, and then its exits, all from `current`; online the same function runs from the body's confirmed room.

The new smoke, tests/panel_walk_description_smoke.gd (map tier), replays the user's sequence in the whole explorer:
mgoto 34276, mgoto 60221, mgoto 110683, then the six steps to Low Rise (110684, 110714, 110637, 110562, 110561,
110631), and after each it checks the panel's name and number, the words kept, the flow's text (View > Room
description on) and the exits line against the shown room. On current main: 49 checks pass. With FIX.225's call
taken out (a mutation run, not committed) it fails exactly as the screenshot: every room after Shallow Gulf shows
Shallow Gulf's words, and the first mgoto keeps the start room's.

## Handoff / resume

Updated: 2026-10-16 (CEST)
Commit: branch claude/fix-228-229-panel-water (see the hand-over for the SHA)
Implemented: superseded by FIX.225 (the same bug; evidence above); no code change; a whole-explorer smoke of the
  user's mgoto/walk sequence.
Validation: panel_walk_description_smoke 49/49 on origin/main 4417a09b4 + the smoke; fails as reported with FIX.225
  reverted; gate in the hand-over.
Next action: none here; the user's look stays in docs/revision.md (Offline) as FIX.225's check.
Blockers / unverified: online (MMapper's room) not run: MUME is down; the online path is the same update_room_details().
Proposed TODO / changelog text: FIX.229: the room panel showing Ice Mound's words under Low Rise was FIX.225's bug in
  a game started before that fix was pulled; a new smoke walks the user's mgoto/walk sequence through the whole
  explorer and checks name, description and exits each step. Check: restart, repeat the sequence.
