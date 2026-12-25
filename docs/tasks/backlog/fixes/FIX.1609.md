---
id: "FIX.1609"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "After the world opens on the laptop, fill.room_tiles holds no frame over 20 ms and the main thread waits on no worker group"}
topic_plan: "self"
fast_check: "tests/fill_facts_wait_smoke.gd"
deep_check: "the frames of the next play session on the laptop"
implementers: ["07c3dd08-f294-4b79-8931-6232011552d1", "Performance"]
landed: "3f453eb359a0 2026-12-24"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1609 — The game freezes after the world opens: the main loop waits for the wall facts' worker group
## Goal and scope

Request: the user, 2026-12-23: "Can we speed up loading of tiles? pack file, in memory. Use as pack from memory. whateverthe format" and "And now sometimes loading just freezes".
Outcome: the room fill prepares the walls' facts without stopping the main loop. A pack in memory is not part of it: of 17.0 s
of tile work in 123 slow frames, 15.2 s was waiting on worker threads and 0.02 s was the disk.
Depends on: none. PERF.168 changes three other lines of the same file.
Constraints: every room gets the same facts as before; nothing stale after a change of knowledge, layout, doors or buildings.

Fact and owner: the row changed in docs/contracts/facts.json by the branch.

## Acceptance

- After the world opens on the laptop, `fill.room_tiles` holds no frame over 20 ms and the main thread waits on no worker group.
- Preparing still finishes while the player keeps walking, with Discovery on and off.
- The total preparing time does not grow noticeably.

## Validation

- `tests/fill_facts_wait_smoke.gd`: a held batch does not block a step; the results equal the synchronous path; a change leaves nothing stale. It fails with the old wait put back.
- Follow-up: the frames of the next play session on the laptop after the landing.

## Decisions and evidence

- Cause: `RoomFill.close_some` waited for its worker group in `FanOut.run`.
- Independent review 2026-12-23: sound; its must-fix (no halt for a visit with Discovery off) is in.
- 128 rooms a batch in framed steps, 512 for blocking callers.

## Handoff / resume

Updated: 2026-12-23, local time
Commit: 8fe9f49858d7d287b4c06d1a877e8674235b3f7a (fix/wall-facts-wait-1223)
Implemented: batches are started, polled and halted; the main loop never waits for one.
Validation: `gate --landing` and five focused tests passed on this SHA on the rented machine.
Next action: land, then measure in the next play session.
Blockers / unverified: frame times and total preparing time in the game. The faces task has a similar older fault: FIX.1616.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
