---
id: "FIX.880"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ea1f591192be 2026-12-04"
stage: "shots"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.880 — A release that fails after its stage 1 leaves no state: the resume bakes the whole world again instead of continuing from the failed attempt's kept stages
## Goal and scope

A release bake (bake/release.sh, run by tools/land.sh --bake in a landing package) that fails after its stage 1 keeps what it
made, and the resume continues from it: the stages the fix since makes stale run again, nothing else. Owned paths: bake/stale.py
(kept_record, unfinished, save_attempt, resume_keep, finer_stages, plan), bake/code_stages.py (changed_stage), bake/release.sh (the
failure state), bake/manifest.py (normal_tree, the code key's normal form).

Fact and owner: none in docs/contracts/facts.json (a pipeline fact, not a world fact with a drawn check): "where a resume restarts" is
bake/stale.py plan(), its one owner.

## Acceptance

- A release that fails at a step after stage 1 (a Godot step, the world bake's own rule checks, found land, verify) leaves its keep
  folder a state (stale.py attempt) naming what it baked from, stage 1's run and stage 2's run as far as it got.
- The next release into the same world continues in that folder (stale.py keep = resume_keep()), stage 2 never later than the stage
  the failed run stopped in.
- When a failed release is resumed, a change of one function of a module is staged by the first stage that runs a changed symbol
  (code_stages.changed_stage()) if that is write or planes and the bake-time source is known by its recorded sum; else the whole
  file's stage, as every other plan.
- tests/test_bake_stale.py FailedRelease: a side-rule failure in planes followed by a fix of side_pieces.verify() plans both stages
  from planes on the failed attempt's runs (not full, not from read).

## Validation

python3 -m unittest tests.test_bake_stale (FailedRelease); tools/quick_gate.sh. Demonstration: on a checkout at 8cddaabe1 with this
branch's bake/stale.py, code_stages.py and manifest.py, `code_stages.changed_stage("bake/side_pieces.py", <8cddaabe1^ source>)` says
planes where the file's stage is read. The real proof is the next package whose release fails after stage 1: its resume prints
"stage 1 starts: ..." and "stage 2 starts: ..." on the failed attempt's keep folder, no new release-keep folder.

## Decisions and evidence

bake1204 (2026-12-04), logs in <storage>/packages/bake1204/ (land.attempt-3.log, land.log, steps.log, publish.log):
- Attempt 3 baked the whole world (about 34 min) in a new keep (release-keep/20261204-100344.Yb5e); step 7 (world bake stage 2)
  failed on one side rule, T3 on 8466:west|8467:east (side_pieces.after_planes raises inside the planes stage). The fix was one
  function, fix/exit-census-833c 8cddaabe1 (side_pieces verify(), own_treads()).
- Attempt 4 (land_package.sh --resume bake1204 fix/exit-census-833c): publish_pending.sh said "not one world: classes.bin, cover.bin,
  ...; bake/stale.py plans the bake"; the gate said "not one bake (FIX.671): height_fine.bin is not the grid world.json names"; land.sh
  "a bake is needed (...): bake/release.sh --run --no-found", and the release baked everything again in a new keep folder
  (release-keep/20261204-104439.h7QH), 25-30 minutes lost. Attempt 2 (step 6, bake_ways.gd) had already lost its stage 1 the same way.

Root cause: release.sh moved the keep's state.json aside while it ran and wrote it back only after the verify ("a run that stops half
way leaves no state: the next one starts over"); world_bake.py writes data/world as it goes and its manifest only at the end, so a
failure inside stage 2 leaves data/world mixed under the old manifest. The next release found no keep for data/world's manifest key
and baked from read in a new folder. publish_pending.sh's FIX.852 path (verify again when inputs are unchanged) covers only a world
that finished its bake (a step 10 failure), never a failure inside the world bake. And even with the keep, code_stages put
bake/side_pieces.py at read (its module constants run at import), so any edit of it planned a full bake.

Fix: release.sh's failure trap writes the attempt state (stale.py attempt); resume_keep() continues it (the newer of it and the keep of
data/world's bake); plan() holds the change against the attempt's own record and clamps stage 2 to the stage its run stopped in (a
finished run is skipped only while data/world still holds its outputs, else from planes, whose start copies the write snapshot's world
back). A failure before stage 1 puts the continued state back. heights_only and reach treat an attempt as no kept release (its planes
tiles may be partial). finer_stages(): per-symbol staging where the bake-time source (record commit or the runs' commit) matches the
recorded sum; a changed module top level, an unreached or removed symbol counts the whole file (over-reaching stays the safe error).
Trials (--out) are not covered: they keep by key as before.

Fable review (2026-12-04, <storage>/coordinator/FABLE-resume-fix.md, LAND AFTER CHANGES), applied in the branch: the trap decides by
flags (`finished` just before the last exit 0, `saved` after stale.py save), never by $? (0 under SIGTERM/SIGHUP), so a killed release
keeps its stages and a failed store push keeps the saved state; per-symbol staging is used only when a failed release is resumed, and
keeps only write or planes (stale.FINER; an earlier answer counts the whole file: story shifts from old code); ChangedStage tests.
Follow-ups: FIX.881 (stage-1 failure), FIX.882 (run folder logged at creation), FIX.883 (verify-failed world as a normal keep),
FIX.884 (per-step marker for SIGKILL/reboot), FIX.885 (count_from for code), FEAT.502 (nightly setprofile audit of code stages),
FIX.886 (non-None key marker).

## Handoff / resume

Updated: 2026-12-04 CET
Commit: fix/resume-after-verify (see the branch)
Implemented: failed-release state and resume (bake/release.sh, bake/stale.py), per-symbol code stage (bake/code_stages.py)
Validation: tests.test_bake_stale, test_code_stages, test_stale_reach, test_stale_tools, test_publish_pending, test_bake_manifest,
test_bake_scripts, test_bake_snapshots, test_release_probe, test_lean_land, test_bake_script_paths, test_bake_recipe pass; gate below
Next action: land alone between packages (landing-tool branch, R3)
Blockers / unverified: no real failed release replayed (attempt 3's keep was cleaned up)
