---
id: "FEAT.786"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
worker_size: "medium"
fast_check: "tests/action_bar_smoke.gd"
deep_check: "tests/fight_keys_smoke.gd"
verification: {"test": "action_bar_smoke, test_default_bindings: F1-F12 bind #slot 1..12, Slot 1 defaults to kill $target, Slots 5-8 default to open/close/unlock/lock $door"}
topic_plan: "self"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "pro", "day": "2026-12-25", "sha": "a0d645794b84", "verdict": "land", "check": ["test_default_bindings.py", "action_bar_smoke", "fight_keys_smoke", "slot_bindings_smoke", "slot_switch_smoke", "hud_round3_smoke"], "source": "storage/small-fixes-1225/review-786.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/fkeys-slots-1225@a0d645794b849e21d1fd45dfe5bd19688b765365"
worktree: "mume3d-fkeys-slots"
stage_note: "reviewed LAND, quick_gate --landing PASSED (12/12 + fight_keys_smoke + slot_switch_smoke + 28 Python modules)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-fkeys-slots", "branch": "feat/fkeys-slots-1225@a0d645794b849e21d1fd45dfe5bd19688b765365", "started": "2026-12-25T17:16:09Z"}
---

# FEAT.786 — Default slots on F1-F12: Kill in Slot 1, doors in Slots 5-8, class starters in Slots 2-4
## Goal and scope

Request: User (2026-12-25): "Ok, so alt+number is the quick access bar. Slots per default are the F-keys (and on mac?), so, kill is the one and only defined slot too. We define a binding F1=kill $target and then we put the binding into the slot" and chose Option 3: "F1-F12 all mapped to #slot 1..12, with Kill in Slot 1 and doors in Slots 5-8" ("3, not sure how on mac").
Outcome: Bind F1-F12 to `#slot 1`..`#slot 12` in `data/config/system/keys.txt`. Ship default slot contents so Slot 1 holds `Kill` (`kill $target`), Slots 5-8 hold doors (`open $door`, `close $door`, `unlock $door`, `lock $door`), and class starter templates populate Slots 2-4 (and mage 10/12) instead of separate direct F-key bindings. Update docs (`keys.txt`, `core.txt`, `docs/current/hud-and-input.md`, `docs/current/player-guide.md`) with a short macOS F-keys note, and update `tests/test_default_bindings.py` and slot/action bar smokes.
Depends on: none.
Constraints: Revises ADR 0483 / ADR 0556 (record new ADR on `ledger` once reviewed/landed). Do not break existing characters' saved slot choices; keep `Alt+1..6` for `#quick 1..6`, keep `Ctrl+F1..F12` follower orders and `Shift+F9` rescue worst, keep plain `1-9` unbound. Follow GDScript style, zero comments in new/changed code, no absolute paths.

Fact and owner: `data/config/system/keys.txt`, `data/config/templates/characters/*.txt`, `src/runtime/hud/action_buttons.gd`, `src/runtime/hud/action_bar.gd`, `src/runtime/hud/fight_keys.gd`.

## Acceptance

- `data/config/system/keys.txt` binds `F1` through `F12` to `#slot 1` through `#slot 12` (replacing direct `F1` and `F5-F8` bindings); `Alt+1..6` (`#quick 1..6`), `Ctrl+F1..F12` (follower orders), `Shift+F9` (`#rescue worst`), and plain `1-9` (unbound) are preserved.
- With no saved slot choice for a character, Slot 1 defaults to `Kill` (`kill $target`) and Slots 5-8 default to `Open` (`open $door`), `Close` (`close $door`), `Unlock` (`unlock $door`), `Lock` (`lock $door`), showing `F1` and `F5-F8` in their cell corners and running those commands when pressed.
- Class starter templates (`warrior.txt`, `mage.txt`, `healer.txt`, `ranger.txt`, `scout.txt`) place their starter attacks in Slots 2-4 (and mage `break door` / `block door` in Slots 10 & 12; scout `Alt+F11` pick door stays) rather than direct `F2-F4`/`F10`/`F12` bindings, without overwriting an existing character's saved choices.
- Dragging or right-clicking any slot 1-12 changes what its F-key runs; `tests/test_default_bindings.py`, `tests/action_bar_smoke.gd`, and `tests/fight_keys_smoke.gd` pass.

## Validation

- check: tests/test_default_bindings.py
- check: action_bar_smoke
- check: fight_keys_smoke

## Decisions and evidence

User (2026-12-25) chose Option 3: `F1-F12` mapped to `#slot 1..12`, Kill in Slot 1, doors in Slots 5-8, class starters in Slots 2-4. Plain `1-9` stay unbound (macOS players can use `Fn`/standard F-keys or bind `1-9` in `core.txt`).

## Handoff / resume

Next action: implement in worktree `mume3d-fkeys-slots` (`feat/fkeys-slots-1225`), test, then fresh independent review and landing gate.

## User decision 2026-12-25

User (2026-12-25) chose Option 3: F1-F12 all mapped to #slot 1..12, with Kill (kill $target) in Slot 1, doors (open/close/unlock/lock $door) in Slots 5-8, and class starters in Slots 2-4 ("3, not sure how on mac"). Revises ADR 0483 / ADR 0556 (new ADR to be added with the implementation). On macOS, F-keys work with Fn or standard-F-keys enabled, and plain 1-9 remain unbound for easy rebinding.

## Independent review 2026-12-25 · a0d645794b84 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: a0d645794b84
- verdict: land
- check: test_default_bindings.py, action_bar_smoke, fight_keys_smoke, slot_bindings_smoke, slot_switch_smoke, hud_round3_smoke
- source: storage/small-fixes-1225/review-786.md
- recorded_by: unregistered
