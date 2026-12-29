---
id: "MAPEDIT.1588"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Place the player at the northern branch points. Preserve the long connector footprints and exits. Check the west approach at the arch."}
topic_plan: "self"
fast_check: "arrival_spots_smoke"
deep_check: "Inspect both approaches after bake"
stage: "handed-over"
branch: "fix/rv-junctions-29"
worktree: "mume3d-rv-junctions-29"
stage_note: "NB10 merge b53871294d565f569b7b9548319badfc3923f84a. 27 Python tests plus gate. Check west study offset and all three northern junctions after bake."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-junctions-29", "branch": "fix/rv-junctions-29", "started": "2026-12-29T01:31:35Z"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
review: {"reviewer": "junctionreview and junctionhigh", "model": "Codex", "day": "2026-12-29", "sha": "08f50c2182a1", "verdict": "land", "check": ["arrival_spots_smoke"], "remaining": "Inspect 101329,101335,105212 from both ends and west study door from the arch.", "source": "storage/topics/rv-outdoor-28/junction-high.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
---

# MAPEDIT.1588 — Stand at northern Rivendell junctions in the long rooms

## Request

Request: place the player at the northern branch points in Rivendell.
Rooms / stable keys: 101329, 101335, 105212.
Expected result: stand near the adjoining side paths at the north end, keeping the long approaches.

## Goal and scope

House kit chat, 29 December 2026. “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Place the player at the northern branch points. Preserve the long connector footprints and exits. Check the west approach at the arch.

## Acceptance

- Place the player at the northern branch points. Preserve the long connector footprints and exits. Check the west approach at the arch.

## Validation

Capture rooms: 101329, 101335, 105212
Run arrival_spots_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> placement point for this room should be all N, at the T junction
> same here, placement point should be north
> the problem here has an easy solution, i guess. Yes, the room is big. But most part of it should be a filler. The whole part to the south. nothern part, where some of the connected rooms are (east) is important. So placement point should be in the north. The whole room should be like in the north. west room should be in the north too, not in the middle.

## Handoff / resume

Initial implementation on fix/rv-junctions-29.

## Edit and acceptance

Keep the existing layout. Update the player anchors in the hand layer with place_by_hand. Undo by restoring the three previous place and note fields. Room layout stays in space:rivendell-2.

## Independent review 2026-12-29 · b53871294d56 · junctionreview and junctionhigh

- reviewer: junctionreview and junctionhigh
- model: Codex
- day: 2026-12-29
- sha: b53871294d56
- verdict: land
- check: arrival_spots_smoke
- remaining: Inspect 101329,101335,105212 from both ends and west study door from the arch.
- source: storage/topics/rv-outdoor-28/junction-high.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-29 · 08f50c2182a1 · junctionreview and junctionhigh

- reviewer: junctionreview and junctionhigh
- model: Codex
- day: 2026-12-29
- sha: 08f50c2182a1
- verdict: land
- check: arrival_spots_smoke
- remaining: Inspect 101329,101335,105212 from both ends and west study door from the arch.
- source: storage/topics/rv-outdoor-28/junction-high.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
