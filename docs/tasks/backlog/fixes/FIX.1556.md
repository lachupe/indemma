---
id: "FIX.1556"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "space_shell_smoke green on main's map"}
topic_plan: "self"
fast_check: "tests/space_shell_smoke.gd"
deep_check: "landing gate"
implementers: ["4bda539e-949c-4e9a-bdae-ecdf05800a6b", "Fix 1580 and 1556"]
landed: "f0d2a81af70c 2026-12-24"
landed_work: "f0d2a81af70c"
review: {"reviewer": "independent Opus review agent aae3a34d", "model": "opus", "day": "2026-12-23", "sha": "8cd6f1330b33", "verdict": "land", "check": ["test_building_rooms.py"], "remaining": "space_shell_smoke is green only after a bake with this change", "source": "storage/topics/stabilize-1223/review-FIX.1556.md", "topic": {}, "recorded_by": "4bda539e-949c-4e9a-bdae-ecdf05800a6b", "landed": "f0d2a81af70c 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1556 — One of the guard tower's own walls draws from outside, at the East Gate (space_shell_smoke)
## Goal and scope

Request: space_shell_smoke, red on the landed world of be9342e04f, twice (Tests role, 2026-12-23).
Outcome: From outside, no inner wall of a miniature under its model is drawn; inside they are.
Depends on: none
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: miniature.shell_rooms, bake/edges/houses.py miniature_shell; who sees a laid wall: bake/side_pieces/side_small.py shown_in().

## Acceptance

- From 120219, before going in and after coming back, no wall inside space:guard-tower or under its model is drawn, and every outer wall its model leaves uncovered is (tests/space_shell_smoke.gd; green only on a map baked with this change).
- Inside the tower its walls are drawn.

## Validation

- test_building_rooms.py: the pass that lays a wall says where it is seen (fails without the fix).
- test_side_small.py: only sides with pieces are listed.
- space_shell_smoke: red on main until a bake with this change; it belongs in a world-reading check after a bake, not in every landing.

## Decisions and evidence

- The user, 2026-12-23: "Show them" (the Decision sections below).
- Before and after over the last bake's real per-storey results: the section below.
- Review: `storage/topics/stabilize-1223/review-FIX.1556.md`.

## Handoff / resume

Updated: 2026-12-23, evening
Commit: fix/1556-tower-wall-1223 @ f0d2a81af70cf0b9a33449beff13bab0e09c4f23 (reviewed at 8cd6f1330b; only the generated decision page follows)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the pass that lays a wall alone says who sees it (side_small.shown_in()); the smoke requires covered and inner walls hidden and uncovered outer walls shown.
Validation: Python modules of the gate 38 of 38; space_shell_smoke passes on a copy of the current map with the seven walls taken off the hidden list, and on the current map fails on exactly those seven.
Next action: a stored map-tier result of main for the gate, then the hand-over; needs the bake after tonight's.
Blockers / unverified: the landing gate is red on space_shell_smoke alone ("no stored result of main at the branch base"), so handover_check refuses. No real bake was run.

## Found

2026-12-23, Tests role, on the landed world of be9342e04f (headless, test machine): space_shell_smoke is red with 2 of 34 checks: 'From 120219 none of space:guard-tower's own walls is drawn: 16 laid, 1 drawn' and 'Back in 120219 they are hidden again: 16 laid, 1 drawn'. The same two reds twice, with and without FIX.1541's land file, so that change is not the cause. The smoke is not in tests/land_tests.txt, so the landing did not see it. Not looked into: which of the 16 wall holders draws, whether it is a wall the tower shares with the gate room 120219 (then the test's inner_walls() counts too much) or a real wall inside the model, and which commit began it (last landed change to local_spaces.gd: 2026-12-22, FEAT.692 and FIX.1503). Logs: storage/test-review-1221/fix1541/trial/space_shell_smoke.log.

## Red on main 2026-12-23

space_shell_smoke red on main c63e3ed04 (source A: rented machine, session c330392c, board 398f74604f84) and main 0206afb274 (source B: arch map tier): room 120219, one wall of space:guard-tower still drawn from outside.

## Cause 2026-12-23

Still red on main 40913fddfe. The wall drawn is rest:117643:north|117657:south (space_shell_smoke now names it: fix/1556-tower-wall-1223 @ a04c3e635e, a test message only). Cause, in the bake: two passes answer the same question. side_small.under_model() hides a shell room's outer side only where the model covers it (FIX.1273), and the frame pass answers so. The land pass runs under_model() over the whole edge table, frames included, and with open_world every kit side counts as inside; side_frames.inside_only() joins the lists of both, so the land pass overrules the frame. A rest side exists in the frame pass alone, so it alone keeps the frame's answer. (The two answers were run with the bake's own functions on the baked table; the bake itself was not rerun.) So FIX.1273 has no effect on the tower: 7 outer walls the model does not cover are hidden (117067|117644, 117068|117641, 117072|117642, 117086|117643, 117087|117644, 117642|117655, 117643|117656). Of the 14 shelled miniatures only space:guard-tower differs. OPEN: FIX.1174 (no wall of a miniature from the street; its acceptance names 120219) and FIX.1273 (the user, 2026-12-18, at 117072 and 117086: 'totally open space to the north', 'lacking walls for the instance soutj') ask opposite things of this tower. Either answer needs a bake. The smoke: it takes about 104 s on the rented machine and loads the whole map; proposed for tests/land_tests.txt only as a world-reading entry, run after the bake when side pieces, edges or side drawing change, not on every landing.

## Decision 2026-12-23

Asked in the session 'Fix 1580 and 1556' whether the guard tower's uncovered outer walls should show from the street, the user answered 2026-12-23: "Show them". So FIX.1273's rule stands for this tower: a shell room's outer wall is hidden from outside only where the model covers it; inner partitions stay hidden.

## Note 2026-12-23

Decided by the user, 2026-12-23. Asked: Should the Bree guard tower's uncovered outer walls show from the street? Answer: "Show them" (session Laptop Stabilization). Interior walls and walls the model covers stay hidden until entry (FIX.1174).

## Decision 2026-12-23

The user was asked "Should the Bree guard tower's uncovered outer walls show from the street?" (show them / hide them) and answered 2026-12-23: "Show them" (FIX.1556). FIX.1174's rule stays for interior walls and for walls the model covers; outer walls of a miniature that its model does not cover show from outside, as FIX.1273 asked.

## Before and after 2026-12-23

Measured with the committed inside_only() on the real per-storey results of the last bake (1,782 storeys, 23,301 keys, none differing from the current map). Hidden lists: 940 before, 933 after; no list gained, no list's rooms changed. Guard tower, hidden before and shown after: 117067|117644, 117068|117641, 117072|117642, 117086|117643, 117087|117644, 117642|117655, 117643|117656. Still hidden: its four inner partitions, 117641|120219 (the gate side) and the twelve sides of 117645, 117646, 117647 upstairs. Rest 117643|117657 shown before and after. The other 13 miniatures: identical lists.

## Independent review 2026-12-23 · 8cd6f1330b33 · independent Opus review agent aae3a34d

- reviewer: independent Opus review agent aae3a34d
- model: opus
- day: 2026-12-23
- sha: 8cd6f1330b33
- verdict: land
- check: test_building_rooms.py
- remaining: space_shell_smoke is green only after a bake with this change
- source: storage/topics/stabilize-1223/review-FIX.1556.md
- recorded_by: 4bda539e-949c-4e9a-bdae-ecdf05800a6b

## Hand-over asked 2026-12-23

fix/1556-tower-wall-1223 ＠ f0d2a81af70cf0b9a33449beff13bab0e09c4f23 for the bake AFTER tonight's. NOT passed by handover_check: gate red on space_shell_smoke alone, seven walls that only a bake brings back; green on a corrected map copy; main has no stored map-tier result at this base (newest 12-21). Review LAND (judged at 8cd6f1330b; only a generated docs page changed since). The coordinator was asked to decide: take it into that package as it is, or record main's map tier after tonight's bake, then merge and gate again.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
