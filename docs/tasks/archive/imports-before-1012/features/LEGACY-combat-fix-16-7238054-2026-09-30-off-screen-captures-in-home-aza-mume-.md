---
id: "LEGACY-combat-fix-16-75126d5-2026-09-30-off-screen-captures-in-home-aza-mume-"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Screen checks"
legacy_id: "LEGACY-combat-fix-16-75126d5-2026-09-30-off-screen-captures-in-home-aza-mume-"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6709-6716"
---

# Combat (FIX.16, 75126d5, 2026-09-30; off-screen captures in `<mume>/handover-files/leftovers-2026-09-30/fix16/`):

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

### Source lines 6709–6716

- **Combat (FIX.16, 75126d5, 2026-09-30; off-screen captures in
  `<mume>/handover-files/leftovers-2026-09-30/fix16/`):**
  - mounted fights: riders fight from the saddle (`saddle_lock.gd`), their hips moving with the horse;
  - the camera's jolt when a bash lands on the player, and on the player's death;
  - the new spells in the combat spell list, call lightning and black breath, as their casts and hits read in a
    real fight;
  - combat, animation, skin-binding and weapons smokes pass headless; not yet seen on screen or live against MUME.
