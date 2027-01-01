---
id: "FEAT.941"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House Kit New"
verification: {"scenario": "Every stored house is byte-identical; each new field builds what it says inside and on the land; each refusal names room, field and value"}
topic_plan: "self"
fast_check: "tests/test_whole_record.py, tests/test_whole_houses.py, tests/test_whole_size.py, tests/test_whole_openings.py"
deep_check: "tests/whole_house_smoke.gd on a shipped world once a house uses a new field"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "in-progress"
branch: "feat/house-generator-forms-0101"
worktree: "mume3d-hk-forms"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-forms", "branch": "feat/house-generator-forms-0101", "started": "2027-01-01T15:08:44Z"}
---

# FEAT.941 — Whole-house forms say their windows, a mended roof and a cold chimney

## Goal and scope

Request: the user, 2027-01-01, relayed by the House Kit Rivendell session: "Have the Arch House Kit workers expand the generator while you design the regional styles and building blocks."
Outcome: a form of data/house_kit/whole_forms.json can state its windows by side, count and shape, a roof mended in a second material, and a chimney that stands outside only.
Every field is checked, and what the builder cannot make is refused with its reason. Styles, room entries and a bake are not part of it.
Constraints: no new materials; the doorways stay those of the baked ways.

Fact and owner: house.whole_house, `tools/house_lab/whole_plan.py:inside`

## Acceptance

- Every house already in the table is byte-identical, inside and on the land.
- Windows follow the stated count, side and shape on both faces of the house; zero is an answer; a window on a wall already taken is an error.
- An unknown field, side, count, shape or value, and words that are no exact quote, are refused by room, field and value.
- A mended roof keeps one shape, its eaves and closed seams, with the second material where a fixed rule puts it.
- A chimney of its own stands outside against the wall, gives no smoke and brings no hearth inside.

## Validation

Fast check: tests/test_whole_record.py, tests/test_whole_houses.py, tests/test_whole_size.py, tests/test_whole_openings.py.

Deep check: tests/whole_house_smoke.gd on a shipped world once a house uses a new field, and views of it from outside and inside.
