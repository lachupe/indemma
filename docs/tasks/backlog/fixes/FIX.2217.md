---
id: "FIX.2217"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Compare both ends of Marble Staircase 18058 and Fortune\u2019s Delving 44 with the ordinary utility stair 51 to 52"}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "Inspect both landings"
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
