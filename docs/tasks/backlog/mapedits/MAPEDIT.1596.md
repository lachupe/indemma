---
id: "MAPEDIT.1596"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Check every long Rivendell side street for continuity, align real entrances, replace old exteriors and supply grounded house fronts where the room text warrants them."}
topic_plan: "self"
fast_check: "arrival_spots_smoke"
deep_check: "Inspect both approaches after bake"
review: {"reviewer": "fallsfirst and pinehigh", "model": "Codex", "day": "2026-12-29", "sha": "f4a70705efa7", "verdict": "land", "check": ["arrival_spots_smoke"], "remaining": "Inspect pine clearing with 3 house fronts, vineyard lane and garden after integrated roof refresh and bake.", "source": "storage/topics/rv-outdoor-28/pinehigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "fix/rv-lanefronts-29"
worktree: "mume3d-rv-lanefronts-29"
stage_note: "For Arch House Kit combined 1229a gate. f4a70705efa7ca84613dc446e44536ca90007b4c. 335 Python and 58 house wave tests passed on follow-up, sampled 1089 heights under west home, verified no separated exits. Inspect pine clearing with 3 house fronts, vineyard lane and garden after integrated roof refresh and bake."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-lanefronts-29", "branch": "fix/rv-lanefronts-29", "started": "2026-12-29T08:35:03Z"}
---

# MAPEDIT.1596 — Seat Rivendell lane frontages and side entrances on long rooms

## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Check every long Rivendell side street for continuity, align real entrances, replace old exteriors and supply grounded house fronts where the room text warrants them.

## Acceptance

- Check every long Rivendell side street for continuity, align real entrances, replace old exteriors and supply grounded house fronts where the room text warrants them.

## Validation

Capture rooms: 101335, 101329, 105212, 105222
Run arrival_spots_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> placement point for this room should be all N, at the T junction
> same here, placement point should be north
> this wall looks all broken
> Annoying, when i look this way and press W, I end up in the legendhome south, but it looks like i would actually go down, i assume
> the housess all over the place still use OLD kits. I'd say make them ALL use new kit. We have the same problem as with all the buildings outside before. RETIRE ALL OLD KITS, i guess
> the problem here has an easy solution, i guess. Yes, the room is big. But most part of it should be a filler. The whole part to the south. nothern part, where some of the connected rooms are (east) is important. So placement point should be in the north. The whole room should be like in the north. west room should be in the north too, not in the middle.

## Handoff / resume

Initial implementation on fix/rv-lanefronts-29.

## Independent review 2026-12-29 · b8874723946f · fallsfirst and fallshigh

- reviewer: fallsfirst and fallshigh
- model: Codex
- day: 2026-12-29
- sha: b8874723946f
- verdict: land
- check: way_placement_smoke
- remaining: Check long lanes, private houses, Naron roof and garden stop after integrated roof refresh and bake.
- source: storage/topics/rv-outdoor-28/fallshigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-29 · f4a70705efa7 · fallsfirst and pinehigh

- reviewer: fallsfirst and pinehigh
- model: Codex
- day: 2026-12-29
- sha: f4a70705efa7
- verdict: land
- check: arrival_spots_smoke
- remaining: Inspect pine clearing with 3 house fronts, vineyard lane and garden after integrated roof refresh and bake.
- source: storage/topics/rv-outdoor-28/pinehigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
