---
id: "LEGACY-the-screen"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Screen checks"
legacy_id: "LEGACY-the-screen"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6692-6698"
---

# The screen:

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

### Source lines 6692–6698

- **The screen:**
  - the minimap's wall, door and one-way strokes at the 140 px minimum, over the world;
  - the room id label, the HUD layout, the player's frame and the spirit look;
  - the hook UI, sign emblems and banners;
  - the profile screen's "Kept as X." hint;
  - the camera's easing, bodies arriving over several frames, and the tooltip hiding while the
    camera moves.
