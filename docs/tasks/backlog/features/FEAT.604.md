---
id: "FEAT.604"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
blocked_on: "user"
---

# FEAT.604 — Split stage 2 into independently resumable release steps
## Goal and scope

Step 7 (645.2 s cold) runs stage 2 as one `tools/world_bake.py` command. An edit can restart the command
while clean tiles replay, as in `bake/planes/planes_keep.py` and `bake/paint/paint_tiles.py`. PERF.79 owns
unchanged-input replay. This part of FEAT.586 gives the operations their own release boundaries.

## Question for the user

- Where should stage 2 split into independently runnable steps across planes, faces, paint, cover and sides?

## Acceptance

- Give each agreed step a release tag, code folder, declared inputs and owned piece kinds, its own run
  record and a place in `bake/release.sh`, `bake/recipe.py` and `bake/folders.json`. Replace the monolithic
  path. Pass results through the store. Only final exporters write game binaries.
- Run and resume each tag alone. After an interrupted step retain completed work. On an edit run only
  the steps reached and keep unaffected tiles within them. Preserve parity with the original stage 2.

## Validation

Set `work` to a prepared scratch run through 6w including stage 1's snapshot, kept state and matching store.
Capture the current stage 2 reference before replacing its command.

```sh
python3 -m bake.step_folders try 7 --work="$work"
```

After the decision, list the new tags here and run the same command for each in recipe order, with its earlier
pieces present. Compare all stage 2 results with the step 7 reference. Interrupt and resume each new tag and
check a local edit leaves unrelated steps and tiles untouched.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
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
Next action: owner merges into the batch and gates it once
Blockers / unverified: 7p was not stopped mid-tiles through the runner (fixture only)
