---
id: "FIX.714"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FIX.714 — No automatic command during a fight or right after one
## Goal and scope

The user, 2026-11-29: "In fight, even with mobs, every command in the queue matters. You should not interfere. Only maybe a few seconds after the last commands went in and the fight was left behind, you can for example start automatically issuing the stat command."

One rule in one place for every command the client sends by itself (not typed or clicked by the player): it waits until (a) no fight is in the room and (b) N seconds (proposed 5) have passed since the last command the player sent AND its prompt came back. Today the guards are scattered: the login `stat` (session/char_stat_request.gd) and `prac` (session/known_skills.gd) have no fight guard at all; the info MMXP, collector, inventory and trade windows check the fight but not the seconds since the last command; MMapper's CommandRunner idle() waits 500 ms and has no fight check. The one rule lives in session/session_gate.gd and is applied through session/auto_commands.gd; the scattered checks go (one API, the old paths deleted).

Track: FEAT.419 (game messages; the user's hard rule for what the client may send while showing them).

## Acceptance

- While a fight is in the room, the client sends nothing the player did not type or click: no stat, prac, info, inventory, collector or trade command, however long the fight lasts.
- After the fight, or after the player's last command, the client waits 5 seconds (and the prompt of that command) before its first automatic command; a player command typed in that wait restarts the wait.
- The login stat and prac obey the same rule: logging in mid-fight sends them after the fight.
- No second place decides this: a rule test forbids an automatic send that does not pass the gate (ratchet to 0).

## Validation

Tests named: a gate unit test (fight on, off; 4 s and 6 s after a player command; prompt not yet back), a smoke that logs in with a fight in the room and sees stat and prac held, a contract test that every automatic send goes through the one gate. quick_gate; no bake. Live re-check on the player's side is the user's.

## Decisions and evidence

Fable review 2026-11-30, applied (this is the track's first step: the safety fix, no census needed):
- Two send points enforce it: CommandSink.send_auto() (src/runtime/session/command_sink.gd) and QuietRead.ask() (src/runtime/session/quiet_read.gd, about 31 call sites), plus a contract test that forbids any other automatic path. Today there are three different checks: quiet_read.gd has no gate, char_level_request.gd checks only the player's own fight, the windows check the fight room.
- "No fight in the room" is fight_in_room(), not in_fight_self(). A player's own click or typed command always passes.
- The quiet clock restarts on the latest of: the player's last send, a prompt after it, the fight's end, a room change (flee or chase), the waiting/bashed flag clearing. A prompt is necessary, not sufficient (fight rounds print prompts): the seconds do the real work. An automatic command during a delayed action (spell, search) may interrupt it (unconfirmed; check with a capture).
- Unknown means hold: at login the gate opens only once Room.Chars and vitals are known (the first Room.Info can arrive first).
- Multi-step requests pass the gate again at every step (prac pager, collector look series, trade). Each source declares hold-and-retry (stat, prac, level) or drop (inventory poll, loot look).
- N = 5 s is data; it must exceed MMapper's 3 s idle and never go below 4 s.
- MMapper task: a quiet op waits up to 8 s (QUIET_WAIT_MS) for 3 s of idle (QUIET_IDLE_MS), so it can go out after a fight starts. Either expire it at once when the line is not idle, or add a fight check there.

- The seconds value N is data (proposed 5, the user said "a few seconds"); MMapper's idle() stays as it is, the client gate is the rule.
- Owned: src/runtime/session/session_gate.gd, auto_commands.gd, char_stat_request.gd, known_skills.gd; the info, collector, inventory and trade windows' own fight checks are removed in favour of the gate.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: landed on main faea68b52 (fix/auto-quiet-gate-1130 @ 5531a37f4)
MMapper: https://github.com/lachupe/MMapper.git mume3d be45b1b6ce490edb9fd1dabc9a84edc6acf1c2ea
Implemented:
- SessionGate.auto_wait(): shut while anyone in the room fights; in the game until the vitals and a Room.Chars.Set are
  known; until the player's last command is answered (the capture's idle()); for QUIET_SECONDS (5 s, MIN 4) after the
  latest of the player's send, the prompt, the fight's end (sampled each frame), a Room.Info, waiting/bashed clearing.
- CommandSink: send_auto() and the new send_auto_by() (an inventory operation, a trade request) ask it; the player's
  send()/send_login() start the quiet again (player_sent). QuietRead.ask(): an automatic read (a source, not
  `by_player`) asks it at the ask and again at its turn; HELD_SOURCES (skills, level, character sheet) wait in `held`
  and go when it opens, and wait again when MMapper refuses them as `not idle`; the rest are dropped.
- Removed the scattered checks: char_level_request's own fight check; the inventory's may_speak() asks auto_wait();
  TradeState.request() with an auto source asks the gate. The character sheet's buttons and the shop's Show are the
  player's (`by_player`); the sheet's opening `info` is automatic.
- MMapper: a quiet command is refused at once as `not idle` when MUME is not idle (QUIET_WAIT_MS and the wait removed).
Validation: tests/auto_gate_smoke.gd (new: the gate at 4 s/6 s, unanswered, unknown at login, waiting; send_auto in a
fight; login mid-fight holds stat and prac until the quiet; a not-idle refusal waits again), tests/test_auto_gate_contract.py
(ratchet 0: note_auto only in command_sink and its wiring; MMapper.Input.Quiet only in quiet_read), quiet_read_smoke,
session_gate_smoke, command_sink_smoke, scripts_compile_smoke; MMapper TestCommandRunner 33/33.
Next action: live re-check on the player's side (the user's): a login mid-fight, and a fight with the inventory open.
Blockers / unverified: whether an automatic command interrupts a delayed action (spell, search) is still unconfirmed;
the gate holds it while MUME says `waiting`. The account menu's `list` is out of the game, where only driving, echo
and a fight apply.
