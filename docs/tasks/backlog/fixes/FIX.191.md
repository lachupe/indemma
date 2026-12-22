---
id: "FIX.191"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.191"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.191 — ground_model_smoke red on main: the geometry editor's step (--only=editor) is never taken up within 1200 frames
## Goal and scope

`tests/ground_model_smoke.gd --map=adra.xml --only=editor` (editor_steps()) fails on main: after `mselect 14340` and
a nudge the geometry editor stays busy for all 1200 frames the test waits, so the step is never taken up and the
room stays where it was:

    ERROR: the editor's step (14340 moved): taken up
    ERROR: the editor's step (14340 moved): level 0 taken up a room at a time once: 0
    ERROR: the editor's step (14340 moved): the room stands at (319, -239, 0), before (319, -239, 0)
    ERROR: the editor's step (14340 undone): taken up / level 0 taken up a room at a time once: 0

It is NOT FIX.146: the same failure reproduces on b5fd343b2, the commit before FIX.146's landing (d3cce8f35).
Owned paths to look at: src/runtime/editor/geometry_editor.gd (busy(), the layout job and its take-up),
LayoutPipeline, tests/ground_model_smoke.gd editor_steps(). Whether the job never finishes, finishes and is
dropped (rebind/commit refused), or simply exceeds 1200 frames on the real map under load is not known yet.

## Acceptance

- editor_steps() green on adra.xml: the step is taken up, level 0 taken up a room at a time once, the room moved;
  likewise the undo.
- editor_smoke stays green.

## Validation

`tools/godot_slot.sh ./run.sh --headless --script tests/ground_model_smoke.gd -- --map=/home/db/mume/adra.xml --only=editor`,
then the whole ground_model_smoke and editor_smoke via quick_gate.

## Decisions and evidence

Found by the integrator while fixing ground_model_smoke's FIX.146 lines (the region colour: snapshots now copy
terrain/regions/areas whole). Logs: /home/db/mume/storage/night-2026-10-15/fix191/gm-editor-mine.log (main plus the
follow-up) and gm-editor-pre146.log (b5fd343b2); both fail the same 5 lines, load average 6-8 at the time.
First step for whoever takes it: bisect editor_steps() (it may never have been green on the real map since a
layout change), and print geometry.busy()'s state each 100 frames.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin (night-leftovers, branch night/leftovers)
Commit: b73811550 (tests/ground_model_smoke.gd)
Cause: the test, not the game. Printing the editor's state every 100 frames of the wait
(tests/ground_model_smoke.gd editor_steps(), the `while geometry.busy() and waited < 1200` loop) showed one layout
started, its worker alive all along, nothing dropped (again false, _layout_due spent, generation unchanged). The
whole-map relayout on the worker takes 8 to 12 s on adra.xml (timings of one run: place 1.4, spaces 2.5-3.0,
elevation 2.3, paths 1.1, water 0.5, seat 0.1-2.7 s; total 8.1 and 11.0 s), while headless frames pass in about
7 ms: 1200 frames ran out after about 8.4 s, before the layout came. The undo's wait then ended before or after its
layout by the machine's load, which is why the undo's lines failed in one log and not the other.
Implemented: the wait is by the clock (120 s), and the test prints the worker's time, the frames waited and the
seconds. Nothing drawn or played changes.
Validation: --only=editor red before (3 lines, the log of this session:
storage/night-2026-10-15/leftovers/gm-editor-1.log), green after with the wait raised (63 checks;
gm-editor-3.log); the whole ground_model_smoke and editor_smoke in the handoff gate.
Not looked at: the editor's relayout time itself, 9-12 s from a step to the map drawn again on this machine under
load 6-14 (the audit of 2026-10-08 measured relayouts of 3.5-4.1 s in other tests): a perf question of its own.
tests/editor_smoke.gd's laid_out() still waits 600 frames (the audit's note), green so far on the 24-room map.
Proposed changelog: ground_model_smoke's editor step waits for the layout by the clock: the worker's whole-map
relayout (8-12 s on adra.xml) outlasted 1200 headless frames (FIX.191).
