---
id: "LEGACY-the-architecture-and-the-machines"
kind: "feature"
status: "done"
priority: "P2"
area: "Decisions waiting for the user"
legacy_id: "LEGACY-the-architecture-and-the-machines"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6816-6822"
---

# The architecture and the machines:

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6816–6822

- **The architecture and the machines:**
  - D6, `adopt_overlay` onto the pipeline or left as it is [R.1];
  - the Loading phase about 0.7 s longer since level 0's steps 6 and 7 (the ground stage and the level-0 table on
    the loader thread), the price of the shorter first frames [`docs/handover.md`] (check: whether it is still a
    choice after architecture 1.11 took 0.5 s of the load back);
  - iGPU round 3 on the laptop, and the Radeon run on the Arch box [P.8, P.10];
  - moving `docs/geometry-review.md` to `docs/history/` [1.19].

## Wrap-up 2026-10-25

The user, 2026-10-25: "Are all topics from the cleanup closed? Wrap up, i guess and close". Every item of this bundle was checked against the records and the code on main; each is mapped below to a standalone record (its status in brackets), to work already done, or to an obsolete line. The bundle is closed; the work lives on in the records.

| Item | Result |
| --- | --- |
| D6, `adopt_overlay` onto the pipeline or left as it is [R.1] | record R.1 (open) (its line "D6 user: adopt_overlay onto the pipeline, or left as it is"); note: OverlayDocument.adopt_overlay() exists and is used by the editor today |
| The Loading phase about 0.7 s longer since level 0's steps 6 and 7 (is it still a choice after architecture 1.11?) | record P.10 (needs-review) (measurements); no separate record, nobody has re-measured since 1.11 |
| iGPU round 3 on the laptop, and the Radeon run on the Arch box [P.8, P.10] | record P.8 (needs-review), P.10 (needs-review) |
| Moving `docs/geometry-review.md` to `docs/history/` [1.19] | obsolete: docs/geometry-review.md no longer exists under docs/ (find finds no copy), so there is nothing to move; 1.19 (open) still lists it and can drop the line |
