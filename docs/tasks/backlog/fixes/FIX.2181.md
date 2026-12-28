---
id: "FIX.2181"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Dum Khazdul ramp visibility"
verification: {"visual": "Both ends of a sloping underground hall are visible at eye height without a dark cut across the entrance."}
topic_plan: "self"
fast_check: "town_hillside_smoke"
deep_check: "Inspect 97313 eyes west and 97325 eyes east after a bake"
implementers: ["01a2bd19-33c9-7580-85e2-4a0a38a27d44", "Dum Khazdul ramp visibility"]
stage: "in-progress"
branch: "fix/dwarf-ramp-1228"
worktree: "mume3d-dwarf-ramp-1228"
assignment: {"session": "01a2bd19-33c9-7580-85e2-4a0a38a27d44", "name": "Dum Khazdul ramp visibility", "machine": "archalpha", "worktree": "mume3d-dwarf-ramp-1228", "branch": "fix/dwarf-ramp-1228", "started": "2026-12-28T14:44:55Z"}
---

# FIX.2181 — Keep the sloping hall to Dum Khazdul visible from both floors
## Goal and scope

Request: The user, 2026-12-28, “Once the bake lands, go over the screenshots again. Check ceilings, props and the ramp, fix the overlaps and show me the results.”
Outcome: Keep the ramp’s floor and the adjacent hall visible from each other. Preserve the existing layout and avoid revealing unrelated rooms.
Depends on: FEAT.844
Constraints: ADR 0543 keeps both ends of a sloping way connected.

Fact and owner: town.hillside in bake/inputs/hillside_spec.py. InstanceSurround consumes the window’s selected rooms.

## Acceptance

- The rock surrounding a storey clears an adjoining landing on another storey wherever the window shows it.
- A different storey, hidden room or unrelated neighbour cannot open the surrounding rock.

## Validation

Capture rooms: 97313, 97325
Check: town_hillside_smoke

## Decisions and evidence

Both settled first-person views on a3dc2e22ee show a blocked entrance. MapWindow and SideDraw include the neighbouring room while InstanceSurround omits it.

## Handoff / resume

Updated: 2026-12-28 CET
Next action: Inspect both approaches after the change.
