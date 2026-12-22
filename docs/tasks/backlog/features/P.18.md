---
id: "P.18"
kind: "feature"
status: "superseded"
priority: "P1"
area: "performance"
legacy_id: "P.18"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5202-5227"
closed: "2026-10-29"
---

# P.18 The main thread's file writes

## Current triage

Background IoQueue implemented and flush stalls fixed; MobDatabase reread/settings writes plus game verification remain.

Evidence: ["TODO.md:5202 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5202–5227

- **P.18 The main thread's file writes** (F H · U H · I H · C S) *found 2026-10-11, branch long-frame*. The freezes of
Found 2026-10-11 (branch long-frame): the freezes in before.other were the main thread waiting on ext4's journal in a file write; the long-frame log's flush moved to a thread (FrameBudget.flush_in_background()), waits named by `waits_ms`; history in docs/history/todo-done-2026-10.md
  MainThreadWaits). Left: (a) every `print()` writes `user://logs/godot.log` on the main thread, flushed per line in a
  debug build, so a print can still wait on the journal (frame 4639's "session 416 ms", 409 blocked, is likely the
  collector's "reply to" line): fewer prints in play, or `application/run/flush_stdout_on_print` off, or a log of our
  own written on a thread; (b) the other writes made on the main thread in play, now named as `io.*` scopes (the
  capture's record and status, the console's history at every line sent, the zone scout, the action reports): move
  them to a writer thread (LiveCapture's all-log has one), starting with whichever the next long frame names; a frame
  of 14.6 s in "session" (14.5 s blocked) on 2026-10-11 01:2x was one of them or a print.
  Unverified: frame 4635 itself was not sampled (same signature as the two that were); the fix not yet seen live.
  **(a) and (b) done 2026-10-11, branch io-off-main** (the user: "move every write during play off the main thread:
  one writer thread, batched logs, and the databases saved at most once a minute or at quiet moments"): one writer,
  IoQueue (src/runtime/core/io_queue.gd, a thread of its own, installed by the game only), takes the console's history, the
  capture's record, status and all-log, the zone scout, the action reports, the start-up log, the profile files
  (ProfileStore: wimpy, experience floors, group frames, friends) and map-loader.json; appends batched every
  LOG_FLUSH_MS (3 s). The databases (JsonStore's exits/items/zones, mobs.json, a profile's knowledge) save on the
  writer at most once a DB_SAVE_INTERVAL_MS (60 s), sooner at a quiet moment (no input for 15 s, resting, sleeping,
  not connected; not within 10 s of the last save), always on quit. (a) by moving the per-action prints (the
  collector's looks and replies, the room order's mismatches, the stores' "wrote" lines) to user://logs/play.log
  through the writer; `flush_stdout_on_print` left on (the shared test runner tells tests apart by the order of stdout
  and stderr, which an unflushed stdout would break). Left: MobDatabase.prepare_save() still reads mobs.json again
  (when it changed on disk) and compares its bytes on the main thread before a save; FrameBudget's frames.jsonl keeps
  its own thread; settings ConfigFiles (renderer, graphics, inventory, far ways) are written on the main thread when
  the player changes them; the remaining prints (long frames, places built, memory) are rare. Unverified: not seen in
  the user's window yet; the next long frame's `waits_ms` says whether any write is left.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17); P.16 decided 10-11
