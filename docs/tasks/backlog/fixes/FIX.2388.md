---
id: "FIX.2388"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"
topic_plan: "docs/plan/house-kit-track.md"
track: "House kit track"
verification: {"visual": "22020 and 22021 have clear furniture and usable approaches while the mallorn still surrounds the talan."}
fast_check: "tests/test_lorien_flet_dressing.py measures mallorn triangles against the two rooms"
deep_check: "mallorn_city_smoke and eye views of 22020 and 22021 against the same published base"
implementers: ["bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "fix/2388-library-foliage-1230"
worktree: "mume3d-hk-library"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "machine": "archalpha", "worktree": "mume3d-hk-library", "branch": "fix/2388-library-foliage-1230", "started": "2026-12-30T17:51:41Z"}
---

# FIX.2388 — Lórien, keep mallorn foliage clear of the Great Library and adjoining hall
## Goal and scope

The user asked “Have the workers go through Lorien and the other elven places and use this kit wherever it fits the room descriptions. Keep ost-in-edhil out tho.”
The review of the installed Great Library found golden foliage intersecting furniture. The city tree crosses both rooms independently of the living walls in FIX.2328. Read both descriptions, adjacent rooms, sources and approach before changing the local tree dressing.

| Room | Before | Required result |
|---|---|---|
| 22020 Great Library | Crown and sprays cut shelves and table | Furniture, screens and east approach stay clear. Keep the corner trunk and the view into the canopy. |
| 22021 adjoining hall | Foliage enters occupied volume | Preserve the surrounding crown and clear the usable hall and exits. |

## Acceptance and validation

Use the measured transformed triangles and furniture bounds as a failing control. Check other storeys and a separate unaffected tree. Keep the common mallorn model, living walls, rooms, doors and travel unchanged. Avoid global canopy shifts. Check tests/test_lorien_flet_dressing.py and mallorn_city_smoke after review. Compare both eye views against the same published base and inspect exterior canopy continuity. Record source owner, rollback, patch, measurements and remaining risks.

## Acceptance

- No mallorn crown, spray or bole triangle of the city tree cuts the furniture, the east approach or the standing space of 22020; a measured test fails before the fix.
- The usable hall and exits of 22021 are clear of the same foliage.
- The corner trunk, the view into the canopy, the common mallorn model, the other storeys and the other trees are unchanged.

## Pickup 2026-12-30

Capture rooms: 22020, 22021
