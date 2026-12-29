---
id: "FIX.2275"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Fornost reshaping"
verification: {"visual": "Over the plank bridge from the east market arch and looking back from gate"}
topic_plan: "self"
fast_check: "test_frame_land.py"
deep_check: "deck_one_walk_smoke and measure wet span and dry abutments"
review: {"reviewer": "minaslook", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "40272ca1c7c7", "verdict": "land", "check": ["test_frame_land.py", "deck_one_walk_smoke"], "measured": "117 connected water samples, 13 under planks, both approaches level and dry", "remaining": "Check approach and reverse after package bake", "source": "storage/fornost-city29/minas-review.md", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "handed-over"
branch: "mapedit/fornost-minas-29@40272ca1c7c74ea8c3cad9c1dbeaae40c64479ab"
worktree: "mume3d-fornost-minas"
stage_note: "117 connected water samples, 13 under planks, both approaches level and dry. Package MAPEDIT.1600 and FIX.2275 together. See storage/fornost-city29/minas-combined.log"
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-minas", "branch": "mapedit/fornost-minas-29@40272ca1c7c74ea8c3cad9c1dbeaae40c64479ab", "started": "2026-12-29T09:33:40Z"}
---

# FIX.2275 — Minas Brethil — carry the local river under the plank bridge outside the east wall
## Goal and scope

User “Ok, keep minas part of the fornost instance, but layout it properly, as the texts suggest - outside of the east wall, over the bridge etc” and “Fixed the plank bridge and how it goes?” With MAPEDIT.1600 bringing the castle into the town frame, carry the local stream beneath Wooden Bridge 116915 only, outside the eastern wall. No overworld river, castle icon or new game exit.

## Acceptance

- 116914 west approach, 116915 wooded crossing, 116916 north bank towards the beech gate at 3764. Sound timber deck along the actual west and north ways, solid turn, no extra leg or dead end. Preserve the walking level.
- A small clear stream crosses UNDER that deck and continues into open land on both sides. Keep the two abutments dry. No unrelated sea, course or nearby room changes.
- Use the existing frame_land.lay_streams, frame_coast input, and shared deck owner. No fake gulf, new water room, duplicated deck or alternate floor.

## Validation

Capture rooms: 116913, 116914, 116915, 116916, 3764, 3779

Test test_frame_land.py for inland streams and a measured crossing on this layout. Include deck_one_walk_smoke. Visuals along route from the town and from the battlements after package.

## Decisions and evidence

18 December streets section N, layout section 2.8, and room 116915 name a small clear river and a strong wooden bridge. The October nested space moves inside the city frame by user decision. Lead design turns north before crossing. The local stream course is an inference. No mapped river in the overworld around Fornost, see storage/fornost-city29/overworld.txt.

## Handoff / resume

Implement and verify with MAPEDIT.1600.

## Independent review 2026-12-29 · 40272ca1c7c7 · minaslook

- reviewer: minaslook
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 40272ca1c7c7
- verdict: land
- check: test_frame_land.py, deck_one_walk_smoke
- measured: 117 connected water samples, 13 under planks, both approaches level and dry
- remaining: Check approach and reverse after package bake
- source: storage/fornost-city29/minas-review.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851
