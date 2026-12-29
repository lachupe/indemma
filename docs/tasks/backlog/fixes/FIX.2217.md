---
id: "FIX.2217"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Compare both ends of Marble Staircase 18058 and Fortune\u2019s Delving 44 with the ordinary utility stair 51 to 52"}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "Inspect both landings"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "259ba8389f31 2026-12-29"
review: {"reviewer": "railcheck and bluefresh", "model": "Codex", "day": "2026-12-28", "sha": "259ba8389f31", "verdict": "land", "check": ["kit_stair_smoke"], "remaining": "Check guards, sign, clearance on landing and shadowed turn after package bake. Existing offset preserved per MAPEDIT.798.", "source": "storage/topics/elven-stairs-28/bluefirst.md and bluefresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "259ba8389f31 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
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

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
