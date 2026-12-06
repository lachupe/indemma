---
id: "PERF.56"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.56 — The static resource caches left outside ResourceMemo: the resource_static allowance to 0
## Goal and scope

tests/architecture_smoke.gd counts `resource_static`: a static var typed as a mesh, material, texture, shader or a
Dictionary of them, outside src/runtime/core/resource_memo.gd. Each one lives for the process and is let go by nothing:
MaterialLibrary.clear() (the game's end, the room census every 250 rooms, a test's reset) runs ResourceMemo.clear_all() and
misses them. The kit caches (NatureKit, CaveKit, TownKit, ContainerView, WeaponProps), the fire's, the billboards',
the ways' cloths and slabs, the smial hills, TerrainDressing's shared meshes and webs, RoomExits' guides, SkyDome's noise.
Untyped ones (a `Dictionary` of meshes, InstanceSurround._made) are not counted by the pattern and go with them.

Fact and owner: none (a resource's lifetime, not a fact the player sees).

## Acceptance

- Every such cache is a ResourceMemo (named, a `most` where its keys follow rooms) or held by the node that draws it.
- The resource_static allowance in tests/architecture_allowlist.json is 0 and the kind's allowance is removed from
  the counts, so a new one fails the smoke.

## Validation

architecture_smoke; the PERF.18 census window flat; quick gate.

## Decisions and evidence

PERF.18 (2026-12-06) moved the caches that grew with the rooms built (Palette's four, RoomWaysBuilder, RoomCeiling,
RockMass, TerrainDressing's toned and canopy copies) and deleted MapRoomView._shaded and RoomHedges._hedge_shaded;
the rest fill to a bounded set (one entry a model or kind) and were left with their allowance.

## Handoff / resume

Updated: 2026-12-06
Commit: none (filed from PERF.18, branch perf/18-warm-gaps)
Implemented: nothing
Validation: none
Next action: move the kit caches first (NatureKit._cache is read from BarrierPreload off the main thread: give it a thread contract first)
Blockers / unverified: none
