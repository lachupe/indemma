---
id: "G.9"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.9"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4654-4660"
---

# G.9 A sun warning for orcs and trolls

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4654–4660

- **G.9 A sun warning for orcs and trolls** (F H · U M · I M · C S). The profile's race, the room's
  sundeath flag and the clock are all there already. Warn before a sunlit step, and show the ticks
  to night ("we can make it this night in 7 ticks", `woland.quakes.mov`).
  **Built 2026-10-04** (CHANGELOG): a step typed ahead (G.6's walk) into a room MMapper flags SUNDEATH, by day, for
  an orc, uruk, troll or olog (Char.StatusVars' race, else the profile's) says "Step 1, east: Market Square lies in
  the sun; night in 7 ticks." (WorldClock.ticks_to_night(): whole game hours to dusk). Left: the movement keys (only
  typed steps are walked), and the ticks to night shown without a step (a badge), if the user wants one.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
