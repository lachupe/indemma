---
id: "FEAT.94"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.94"
owner: "unassigned"
closed: "2026-10-24"
---

# FEAT.94 — Agent efficiency C, D, E: bake stage snapshots, bake-worker agent, agent_cost.py
## Goal and scope

Items C, D and E of [the agent-efficiency plan](../../agent-efficiency/PLAN.md) (agreed 2026-10-23), one branch.

- **C. Bake stage snapshots**: `tools/world_bake.py --snapshots` writes, after each stage, the height field (npz), a summary
  (stage, counts, seconds) and what a later stage needs into a run folder under storage (pruned to the last N runs);
  `--from-stage=NAME` reruns from a saved snapshot; `bake/stage_bisect.py` runs the land checks (pits, water banks, doors
  under land, verify's land parts) on each snapshot and names the first stage where a check starts failing. Also: which parts
  of each stage run on one core (measured, not parallelised).
- **D. `.claude/agents/bake-worker.md`** (sonnet): the plan's rules, the bake map (in `docs/current/bake-pipeline.md`), quick_gate
  `--auto` / remote_gate / handover_check as the only test and hand-over path.
- **E. `tools/agent_cost.py`**: per session/worker from the transcripts: context now, turns, cache read/write, rebuilds after
  pauses; warns over 250k; table or `--json`; unit test on a fixture.

Owned paths: tools/world_bake.py (additive only; bake-go owns FEAT.93 bake fixes), bake/snapshots.py,
bake/stage_bisect.py, .claude/agents/bake-worker.md, docs/current/bake-pipeline.md, tools/agent_cost.py, tests for them.

## Acceptance

- A full bake with snapshots is byte-identical (`bake/compare.py`) to one without.
- `--from-stage` from each saved stage gives the same output.
- The bisect names the first failing stage; the time saved on a fix loop is written down.
- `agent_cost.py` passes its unit test on a fixture transcript.

## Validation

Python unit tests on the Arch desktop; baseline bakes (`bake/baseline.sh`) there one at a time beside bake-go's;
`tools/remote_gate.sh db/agent-efficiency-cde --auto` before hand-over.

## Decisions and evidence

- Snapshot points: the seven stages of `STAGES`, plus probes inside fine_field (`fine_field.stamped`) and the planes stage
  (`planes.tiles`, `.massifs`, `.word_cliffs`, `.beds`, `.pits`): one line each in `bake/fine_stage.py` and `planes_faces_stage.py`,
  no-ops without `--snapshots`.
- The context is pickled with the solve's closures (`laid()`, `blended()`) rebuilt from their code and cells (no dill on the
  desktop); `prior_of()`'s Pillow pixel access became `snapshots.Pixels` (pickles as the image, reads the same values).
- `bake/compare.py` now drops `*_seconds` keys: `heights.json` `report.mountain.unpit_seconds` / `clearance_seconds` are a
  run's clock and made two equal bakes DIFFER (bake-takeover's note saw the same on main vs main).
- Proof (desktop, frozen inputs e04fe9f8, full tier, 206136f03; `storage/tmp/feat94/proof.txt`): plain 652 s; with snapshots 642 s,
  EQUAL (24 files); `--from-stage` planes 266 s, write 258 s, fine_field 424 s, land 411 s, solve 450 s, fit 513 s, each EQUAL;
  stage_bisect 73 s on 13 snapshots. A run folder is 2.9 GB (fine_field 1.1 GB, write 0.86 GB); 3 runs kept.
- One core: about 560 of the 642 s (story trial passes 159, solve 58, stamping 46, write 24, planes tiles 221, the planes passes
  after them 46); only the surface uses more (3.7 cores of 8 workers). Not parallelised (bytes kept); numbers in
  docs/current/bake-pipeline.md "Stage snapshots: proof and timings".

## Handoff / resume

Updated: 2026-10-23
Commit: see the hand-over message (branch db/agent-efficiency-cde)
Implemented: C (snapshots, --from-stage, probes, stage_bisect.py), D (.claude/agents/bake-worker.md, bake map in bake-pipeline.md,
workflow pointer), E (tools/agent_cost.py, fixture test), compare.py *_seconds.
Validation: unit tests tests.test_bake_snapshots, test_agent_cost, test_bake_compare, test_world_bake on the desktop; the proof above;
`tools/remote_gate.sh db/agent-efficiency-cde --auto` at a65b6e201:
python 69 modules passed, Godot 269 of 270, the one red elevation_frames_smoke is red on main c71cab98d too
(`remote_gate.sh main elevation_frames_smoke`); the gate then skips its trial bake and map tier ("an earlier check failed"), so those
did not run; the bake's bytes are proven unchanged by the snapshot proof instead.
Next action: none (landed: .claude/agents/bake-worker.md, tools/agent_cost.py are on main; checked 2026-10-24).
Blockers / unverified: --from-stage across a code change in an earlier stage is the user's call (the snapshot keeps the old stage's
result; the log warns only on different flags). release.sh does not pass --snapshots (bake-go's file): add the flag by hand.
Proposed TODO / changelog text: in the hand-over message.
