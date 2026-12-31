---
id: "FIX.2388"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
topic_plan: "docs/plan/house-kit-track.md"
track: "House kit track"
verification: {"visual": "22020 and 22021 have clear furniture and usable approaches while the mallorn still surrounds the talan."}
fast_check: "tests/test_lorien_flet_dressing.py measures mallorn triangles against the two rooms"
deep_check: "mallorn_city_smoke and eye views of 22020 and 22021 against the same published base"
implementers: ["House kit worker's subagent", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
landed: "1d12e244041b 2026-12-31"
landed_work: "ec6d69ac4448"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "day": "2026-12-30", "sha": "1d12e244041b", "verdict": "land", "check": ["mallorn_city_smoke"], "remaining": "beyond 48 m the simpler crown still reaches into the rooms; four findings of the review mended afterwards in e6cac2afc1 and 05b2375859", "source": "storage/topics/house-kit-1228/library/REVIEW-2388.md", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "landed": "1d12e244041b 2026-12-31"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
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

## Note 2026-12-30

Built 1d12e244041b on fix/2388-library-foliage-1230, not landed. Words relied on: 22020 "Great boughs arch high above, forming a vast dome", "Bookshelves and tables stand in ranks"; 22021 "Chairs enough for many elves", "canopied by a living bough stand two thrones". Cause: both rooms are one storey up (floor 22.6 city), where the crown and sprays of the trunk tree at their shared corner hang; living walls are not the cause. Fix: tools/house_lab/lorien_city.py:clearings writes trees[].clear, city_batches.gd drops whole clumps in it; fact city.mallorn_clearings (needs architecture review). Measured triangles at 0-3.6 m: crown 290/432 -> 0, sprays 812/1088 -> 0 (22020/22021). Tree 0 loses 26% crown, 22% sprays; other trees untouched. No bake. Rollback: revert the commit. Left: independent review, mallorn_city_smoke, gate, pictures.

## Decisions and evidence

30 Dec 19:32, House kit: branch fix/2388-library-foliage-1230 @ 05b2375859, no bake input. Pictures before/after judged clear (storage/topics/house-kit-1228/library/sheet1.jpg, sheet2.jpg). Independent review LAND at 1d12e24404 (REVIEW-2388.md); its two findings fixed after it (clearing in a job and kept; smoke counts leaves left in the rooms), and the packed vertex format kept, which warm_kinds_smoke asked for. Next: when bake1230e has landed, merge main, quick_gate --landing, hand over. Known: beyond 48 m the simpler crown reaches into the rooms again; test_lorien_small_landmarks red on the rented machine by rounding, to be run on arch.

## Independent review 2026-12-30 · 1d12e244041b · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- day: 2026-12-30
- sha: 1d12e244041b
- verdict: land
- check: mallorn_city_smoke
- remaining: beyond 48 m the simpler crown still reaches into the rooms; four findings of the review mended afterwards in e6cac2afc1 and 05b2375859
- source: storage/topics/house-kit-1228/library/REVIEW-2388.md
- recorded_by: bc410bdf-7d74-5f6b-bc84-caa0fd7f992c

## Note 2026-12-30

Handed over for landing: fix/2388-library-foliage-1230 @ ec6d69ac44, landing gate passed, no bake.

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
