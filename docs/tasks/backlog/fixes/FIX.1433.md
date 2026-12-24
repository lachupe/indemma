---
id: "FIX.1433"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "a prop moved and saved becomes a spec the hand tool writes into the hand layer"}
topic_plan: "self"
fast_check: "a test of the prop editor's save"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
stage: "in-progress"
branch: "fix/1433-prop-editor-save-1224"
worktree: "mume3d-bf-1433"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1433", "branch": "fix/1433-prop-editor-save-1224", "started": "2026-12-24T12:13:11Z"}
---

# FIX.1433 — What the game's prop editor saves reaches no bake, although it says so
## Goal and scope

Request: the user, 2026-12-22, on a room moved in the old layout editor: "WHy isn't this move applied where all other moves are?? This should have been the case
right after! This is the idea!" Found while repairing that case (FIX.1401); the prop editor is the same class of fault.
Outcome: an edit saved in the game's prop editor has one way into the hand layers and then counts in every step of the next bake, and the editor says truly what
happens next.

Today `OverlayDocument.save_target()` (`src/runtime/app/overlay_document.gd:46`) turns a save of a project file into `user://overlays/<name>`, because no
build writes the checkout (ADR 0183). No bake step and no tool reads that folder. But `load_overlay()` (`:33`) says "Edits go to %s; the map shows that layer after the
next bake", and two more lines (`:133`, `:144`) promise the same. The user keeps the prop editor as a developer tool (2026-11-29).

Depends on: FIX.1401 (one hand file). Related: FEAT.562 (the browser layout editor, whose export becomes a spec for `tools/place_by_hand.py`).
Constraints: ADR 0183 (no build writes the checkout), ADR 0529 (a place given by hand stands in one file). No second layer and no reader of `user://` in the bake.
Not in scope: new editor functions.

Fact and owner: none decided.

## Acceptance

- A prop moved and saved in the editor becomes a spec or an export that the usual tool writes into the hand layers; the next bake shows it, and every step reads the same.
- The editor's messages name the file and the next step, and none promises what no program does.
- Nothing in `bake/` or `tools/` reads `user://overlays/` as a layer.

## Validation

Fast: a headless smoke that saves one moved prop and turns it into a hand-layer line; `tests.test_layout_layers`. Deeper: the line stands in the world of the next bake.

## Decisions and evidence

Read 2026-12-22 at main bce1b9c746. No file lies in `user://overlays/` on the test machine, so no edit is lost today. The scripts named above are not in the reach of a
bake step.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: refine after FIX.1401 has landed
Blockers / unverified: whether the prop editor's edits should go through the browser editor's export instead

## Note 2026-12-24

Paused 2026-12-24 at fix/1433-prop-editor-save-1224 @ 1409e76342 until the user decides whether the prop editor stays. Unproven: that tip's six smokes (results fix-1433-prop-editor-save-1224-1224-174645-1262593), no review of it, no gate. Two reds not of this branch as far as known: overlay_keys_smoke, play_updates_smoke (MobDatabase).

## Note 2026-12-24

The user, 2026-12-24, on retiring the prop editor: "Retire, remove all of its testa". Closed without landing; FEAT.765 removes the editor.
