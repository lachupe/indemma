---
id: "FIX.1115"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "9beee78e40d1 2026-12-12"
closed: "2026-12-16"
---

# FIX.1115 — World smokes leak the session (SessionController and its peers) at exit when a test ends soon after play
## Goal and scope

A world smoke ends with no ObjectDB leak of the session at exit. Owned: src/runtime/session/command_sink.gd (release()),
src/runtime/app/session_controller.gd (release()), tests/command_sink_smoke.gd.

Fact and owner: none (lifetime, not a map fact).

## Acceptance

- first_person_smoke, placement_contract_smoke and town_sides_smoke end without "leaked at exit" or "still in use".
- tests/leaks.txt limits unchanged.

## Validation

command_sink_smoke check_release(); quick_gate; run_all.sh --no-cache on the three world smokes.

## Decisions and evidence

Cause: SessionController set sink.world_wait to a lambda capturing itself (controller -> sink -> lambda -> controller).
Its release() cleared six sink hooks by name and missed world_wait, auto_wait, player_sent and auto_commands. Incoming
signal connections from outside are method Callables (no strong reference); SavedStore holds weakrefs. Fix: the sink
clears every Callable, list and object field it holds (CommandSink.release()), and the controller calls it.

## Handoff / resume

Updated: 2026-12-12 CET
Commit: fix/exit-leak-session
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: CommandSink.release() clears every hook; SessionController.release() calls it.
Validation: quick_gate PASSED (4 of 4, 123 Python modules); run_all.sh --no-cache first_person_smoke
placement_contract_smoke town_sides_smoke: leaks.txt 0 0 0 0 for all three, no leak line (their checks are main's
FIX.1104 and pkg29 reds, fixed on fix/pkg29-map-reds).
Next action: land.
Blockers / unverified: none.

## Found 2026-12-12 (pkg29 reds round, FIX.1100-1107)

Gate runs end with "21 ObjectDB instances were leaked at exit" and "9 resources still in use": the session's objects
(SessionController, CommandSink, ActionModel, ActionFacts, FriendRules, MapMatch, MapeditRequest with its ErrorRing and
Mutex, HeldNodes). The same 21/9 on main's own gate indemma-gate-2266057 (storage scratch) in placement_contract_smoke and
town_sides_smoke (limit 50 there), and in first_person_smoke on branch gates (limit 10 in tests/leaks.txt: LEAK 21>10).
Intermittent: a direct run of first_person_smoke shows none; a 4 s wait before end_test removes it. A probe that frees
the explorer by hand finds SessionController still alive 8 s later (refs 3), with FriendRules.changed/marked and
ActionModel.reported connected to it; the probe's own test script may be one holder. Limit not raised.


### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
