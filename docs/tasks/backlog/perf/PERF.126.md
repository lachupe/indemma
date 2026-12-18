---
id: "PERF.126"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.126 — Warm-up held set: hold the 17 unheld shader files, expire walk kinds, stop the per-machine record feeding
## Goal and scope

Request: the coordinator's review of perf/18-warm-gaps-1216, 2026-12-16 (storage branch-review-1216/review-perf18.md),
follow-up of PERF.18; the user, 2026-12-08 (hardening S10): "the warm-up compiles only what this start needs".
Outcome: the generated held set (`tools/warm_kinds.sh`, ADR 0271) covers every spatial shader the game draws and stays
current without growing forever; the per-machine record stops feeding the warm-up.
- The 17 spatial shader files held on no format (`tests/unheld_kinds_ratchet.json`; the land bake's variants, water,
  stand-in, mists, exit lines, the looks-out views and the rest `tools/warm_kinds.sh` prints): built by their owners in
  the census, or drawn by the walk, so each is held on the formats it is drawn on.
- Walk kinds expire: each walk kind carries the walk that last saw it; one unseen in N walks leaves.
- ADR 0271 item 3: `user://warm_kinds.json` is no longer read or written (read_kinds, note, forget, save_record, the
  record argument of pick/held_and_later); `--warm-record` writes only the walk's file; a kind drawn but not held is one
  log line and a count in the long-frame log, with a ceiling that only falls.
- Re-derive against main what perf/18-warm-gaps had: ShaderMaker (the warm-up's shaders made off the main thread),
  CompileWait pacing (a pool's worth in flight), ResourceMemo, the tour's RISE lines.
Depends on: PERF.18 (perf/18-warm-gaps-1216)
Constraints: ADR 0271, ADR 0243 as revised, FIX.996 S10 (`ShaderWarmup.pick()`); no main-thread pause.

Fact and owner: start.held_kinds (src/runtime/render/shader_warmup.gd:pick); render.shader_files.

## Acceptance

- `tools/warm_kinds.sh` prints 0 spatial shader files held on no format; the ratchet's ceiling is 0.
- A walk kind no walk has seen for N walks is gone from the held set at the next run.
- No start reads or writes `user://warm_kinds.json`; a kind drawn but not held is logged once and counted.
- The warm-cache Bree tour compiles no pipeline in play (PERF.18's acceptance).

## Validation

warm_kinds_smoke, warm_pick_smoke, shader_warmup_smoke; the coordinator's warm-cache Bree tour against PERF.112's run.

## Decisions and evidence

Filed 2026-12-16 from the review of perf/18-warm-gaps-1216 (LAND-WITH-NOTES, notes 2 and 3).

## Handoff / resume

Updated: 2026-12-16
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine
Track: Shaders, docs/plan/shader-track.md (2026-12-17)
Blockers / unverified: PERF.18's branch landed first
