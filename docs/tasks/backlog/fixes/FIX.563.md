---
id: "FIX.563"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.563 — found refresh on the ThinkPad: written_layers reads a gzipped layer as text; refusal over the last found.json commits
## Goal and scope

The laptop's pack-1119 bake (2026-11-19 19:12, FROM-LAPTOP) failed at its first step, the found refresh:
- REFUSED: "the layers as of 7c86afd0c3 (statements 62a7dacd1ffd) are not those found.json was made from (49a53fd65e12)", over the
  last 4 found.json commits;
- found_tool.gd `written_layers` (line 255) parses a gzipped layer as text ("Invalid UTF-8 leading byte (8b)").
So a machine that is not found.json's writer cannot bake from a fresh checkout. Owned paths: the found tool (found_tool.gd), its
statement/hash check.

## Acceptance

- `written_layers` reads gzipped layers (the .json.gz overlays) the way the bake does.
- The laptop can run the found refresh / bake on a checkout of main without a refusal, or the refusal names the one layer that differs.

## Validation

A found refresh on a fresh worktree of main (arch and the ThinkPad); quick_gate.

## Decisions and evidence

- 2026-11-19: filed by the coordinator from the laptop's channel post; the pack went to arch without a bake (arch bakes it).

## Handoff / resume

Updated: 2026-11-19
Next action: reproduce on a fresh worktree; fix the gz read first, then see whether the refusal remains.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> tooling only, but the record does not show acceptance: the commit 020ca6ca0 makes found_tool skip .gz layers (point 1), yet the handoff is still the 2026-11-19 'reproduce' note and nothing shows a found refresh on a fresh worktree of main on arch and the ThinkPad without the found.json refusal (point 2).

Look at: run a found refresh on a fresh worktree of main (arch + ThinkPad) and record the result in the handoff

Pictures:

Pipeline 2026-12-01 (ticket cleanup): branch tools/batch-c gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: commit 020ca6ca0 skips .gz layers (point 1); fresh-worktree refresh on arch+laptop not shown
