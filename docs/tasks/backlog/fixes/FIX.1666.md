---
id: "FIX.1666"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "the baked world is the same without the editor's shared functions"}
topic_plan: "self"
fast_check: "overlay_layers_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh Opus reviewer, 24 Dec", "day": "2026-12-24", "sha": "e3140d7e8387", "verdict": "land", "check": ["scripts_compile_smoke"], "source": "storage/topics/bugfixing-1223/review-1666.md; judged 7339091621, then only FEAT.765's reviewed tip merged", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet fixer, Bug fix tickets"]
stage: "handed-over"
branch: "fix/1666-editor-leftovers-1224@e3140d7e8387a98699f6b68211f0437fe7d78ba5"
worktree: "mume3d-bf-1666"
stage_note: "On top of FEAT.765. Review LAND, landing gate passed 16 of 16, needs a bake (8g, 8t)."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1666", "branch": "fix/1666-editor-leftovers-1224@e3140d7e8387a98699f6b68211f0437fe7d78ba5", "started": "2026-12-24T19:21:54Z"}
---

# FIX.1666 — Shared map code that only the retired prop editor called is still there
## Goal and scope

Request: follow-up of FEAT.765 (the user, 2026-12-24: "Retire, remove all of its testa"); ADR 0544 leaves these parts for a later bake.
Outcome: the shared code that only the prop editor called is gone; no room, prop or place changes.
Constraints: these files are bake inputs, so the change goes in with a bake; the bake's own output stays the same.

The parts, by the review of FEAT.765: `MapOverlay.bake_entry`, `bake_rooms`, `carry_hand`, `edits_room`; the `_removed` mode of
`OverlayIO.portable()`; `OverlaySchema.item_list`, `item_ordinal`, `EDITS_DIR`; `PropNames.kind_column`; the rule for
`res://src/runtime/editor` in project.godot; in `MapOverlay.layers_page()` the words "and the user's overlay file is read over all of
them" (then docs/current/overlay-layers.md again by tools/overlay_layers.gd). `NOTE_PREFIX` is still used and stays.

## Acceptance

- None of these names is left in src, tools or tests, each checked for other callers first.
- The baked world is the same before and after.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-24 · e3140d7e8387 · fresh Opus reviewer, 24 Dec

- reviewer: fresh Opus reviewer, 24 Dec
- day: 2026-12-24
- sha: e3140d7e8387
- verdict: land
- check: scripts_compile_smoke
- source: storage/topics/bugfixing-1223/review-1666.md; judged 7339091621, then only FEAT.765's reviewed tip merged
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
