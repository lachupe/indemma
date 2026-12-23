---
id: "FEAT.738"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "C++ libraries and sync: finish and land"
verification: {"scenario": "With the setting on, _open n sends the line oe n sends; with it off the line goes to MUME as typed"}
worker_size: "medium"
topic_plan: "self"
fast_check: "tests/mmapper_commands_smoke.gd"
deep_check: "Not needed: the lines are compared with the client's own commands"
stage: "handed-over"
branch: "feat/client-port-1223"
worktree: "cpp-libs-sync-67c3e0"
assignment: {"session": "930ca363-2328-486c-9f19-35345df82498", "name": "C++ libraries and sync: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "cpp-libs-sync-67c3e0", "branch": "feat/client-port-1223", "started": "2026-12-23T10:29:12Z"}
implementers: ["930ca363-2328-486c-9f19-35345df82498", "C++ libraries and sync: finish and land"]
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "e07f6d7d87", "verdict": "land", "check": ["mmapper_commands_smoke"], "source": "review.md of 2026-12-23, third look at e07f6d7d87", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
---

# FEAT.738 — MMapper commands: _open, _close and the others run as the client's own, a setting switches them

## Goal and scope

The user, 2026-12-23: "Additional request though, we probably do need a sort of compatibility mode with some mmapper commands.
Please, check which commands mmapper offers, which might be still required for the users. I am quite sure they might need the
door handling commands. This may be a layer they enable / disable in settings. Sort of compatibility layer". Then, on the
table of that day: "Write and start implementing".

One setting, "MMapper commands": a line that starts with the prefix (`_`, may be changed) is turned into the client's own
command, wherever it stands: typed, in an alias, on a key, from another client (FEAT.737).

| MMapper | Becomes |
| --- | --- |
| `_open _close _lock _unlock _pick _rock _bash _break _block _knock [DIR]` | MUME's line with the door's word of `$map.door.DIR` (Discovery's rule, ADR 0481 item 8); no DIR: `$door` |
| `_timer countdown NAME SECONDS [TEXT]`, `_timer add countdown ...` | `#in`, its end shown |
| `_timer list`, `_timer remove NAME` | `#in`, `#in NAME=` |
| `_map goto ID` | `#goto ID` |
| `_set prefix C` | the prefix |
| `_help` | what is understood |
| the others | one line that says where the client has it; nothing goes to MUME |

MMapper's shortest forms count (`_op n`, `_clo e`). MMapper sends `open exit n`; ours sends the known name.
Left out: `_room`, `_mark`, the rest of `_map` (they edit MMapper's map), `_group`, `_hotkey`, `_config`, `_tasks`, `_edits`, `_vote`.
`_dirs` only prints a way while `#travel` walks it, so it is not turned into it. `_search` and `_timer add simple` have no
command of the client's yet.
Source of the list: MMapper `src/parser/AbstractParser-Commands.cpp`; the user's Powwow files use `_open`, `_close`,
`_timer countdown`, `_room door`.
Decision: ADR 0534.

Fact and owner: new: input.mmapper_commands, `src/runtime/session/mmapper_commands.gd`; the branch adds the row

## Acceptance

- On, `_open n` sends the very line `oe n` sends, for a door with a name, without one, and a secret not found.
- Each door command and its shortest form gives MMapper's verb; a direction may be a letter or the word.
- Off as shipped: the line goes to MUME as typed, as today.
- On, an unknown command with the prefix is answered in the terminal and never sent.
- An alias of the player's with the same name wins.

## Validation

- `tests/mmapper_commands_smoke.gd`, `tests/menu_smoke.gd`

## Independent review 2026-12-23 · e09a0b82de · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: claude-opus-5-6
- day: 2026-12-23
- sha: e09a0b82de
- verdict: land
- check: mmapper_commands_smoke
- source: review.md of 2026-12-23, second look at e09a0b82de
- recorded_by: 930ca363-2328-486c-9f19-35345df82498

## Note 2026-12-23

2026-12-23: _timer list and the typed confirmation show the timer's command with $0 in place of the text (RuleTimers.line_of); cosmetic, open.

## Independent review 2026-12-23 · e07f6d7d87 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: claude-opus-5-6
- day: 2026-12-23
- sha: e07f6d7d87
- verdict: land
- check: mmapper_commands_smoke
- source: review.md of 2026-12-23, third look at e07f6d7d87
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
