---
name: indemma-gate-and-hand-over
disable-model-invocation: true
description: >-
  Finish a Indemma branch as a worker: worktree ready, pick tests, run the one gate, prove nothing moved, commit, push
  and hand the branch to the coordinator. Use before any "PLEASE LAND", when asked to gate, test or hand over a
  branch, on quick_gate exit 75 or 5, "which tests cover this file", or handover_check failures.
---

# Gate and hand over

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Commands: docs/manual/tests-and-gates.md and docs/manual/landing.md ("Worktree routine", "Hand-over"); policy: AGENTS.md "Verify" and "Integrate".

For skill changes, check both `.claude/skills/<name>` and `.agents/skills/indemma-index` with `tools/agent_types.py --check`.

Check the diff against the original request, current ADRs and recorded acceptance checks before handover.
Report any unmet clause explicitly. Never name an incomplete ticket in a Fixes trailer.

Get **one** independent review before `PLEASE LAND` (skill indemma-review: a clean context, never the builder, never Codex). It
names the check that proves the fix. Record it for each ticket in the `Fixes:` trailer (ADR 0521):
`python3 tools/ticket_review.py record ID --reviewer=WHO --sha=JUDGED --verdict=land --check=test_x.py --source="its file or message"`,
for a PERF ticket, or a BAKE ticket about speed, `--measured="before, after"`. With it the ticket closes at landing. Without it the ticket stays open and says
what is missing. A ticket whose request stores a camera waits at `shots` for its pictures.
The judged commit must hold all the work: after it only merges of main and `.md` commits. A code change needs a new look and a new `record`.
Never amend or rebase the judged commit. Pickup drops an older review, so record it after the last pickup. Checkouts without
ADR 0521's tools delete it at hand-over: there hand over first, then record from a checkout of current main.

1. Worktree: `git worktree add ... -b BRANCH origin/main`, `tools/worktree_setup.sh` (`--check`: exit 0 ready, needed before Godot), `tools/store.sh pull` after a merge moved `data/store.json`, `./run.sh --headless --import` after a merge brought assets. At pickup, register the session (`tools/status.py hello`) and use `indemma-task-records` to pick up the ticket (`python3 tools/task_index.py pickup ID --branch=BRANCH`, which sets `in-progress`, records session name, worktree basename and branch, and assigns `owner`). Never stash, reset, `git add -A` or touch another session's worktree.
2. Tests for a file: `tools/pick_tests.py --covers=FILE` (take two or three from the top); `--explain` shows Godot suggestions. Gate selection uses fixed lists (`tests/quick_tests.txt` for quick feedback, `tests/land_tests.txt` for `--landing` hand-over) via `tools/gate_lists.py`. Check what a diff selects with `tools/gate_lists.py --mode=quick|land --kind=python|godot --files=PATH`. A worker pass qualifies for handover only (ADR 0378).
3. **Tickets you worked on** live on the branch `ledger` (ADR 0400). After every merge of origin/main run
   `python3 tools/records.py ensure` (links `docs/tasks`, `docs/adr`, `docs/plan`, `docs/decisions`, `TODO.md` to `.records`).
   A branch from before the move conflicts on those paths: take main's deletion (`git rm` them), write your record edits
   into the `.records` copy and publish them with `records.py commit`; never carry a record on the branch. Before every
   hand-over, `python3 tools/records.py status` shows nothing unpublished and `tools/status.py brief ID` shows each
   ticket's stage, branch and handover as you left them. `tools/status.py landings` says when
   to hand over and what to send. It never decides which checks a branch needs: steps 4 to 8 do. A session off the board hands over and answers by
   Claude Code message to the coordinator instead.
   **Records are no branch** (tickets, ADRs, docs/plan, docs/decisions; ADR 0400): tools publish them on the records branch at once, hand edits with `python3 tools/records.py commit -m MSG PATH...`; a branch carrying one is refused. **Text only** (the diff is only `*.md` under other docs, symlinks such as `.agents/skills` links; ADR 0057): no gate and no `handover_check.sh` (it always wants a gate record for HEAD). Set the ticket's stage, commit, push, check origin's SHA, and hand over "PLEASE LAND BRANCH @ SHA (text only: land.sh --no-tests)". A `tools/`, `tests/`, `data/` or code file is not text: steps 4-9.
