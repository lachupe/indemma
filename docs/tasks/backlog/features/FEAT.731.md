---
id: "FEAT.731"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"scenario": "tools/play_server.py check with the play-through plan passes with nobody present, and names the step when a window keeps the state of the session before"}
topic_plan: "self"
fast_check: "the play-through plan against the stand-in"
deep_check: "the same plan with a planted window that keeps its old list"
review: {"reviewer": "indemma-reviewer (ce80d3bc)", "model": "inherit", "day": "2026-12-26", "sha": "369db28c92be", "verdict": "land", "check": ["test_play_server.py"], "measured": "play-through clean 352 s, planted fault 184 s (outside quick_gate.sh)", "source": "storage/small-fixes-1225/review-731.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes", "e45d09ce-b2cf-48a5-8495-f0e16683fa79", "indemma-fixer-medium (be1259ee) + main session"]
stage: "handed-over"
branch: "feat/731-play-through-1226@369db28c92be95fbcf828e6391243d890fc45e81"
worktree: "mume3d-play-731"
stage_note: "Play-through test gated and reviewed LAND; runtime 352 s clean, 184 s planted fault"
assignment: {"session": "e45d09ce-b2cf-48a5-8495-f0e16683fa79", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-play-731", "branch": "feat/731-play-through-1226@369db28c92be95fbcf828e6391243d890fc45e81", "started": "2026-12-26T19:55:00Z"}
---

# FEAT.731 — Play-through test: log in, trade, rent and log in again, with every window in the right state
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Optimize, retire, find uncovered places (check bugreports from before)". Proposed by the Tests session from that review.
Order, the user, 2026-12-22: "Window test first", to the question "Build the play-through test before the window test (FEAT.711)?" (recommended was the play-through; answered in the session "Wrapping up"). Superseded 2026-12-26: the user replied `"2 go"` to proceeding with FEAT.731 ahead of FEAT.711.
Outcome: one test plays a short session from end to end, without the real MUME: log in, look at what is carried and worn, sell and buy one thing, rent, log in again. After each step every open window shows the state of now, nothing of the session before.
Out of scope: windows that do not fit the screen (FEAT.711); an unattended login to the real MUME (its rules forbid it, FEAT.707).
Depends on: FEAT.707 on main (the play server and its stand-in of MUME). (Order hold on FEAT.711 superseded 2026-12-26 by user `"2 go"`.)
Constraints: ADR 0021 (a rule, no recorded pictures).

Fact and owner: none

## Acceptance

- The session runs with nobody present against the stand-in and ends with a pass or the name of the step that failed.
- After a sale the carried list, its item words and the purse are right before the next command goes out.
- After rent no window holds a thing, a person or a price of the session that ended; after the second login each shows what the new session says.
- A planted fault, a window that keeps its old list over the second login, fails it.
- It stands outside the worker gate if it needs more than a few seconds; its time is written here. (Confirmed outside `tools/quick_gate.sh`; measured runtime on `vast-9950x` under load: **352 s** clean run, **184 s** planted-fault run.)

## Validation

A plan of the play server (`tools/play_tests/`), run by `tools/play_server.py check`. Single rules it finds go into the fast smokes of their window.

## Decisions and evidence

- Why it is wanted: of the 111 reports of the class "interface" only about 15 are about fit or cut text (FEAT.711 names them). The larger share is a window or button with an old or wrong state, which the window test does not find.
- What is there (read 2026-12-22, `feat/707-play-server` @ 5f11c2deca): the plan `whole-session` logs in, walks, survives a broken package, rents and notices a lost link. The stand-in answers `inventory` and `drop`; it has no shop, no `sell` or `buy`, and no plan logs in a second time. Those are the parts to add.
- Related: FIX.1512 (after a sale the inventory keeps the old item words).

## Handoff / resume

Updated: 2026-12-26
Commit: `369db28c92be95fbcf828e6391243d890fc45e81` (branch `feat/731-play-through-1226`, base `ebccf8b6b4`, worktree `mume3d-play-731`)
Implemented: `GameHands.lacks` + `Inspector.open_windows(..., skip_console)`, `server.READING` / `front.HELP`, `stand_in.py` XML-escaped `equipment`/`eq`, `examine`/`exa`, `Rover` distinct trophies/practice/gear/purse, bare `info` sheet opener + coins, `tools/play_tests/play-through.txt` (5 steps), and `tests/test_play_server.py` coverage. Stands outside `tools/quick_gate.sh`.
Validation:
- Clean `tools/play_server.py check play-through` on `vast-9950x` (`20261226-202227-check-3219445`): 5/5 steps `ok`, `CLEAN_EXIT=0`, **352 s**.
- Planted-fault `tools/play_server.py check play-through` (`model.forget()` replaced with `pass` in `src/runtime/hud/inventory.gd`, restored right after; `20261226-202819-check-3348258`): `FAULT_EXIT=1`, **184 s**, failed step `"visiting the inn, trophies and skills and renting leaves no old state in any window"` (`open window 'InventoryWindow (inventory_window.gd)' still says 'fine leather helmet'`).
- Local Python tests: `tests.test_play_server`, `tests.test_tools_conventions`, `tests.test_uid_check`, `tests.test_write_guard`, `tests.test_file_sizes`, `tests.test_adr_index`, `tests.test_gate_syntax` — 138/138 OK (`10.784s`); `gdlint_check.py`: 0 findings.
- Landing gate (`rented.sh gate feat/731-play-through-1226 --landing`): **PASSED in 673 s** — 3/3 smokes (`scripts_compile_smoke`, `overlay_source_smoke`, `architecture_smoke`, 0 cached), 22/22 Python modules passed; gate record for `369db28c92be95fbcf828e6391243d890fc45e81` saved on `arch`.
- Final independent review (`storage/small-fixes-1225/review-731.md`): **LAND** (0 P1, 0 P2, 4 P3 notes).
Next action: coordinator lands `feat/731-play-through-1226 @ 369db28c92be95fbcf828e6391243d890fc45e81` (no bake).
Blockers / unverified: none. Out-of-scope pre-existing bug reported separately: `src/runtime/hud/inventory_window.gd:1022-1023,1333` clears `selected_source` without calling `refresh_action_bar()`, leaving stale `Offer`/`Sell` buttons after selling and leaving a shop.

## Independent review 2026-12-26 · 369db28c92be · indemma-reviewer (ce80d3bc)

- reviewer: indemma-reviewer (ce80d3bc)
- model: inherit
- day: 2026-12-26
- sha: 369db28c92be
- verdict: land
- check: test_play_server.py
- measured: play-through clean 352 s, planted fault 184 s (outside quick_gate.sh)
- source: storage/small-fixes-1225/review-731.md
- recorded_by: unregistered
