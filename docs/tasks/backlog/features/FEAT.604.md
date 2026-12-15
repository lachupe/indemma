---
id: "FEAT.604"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Bake reshaping"
stage: "fixing"
stage_note: "Bake reshaping to verify interrupted 7p reuses completed tiles and matches a clean run."
---

# FEAT.604 — Split stage 2 into independently resumable release steps
## Goal and scope

Stage 2 previously ran as one command (645.2 s cold). Keep planes and faces together in step 7.
Give each of the five operations that follow its own release boundary so a change can reuse completed
work. PERF.79 owns unchanged-input replay. FEAT.586 tracks migration to the piece store.

## Answer 2026-12-12

The user answered board question `53c70abeda44` in `8c202cd853e0` at 23:17 UTC.

> Yes, already answered, split in 5 steps

The question covered the five operations after planes and faces. See
[ADR 0346](../../../adr/0346-every-bake-step-reads-only-its-in-folder-and-writes-only-its-out-folde.md)
for the approved boundaries and [the release steps](../../../current/bake-pipeline.md) for the implementation.

## Acceptance

- Give each agreed step a release tag, code folder, declared inputs and owned piece kinds, its own run
  record and a place in `bake/release.sh`, `bake/recipe.py` and `bake/folders.json`. Replace the monolithic
  path. Pass results through the store. Only final exporters write game binaries.
- Run and resume each tag alone. After an interrupted step retain completed work. On an edit run only
  the steps reached and keep unaffected tiles within them. Preserve parity with the original stage 2.

## Validation

Set `work` to a prepared scratch run through 6w including stage 1's snapshot, kept state and matching store.
Keep an uninterrupted reference with the same inputs for comparison.

```sh
python3 -m bake.step_folders try 7 --work="$work"
```

Repeat for `7p`, `7v`, `7c`, `7s` and `7k` in order with the earlier pieces present.
Compare all stage 2 results with the uninterrupted reference. Interrupt and resume each new tag and
check a local edit leaves unrelated steps and tiles untouched.

Run `tests/test_bake_recipe.py`, `tests/test_step_folders.py`, `tests/test_paint_stage.py` and the quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

### Implementation and stop tests on 2026-12-13

Commit: fix/bake-7tail-review (two review rounds after the Codex review of feat/bake-step7-tail; on feat/bake-batch-a 8502e6d42e)
Implemented: steps 7p 7v 7c 7s 7k (feat/bake-step7-tail); this branch: a stopped step keeps its finished work: each paint and cover
tile, side key, frame, storey and census side is put the moment it is done and committed in batches (Dirty.checkpoint(), at most
one commit in HOLD_S; TileRecords.keep(), piece_runner.as_done()); a stop commits the rest (fix/bake-step-stop: the runner hands
SIGINT, SIGTERM or a hangup to the step as SIGTERM, the step holds the bake lock and dies with its runner, and as_done() takes the
results its workers finished); the next run takes the hold up when its code and inputs are unchanged, else runs whole. A missing way bake
raises (way_records.NoWayBake, 7v and 7k). Every step declares the piece kinds it reads (transformers from their INPUTS); the runner
fails one that reads an undeclared kind.
Validation: 7p..7k cold in a prepared work folder: every out/ file byte-equal to the run before the change (7s 99 s cold, 136 s
before the branch). SIGINT through the runner mid-run, then resumed: 7c kept 17 of 249 tiles, 7s kept 7058 of 14053 first keys;
the resumed outputs byte-equal too. Pieces equal except the code sets and the model-box memo inside frame_storeys:out and
side_*:cand (worker order). try 3l and 3r pass the read check. Rule tests: SIGINT, SIGTERM and the runner's stop keep every
finished key; a hold of other code is recomputed as a clean run.
fix/bake-step-stop (2026-12-13): a real stop through tools/job.sh: SIGINT to the job's pid mid-7s on a cold store, the job ended
10 s later with 13663 of 14053 first keys held; the resumed 7s took them from the store (390 computed, 69 s against 99 s cold).
Rule tests: a step with SIGINT ignored, a detached runner stopped by SIGTERM, SIGINT or a hangup, a runner killed hard (its step ends
and holds the bake lock till then), as_done() taking finished results on a stop, a job stop passed on and waited for.

## Handoff / resume

On 2026-12-15 main `63e87343a9` includes the split through `7871de07f3` and the stop evidence
in `903d4b3dd7`. The user decision is complete. Bake reshaping owns the remaining verification.
Interrupt `7p` through the runner while it processes tiles, resume with identical inputs and check
that it reuses finished tiles and matches the uninterrupted output. Only fixture coverage is recorded
for that interruption. Check the other tags and local edit evidence against acceptance before closure.
