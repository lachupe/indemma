---
id: "FIX.1037"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0eaa78a4dbc0 2026-12-10"
stage: "shots"
branch: "fix/1037-slot-queue"
stage_note: "landed 2026-12-10, test-only: python3 tools/verify_tickets.py prove FIX.1037 (no pictures)"
prove_by: "door_ways_down_smoke"
---

# FIX.1037 — The slot queue stalls on a command that wraps a slot-taking run in a slot; charges of ended processes stay in the slot folder
## Goal and scope

On 2026-12-09 about 23:20 the slot queue stood still on the test machine: no Godot running, load 1.3, 21 GB of memory
available, 17 commands waiting, nothing started for ten minutes, recent waits of 650-720 s for runs of 8-70 s. The
user saw it on the status page: "Why is there 0/6 slots (all taken or all free?) and 17 waiting for slot?"

Seen holding a slot: `tools/godot_slot.sh tests/run_all.sh --jobs=1 ... door_ways_down_smoke`, a whole run_all
wrapped in a slot. It held slot 0 with a 12 GB charge and ran no Godot; inside it run_all's own godot_slot.sh call
queued behind every other waiter, so the held slot waited for its own child until its timeout. Not proven that this
charge alone held the other waiters. Also in the slot folder: charge files naming five ended processes (about 22 GB
together) and an empty package marker of 2026-12-01 whose process is gone; whether the tool still counts them was
not checked.

Wanted, at the source: a slot-taking command run inside a slot does not queue again (it runs in the slot its parent
holds, as `--exclusive` already does from inside a slot) or the wrap is refused with a message naming the right
call; a charge or package marker whose process has ended is removed by whoever sees it and is never counted; a test
that plants both and asserts the queue moves.

Owned paths: `tools/godot_slot.sh`, `tools/lib/` beside it.

Fact and owner: none new.

## Acceptance

- A run_all (or any command that takes slots itself) started under godot_slot.sh cannot hold a slot while its own
  child waits in the queue.
- A charge or package marker of an ended process changes nothing in who may start.
- With free slots and enough memory, the first live waiter starts within the tool's own polling time.

## Validation

tests for the slot tool with planted stale charges and a nested call; the quick gate.

## Decisions and evidence

- Evidence, 2026-12-09: the wrapper's process tree and the slot folder's contents as sent to the coordinator; the
  status page's machine strip now raises an alert when commands wait over three minutes while slots are free
  (FEAT.583).
- The coordinator the same night: the `--when-free` job queue runs one whole gate at a time; see FEAT.591.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: Uncommitted on `fix/1037-slot-queue`. Git could not create `index.lock` on the read-only filesystem.
Implemented: Refuse nested slot requests with the name of the outer command to run directly. Refusal prevents parallel
test workers from sharing a single slot and exceeding the machine limit. Nested exclusive imports keep their parent's
slot. Admission removes stale charges while holding the start lock. Package checks discard empty markers and markers
whose owners have ended. A busy slot without a live charge still receives the default memory allowance.
Validation: `python3 -m unittest tests.test_godot_slot` (60 passed), `python3 -m unittest tests.test_slot_charge`
(7 passed), and `python3 -m unittest tests.test_tools_conventions` (15 passed). The queue regressions used temporary
slot folders and stub commands. `python3 tools/task_index.py check` passed.
Next action: Commit from a checkout with a writable Git index using the `Fixes: FIX.1037` and
`Co-Authored-By: Codex <noreply@openai.com>` trailers. Run the quick gate in the coordinator's validation window.
Blockers / unverified: Full gate and live queue behavior remain unverified. Local validation uses stub commands only.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (0eaa78a4db 2026-12-10 A slot-taking command inside a slot is refused; ended charges and mark); not re-verified by picture.
