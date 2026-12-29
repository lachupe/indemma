---
id: "MAPEDIT.1595"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Align the two bridge halves and both landings with the actual exits. Keep the deck continuous through its turn, with no freestanding wall."}
topic_plan: "self"
fast_check: "bridge_arch_smoke"
deep_check: "Inspect both approaches after bake"
review: {"reviewer": "fallsfirst and fallshigh", "model": "Codex", "day": "2026-12-29", "sha": "b8874723946f", "verdict": "land", "check": ["bridge_arch_smoke"], "remaining": "Check high garden curve, joints and both flights after bake.", "source": "storage/topics/rv-outdoor-28/fallshigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "fix/rv-lanefronts-29"
worktree: "mume3d-rv-lanefronts-29"
stage_note: "For Arch House Kit combined 1229a gate. b8874723946f99205c72866183f4e94e6654f048. 335 Python tests passed, zero separated exits across 20 route rooms. Check high garden curve, joints and both flights after bake."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-lanefronts-29", "branch": "fix/rv-lanefronts-29", "started": "2026-12-29T09:04:17Z"}
---

# MAPEDIT.1595 — Join the two northern high bridge rooms into one turning white span

## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Align the two bridge halves and both landings with the actual exits. Keep the deck continuous through its turn, with no freestanding wall.

## Acceptance

- Align the two bridge halves and both landings with the actual exits. Keep the deck continuous through its turn, with no freestanding wall.

## Validation

Capture rooms: 105228, 105229
Run bridge_arch_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> does not look good or correct
> and then the bridge leads in this room. Realign, relayout
> well, this is one bridge, it is apparently in the 2 rooms between exits up and down and it is curved. like S or smething

## Handoff / resume

Initial implementation on fix/rv-highspan-29.

## Independent review 2026-12-29 · b8874723946f · fallsfirst and fallshigh

- reviewer: fallsfirst and fallshigh
- model: Codex
- day: 2026-12-29
- sha: b8874723946f
- verdict: land
- check: bridge_arch_smoke
- remaining: Check high garden curve, joints and both flights after bake.
- source: storage/topics/rv-outdoor-28/fallshigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
