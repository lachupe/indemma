---
status: current
checked: 2026-12-21
---
# Commands manual

Start with the command for your role. Check the script and flag any mismatch with a decision or procedure.

Each section: what for, the command, an example with real arguments, what you see, common traps. Run everything from
the worktree root. Machine limits come from `tools/machine.sh --show`, never from numbers typed here.

| I want to ... | Page |
|---|---|
| study a settlement and verify its defining relationships in game | [looksmaxing.md](looksmaxing.md) |
| move, size or house rooms by hand; write a spec; batch several edits | [map-edits.md](map-edits.md) |
| know what a map-edit script command does | [map-edits.md](map-edits.md#map-edit-script-commands) |
| undo a map edit, see who made it, take a look at a place | [map-edits.md](map-edits.md#undo-and-provenance) |
| move rooms by hand in 3D, keep drafts, export a layout change for the bake | [map-edits.md](map-edits.md#the-layout-editor-feat562) |
| file a player's `#createticket` as a MAPEDIT ticket | [map-edits.md](map-edits.md#findspy) |
| see where everything stands, what waits on the user and what got lost | [status-board.md](status-board.md) |
| test agent decisions against disposable scenarios | [agent-evals.md](agent-evals.md) |
| run a turnkey ChatGPT Instant review (`tools/chatgpt_review.py`) with `--prompt-only` for the prompt, `--no-wait` for run details and the prompt, or `--resume=<run_id>` to continue. Use `tools/ext_review.py` for manual packing and ingestion | [external-review.md](external-review.md) |
| gate my branch before handing over; know what exit 75 means | [tests-and-gates.md](tests-and-gates.md) |
| pick the tests for a file; run a tier; gate on the test machine from the edit machine (remote gate) | [tests-and-gates.md](tests-and-gates.md) |
| prove a change moved nothing (space dump, room fingerprint) | [tests-and-gates.md](tests-and-gates.md#the-proofs) |
| run a coordinator or bake-maintenance session: who does what, what to decide alone, traps | [coordination.md](coordination.md) |
| make a worktree ready; land; write the hand-over line | [landing.md](landing.md) |
| create or rebuild a task record; roll the CHANGELOG | [landing.md](landing.md#task-records) |
| refresh found.json; trial or real release bake; compare two bakes | [found-and-bake.md](found-and-bake.md) |
| understand the release bake: every step, its inputs and outputs, resume, why it is complicated | [bake-steps.md](../current/bake-steps.md) |
| take in a new map: every map-bound file and the command that remakes it | [new-map-intake.md](new-map-intake.md) |
| pull, check or push the store; what belongs in `keep/` | [store-and-machine.md](store-and-machine.md) |
| a library or release checkout; put a model into the release, reserve or retire it (`assets.py`) | [store-and-machine.md](store-and-machine.md#the-library-and-the-release-set-assetspy) |
| machine settings, Godot slots, `run.sh` flags, frame probes | [store-and-machine.md](store-and-machine.md) |
| a short fps/GPU measurement (`perf_quick.sh`), a Tracy capture, gdlint in the gate | [profiling.md](profiling.md) |
| ship to players: base release, update, bug fix, rollback, major release; where the launcher fetches | [releasing.md](releasing.md) |
| test a whole session, without the player or online with them; take UI pictures of it | [live-play.md](live-play.md) |
| run or rerun the land readings | [readings-land.md](readings-land.md) |
| curate a zone's rooms: hand props, looks, kinds, murals, floors (recipes and lessons) | [curate-rooms.md](curate-rooms.md) |

Policy is AGENTS.md; procedures (the batch routine, hand-over) are the skills; who runs what on which model is
[../agent-workflow.md](../agent-workflow.md). The manual only shows the commands.
