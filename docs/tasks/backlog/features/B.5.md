---
id: "B.5"
kind: "feature"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "B.5"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5263-5280"
closed: "2026-10-29"
---

# B.5 The Redhorn Pass, after the block

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Closing evidence

Superseded 2026-10-29 by MAPEDIT.8: its "re-bake" step happened long ago (the mountain block shipped in the release bakes since 2026-10-21); what is left of the Redhorn road is MAPEDIT.8's and MAPEDIT.9's look. Triage 2026-10-29 (critic-tickets D1-23).

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5263–5280

- **B.5 The Redhorn Pass, after the block**: shipped another way on 2026-10-04 (3475e728, f1494b3a); the round-2
  branch worktree-agent-a6b9c747390b1ba72 is retired (tag archive/worktree-agent-a6b9c747390b1ba72: its direction-hint
  rules in tools/relief_read.py and the draft area dimrill-south are only there). Plan doc 2.12; no Pandora
  placement (flat on both maps, the user).
  State 2026-10-04 (branch redhorn-b5, MAPEDIT.8): the cause is the land, not a regression: a floor is the baked land
  at its cell, and the draft area `redhorn` was never baked, so the road stands on ME-DEM's trough between Caradhras
  and Celebdil (15164 103.5 falling to 80.1 at 15255, the crest 15266 at 88.3, a low point), unchanged since the
  first bakes of 2026-09-26; only 02f184b4 (2026-10-01, the rivers' re-bake) sank the east descent 5 to 8 more, and
  071d0ecc / 15482a06 (2026-10-02) raised the land north and south of it 7 and 15. The words are in as data, inert
  until the area is baked: 54 hand `order` facts and a peak in data/world/terrain_facts_hand.json. A scratch bake with
  `--areas=<the applied ones>,redhorn` stands the road 82.6 at 15164, 123.4 at the plateau 15255, 100.4 at 15260, the
  crest 126.4 the highest, down to the Mirrormere, every step walkable, cliffs between the serpentine's lanes
  (tests/redhorn_pass_smoke.gd passes on it, skips on main's land; tools/redhorn_probe.gd measures). **Needs a re-bake
  (Map soil):** `"draft": true` out of `redhorn` (pandora_areas.json and pandora_match.json), then the bake; a default
  bake of today's main already differs from the shipped height.bin in 6,337 texels (found.json's drift), so bake that
  first, alone. Open: the land beside the road follows the rooms (area_land()'s membrane), so where the words say the
  ground falls away to bare land (south of 15164, 116221, 15260) it does not; a hand "drop" side for area_land(),
  like the scarps, would.
