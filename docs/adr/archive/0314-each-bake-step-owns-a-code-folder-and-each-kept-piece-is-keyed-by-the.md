# 0314 — Each bake step owns a code folder, and each kept piece is keyed by the code it ran
Status: superseded by 0459
Date: 2026-12-10   Decided by: the user via the coordinator
Tags: bake, store, perf, architecture   Tickets: PERF.91, PERF.79, FEAT.586

## The user's words
On 2026-12-10, after the first bake following PERF.79 solved every heights window again for a cave shell edit:
> "Take all bake tickets ... How will we solve this case - make sure we split the files used in bake further down? Like bake/src/step01/... subfolders with code only used in this step?"

> "Folders should help ensure structure is followed - that noone imports files, at least without consideration, from the subfolder of this exact bake step. We, probably, should reconsider our dependencies. Some steps may be better off well encapsulated. And yes, then the more detailed key solution on top, to make sure we know which code is used, which code changed"

## Context
pkg21bake changed only bake/cave_shell/field.py, bake/cave_shell/secrets.py and bake/frame_land.py. It still solved the 11 heights
windows, the 100 water windows, the 62 land planes tiles, the 2263 paint tiles and the side pieces again. A window's key holds
`manifest.code_key(CODE["world"])` (tools/world_bake.py window_shared()), which covers the whole import graph of the world bake. The
other pieces key by their step's whole graph in the same way.

That graph is one tangle. Of the 337 bake modules, 162 sit in the code of 17 steps at once (land, surface, planes, paint, the twelve
side and frame steps, ground owners). Paint reaches the cave shell through bake.paint_stage → surface_io → house_pads →
side_small → side_compose → way_records → cave_shell. Ground owners reach it through frame_land. Evidence:
`<storage>/bake-model/switch/PERF79-PKG21-WHY.md`.

## Decision
1. **A folder per step.** The bake's code is split into one folder per step, or per piece kind where a step makes several. Each
   folder holds the code only that step runs, plus one small shared folder for what several steps truly share. A module lives in a
   step's folder when only that step imports it.
2. **Imports across folders need a reason.** A contract test forbids importing from another step's folder. The only exception is
   an allowlist entry that names the import and why it is needed. Such an entry may only be added "with consideration": it is
   reviewed like code, and the list ratchets down, never up without that review.
3. **Dependencies reviewed, steps encapsulated.** The split is a review of the dependencies, not a move of files. A step reaches
   another step's results through the piece store, never through the other step's modules. Shared code that only one step really
   needs moves into that step's folder.
4. **Pieces keyed by the code they ran.** On top of the folders, each kept piece (window, tile, side, frame) is keyed by the code
   it actually used: its import closure from its own entry, with C and C++ kernels by their sums. A step's whole graph is no longer
   used. The bake then knows which code was used and which changed, as bake/reads.py already does for data. The proof: an edit to a
   cave shell file reads back the heights windows, water, planes and paint.

## Why
The user: "to make sure we know which code is used, which code changed". The folders make the structure followed and checked;
the finer key makes a small code edit cost a small bake ("a small map edit costs a small bake", the bake reshaping track's rule,
holds for code edits too).

## Consequences
- Every bake-code branch places new modules in a step's folder or in the shared folder. The contract test fails on a new import
  across folders that has no allowlist entry.
- `manifest.CODE`, `CODE_STOP` and `STEP_CODE` follow the folders. `code_key()` per piece replaces the whole-step key in
  tools/world_bake.py window_shared(), the planes tiles, paint, the side pieces and water.
- The move itself changes every code key once: the first bake after it is cold.
- Refines ADR 0256 (bake steps on the piece store) and the PERF.79 key rule; supersedes neither.

## Sources
PERF.91; PERF.79; FEAT.586; `<storage>/bake-model/switch/PERF79-PKG21-WHY.md`; the coordinator's message, 2026-12-10.