4. Before the final commit: hand the ticket over via `indemma-task-records` (`python3 tools/task_index.py handover ID --branch=BRANCH`: sets `handed-over` and publishes session name, worktree, branch and `owner` on the records branch at once), release your claims (`tools/claim.sh --release`), and commit everything (named files; as lachupe@gmail.com; reason, result and unverified parts in the body; a `Changelog:` trailer directly above Co-Authored-By, and a `Fixes: ID[, ID]` trailer beside it naming each ticket the branch really fixed (the only thing that marks a ticket landed, FIX.791; never a ticket left undone); a branch working a root ticket whose record other tickets say they are "Covered by" names it with a `Root: FIX.NNN` trailer (a record at stage `handed-over` whose `branch:` names the branch and no `Fixes:` or `Root:` trailer naming it is refused by the hand-over check and the landing, FIX.1189): the package then prints the rooms of every tied ticket and stages those it changed (the tied feed; never name them in `Fixes:` by hand); never edit CHANGELOG.md, never "Changelog: none" literally). No machine path in what you add: `git diff origin/main...HEAD | grep '^+' | grep -E '/(home|tmp)/'` is empty (AGENTS.md principle 7). Nothing may change after the gate: the gate record is for that exact HEAD.
5. `tools/quick_gate.sh --landing [--add-test=NAME]` once on the tip you hand over (the fixed `tests/land_tests.txt` list plus `tests/quick_tests.txt`, edited tests, and integration/architecture/map checks; ~1-3 minutes), no `--auto`, no trial bake. The plain one-minute gate (`tests/quick_tests.txt`) is for feedback while working. Positional names alone run a partial gate. Exit 0 pass, 1 fail (fix, commit, gate again), 5 refusal or the worktree is not ready (`NOT READY`: run `tools/worktree_setup.sh`), 75 no slot: neither pass nor failure, run again.
6. Data or layer changes: the proofs (`space_dump.gd`, `room_fingerprint.gd` with `--against`) from a base taken before the change.
7. `tools/handover_check.sh --what="ID what" --left="what is unverified"` (tools/handover_check.py: clean tree, lands on main, store, import, a passed gate record for this HEAD, no claim, and ADR 0212's two refusals: one side of a registered mirror changed alone without a `Mirror-checked: <fact>: <why>` line, a `known` copy patched instead of deleted without `Duplicate-touched: <fact>: <reason>`): it prints the hand-over line (branch, SHA, gate, reds shared with main, NEEDS BAKE, CONTAINS).
8. `git push -u origin BRANCH`, then check origin's SHA equals the one you hand over.
9. Send `tools/status.py say --request --to=coordinator "PLEASE LAND BRANCH @ SHA …"` (the board reads branch and SHA; a newer SHA in a later message replaces it, `WITHDRAW BRANCH @ SHA` takes it back) with the gate line and an **Owner:** block (ADR 0212): the fact the branch fixes or adds (its id in docs/contracts/facts.json), its one owner (file:function), every other place that computes or draws it (the bake, the game's GDScript, tools/, Python mirrors; `tools/facts.py who`), and what happened to each (deleted, or made to call the owner). A new fact, bake stage or mirror adds its registry row in the branch and gets one architecture review before it lands. A branch that patches one writer and leaves another standing does not land. Keep the worktree until it replies LANDED, then remove it in the same turn, from another checkout (`git fetch origin main && python3 -B tools/worktree_sweep.py --idle-hours=0 --only=PATH --apply`; started inside it, leave it clean for the next landing's sweep), and its `storage/tmp` scratch (skill indemma-cleanup step 3); push any other work first, no session ends with commits only on this machine. Never push main, never run land.sh, land_package.sh or release.sh yourself.
