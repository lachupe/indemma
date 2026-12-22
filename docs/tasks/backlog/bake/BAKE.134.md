---
id: "BAKE.134"
kind: "bake"
status: "open"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.616"]
owner: "unassigned"
---

# BAKE.134 — One folder-or-store source: retire _FolderSource and the surface= branches in WorldFolder and Land
## Goal and scope

Bake reshaping, 2026-12-14: "duplicate folder-or-store adapters: world_surface _FolderSource/_StoreSource, WorldFolder(surface=), Land._surface".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- One source type (the store surface); a folder is turned into a surface at the edge, once.
- `_FolderSource`, `_as_source` and the `_surface` / `surface=` branches in `Land` and `WorldFolder` are deleted; a test forbids a second adapter.

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

## Decisions and evidence

- bake/layout_py/world_surface.py:106 `_FolderSource` and :137 `_StoreSource` share one interface (`path_of`, `exists`, `read_bytes`, `pack_exists`, `pack_of`, `pack_cached`, `rows_doc`); `_as_source` :167 picks one; built at :402, :407.
- bake/layout/land_layout.py:35-36 `Land._surface` is set when the folder is a `StoreSurface`; `Land._json` (:62), `Land.world` (:76) and :119 branch on it; :77 `WorldFolder("", surface=self._surface)`.
- bake/shared/world_io.py:226 `WorldFolder.__init__(folder, held, out, given, surface)`.
- Other `surface=` users: bake/tools/room_facts_fixture.py:332-416 `land_of(..., surface=)`, tests/test_land_surface_pieces.py:96, tests/test_room_facts_fixture.py:55.

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more
