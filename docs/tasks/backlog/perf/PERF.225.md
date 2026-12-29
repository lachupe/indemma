---
id: "PERF.225"
kind: "perf"
status: "done"
priority: "P1"
track: "Hardening"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "a live session on the laptop: no rewrite of the pipeline cache file in play and one at most at the quit"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "warmup_default_smoke, shader_warmup_smoke"
deep_check: "the player's next live session on the laptop; pipeline_cache_smoke@mobile on the test machine"
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac", "Performance", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "fe32b205-4b57-4341-aefa-1056c65ffa0d", "shader cache worker"]
landed: "50ca7aceb06d 2026-12-27"
landed_work: "574ffc95aa27"
review: {"reviewer": "independent review agent (third review)", "model": "Claude Opus", "day": "2026-12-26", "sha": "21aa91c91a", "verdict": "land", "check": ["shader_warmup_smoke", "no_early_open_smoke"], "measured": "shader cache writes in play 4 in 20 s to 0; one write at the quit; next start warm (laptop, 2026-12-27)", "remaining": "quit after new shaders 27.5 and 43.8 s against 10.6 s", "source": "<storage>/topics/performance-check-1226/review-225c.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "landed": "50ca7aceb06d 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.225 — Freezes in play: the whole shader pipeline cache is rewritten after entering a new place
## Goal and scope

Request: the user, 2026-12-26: "Again, shaders are not compiled. I just left blue mountains and went outside." and "Ignore the
ram issue, all the locking happens when the shaders compile". They then chose to have all three causes fixed; this is the first.
Outcome: the whole pipeline cache file is not rewritten in play. One rule on every adapter: saves in chunks of 64 MB while
the world is held, one save before a held start shows the world, none after that, and one at the quit when pipelines were
asked for since the last confirmed save. A crash or a kill loses the pipelines made since the world was shown, and a stamp
that a warm tail or a warm start still owes; that is accepted.
Constraints: ADR 0478 (the stamp only over a saved cache, FIX.1009), FIX.190 (a whole cache file at the quit).

## Acceptance

- Once the world is shown the engine's save chunk is never reached, whether or not the start has settled.
- A held start saves once before the world is shown; no save is asked for between that and the quit. The exception: a pass
  that showed nothing made no pipeline and asks for no save. `--pipeline-cache-chunk` has no effect once the world is shown.
- A save counts only when the file changed and is whole; an unconfirmed one writes no stamp and no "saved" line. A save
  that starts late is waited for.
- A quit with no pipeline asked for since the last confirmed save asks for none and waits for nothing.
- A quit with no map loaded waits for nothing.

## Validation

Smokes `warmup_default_smoke` and `shader_warmup_smoke`. Live: the player's next session shows no `pipelines.*.cache` rewrite in play.

## Decisions and evidence

Proved on the laptop 2026-12-26, 12:38:42-12:39:01 (Mobile, Intel): four full rewrites of 467-476 MB, seven long frames up to
3.4 s, resident memory down 1.2 GB. Not separated: the lock, the disk and the eviction.
Cause: the project's save chunk of 0.25 MB came back once the start settled.

Review of 1b47d51833 (2026-12-26, hold): F1-F7 and F9 fixed, F8 stated in world-streaming.md. Limits left:
- A held start is longer by about 15-20 s on the laptop (10 s wait for a save in flight, then the write; estimated, not measured).
- The engine exposes no sign that the cache grew, and its pipeline counts include cache hits. A quit after a map load with
  nothing new therefore waits for a write that does not come. F3 as written is met only for a quit with no pipeline asked
  since the last confirmed save.
- A save the engine skips because another runs is covered by the 10 s wait before the ask, not by a proof.
- FIX.1830 lands with this branch (the coordinator, board 4b8cde5a782e, 2026-12-26).
- Unverified until a live run: that the new pipeline of the held save adds a cache entry on Intel, and that the file is
  accepted by the next start.

F3, decided by the Performance session (not by the user), 2026-12-26: the quit minimises the window (existing step), asks
for the save at once and adds at most 10 s for it in all; only a write under way at 10 s is let finish, at most 30 s. Not
confirmed by then: the log says so and no stamp is written. The file stays whole unless the engine opens it between the
10 s giving up and the process ending; no fact rules that out, and the next start would then discard it.

Second review of d9d4147878 (2026-12-26, hold): G1-G4 fixed. A queued save is now read from `WorkerThreadPool`'s task
numbers. This rests on Godot 4.7.2 internals (`update_pipeline_cache` adds exactly one task when the cache grew; ids come from
one counter; the engine never collects its finished save task); shader_warmup_smoke fails if tasks stop being numbered one
after the other. Ambiguous numbers or a save that may already run fall back to the 10 s wait. Not checked on a real device:
one ask with growth and one without (the two-start run shows it).

Expected time from quit asked to process end (estimates, not measured):
- no map loaded, or nothing new since the last save: unchanged, no wait;
- new shaders: the copy and write, about 5-10 s on the laptop, overlapping the other closing work; at most 30 s.

A second start while the first still saves can begin with an empty cache and be called warm: FIX.1904.
Left from the review: a file longer than its header counts as written but the stamp records it as missing (safe, one extra
held start, a misleading log line).

Delta review of 76d3e904d4: H1 and H2 fixed. Known limits:
- An earlier save still running is guarded by 10 s of time only (the chunk out of reach). A slower one makes the engine skip
  the held ask, which reads as "nothing new", and a stamp can be written over the old file.
- "Nothing new" can be said after a failed save: the engine counts it as made.
- A save still queued counts as under way at the quit, up to 30 s, not only a write in progress.

## Handoff / resume

Updated: 2026-12-26
Branch fix/shader-release-1226-c @ 50ca7aceb0 (PERF.225, PERF.226, FIX.1830; the 64 MB hold chunk is
`PipelineCacheSeal.HOLD_MB`, project.godot as on main). Test machine: 8 of the nine shader smokes pass and
pipeline_cache_smoke skips headless; pipeline_cache_smoke@mobile and tests/test_pipeline_cache_check.py pass. The check that
a shown world's chunk is not raised again is red without the guard.
Third review: land, on one branch (storage topic performance-check-1226, review-225c.md).
Next action: the laptop proof (same topic, prove-225/run.sh). Not handed over until then.

## Note 2026-12-27

Laptop proof complete @ 50ca7aceb0 (<storage>/topics/performance-check-1226/prove-225/run-1227-022625 and run-1227-034546): 0 writes in play, 1 whole write at the quit (585.6 MB), the next start reads that file and is proven warm, a quit with nothing new writes nothing. Cost: the quit after new pipelines took 27.5 s and 43.8 s (10.6 s before), with the window already minimized; with nothing new 9.6 s. In the 43.8 s quit the shader warm-up step took 25.0 s and the distant map's jobs 13.7 s. Not fixed by this: a freeze of 14 to 16 s just after the view in all three starts of the second run (PERF.228), and one frame of 24.8 s in play in start A (frame 5627), cause not looked up yet.

## Note 2026-12-27

Correction to the note above: frame 5627 (24.8 s) in start A is not in play. It is the quit itself, after the window was minimized: 20.1 s of it is the shader warm-up step waiting on a lock while the pipeline cache is written. No unexplained freeze in play is left from that start.

## Independent review 2026-12-26 · 21aa91c91a · independent review agent (third review)

- reviewer: independent review agent (third review)
- model: Claude Opus
- day: 2026-12-26
- sha: 21aa91c91a
- verdict: land
- check: shader_warmup_smoke, no_early_open_smoke
- measured: shader cache writes in play 4 in 20 s to 0; one write at the quit; next start warm (laptop, 2026-12-27)
- remaining: quit after new shaders 27.5 and 43.8 s against 10.6 s
- source: <storage>/topics/performance-check-1226/review-225c.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-27

Repeated on the laptop @ 574ffc95aa, merged with FIX.1959's close handler (<storage>/topics/performance-check-1226/prove-225/run-1227-051942): no FAIL. 0 writes in play, 1 whole write at the quit (596.3 MB), quit 13.0 s with new pipelines (27.5 and 43.8 s before the merge), the next start read the file and was proven warm. Frames over 250 ms on the walk: 29 in the cold start, 8 in the next.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

## Additional close evidence, 2026-12-28

Performance message 24af09666007 reports the player's laptop on 98a5503365 took 13.2 s to close, including 12,983 ms keeping 638.9 MB of pipelines. One frame spent 5,948 ms waiting on a lock in render.shader_warmup. Stamp written. The update start reported build_changed, loading 175.9 s and 1,081 pipelines in 146.7 s. The separate replay-1403 A/B tour showed 8.3 and 19.0 s exit frames. Keep the no-save-in-play decision.

## Note 2026-12-29

Laptop 2026-12-29, A acb377a72b, B 8c1f232cc0, all match: settled A 267, 296, B 298, 292 s, no gain shown. All four ran under a 16 GB memory and 6 GB swap limit on the tool slice. storage/topics/laptop-1228/RESULTS.md
