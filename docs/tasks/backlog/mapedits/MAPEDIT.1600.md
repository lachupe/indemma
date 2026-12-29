---
id: "MAPEDIT.1600"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Fornost reshaping"
verification: {"visual": "East from market through the arch and north over bridge, plus view from battlements"}
topic_plan: "self"
fast_check: "test_specs_apply.py"
deep_check: "Compare all rooms and arch, bridge and gate route before and after"
review: {"reviewer": "minaslook", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "40272ca1c7c7", "verdict": "land", "check": ["test_specs_apply.py"], "measured": "24 rooms in Fornost, five level links via the east arch and a 6 m wide path", "remaining": "Check approach and reverse after package bake", "source": "storage/fornost-city29/minas-review.md", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "handed-over"
branch: "mapedit/fornost-minas-29@40272ca1c7c74ea8c3cad9c1dbeaae40c64479ab"
worktree: "mume3d-fornost-minas"
stage_note: "24 rooms in Fornost, five level links via the east arch and a 6 m wide path. Package MAPEDIT.1600 and FIX.2275 together. See storage/fornost-city29/minas-combined.log"
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-minas", "branch": "mapedit/fornost-minas-29@40272ca1c7c74ea8c3cad9c1dbeaae40c64479ab", "started": "2026-12-29T09:33:32Z"}
---

# MAPEDIT.1600 — Fornost — place Minas Brethil beyond the east arch in the town instance

## Request

2026-12-29 user “Ok, keep minas part of the fornost instance, but layout it properly, as the texts suggest - outside of the east wall, over the bridge etc”. Earlier “So, A and just the city? With the walls, terrain if needed, but keep changes internal”. Supersedes FIX.52’s nested instance for Minas Brethil. ADR 0496 keeps ruins and Old Castle separate. No overworld river or icon change.

## Acceptance

- Enter from 116913 east under the city arch, along the stone-walled path 116914 to wooden bridge 116915, north to beech gate 116916 and into 3764. All in Fornost Erain, castle beyond the east wall. No portal jump, no extra exits, no shifted city or courtyard. Retain the stacked gate and views from 3779, the separate hall and the earlier MAPEDIT.601 courtyard decision.
- Check every room transferred, its local measurements, parent bindings and old portal removal. Keep exterior art unchanged. The bridge span, local water, path dressing and entrance are one visible route. Verify actual geometry before marking complete.

## Validation

Capture rooms: 116913, 116914, 116915, 116916, 3764, 3769, 3779, 3890

Use test_specs_apply.py, space_dump, room_fingerprint and layout checks on the route and nearby rooms, then a visual after package.

## Evidence and decisions

The 18 December Fornost study layout section 2.8 and streets section N. Lead design uses the existing east and north exits and a turn before the northbound span. Castle and town remain at their drawn locations in one shared frame. See storage/fornost-city29/minas-cells.md and minas.svg.

## Independent review 2026-12-29 · 40272ca1c7c7 · minaslook

- reviewer: minaslook
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 40272ca1c7c7
- verdict: land
- check: test_specs_apply.py
- measured: 24 rooms in Fornost, five level links via the east arch and a 6 m wide path
- remaining: Check approach and reverse after package bake
- source: storage/fornost-city29/minas-review.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## City placement study, 2026-12-29

The user, 29 December: “Have you reconsidered the layout of the city? The front gate and its complex is pretty likely all in the wall or at best one building at the wall, could it be? Then the western part, openings next to the wall, missing west wall, this strange garden. Check the rest of the city, make a proper narrowness and placement plan Look at Bree for inspiration”

This design follow-up leaves the branch unchanged. See indemma-knowledge readings/fornost-2026-12-29 at 9f7b012. 103 city ground plots, 110 reciprocal contacts. One gatehouse in the wall and a joined east wing. Preserve the guarded palisade and cliff, and test the western gap from both sides. Retain the single garden entrance. Use the schedule to adjust actual frontages as well as paving. No decision to move the outer icon. This takes priority over the next material pass.

## City plan revisions

The user, 2026-12-29: “I would squeeze, move do whatever to move this Dreary glade and its stair, but keep the square form for the walls. It seems possible.” “Also, Keep the towers at the gate same height. just make the eastern higher as well”. Prioritise a straight east wall at the existing market arch and matched high towers over the earlier stepped outline and lower eastern roof. Preserve Minas and the approach.
