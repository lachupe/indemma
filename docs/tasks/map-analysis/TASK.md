# M1 — redo-able map analysis (ThinkPad, 2026-10-22)

From [the optimization plan](../optimize/PLAN.md), row M1. The user (2026-10-21): be able to redo the map analysis
consistently when needed, not rerun it now. The ThinkPad holds most of the raw inputs, so it takes this.

## Rules for this work

- Branch `thinkpad/m1-map-analysis` from origin/main; push the branch, never main (the coordinator lands).
- After every merge of main: `tools/store.sh pull` and `tools/store.sh check` before anything else.
- Raw files, rejects and files over 95 MB go to `keep/`, never the store; the store gets only what a catalogue or a
  pack record names. Delete nothing. No absolute paths in committed files (`tools/store_paths.py`).
- Stay out of src/, bake/, data/overlays/ and the space model files: FEAT.83 and the mountain rounds run there.
- Answer here (this file, on your branch) for anything the coordinator must decide.

## Steps

1. **Pandora map.** The Pandora `mume.xml` (sha1 8ce36dc8) lives only in `~/data/History/*.7z`, handover files or /tmp.
   Find it on this machine; if it is here, put it in the store's `maps/` through `tools/store.sh push` the way the
   tool names maps, and make `tools/store_paths.py pandora` print its path. If it is not on the ThinkPad, say so here.
2. **Prompts.** Extract every prompt version from git history into `data/world/readings/prompts/`: rr-2 .. rr-6,
   sd-1/2, pr-1, the relief rubric, the cloud prompts. One file per version, named by version, each with a header line
   naming the commit it came from. `git log -p --all -S` on the prompt texts finds them.
3. **check-inputs.** `tools/map_analysis.py check-inputs`: lists every input the analysis steps need (map, Pandora
   map, readings-runs and readings-sides packs, height-field, prompts, MumeDB scrapes), says found/missing and where,
   exit 1 when anything is missing. Python tests for it (made-up folders).
4. **Kit page.** `docs/kits/map-analysis.md`: each analysis step, per room and per area, with its command, inputs and
   outputs, in run order. The runner that redoes a room or an area waits until a rerun is actually needed.

## Done when

check-inputs passes on the ThinkPad, the kit page names a command for every step, the Python tests and
`tools/quick_gate.sh` pass, and the branch is pushed with its SHA and gate line written below.

## Answers (ThinkPad)

