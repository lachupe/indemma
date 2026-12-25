---
id: "FEAT.746"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_made_things.py: states, search, refusal of a body without words, every released body described"}
topic_plan: "self"
fast_check: "tests/test_made_things.py"
deep_check: "tools/assets.py made and used on the test machine: no model without a record or words"
implementers: ["48cde4bb-6fba-4600-ae52-31e5d94541ca", "TripoAI creature bodies batch"]
landed: "e664ee2d0751 2026-12-24"
landed_work: "f5bc8895ccfc"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.746 — Inventory and search over everything we ever generated: plain words, state and use for each model
## Goal and scope

Request (the user, 2026-12-23): "They are named in a wrong way! Tripos download invented some silly named, we never renamed.
Please, go over old documents, find tripo made models." "And then rename models always when importing, if this helps you find
them later." "Please, go over everything we generated, find everything we decide to keep. Make sure it is in game, used,
documented properly, in our asset database. And that we have skills and tools for searching in this databases - for all
tasks you just did. We need a) inventory of what we ever generated b) inventory of what is used"
Outcome: every generated model has a record with plain words, names, job, state and use; two inventory commands and one search
over them; installers that record the words. Nothing is wired into the game here and no installed file is renamed.
Constraints: ADR 0540, 0254 (names avoid pool words), 0161, 0197; keep/ is never changed.

## Acceptance

- `tools/assets.py made` gives each generated thing one state, with totals per tool; the columns "no record" and "no words" count
  every state, and both are 0 for models (71 loose pictures under keep/images have words but no library entry).
- `tools/assets.py used` lists every model file the game draws and what draws it; a table that only lists models is no use.
- `tools/assets.py find trout` (thrush, songbird, cat, wolf cub) returns the right bodies with file, state, mobs and picture.
- `tripo_install.py` and `player_bodies.py install` refuse a body without its plain words.

## Validation

tests: test_made_things.py, test_things.py, test_assets_tool.py, test_made_for.py

## Decisions and evidence

- The user, 2026-12-23, on the 15 broken models: "Yes, all broken. Drop and delete all of them fully."; on silverleaf and
  stone-guardian: "Drop and delete. They also do not quite fit into the setting"; on the wheat patch: "Keep ours, drop and delete
  proposed one"; on elven-garden-wall and elven-gate: "drop, we rendered new ones". Each is in its thing record.
- Good models nothing draws: `<storage>/inventory/keepers.md` on the test machine, a proposal only.

## Handoff / resume

Branch: feat/generated-inventory. The first review's eleven points are fixed. Next action: the coordinator's check and
hand-over.

## Note 2026-12-24

2026-12-24: the user: 'Yes, delete them'. The original Silverleaf and Stone Guardian downloads and their two rigged copies are deleted from keep/ on arch (73 MB); nothing in the game used them.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
