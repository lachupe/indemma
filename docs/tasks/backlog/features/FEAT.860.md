---
id: "FEAT.860"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"scenario": "Room-specific elven architecture follows the readings without changing movement or exposing hidden rooms"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare kit assignments against room texts and audit coverage"
deep_check: "Inspect generated exteriors and interiors on the next baked world"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit"]
stage: "in-progress"
branch: "feat/edhil-1228"
worktree: "mume3d-edhil-1228"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-edhil-1228", "branch": "feat/edhil-1228", "started": "2026-12-28T10:38:12Z"}
---

# FEAT.860 — Ost-in-Edhil surface ruins and surviving elven kit details
## Goal and scope

The user on 28 December 2026 wrote “Yes, please. Have workers go through all the remaining elven places and adapt them to the new kit. Give Amanrandil a proper marble temple of his own.

And also start a very important worker on ost-in-edhil. At first just may be update the elven kit, and may be fix the low hanging fruits - most obvious issues”

Ost-in-Edhil, first surface pass. Keep the underground workshop ticket separate.

## Acceptance

- Surviving elven buildings show appropriate kit details and obvious material errors are corrected. Ruined openings stay open.
- Preserve exits, room connectivity, hidden places and authored materials. Check each change against room evidence.

## Validation

Compare room assignments and kit plans, then inspect representative rooms in the next baked world.
