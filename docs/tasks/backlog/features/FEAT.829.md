---
id: "FEAT.829"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/keys_capture_smoke.gd: a shipped key is saved at once over the built-in command and marked built-in, the player's own key still asks, Reset brings the built-in command back"}
topic_plan: "self"
fast_check: "tests/keys_capture_smoke.gd"
deep_check: "landing gate"
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
landed: "42300f8cfce3 2026-12-27"
landed_work: "42300f8cfce3"
review: {"reviewer": "indemma-reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "42300f8cfce3", "verdict": "land", "check": ["keys_capture_smoke"], "remaining": "Tell the player the old key is silent after a move; tests for chosen profile, empty command, raw line, character line over a shipped key", "source": "<storage>/log-blank-lines-1227/review-829.md", "topic": {}, "recorded_by": "1cb99d09-4418-5005-b37b-87790bdf2f35", "landed": "42300f8cfce3 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.829 — Keys window: your key goes on top of a built-in one at once, and built-in keys are marked
## Goal and scope

Request: the user, 2026-12-27: "Why do we not allow user to rebind main built-in keys? Just add a binding on top, put a marker, that it is core or builtin"
Now: a player's line for a shipped key already wins (system < core < character), and `config/system` is never written. But the keys window treats a shipped key as a conflict: "X is taken: ... (system)", and it wants a second press on "Move it here" before it saves. A shipped line's source reads "system", which names nothing to a player.
Outcome: taking a shipped key is no conflict. The window saves the player's line on top at once, says which built-in command it covers, and marks every shipped key as built-in. "Taken" stays for a key that a line of the player's own holds.
Constraints: ADR 0483 point 5 (every key can be rebound), FIX.1397 (the window's own rules on taken keys). No new way to store a binding.

Fact and owner: src/runtime/hud/keys_dialog.gd (`owner_of`, `take`, `show_conflict`, `source_words`); the effective binding stays `CommandEngine.effective_bindings`

## Acceptance

- Press a shipped key for a command, for example T: it is saved at once in the chosen profile, and the note says it now stands over the built-in command.
- A shipped row carries the marker "built-in" where it said "system"; a player's row that covers one says so, for example "yours, over built-in: COMMAND".
- "Reset to shipped" on such a row brings the built-in command back.
- A key held by the player's own line still asks before it is replaced.
- Keys the client reads outside the bindings are listed in this ticket with their place (Escape, Enter and the arrows inside some windows); none is changed here.

## Validation

- check: tests/keys_capture_smoke.gd (keys_capture_smoke), extended

## Decisions and evidence

- A moved built-in command does not stay on its old key: the move keeps today's behaviour (`#unbind` of the old key, which holds it silent over the shipped line); Reset to shipped on the old key brings it back.
- Keys read outside the bindings (src/runtime, searched for keycode and key-action comparisons; none changed here; ADR 0483 point 4 forbids these):
  - features/console_panel.gd:edit_shortcut - plain Left takes back the recalled history line.
  - features/console_panel.gd:_input - Escape (without Ctrl) dismisses the foreground window or closes the split view.
  - hud/key_presses.gd:press - Escape ends a running key cycle with nothing chosen.
  - hud/dialog_stack.gd:keeps_letter - a letter A-Z stays with a text field in a dialog instead of reaching its binding.
  - hud/prompt_field.gd:_on_pick_gui_input - Space chooses the highlighted pick; Up and Down move in the list.
  - hud/prompt_field.gd:_step_keys - Up and Down step through the picks.
  - hud/vital_bar.gd:_input - Escape lets a dragged line marker go.
  - hud/account_screen.gd:_unhandled_key_input - Enter plays the selected character, Up and Down move the selection, Escape cancels creation or closes.
  - hud/profile_screen.gd:_unhandled_key_input - Enter continues the selected profile or creates one.
  - hud/offline_screen.gd:_unhandled_key_input - Enter plays the selection.
  - hud/start_screen.gd:_unhandled_key_input - Enter presses the default button on the choose step.
  - hud/guide/guide.gd:press_key - Enter and Right go on, Left goes back, Escape closes the guide menu.
  - hud/inventory_window.gd:build_amount_bar - Escape cancels the amount field.
  - hud/inventory_window.gd:select_item and hud/item_slot.gd:_get_drag_data - Shift with a click or drag asks how many of a stack.
  - hud/thing_card.gd:may_open and _unhandled_key_input - a held Shift keeps the card shut; Escape closes it.
  - hud/room_details_window.gd:_unhandled_key_input - Escape dismisses the window.
  - app/input_controller.gd:_input and popup_input - the keypad Enter is left to the profile and account screens.
  - demo/creature_gallery.gd:_unhandled_key_input - Tab, O and R (demo scene only).

## Handoff / resume

Next action: Sonnet worker, own worktree, tests on the rented machine only while the gate freeze stands.

## Independent review 2026-12-27 · 42300f8cfce3 · indemma-reviewer

- reviewer: indemma-reviewer
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: 42300f8cfce3
- verdict: land
- check: keys_capture_smoke
- remaining: Tell the player the old key is silent after a move; tests for chosen profile, empty command, raw line, character line over a shipped key
- source: <storage>/log-blank-lines-1227/review-829.md
- recorded_by: 1cb99d09-4418-5005-b37b-87790bdf2f35

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
