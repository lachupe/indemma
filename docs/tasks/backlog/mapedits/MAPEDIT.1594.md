---
id: "MAPEDIT.1594"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Check which rooms connect. Stagger the eastern platforms uphill, seat exposed ledges on supports and correct the west and vertical approaches without changing the graph."}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "Inspect both approaches after bake"
review: {"reviewer": "fallsfirst and fallshigh", "model": "Codex", "day": "2026-12-29", "sha": "b8874723946f", "verdict": "land", "check": ["elven_lids_map_smoke"], "remaining": "Check ledges 8026-29 and river bank gallery posts after bake.", "source": "storage/topics/rv-outdoor-28/fallshigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "fix/rv-lanefronts-29"
worktree: "mume3d-rv-lanefronts-29"
stage_note: "For Arch House Kit combined 1229a gate. b8874723946f99205c72866183f4e94e6654f048. 335 Python tests passed, zero separated exits across 20 route rooms. Check ledges 8026-29 and river bank gallery posts after bake."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-lanefronts-29", "branch": "fix/rv-lanefronts-29", "started": "2026-12-29T09:04:11Z"}
---

# MAPEDIT.1594 — Step the eastern Bruinen platforms uphill and support the ledges

## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Check which rooms connect. Stagger the eastern platforms uphill, seat exposed ledges on supports and correct the west and vertical approaches without changing the graph.

## Acceptance

- Check which rooms connect. Stagger the eastern platforms uphill, seat exposed ledges on supports and correct the west and vertical approaches without changing the graph.

## Validation

Capture rooms: 8028, 18145, 8020
Run way_placement_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> this part lacks support below
> this exit up/down still does not work well
> west here is also broken
> this "platform" also has to climb E N and then more E N as we did with the souther platforms

## Handoff / resume

Initial implementation on fix/rv-platform-29.

## Independent review 2026-12-29 · b8874723946f · fallsfirst and fallshigh

- reviewer: fallsfirst and fallshigh
- model: Codex
- day: 2026-12-29
- sha: b8874723946f
- verdict: land
- check: elven_lids_map_smoke
- remaining: Check ledges 8026-29 and river bank gallery posts after bake.
- source: storage/topics/rv-outdoor-28/fallshigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
