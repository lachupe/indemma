---
id: "FIX.1302"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "b360585acdbb 2026-12-25"
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "b360585acd", "verdict": "land", "check": ["test_layer_receipts.py"], "remaining": "gems, landmarks, instance and layout space rows still open; taken only says the heights step was handed the row, not that it drew; new rows not in verify_hand_receipts", "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "b360585acdbb 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1302 — The other hand layers' rows and the space lines answer: gems, landmarks, rivers, land summits, instances, space fields (FIX.832 child 9)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: the rows of gems_hand, landmarks_hand, rivers_hand, land_hand summits, instances_hand and the space lines' fields (overlay_check SPACE_FIELDS) answer: a table like FIX.1294's for these layers and receipts from their readers. May split by layer.
Depends on: FIX.1294.
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- Every row of those layers has one receipt or a named held check after the bake.

## Validation

A table test like FIX.1294's; the after-bake check.

## Decisions and evidence

Parent: FIX.832. Split 2026-12-20 by the FIX.832 session.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Map-edit package 2026-12-21

One more field that is accepted and never read: a space's side way (not its front) takes `size` and `look: door` without a word. Read: `said_ways()` in `bake/layout_py/space_schema.py` maps only `sized`. 1845 north draws no door for this reason (found with MAPEDIT.1449). Wanted: read them, or refuse them and name the field to use. List the rows that hold such a field today.

## Note 2026-12-24

Partial, fix/1302-layer-row-receipts-1224 @ 60d3d81e1e (stacked on fix/1296-look-receipts-1224): river courses (rivers_hand.json) and summits (land_hand.json) get receipts at release step 8w from the heights report (bake/land/layer_receipts.py); hand_receipts.LAYER_ANSWERS marks gems, landmarks, instances and layout spaces (space fields) open under this ticket. taken means the heights report lists the row, not a looked-at effect; no hold smoke reads these rows. Remaining: gems (refusals come from bake/sockets/socket_bed.resolve(), not a store piece 8w reads); instances (bake/planes/sites.py); space lines (end in step 8 baked_space, after 8w, so need another noting point); landmarks; the 2026-12-21 note on size and look: door taken silently. Unrun: all tests including the new tests/test_layer_receipts.py and facts/step-folder checks, imports, gate, bake, screenshots (arch closed for runs). Only syntax and JSON parse checked. No review, not handed over, no PLEASE LAND. Pickup was refused: 'set a verification method and pass condition with task_index.py route'; no route was set, so the ticket has no owner or stage.

## Independent review 2026-12-25 · b360585acd · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: b360585acd
- verdict: land
- check: test_layer_receipts.py
- remaining: gems, landmarks, instance and layout space rows still open; taken only says the heights step was handed the row, not that it drew; new rows not in verify_hand_receipts
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
