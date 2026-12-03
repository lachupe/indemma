---
status: current
checked: 2026-10-30
---
# Found layer and bake: commands and examples

Background: [map knowledge](../current/map-knowledge.md) ("The found layer"), [bake pipeline](../current/bake-pipeline.md).
`data/overlays/found.json` has ONE designated writer; nobody else commits it. Order of a release (BAKE.16 step 1): **found
refresh -> world bake -> `found land`** (found.json holds nothing that depends on the baked land; the placement answers
are `found_land.json`, written by release.sh into the bake's folder after the bake; there is no refresh after the bake).

## The rules stamp

found.json's `rules` is `RulesHash.stamp()`: `RULES_VERSION` and the rule values (no source hash). Editing rule code
(`RulesHash.SOURCES`) fails `rules_hash_smoke` until you set `RulesHash.RULES_CODE` to the value it prints. If what the
rules find changed too, raise `RULES_VERSION`, then run `found_fresh_smoke` and `found_equivalence_smoke` and, as the
found.json writer, `tools/found_refresh.sh`. A refactor changes `RULES_CODE` only: no refresh.

## found_refresh.sh

**For**: bring found.json up to date after a landing changed a shipped layer (spaces, pandora, readings ...), taking
nothing it cannot explain. Writer only, on a tree with no merge in progress.

```
tools/found_refresh.sh --map=$(tools/store_paths.py map) --dry-run   # runs the rules, writes nothing (about 40 s)
tools/found_refresh.sh --map=$(tools/store_paths.py map)             # writes found.json when every entry is explained
tools/found_refresh.sh --map=... --base=REV                          # layers as of another commit
```

**See** (dry run today): `found run: 29991 rooms, 1257 spaces found ...`, `the diff has 0 entries`, three
"check holds" lines, `found refresh: a dry run; nothing written (0 of 0 entries explained)`, `ended ... exit 0`.
Exit 0: found.json is fresh (changed or byte for byte as it was: commit it by name). Exit 1: refused or failed, the
unexplained entries listed, found.json untouched. Exit 2: usage, or a merge in progress. Exit 75: no Godot slot, run again.

**Once per change**: run it before the bake to settle the spaces; a bake never makes it stale. **Traps**: needs `--map`
(an existing XML); never hand-merge found.json (take either side, refresh). A change to the code that seats a way or fits a
space changes found_land.json only: the next release (or `MUME_WORLD_FINE=DIR found.gd -- --map=MAP land`) rewrites it.

## found.gd (the steps by hand)

When the refresh refuses, work the entries yourself. One Godot per call, under the slot helper via `run.sh`:

```
F="./run.sh --headless --no-header --script tools/found.gd --"
$F --map=$(tools/store_paths.py map) run                     # .found/found.next.json and found.diff.json (gitignored)
$F review --type=added --rule=S-8 [--flag=maze] [--json]     # the entries, grouped, each with its explanation
$F accept 3 7 12          # or: accept --all | --unflagged     WRITES found.json
$F reject 14 --why="keeps the hand's 7 rooms"                  # a rejected new space goes to spaces.json
$F --map=$(tools/store_paths.py map) bake-input [--out=FILE]  # what the bake reads of the found layer
$F --map=$(tools/store_paths.py map) status                    # fresh? exit 0 yes, 1 no (read-only)
```

Exit 0 done, 1 refused or not fresh, 2 usage or load. Only `accept` and `reject` write.

## release.sh (the release bake)

**For**: the whole recipe of `data/world` as ten steps; it prints each command and, with `--run`, runs them with the
wall time. It never commits.

```
# a trial for a branch: tools/preview_bake.sh (the one way; it calls release.sh --out --no-verify for the land)
bake/release.sh                      # dry run: the steps' commands, nothing run (the default)
bake/release.sh --run --no-push --out=$SCRATCH/trial-bake --no-found     # a trial: nothing in the checkout
bake/release.sh --run --out=$SCRATCH/trial --snapshots --no-found        # keep stage snapshots to rerun a stage
bake/release.sh --run --from=3 --out=$SCRATCH/trial --no-found           # rerun from step 3 after a failure
bake/release.sh --run                                                    # the real release: steps 1-10
```

**See** (dry run with `--out`): `[1] found pass 1: left out (a trial --out)` ... `[7] finish (the ledges notched ...)`,
`[8] verify`, `[9]`/`[10] left out`. `--out=DIR` makes it a trial: no found refreshes, no store push, and
`readings_sides.json` is not rebuilt. `--no-found` leaves out both refreshes (found.json fresh already, or another
session owns it). `--no-push` leaves out `store.sh push`. `--from=N` accepts 1, 2, 3, 8, 9 or 10; steps 3-7 share the
scratch folder, so rerun the bake from 3; from 8 the verify cannot hold the bake against the planner's file.
`--snapshots` keeps the stage snapshots (then `world_bake.py --from-stage=NAME` with the same flags, `--snapshot-run`).
`--map=MAP` defaults to map.conf's.

**What to commit after a real release** (by name, with the change the bake follows): `data/store.json`,
`data/world/{world,bake,massifs,steps}.json`, `data/overlays/found.json`, `data/overlays/readings_sides.json`. The big
binaries live in the store (next section). Run the map tier once on the trial bake before the hand-over, not the full suite.

**Traps**: the side-kinds table (`tools/side_kinds.py`: the drop and the water across a side; the bake grows rock masses of up
to 10 units from its kinds) is a stage of the planes stage on the land THAT bake wrote (BAKE.12): `side_kinds.json` in the out
folder, its sha in `manifest.json` `outputs`, no committed table to rebuild before a trial or after a release (release 2026-10-29a's
commit baked another land because the table was rebuilt on the land just baked). `python3 tools/side_kinds.py --world=DIR` is the census
on any bake folder. The found layer is still read from the land before it (BAKE.16 step 1, not done). It takes minutes to tens of minutes; run it under `tools/godot_slot.sh` (its Godots do); refreeze or release only
when a step needs it (`baseline.sh check` reads the reference), one release per batch of land fixes.

## compare.py

**For**: are two bake outputs the same bake? `.bin` files by sha256; JSON normalised (timings, paths, run-only keys
dropped), then hashed.

```
python3 bake/compare.py $SCRATCH/trial-a $SCRATCH/trial-b            # table: same | DIFF | only A | only B
python3 bake/compare.py A B --quiet
```

**See**: one row per file and, for the first JSON difference, the key path. Exit 0 same, 1 differs, 2 usage.

## baseline.sh (a bake refactor changes no byte)

```
bake/baseline.sh freeze [--force]      # frozen Godot inputs, once, at HEAD's sha8
bake/baseline.sh ref fast              # the reference (refuses to overwrite)
bake/baseline.sh check fast            # bake the frozen inputs, --verify, compare with the reference (about 3 min)
bake/baseline.sh check full            # the release settings (about 10 min)
```

`run fast|full OUT` bakes into OUT without comparing. Exit 0 ok, 1 a step failed or the bakes differ, 3 no reference or
frozen inputs, 5 usage. Workers pinned to 8 (`MUME_BAKE_WORKERS`) so the bytes do not depend on the machine.
Freeze and take a reference (about 15 min) only when a coming step will run `check`; a step whose bake answer is proved by
the found layer's bake-input bytes needs none (2026-10-22: a refreeze nobody used). Batch fixes into one release bake.

## Pushing the world pack

```
tools/store.sh push --only=world -m "Release bake 2026-10-24: FIX.266"   # the world pack; rewrites data/store.json
git add data/store.json                                                   # commit it with the bake's files above
```

Never forced; on a conflict it names the file and stops. See [store-and-machine.md](store-and-machine.md).
