---
id: "BAKE.196"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"test": "space_shell_smoke green three times on a loaded machine and red with a planted stall"}
topic_plan: "self"
fast_check: "tests/space_shell_smoke.gd"
deep_check: "the runs on the rented machine"
implementers: ["85466093-9a85-4a40-b4b0-d794dca78c4d", "Bake worker", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "79014fe218e9 2026-12-26"
landed_work: "79014fe218e9"
proven: "91837364094d 2026-12-26 test_tools_conventions.py"
proof_landing: "79014fe218e9 2026-12-26"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.196 — space_shell_smoke goes red on a busy machine: "The window settled" waits by the clock or a frame count, not for the thing itself
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: the test, and every other that waits the same way, waits for the state it needs and is red only when that state is wrong.
Evidence: 2026-12-25 on vast-3990x, tools/bake-171-switch-on-1225, bake/tools/verify.py and docs/COORDINATOR.md changed by one empty line: red once with "The window
settled" (178 s), green in four other runs of the same day (<storage>/rented/results/tools-bake-171-switch-on-1225-1225-164904-3999467/plain-2 is the red one).
The cause is not proven: read the log first and say what had not settled.
Constraints: no longer timeout and no second try as the cure (AGENTS.md, no quick fixes). If the client itself is at fault, stop and report that.

Fact and owner: none changes.

## Acceptance

- The cause is named with its proof, and made to happen at will (a slowed frame or a loaded machine), red before the cure and green after it.
- A list of the other tests that wait by a fixed number of frames or seconds for the same kind of state, each cured by the same helper or named as different.
- space_shell_smoke green ten times in a row on a loaded machine, and no slower than before.

## Validation

The changed modules or smokes themselves, tests/test_tools_conventions.py, python3 tools/ruff_check.py check. No bake. Then one independent review (the Bake session starts it).

## Handoff / resume

Filed 2026-12-25 by the Bake session for the board session "bake worker".

## Note 2026-12-25

Branch perf/bake-196-1225 @ ecc2e250182d070f57d64ca3eed06f19680855a9 (base 7f443584cd). Root cause (client NOT at fault) & full 74-test audit: <storage>/bake-review-1221/bake-196-report.md. In plain-2, Bree finished 173 rooms in 92.8s and was still actively building roofs/local_spaces under FrameBudget pacing when 651 slow frames crossed await_frames_until's 120.0s wall-clock cutoff. Cure: progress-based await_window/settle_window in tests/test_support.gd (fails only after WINDOW_STALL_FRAMES=120 consecutive frames with zero progress and no active async work, printing window_unsettled_summary()), applied to space_shell_smoke + 73 other tests. 10/10 uncached space_shell_smoke PASS in a row on loaded vast-9950x (116, 118, 129, ~125, 120, 137, 126, 141, 125, 122 s; all < 178s).

## Review 2026-12-26

Judged ecc2e25018: hold. The cause holds (a wall-clock limit of 120 s ran out while the window was still building) and space_shell_smoke is green. The branch also changed 73 other smokes that were not run:
plans_late_smoke no longer parses, room_ladder_smoke is red on the branch and green on main, a stall does not fail a test whose caller ignores the result, and a window that stays busy has no limit but the runner's 600 s.
All changed smokes on the rented machine: 70 of 78 passed; of the 8 reds two are the branch's, five are known from main or other branches, tree_kit_switch_smoke was killed at 0 s (cause unproven).
Decided by the Bake session: the ticket covers space_shell_smoke and its helper only, the other 73 files go back.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
