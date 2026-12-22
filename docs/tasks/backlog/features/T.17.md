---
id: "T.17"
kind: "feature"
status: "superseded"
priority: "P1"
area: "tests/tooling"
legacy_id: "T.17"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5849-5854"
closed: "2026-10-29"
---

# T.17 What is left of the dev-speed report

## Current triage

Gate/cache/verifier and map budgets built; slow map samples/counts and workstation coordination still need scoped updates. Do not repeatedly reread whole report.

Evidence: ["TODO.md:5849 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5849–5854

- **T.17 What is left of the dev-speed report** (/home/db/mume/storage/perf/dev-speed/REPORT.md, section 3;
  measures 1 and 2 built 2026-10-07). `.git/test-runs.log` and `.git/godot-slots/runs.log` now record the waits, the
  worktree and the commit, which measures 3 to 5 need for their numbers.
  - **T.17a, T.17c: built 2026-10-07** (73598ce7, the finer key 9c97c892, verified under Godot e5fe0f76; CHANGELOG):
    the result cache, the quick gate and the verifier; CLAUDE.md has the rule. Left of the cache: the fine key needs
    recorded lists, and none is recorded on the desktop (T.18).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18)
