---
id: "PERF.66"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.66 — No file write on the main thread in play: the rest behind IoQueue
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

In play no file is written, removed or renamed on the main thread: a write can wait for the disk's journal however small it is
(IoQueue's own measure: 0.6-16 s freezes). Branch fix/main-thread-io moved UnreadLines, FindsShare, ShaderWarmup's record and
GpuReadback's disk copy behind IoQueue and added the architecture kind `write_in_frame` (JsonFile.write / AtomicFile.write_* in
src/runtime outside the launcher), frozen at what is left. Left, all main thread, each a typed command or a click:
- src/runtime/session/gags/line_rule_list.gd write_file() (and its read back of the file it just wrote);
- src/runtime/hud/input_profile.gd save_to(), src/runtime/app/command_runner.gd export_file;
- src/runtime/features/edit/ops_heights.gd, src/runtime/editor/props/overlay_editor.gd write_recovery, src/shared/map/overlay_io.gd save_file (shared: needs a bake);
- src/runtime/hud/live_capture.gd prune_all (directory listing, sizes, removes at the all-log rotation);
- src/runtime/render/shader_warmup.gd write_pending/write_verdicts/write_stamp (start and the warm-up's end);
- ConfigFile.save() calls (graphics_settings, renderer_choice), which no kind counts yet;
- FindsShare.send_next()/waiting_counts() read up to 25 small outbox files on the main thread every send.
Owner API: IoQueue (append, replace, in_order).

Fact and owner: none (no fact the player sees; the rule is the architecture kinds `write_in_frame` and `file_write`)

## Acceptance

- `write_in_frame` and `file_write` are 0 in src/runtime outside the launcher, the start-up migrations (rules_migration, pack_loader) and files whose write runs inside IoQueue.run() (json_store, profile_knowledge, sync_map's worker), each of those named with its reason.
- ConfigFile saves are counted by a kind too.
- No allowlist count rises.

## Validation

tests/architecture_smoke.gd; tests/main_thread_writes_smoke.gd extended with each writer moved (the writer held, the file untouched when the call returns).

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L5, L8, rows 9-11, 17, 18. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures
