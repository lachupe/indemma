---
id: "FIX.2245"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Replace remaining legacy walls on this yard and its buildings. Preserve interior finishes and existing doors."}
topic_plan: "self"
fast_check: "wall_kits_smoke"
deep_check: "Inspect both approaches after bake"
---

# FIX.2245 — Use Tharbad house parts in the Inner Yard instance
## Goal and scope

House kit chat, 29 December 2026. “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Replace remaining legacy walls on this yard and its buildings. Preserve interior finishes and existing doors.

## Acceptance

- Replace remaining legacy walls on this yard and its buildings. Preserve interior finishes and existing doors.

## Validation

Capture rooms: 11567, 11568, 11569, 11570, 11571, 11572
Run wall_kits_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> Why are we still using the old wall kit?

## Handoff / resume

Initial implementation on fix/th-yard-29.
