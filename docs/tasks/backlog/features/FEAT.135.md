---
id: "FEAT.135"
kind: "feature"
status: "open"
priority: "P2"
area: "review/agentic"
legacy_id: "FEAT.135"
owner: "unassigned"
---

# FEAT.135 — Review 2026-10-28, agentic development: 15 ticket drafts to split and run (AGT.1-15)
## Goal and scope

The review day of 2026-10-28 (the user: "I want to run full code, architecture, rendering, tests, agentic coding
review"; "make sure you have all your findings either in one ticket for later separation and execution or already
split tickets"). This ticket holds every agentic finding of that review for later separation: 15 drafts, each
a full ticket body (source to remove, places, fix as one API or one path, contract test, effort, the ticket it
extends) in `indemma-knowledge/proposals/review-2026-10-28/agentic/tickets.md`, ranked and argued in `report.md` beside
it (indemma-knowledge commit 7fb3d35). Every draft was found by a slice reviewer and checked by a separate refuter on
main 1eba25d69; the report's section "What the refuters corrected" says where a draft was narrowed.

The drafts, in the report's order (draft names, not ids: a draft becomes a FIX or FEAT with a new id when split):

- AGT.1 — The backlog as records only: no committed derivatives but TODO.md, ids reserved through origin, `check` that refuses clashes, and `find`
- AGT.2 — One `tools/sync_checkout.sh`, a landing that reads its gate record, two landing modes, `CHANGELOG` written by `land.sh`, a lock on the store checkout
- AGT.3 — The rules in the repo, once: `AGENTS.md` as a short index with a Principles section, one home per rule, machine and role facts in `machine.conf`, a citation contract test
- AGT.6 — Claims keyed by worktree, pruned by branch life, one helper for `claim.sh`, `handover_check` and `land.sh`
- AGT.4 — A reference doc cannot name a file that is gone: the path-existence audit, `/home/` refused with a ratchet, the layer list generated, owners named by constant, one decision store, status front matter
- AGT.5 — Workspaces and hand-overs: a record names every workspace, status only in the record, `.ignore` generated, one HANDOVER per track, the coordinator's at a fixed path, evidence in git or the store
- AGT.7 — The gate tooling's edges: one sourced `tools/lib/machine.sh`, JSON between the scripts, one `machine.conf` parser and default, no slot bypass, the allowlist generated
- AGT.8 — What slows a reader: a file-size ratchet, a ticket id in every probe's header, the tier declared in the test
- AGT.9 — The map tier shares one Godot and one map load
- AGT.10 — The code-finding cost: the size ratchet ordered by measured read cost, a generated code map, `agent_cost.py --reads`
- AGT.11 — One hand-over path, stated where it is read: `--auto` then `handover_check` in `AGENTS.md`; skill, agent, brief and allowlist derived, never restated
- AGT.12 — The MMapper half of a landing: a named target branch, a `MMapper:` record field, `land.sh` refuses an unreachable MMapper SHA and fetches after landing
- AGT.13 — One machine doctor: `machine.sh --doctor` from one key table and one `machine.conf` reader; `KEEP_FOLDERS`, remote settings and workspace templates checked; `setup.md` as the doctor's order
- AGT.14 — MMapper as a place agents work: the fork rules in `MMapper/AGENTS.md`, one build tree driven by `tools/mmapper_build.sh`, a worktree per branch, `store_paths.py mmapper`, repo-aware claims, the stale fragment deleted
- AGT.15 — One protocol contract: a package table, fixtures written by MMapper's `TestFrontend`, a lint over `protocol.gd` and the pinned MMapper, the spec split into contract and history, one capability rule

## Acceptance

- Each draft is split into its own FIX/FEAT (keeping the draft name in the title), merged into an existing ticket it
  extends, or closed here with a reason.
- This ticket is done when no draft is left unsplit.

## Validation

None of its own: each split ticket carries its own.

## Decisions and evidence

- First to split: AGT.1 (the backlog's committed indexes and local max+1 ids: FEAT.128 was renumbered FEAT.129 today for this), AGT.2, AGT.3, AGT.6.
- Map of the code all reviews read first: `indemma-knowledge/proposals/review-2026-10-28/map/MAP.md`. Its D2 ("ten-plus
  ground-height functions") overstates: checked 2026-10-28, `GroundHeight` is the one API (212 calls in 70 files);
  what is left is ARCH.13.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: dirty (this file)
Implemented: nothing; umbrella only
Validation: none
Next action: split the first items named above
Blockers / unverified: none
Proposed TODO / changelog text: none

Cleanup 2026-12-01: left open. Its drafts were never filed as separate records (the draft names TEST.n, AGT.n and PERF.n are not record IDs; the PERF.n records in docs/tasks/backlog/perf are other tickets that reuse those numbers, PERF.1 being the load test tour), so there is no list to supersede it by. Split the drafts into FIX/FEAT records, or close this record by a decision.

## Triage against main, 2027-01-02

Each draft checked against main c625f2ff3c by a reader (searches and file headers, confidence marked per row): 11 done, 1 stale, 3 still true (AGT.6, 13, 14). Table with evidence and the list of what is still worth filing: <storage>/topics/reviews-0102/old-drafts-triage.md. No ticket filed from it yet; the unsure ones are settled before this umbrella closes.
