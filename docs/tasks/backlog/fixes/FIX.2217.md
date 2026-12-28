---
id: "FIX.2217"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"scenario": "Compare both ends of Marble Staircase 18058 and Fortune\u2019s Delving 44 with the ordinary utility stair 51 to 52"}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "Inspect both landings"
review: {"reviewer": "railcheck and bluefresh", "model": "Codex", "day": "2026-12-28", "sha": "259ba8389f31", "verdict": "land", "check": ["kit_stair_smoke"], "remaining": "Check guards, sign, clearance on landing and shadowed turn after package bake. Existing offset preserved per MAPEDIT.798.", "source": "storage/topics/elven-stairs-28/bluefirst.md and bluefresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "fix/blue-marble-28"
worktree: "mume3d-blue-marble-28"
stage_note: "Marble stair and landing. 54 Python tests and gate passed. No placement drift. Standalone placement check reports the two pre-existing directions of the offset between 18058 and 44 per MAPEDIT.798. Both positions retained and transition screened. Visual verification after package."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-blue-marble-28", "branch": "fix/blue-marble-28", "started": "2026-12-28T19:50:31Z"}
---

# FIX.2217 — Blue Mountains — broad engraved Marble Staircase and Fortune’s Delving landing
## Goal and scope

Request:
> Even dwarven stairs in blue mountain often look off.

## Decisions and evidence
The Marble Staircase (18058) and Fortune’s Delving (44) describe a broad ceremonial stair with intricate abstract engraving along the riser edges. See data/map/rooms/018.txt and 000.txt. NB5 has a 1.8 m x 4.15 m stair at each end, just like Dum Khazdul to the Ironworks. Their plan centres are 26.06 m east and 16 m south apart after stair offsets. The marble model slope 0.516 misses the allowed fit for 4.6 m rise. Audit at storage/topics/elven-stairs-28/audit.md §6.

## Acceptance
* Give the ceremonial stair its own width and incised edges, in dwarven materials. Keep the guards, sign and exits legible.
* Resolve the offset with believable intermediate turns or a screened continuation. Keep the authored room positions unless a layout change is separately agreed.
* Check the ordinary 51 to 52 utility stair still lines up.

## Validation
Inspect both ends in game. Check tread widths, door clearance and approach from both landings.

## Handoff / resume
Open follow-up to FIX.2216. No dwarven geometry changed there.

## Independent review 2026-12-28 · 259ba8389f31 · railcheck and bluefresh

- reviewer: railcheck and bluefresh
- model: Codex
- day: 2026-12-28
- sha: 259ba8389f31
- verdict: land
- check: kit_stair_smoke
- remaining: Check guards, sign, clearance on landing and shadowed turn after package bake. Existing offset preserved per MAPEDIT.798.
- source: storage/topics/elven-stairs-28/bluefirst.md and bluefresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
