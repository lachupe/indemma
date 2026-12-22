---
id: "FIX.900"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e5e6776ffdf0 2026-12-04"
proven: "fa86f0f1d26a 2026-12-04 test_landing.py,test_publish_pending.py"
closed: "2026-12-04"
---

# FIX.900 — Landing tools round 2: land.sh refuses a fresh world with world-pending 4; facts.py check after the script merge
## Goal and scope

Landing tools, round 2 (follow-ups from Fable's review of the wide-1203 lanes; none blocked landing; leftovers item B16):

1. tools/land.sh refuses to land a fresh world whose world-pending is 4 (the invariant at the lander; Fable: "worth a ticket"), with a test.
2. `tools/facts.py check` right after the script merge in tools/land.sh and tools/land_package.sh (two branches can pass the
   unchecked-row ceiling together).
3. publish_pending.sh: `--no-keep` on the `--from=10` call; say "release.sh exit N" when N is not 1.
4. docs/manual/landing.md "Exit:" line: add 6 (disk floor) and 7 (landed, checkout behind); one line in skill indemma-run-batch:
   a land job ending 7 is landed.
5. Keep the gate's queue place during the compile check (shared with the gate-token ticket FIX.899).
6. A test of land_package's exit 7; FIX.740 for a detached shared checkout.

Sources: <storage>/wide-1203/laneA/FABLE-REVIEW.md:72-79 and <storage>/wide-1203/laneB/FABLE-REVIEW.md:73-77; leftovers item B16.
A grep on main finds none of 1-4 done (only a `world-pending` echo at tools/land_package.sh:101); unsure whether the lane sessions did
some, so check each before building.

Fact and owner: tools/land.sh owns the landing invariants; no facts row unless 2 adds one.

## Acceptance

- Each of 1-4 is present or recorded as already done; tests for 1 and 2 are red without the change.
- Lands alone, not in a fix package (R3).

## Validation

Landing-tool tests (tests/ for land*.sh) and a dry landing; no bake.

## Decisions and evidence

Proposed priority P2; S bundle.

## Handoff / resume

Updated: 2026-12-04 (worker, branch fix/900-landing-tools-2)
Commit: the branch's FIX.900 commit
Implemented: none of 1-5 was on origin/main or any origin branch before this (git grep). 1: land.sh refuses a fresh data/world
whose `store_check.py world-pending` is 4 (exit 5, nothing pushed). 2: `tools/facts.py check` after every merge in land.sh
(rebuild_todo, both merge points; exit 1) and after the branch merges in land_package.sh (fail before found/preflight/bake).
3: publish_pending.sh's verify runs with --no-keep and names `release.sh exit N` when N is not 1. 4: landing.md Exit line has 6
and 7 (and the two new refusals); skill indemma-run-batch says a land job ending 7 is landed.
Not done: 5 (the gate's queue place during the compile check): quick_gate.sh has no gate queue yet; FIX.899 builds the gate-token
FIFO and its acceptance already holds this point, so it stays there (one writer). 6 (a test of land_package's exit 7; FIX.740 for
a detached shared checkout): not in this round's list, left open.
Validation: tests.test_landing (44, new tests red on main's land.sh), tests.test_publish_pending (9), test_agent_skills,
test_facts_merge, test_package_culprit; bash -n; facts.py check. Lands alone (R3).
Next action: land alone. On arch, from a worktree of this branch: `tools/land.sh --session="FIX.900 check" --gate --dry-run` (the world-pending check on a real data/world and its cost; the facts check after the merge).
Blockers / unverified: land_package.sh's facts check has no end-to-end test (the package script is not run by tests); land.sh's is.

Follow-up (fix/900b-landing-tools-followup, from the Fable read of 3f4879e46): the refusal now covers `world-pending` 0 as well as 4
(verified but unrecorded: landing it puts the new world's files on main beside the old pack's record, the FIX.671 state) and names
`tools/publish_pending.sh NAME` or `land_package.sh --resume NAME`, not a bare `release.sh --from=10` verify; the facts check runs
only when the merge result differs from main in `docs/contracts/facts.json` or a `*.py`/`*.gd` under `bake/`, `tools/`, `src/`
(~25 s, it ran in every round and again under the push lock); a refusal under the lock exits 1 with the branch back at the tested
tree (it printed "merge conflicts" and exited 4 after three rounds); tests assert the refusal text, cover world-pending 0 and 3, and
pin the check's scope. Left as nits: the check reads the worktree, not git; land_package's facts-check.log is overwritten on a
resume. Aside for whoever owns it: the shared checkout reports `world-pending` 3 ("not one world") while `bake/stale.py` says fresh.

## Proof (2026-12-04, verify backlog)

The tests the Validation line runs by module name: tests/test_landing.py and tests/test_publish_pending.py.
