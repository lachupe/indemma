---
id: "FIX.1397"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Game UX/UI"
verification: {"test": "No shipped #slot or F11 binding; a rebinding shows in the open keymap window"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/test_default_bindings.py, tests/slot_keys_smoke.gd, tests/slot_bindings_smoke.gd, tests/keymap_overlay_smoke.gd, tests/input_routing_smoke.gd, tests/fight_keys_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI", "UX review"]
stage: "handed-over"
branch: "fix/slot-keys-1221@feff8d1d32b19e4e6518bb8d5ff31a695447f04b"
worktree: "mume3d-keys1221"
stage_note: "Second, fresh review: LAND, nothing blocking (<storage>/topics/ux-review-1221/review-keys2.md). 14 smokes green on this SHA: scripts_compile, quick_buttons, rescue_call, slot_keys, slot_bindings, keymap_overlay, hud_round3, status_line, input_routing, fight_keys, client_manual, guide, client_verbs, transcript_mode; tests/test_default_bindings.py 7 passed. No landing gate was run (night order). No bake."
assignment: {"session": "96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "name": "Game UX/UI", "machine": "archalpha", "worktree": "mume3d-keys1221", "branch": "fix/slot-keys-1221@feff8d1d32b19e4e6518bb8d5ff31a695447f04b", "started": "2026-12-22T03:27:13Z"}
---

# FIX.1397 — Default keys: action bar slots ship unbound, F11 bug report leaves the shipped keys, the guide says slots are bindable, the keymap window stays current
## Goal and scope

Request: the user, 2026-12-21, on the UX review:
```
Remove F11 bind, make it MINE only. I.e. my core config, not something deployed. Players have the report button.
Ok, actually unbind default keys from slots. Only say that they ARE bindable. And that aliases and some commands may be placed in. Fix in both places. Btw, make sure this keys quick help dialog always shows CURRENT bindings, not some predefined defaults.
```
Outcome: no shipped `#slot` or F11 binding; the guide and docs say slots are bindable and hold aliases and commands; the keymap window follows the live table. Excluded: the class starters' F2 to F4 attacks (the user, FIX.1278) and default keys for the quick action bar (FEAT.370).
Constraints: ADR 0148 (every input is a binding), ADR 0338 (only the shipped keys exist), ADR 0117 (letters are for play).

## Acceptance

- keys.txt binds no `#slot` and no `#createticket`.
- A slot bound by the player works and shows its key on the cell.
- With the keymap window open, a new binding shows and an unbound key goes dark at once.
- The guide, manual and player guide name no default slot key.

## Validation

- Tests: test_default_bindings.py, slot_keys_smoke, slot_bindings_smoke, keymap_overlay_smoke, hud_round3_smoke, fight_keys_smoke, input_routing_smoke.
- Deep: `tools/quick_gate.sh --landing`.

## Decisions and evidence

- F11 was added to the user's own core.txt on the test machine on 2026-12-21; the laptop's copy is not done.
- The guide picture skills_at_hand.webp was not checked for old key labels.

## Handoff / resume

Updated: 2026-12-21 (CET)
Commit: fix/slot-keys-1221
Implemented: the change, on the branch
Next action: tests, gate, hand-over

## Review 2026-12-22

Fresh review: hold, five points; fixed in f5fc2b3806 on fix/slot-keys-1221: the guide's slot picture redrawn without fixed keys, the wrong settings page name, the key window lighting 1 to 6 that only answer with Alt, a test that had to fail. Findings: <storage>/topics/ux-review-1221/review-keys.md. Game tests queued, not run yet.

## Merged with main 2026-12-22

fix/slot-keys-1221 @ feff8d1d32: main merged (client language, new player guide). put() of the quick buttons takes values, then instead_of; the rescue offer's call and the test follow. Before the merge status_line, fight_keys and input_layer passed; input_routing only lacked its map argument. The merged tree is being tested, logs in <storage>/topics/ux-review-1221/tests-4/.
