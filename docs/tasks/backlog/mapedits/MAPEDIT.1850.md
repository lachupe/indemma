---
id: "MAPEDIT.1850"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "ABR caves"
verification: {"visual": "The north wall carries the waterfall clear of both approaches. A single prominent black altar faces east under the three bands of inscriptions."}
topic_plan: "self"
fast_check: "Resolve north wall and inspect altar sources"
deep_check: "Inspect both approaches to waterfall and view from shrine entrance"
stage: "handed-over"
branch: "mapedit/abr-landmarks-0101"
worktree: "mume3d-abr-landmarks"
stage_note: "Two readings only. North wall and spray verified through layer merge, single socket plus three murals verified on data. Gate and post-bake views pending. Shared refresh with the lake, people and world bake inputs changed."
assignment: {"session": "01a2cdfa-5f28-7241-b456-a11daeb1c7a7", "name": "ABR caves", "machine": "archalpha", "worktree": "mume3d-abr-landmarks", "branch": "mapedit/abr-landmarks-0101", "started": "2026-12-31T23:28:48Z"}
implementers: ["01a2cdfa-5f28-7241-b456-a11daeb1c7a7", "ABR caves"]
review: {"reviewer": "landmarks_review", "model": "GPT-6.3-Codex", "day": "2027-01-01", "sha": "5ae721ce86da", "verdict": "land", "check": ["waterfalls_smoke", "gem_stand_smoke"], "remaining": "Check waterfall from both approaches and altar from the east after the shared bake.", "source": "storage/readings/abr-design/landmark-review.md and landmarks-check.log", "topic": {}, "recorded_by": "01a2cdfa-5f28-7241-b456-a11daeb1c7a7"}
---

# MAPEDIT.1850 — Ancient Broken Road caves — put Dark Waterfall against its north wall and reconcile the Black Altar

## Request

> Start with major layout reconstruction where needed and then continue with fixes

The Ancient Broken Road study in knowledge, proposals/abr-design-2026-12-31/audit.md, identifies two landmarks needing attention.

## Acceptance

- 118899 (mume:15536472) Dark Waterfall. Replace the unspecified across-room fall with the north wall fall described in the room. Keep spray, the east and west ways and the separately owned roof height.
- 118460 (mume:3340316) Black Altar. Check for duplicate placements before changing anything. Retain the single prominent socket altar chosen in MAPEDIT.1235 and all three wall murals.

## Validation

Check the effective readings and the route ends. Inspect after the shared bake from both waterfall approaches and from the east entrance to the shrine. Undo only the changed room entries in readings.json by reversing the corresponding diff. No placement or exit edits.

Capture rooms: 118899, 118460

## Independent review 2027-01-01 · 5ae721ce86da · landmarks_review

- reviewer: landmarks_review
- model: GPT-6.3-Codex
- day: 2027-01-01
- sha: 5ae721ce86da
- verdict: land
- check: waterfalls_smoke, gem_stand_smoke
- remaining: Check waterfall from both approaches and altar from the east after the shared bake.
- source: storage/readings/abr-design/landmark-review.md and landmarks-check.log
- recorded_by: 01a2cdfa-5f28-7241-b456-a11daeb1c7a7
