---
id: "FIX.102"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.102"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1384-1388"
closed: "2026-10-12"
---

# FIX.102 S-18 read the hand's "apart" ids by today's name only

## Current triage

Stored apart IDs corrected; stale requirement to refresh from this old landing superseded by repeated 2026-10-11 found refreshes.

Evidence: ["TODO.md:1384", "git b45a3a64", "git f2ec5da1"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1384–1388

- **FIX.102 S-18 read the hand's "apart" ids by today's name only** *the found worker's note, 2026-10-08; fixed the
  Fixed 2026-10-08 (branch walls); history in docs/history/todo-done-2026-10.md
  tests/big_places_smoke.gd. No finding changes; found.json's header goes stale (the rules' source hash) and wants
  the found refresh at landing. The found tool's note (apart_by_another_name(), on the found branch) can go, or name
  only what stored_apart() does not hold.
