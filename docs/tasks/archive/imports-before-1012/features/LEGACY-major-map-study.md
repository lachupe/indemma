---
id: "LEGACY-major-map-study"
kind: "feature"
status: "parked"
priority: "P3"
area: "Parked"
legacy_id: "LEGACY-major-map-study"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6918-6928"
---

# Major map study

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6918–6928

- **Major map study** (fluid map, no connection lines) *user asked, 2026-09-30 01:10*: study every
  instance, jump and connection line and every room not where its coordinates put it; miniaturize
  pieces properly, put up/down and shifted rooms back, use Z for big pieces and overlaps as bridges
  do; backup and before/after captures; leave the random links (Old Forest, Blue Mountain mines,
  "west of lord") alone. Not started. **To restart it:** `archive: tasks/map-study/RUNNER.md (git tag docs-archive-2026-10-21)`, the work order v2
  (a resumable runner with `preflight.sh`, `SKILL.md` and `settings-allowlist.json` beside it; its "Starting it"
  lists what the user does once). It supersedes the one-off scheduled-task brief
  `<home>/.claude/scheduled-tasks/major-map-study-2026-09-30/SKILL.md` for how to run; the handover with the baseline, known problems and open questions 1-7 is
  `archive: root-2026-09-30/summary-major-map-study-and-layout.md (git tag docs-archive-2026-10-21)`, the user's answers so far `archive: root-2026-09-30/answers-mapstudy.md (git tag docs-archive-2026-10-21)`.
  Parked by the user, 2026-09-30: it waits until the refactoring after the code review is done;
  then retake the before baseline from main.
