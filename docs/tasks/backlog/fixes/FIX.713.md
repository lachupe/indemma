---
id: "FIX.713"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/godot-slot-exclusive-yield"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.713 — godot_slot.sh: an outside --exclusive waiter held the head of the queue while a package ran (50-min deadlock, 2026-11-29 21:43-22:33)
## Goal and scope

2026-11-29 21:43-22:33 on arch (reported by mume-19): a fresh worktree's first import (`tools/godot_slot.sh --exclusive`, an
outside waiter) took the head of the strict FIFO queue while package s1129p was live. It waited for the package to end; the
package waited in the landing queue behind a land.sh whose gate test waited behind that exclusive ticket. 50 minutes with nothing
moving. Owned path: tools/godot_slot.sh (the wait loop), tests/test_godot_slot.py.

## Acceptance

- While a package is live, an outside --exclusive waiter (not the package's own, not holding the bake lock or the landing queue)
  holds no place in line: it keeps no ticket and takes a fresh one, at the back, once the package has ended (like a yielding
  waiter; the 11-15/11-16 bake-lock and landing-queue rules).
- Light jobs allowed beside the package (FEAT of 11-17) are never stuck behind such a waiter.

## Validation

tests/test_godot_slot.py `test_an_outside_exclusive_waiter_holds_no_place_in_line_while_a_package_runs`: a package, an outside
--exclusive waiter, then a light job beside the package gets its slot; the import runs after the package. The test fails on the
old script (the import's ticket stays in the queue).

## Decisions and evidence

Laptop, 2026-11-29 (asked by mume-19 on the channel). Chosen: yield (drop the ticket) rather than refuse with exit 75, so a
fresh worktree's import still runs when the package ends instead of failing its caller.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: fix/godot-slot-exclusive-yield
Implemented: the wait loop drops an outside --exclusive waiter's ticket while a package is live
Validation: new test passes, fails on the old script; whole tests/test_godot_slot.py
Next action: land
Blockers / unverified: not reproduced on arch's live queue
