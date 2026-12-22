---
status: current
checked: 2026-10-30
---
# Contract navigation

Read the relevant row for a task, not every historical design. These are existing
contracts, implementation owners and useful checks; this migration adds no new
runtime protocol/schema. [Current decisions](../decisions/current-project-decisions.md)
explain accepted intent. [TODO](../../TODO.md) holds pending work.

| Boundary | Authoritative implementation / format | Design and relevant checks |
|---|---|---|
| Integer map → float room rectangles/local frames | [MapCatalogue](../../src/shared/map/map_catalogue.gd), [MapLayout](../../src/shared/map/map_layout.gd), [RectIndex](../../src/shared/map/rect_index.gd), [Grid](../../src/shared/core/grid.gd) | [Map layout: rooms as rectangles](../current/map-layout.md#rooms-as-rectangles), [frames and local spaces](../current/map-layout.md#frames-and-local-spaces); `rectangles_smoke`, `local_spaces_smoke`, `segments_smoke` |
| Geometry commands → diff, preview, apply, undo | [GeometryOps](../../tools/edit/geometry_ops.gd), [geo tool](../../tools/geo_tool.gd) | [Editor: the commands](../current/editor-and-map-edits.md#the-commands); `geometry_ops_smoke`, `geo_tool_smoke`, `hand_edits_hold_smoke` |
| Overlay values, keys, layering and edited-file save | [OverlaySchema](../../src/shared/map/overlay_schema.gd), [OverlayKeys](../../src/shared/map/overlay_keys.gd), [OverlayIO](../../src/shared/map/overlay_io.gd), [MapOverlay.DEFAULTS](../../src/shared/map/map_overlay.gd), [OverlayDocument](../../src/runtime/app/overlay_document.gd) | [Map layout: the overlay](../current/map-layout.md#the-overlay); `overlay_keys_smoke`, `overlay_source_smoke`, `editor_smoke` (disk-save guard), `adopt_overlay_smoke` |
| Bake steps, kept results, bake code | [The rules of the bake](bake-rules.md), [the steps' declarations](../../bake/recipe.py), [the runner](../../bake/step_folders.py); `python3 -m bake.tools.step_contract TAG` prints one step's contract | [The release bake, step by step](../current/bake-steps.md); each rule names its test |
| Derived rules → found layer → bake input | [FoundLayer](../../tools/found_gd/layout/found_layer.gd), [found tool](../../tools/found_gd/steps/found_tool.gd), [refresh](../../tools/found_refresh.sh), [world bake](../../tools/world_bake.py) | [Map knowledge: the found layer](../current/map-knowledge.md#the-found-layer); `found_stale_smoke`, `found_equivalence_smoke`, `found_ids_smoke`; producer-specific Python bake checks |
| Load/reload order and worker → main-thread adoption | [LayoutPipeline](../../tools/found_gd/layout/layout_pipeline.gd), [OverlayDocument](../../src/runtime/app/overlay_document.gd) | [Architecture](../current/architecture.md); `layout_pipeline_smoke`, `layout_order_smoke`, `adopt_overlay_smoke` |
| Drawn ground/water → figures, props, walks and picks | [GroundField](../../src/runtime/rooms/ground_field.gd), [TerrainFacts](../../tools/found_gd/ground/terrain_facts.gd), [LayoutLand](../../tools/found_gd/ground/layout_land.gd), [SettledLand](../../src/runtime/world/settled_land.gd) | [Ground and ways: one ground](../current/ground-and-ways.md#one-ground); `ground_audit_smoke`, `figures_ground_smoke`, `miniature_ground_smoke` |
| Exit direction → vertical geometry/flight/arrow | [RoomWays](../../tools/found_gd/ways/room_ways.gd), [RoomWaysBuilder](../../src/runtime/rooms/room_ways_builder.gd), [MapElevation](../../tools/found_gd/ground/map_elevation.gd) | [Ground and ways: ways up and down](../current/ground-and-ways.md#ways-up-and-down); `exit_directions_smoke`, `vertical_ways_smoke`, `facing_ways_smoke`, `way_placement_smoke` |
| Structural sky versus visual sky | [SkyRule](../../tools/found_gd/rooms/sky_rule.gd), [OverlaySchema](../../src/shared/map/overlay_schema.gd) | [Map knowledge: room readings](../current/map-knowledge.md#room-readings); [what is over a room](../current/water-sky-weather.md#what-is-over-a-room); `look_sky_smoke`, `room_sky_smoke` |
| Discovery state → all visible content | [DiscoveryPolicy](../../src/runtime/profile/discovery_policy.gd), [ProfileKnowledge](../../src/runtime/profile/profile_knowledge.gd), [GroundDiscovery](../../src/runtime/world/ground_discovery.gd), [WorldTerrain](../../src/runtime/world/world_terrain.gd) | [Visual checks](../current/testing-and-tools.md#visual-checks); `discovery_smoke`, `miniature_ground_smoke`, `instance_cache_smoke` |
| MMapper → client packages/capabilities and replay | [Tracked protocol spec](../specs/mmapper_frontend_protocol_spec.md), [Protocol](../../src/runtime/session/protocol.gd), [MumeLink](../../src/runtime/session/mume_link.gd); sibling MMapper `src/frontend/FrontendMessages.*`, `FrontendReplayCache.*`, `FrontendSubscriptions.*` | `session_smoke`, `xml_stream_smoke` and package-consumer checks; sibling `TestFrontend` and parser tests |
| Layers, folder split and shared infrastructure | [Layer map](../../tests/architecture_layers.txt), [allowlist](../../tests/architecture_allowlist.json), [ratchet](../../tests/architecture_smoke.gd), [folder split](../../tests/test_folder_split.py) (`bake/`, `src/shared/`, `src/runtime/`), [path mover](../../tools/move_paths.py), [Contexts](../../src/runtime/features/contexts.gd) | [Architecture: layers](../current/architecture.md#layers); `architecture_smoke`, `test_folder_split`, `test_godot_reach_ratchet` |
| Renderer/material/asset interpretation | [Renderer decisions](../renderer-choice.md), [MaterialLibrary](../../src/runtime/render/material_library.gd), [colour-space helpers](../../src/shared/world/shaders/colour_space.gdshaderinc), [asset provenance](../../data/asset-provenance.json) | [Setup](../setup.md), [visual checks](../current/testing-and-tools.md#visual-checks); `lighting_smoke`, `shader_warmup_smoke`, affected asset checks |

**Facts and their owners** (FIX.800, ADR 0212): every fact the player sees has one owner, listed in
[facts.json](facts.json) and shown in [where things are decided](../architecture/where-things-are-decided.md);
`tools/facts.py who FILE|WORD` answers who owns a thing, `tests/test_fact_owners.py` holds the tree to it.

Named checks describe the existing verification surface, not a command to run them
all. Follow [agent workflow](../agent-workflow.md) and the assigned quick gate;
broad map/performance tiers belong to the verifier. A golden records an accepted
baseline/exemption, not proof that every listed defect is acceptable forever.

## Details that must survive a refactor

- **Mapedit intake:** `#createticket` snapshots the viewed/current entered room,
  then saves JSON asynchronously; a submission notice is not a save verdict.
  The importer preserves context and skips recorded request identities, leaving raw
  evidence intact. See [request schema and workflow](../mapedit-requests.md),
  `mapedit_request_smoke` and `tests/test_mapedit_inbox.py`.

- **Schema 3:** position is rectangle centre in authored frame; preserve schema-2
  conversion and its `grow` compatibility marker. Overlay loaders validate typed
  values. A successful JSON parse alone does not validate an overlay's semantics.
- **Layer order:** inspect `MapOverlay.DEFAULTS` for the complete shipped list.
  `OverlayIO.stack()` appends the edited file; `load_files()` merges authored
  entries field by field and keeps `found` apart. Saving writes the edited delta,
  not a frozen copy of all shipped data.
- **Identity:** `mume:`, `map:`, `fp:` and retained `local:` keys have different
  guarantees. Binding/`was`/stale diagnostics remain visible. Renumbered map IDs or
  changed fingerprints are not silently equivalent stable IDs.
- **Operations:** `plan()` works on a copy and relayouts between lines where
  `hold_for()` requires it. Applying uses the same operations and a grouped diff.
  Headless scripts refuse bare IDs; the game permits them for compatibility.
  In-game undo/redo and headless journal undo are distinct interfaces.
- **Concurrent disk edits:** the game save guard retains a newer disk file and
  writes the editor's version beside it. The geo journal checks changed disk
  entries when undoing; preserve its refusal to overwrite independently edited
  entries. Atomic file replacement is not a multi-writer merge protocol.
- **Test isolation:** tests use shipped layers and explicit fixtures, not the live
  `data/world_overlay.json` or the game's `user://`. The user's Hobbiton fixture
  preserves that authored setup without making every test depend on a live save.
- **Found/bake:** the current found header uses map SHA-256 and format version 1
  inside overlay schema 3. Older design examples using SHA-1/schema 1 are historical.
  Keep rules/layer/bake hashes, stale refusal and declared source of spaces.
- **Frames:** a side-entered miniature's authored and drawn frames differ. Preserve
  transforms, direction of its entrances, shell visibility and the ground under
  its footprint. A portal's room interior is not implied visible from outside.
- **Ground:** solver floor values, baked prior and eased drawn surface are distinct.
  Placement asks the drawn surface; layout/ground construction may legitimately
  read the solver. Preserve the ratchet's documented exceptions.
- **Protocol:** preserve package names, payload semantics, supported versions,
  optional fields, event versus replayed snapshot, reconnect/reset and observer
  versus driver behavior. Do not infer server capability from stale source comments.

## Documentation conflicts and future improvements

The “As built” notes and current code take precedence over old design sketches:
`geometry-ops.md` section 5's once-at-end layout and blanket bare-ID rule are stale;
pre-R3 miniature entry descriptions in `local-spaces.md` are historical; the earlier
found-header examples do not describe the shipped header. Current decisions retain
the separately tracked Discovery wording question rather than weakening disclosure.

Useful future tasks are generated schema metadata from `OverlaySchema`, a checked-in
package catalogue plus shared C++/Godot golden frames, and a pack installation
manifest. These are proposals, not contracts implemented by this documentation
migration. Generate from or verify against the existing owners so a second format
does not become an independently drifting source of truth.
