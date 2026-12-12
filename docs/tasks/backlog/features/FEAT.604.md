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
Commit: none
Implemented: nothing yet
Validation: none
Next action: record the user's boundaries and release tags before splitting step 7
Blockers / unverified: the user's decision on the cut
