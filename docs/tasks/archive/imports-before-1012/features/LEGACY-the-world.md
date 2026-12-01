---
id: "LEGACY-the-world"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Screen checks"
legacy_id: "LEGACY-the-world"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6666-6681"
---

# The world:

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Closing evidence

Superseded 2026-10-29 by 9.6 ("Screen checks of the 2026-09-30/10-01 landings"), which now holds this list word for word. Triage 2026-10-29 (critic-tickets D2-10, QH-5).

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6666–6681

- **The world:**
  - the palette and the horizon (Fornost, Ered Luin, mist);
  - ceilings, lids and the rock backdrop;
  - doors and their leaves, including first person through a doorway;
  - ways up and down and the stairwells; the shared stairwells' "beside" and "turned" layouts and their rail (the
    walker may clip the first steps at a "turned" well);
  - variance and the road grain's shimmer while walking;
  - raised rooms and their rock faces;
  - local-space models, icons and miniatures.
  - the night of 2026-09-30 ("Bridge height and corner element"), each by the room the user named: the
    Hastily Built Bridge deck at its banks (7619), the Angmar barrow mound (7589), no stair head at 7642,
    the Small Hut's walls and rock plinth (7730), the Barracks' ways up and down (7872) and 8238, the Hidden
    Valley under Sharp Bend (8348 under 8299).
  - the 18 spaces entered by a way up or down whose display or scale changed when `seat_vertical()` was wired
    (TODO 0.3, 2026-09-30): the list with off-screen captures before and after is
    `archive: misc/vertical-seat-review-18.md (git tag docs-archive-2026-10-21)`.
