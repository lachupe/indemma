---
id: "FIX.1254"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "User sync_checkout import runs at package step boundary without starving"}
topic_plan: "self"
fast_check: "tests/test_godot_slot.py"
deep_check: "none: slot scheduler rule"
landed: "fc773f3c599c 2026-12-20"
proven: "0d50f51fc25a 2026-12-20 test_godot_slot.py"
proof_landing: "fc773f3c599c 2026-12-20"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 12c01e26 (Antigravity subagent)", "day": "2026-12-20", "sha": "fc773f3c59", "verdict": "land", "check": ["test_godot_slot.py"], "source": "reviewer's own transcript, Antigravity session 12c01e26 (verdict PASS); it judged the diff of fc773f3c59, compared line by line on 2026-12-22", "landed": "fc773f3c599c 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1254 — The user's own checkout import waits behind packages for an exclusive Godot slot and gives up
## Goal and scope

Request: the user, 2026-12-18, on running tools/sync_checkout.sh in their own checkout on the test machine: "It took half an hour and failed", then "ahh, failed to get a godot slot". The Coordinator, 2026-12-18: "I know of no ticket for imports starving behind packages, so please file it."
Found (2026-12-18 00:30, the test machine): the import runs under `tools/godot_slot.sh --exclusive`; package bake1217zk held the machine (`godot-slots/package`), so the user's import waited about 30 min and gave up (exit 75). Two worker imports waited behind packages as well (one 1 h 52 min, one 40 min). An exclusive waiter is never passed and passes nobody, and a package's jobs run ahead of it, so between back-to-back packages the user's checkout never gets its turn.
Outcome: the user's own checkout gets its import within minutes even while packages run: the user's import is served before the next package step (or between steps), or it needs no exclusive slot. One rule in godot_slot.sh, no per-caller special case outside it.
Constraints: memory limits per machine.conf (never more Godots than memory holds; 2026-11-07 and 2026-12-01 incidents); a package's own exclusive steps keep their order.

Fact and owner: the slot order, tools/godot_slot.sh.

## Acceptance

- With a package running, the user's sync_checkout.sh import starts at the package's next step boundary and finishes, without giving up.
- A worker's import still waits behind packages as today, or gets the same rule if it is safe.

## Validation

- `tests/test_godot_slot.py`

A slot test that queues an exclusive user import behind a held package and sees it served at the next release; one real sync_checkout.sh during a package.

## Decisions and evidence

Filed 2026-12-18 by mume-59. The Coordinator put the user's pending import (pid 295084) first after bake1217zk by hand.

## Handoff / resume

Updated: 2026-12-18
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine; owner: the slot tools' owner (Tools).
Blockers / unverified: whether the import truly needs an exclusive slot.

## Independent review

Reviewer: fresh reviewer 12c01e26, 2026-12-20. Handed over at fc773f3c59; the message names no separate SHA for the review. That is the landed commit. Verdict: PASS. Original: status board, message 10664b1f7907, from agy-ca702afd.

## Independent review 2026-12-20 · fc773f3c59 · fresh reviewer 12c01e26 (Antigravity subagent)

- reviewer: fresh reviewer 12c01e26 (Antigravity subagent)
- day: 2026-12-20
- sha: fc773f3c59
- verdict: land
- check: test_godot_slot.py
- source: reviewer's own transcript, Antigravity session 12c01e26 (verdict PASS); it judged the diff of fc773f3c59, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
