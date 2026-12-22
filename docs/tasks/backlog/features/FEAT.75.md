---
id: "FEAT.75"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.75"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.75 — Graphics: Trees by model set, a Tree shadows row, kit trees in every tree
## Goal and scope

The user (2026-10-21) ran with Trees = Kit (full) and expected every tree to be a Meshy "Evolution of a Tree" kit
tree, but saw old and new trees mixed (`mgoto 20700`, Boulder Ridge, Fangorn: the bands' classic cones and crowns
beside the woods' kit trees). Kit (light) and Kit (full) both drew the 2k set and differed only in the kit trees'
shadow and draw distance. Asked for: three tree settings by model detail, a separate tree-shadows setting (answer of
2026-10-21: "two options - separately to select the kit, and separately to select if shadows are drawn or not"),
every tree swapped, and a taller Settings window.

Follows A.15 (the kit-trees trial) and P.17 / FEAT.59 (the Graphics dialog). Paths: src/runtime/render/graphics_settings.gd,
src/runtime/hud/graphics_dialog.gd, src/runtime/rooms/nature_kit.gd (trial helpers), data/props/tree_trial.json,
src/runtime/rooms/terrain_dressing.gd, src/runtime/rooms/room_bands.gd, src/runtime/rooms/room_hedges.gd, src/runtime/world/map_filler.gd,
src/runtime/rooms/portal_icon.gd, src/runtime/hud/hud.gd + src/runtime/app/main_menu.gd + src/runtime/hud/settings_window.gd (window height).

## Acceptance

- Trees row: Classic (low poly) / Kit 2k (grove_*_2k) / Kit high (the first ~6k grove_* set). NatureKit.trial_set()
  follows it; with nothing chosen the file's `set` holds. The stored words "light" and "full" read as "2k".
- Tree shadows row: Off / Near (48 units from the camera) / All, for every tree, kit or classic. Shadows Off still
  turns every shadow off (the sun's). A config of before with no tree_shadows reads as the rows then stood (Shadows off
  -> Off, light -> Near, else All), so a stored preset still reads as itself.
- Presets: Laptop = classic + off, Balanced = 2k + near, Full = 2k + all (the user did not choose high for Full on
  2026-10-21; Kit high stays a hand choice). A changed row reads Custom.
- While the trial is on, every classic broadleaf is a kit tree: the woods' dressing (as before), a room's border
  "trees" accent, a band's trees (tree, outlier, hedge tree), the hedgerow trees, the forest band's close-set trees,
  a portal's thicket. Conifers stay where the kit has none: a conifer wood's look, and band trees in mountain country.
  Classic is unchanged.

## Validation

- tests/graphics_settings_smoke.gd (rows, migration of light/full and a missing tree_shadows, presets, set, draw range,
  swap, shadow twin), tests/forest_filler_smoke.gd (tree shadows off / near / all on chunks and shadow layers),
  tests/menu_smoke.gd (the Settings window fills Hud.settings_region(), down to the screen's bottom): green.
- tools/quick_gate.sh native_bands_smoke band_line_smoke side_kinds_smoke props_smoke on the branch merged with
  origin/main 2b8c3a66d: all green but props_smoke, whose four failures (the fixture's fountain, the stable's hay,
  room 64's bracken, the gallows 10965) are the same on main 2b8c3a66d with the map (pre-existing).
- A worktree needs data/world/height_fine.bin (the store's grid, gitignored) for band_line_smoke and side_kinds_smoke:
  without it they fail on any branch.

## Decisions and evidence

- Near: a shadow-only twin child (NatureKit.cast_tree_shadow(), TREE_SHADOW_TWIN) sharing the batch's MultiMesh or
  mesh and material, with visibility_range_end 48; the batch itself casts none. No per-frame script. Godot measures
  visibility ranges from the camera for the shadow pass too (to be confirmed on the GPU). The forest band keeps its own
  near design: shadow-only layers of the pieces within 2 cells of the player (MapFiller.SHADOW_CELLS), now under Near.
- Draw distance of the kit trees tied to the small-prop detail (tree_trial.json `ranges`: near and normal 120, far
  none), as Kit (light) / Kit (full) were under Balanced / Full. `kits`, `shadows` and `visibility_range` removed.
- Band trees are swapped at RoomBands.band_flush() on the main thread, after the body, so GDScript's band body and the
  C++ one (native/band_body, on by default) stay identical bit for bit and the .so needs no rebuild. One kit tree per
  classic kind per band side (picked by the band's key), so the band's batch count is unchanged. A kit tree stands on
  the classic tree's foot, as tall, or lower where its crown would be over 1.25 times as wide (KIT_TREE_WIDER): the
  body made room for the classic crown.
- The forest band's crown masses (distance 3 and more) stay the far tier's low shapes.
- The `tree` prop outside the hand woods stays classic (the trial's `default` has no `prop`, a decision of
  2026-10-16), not changed here.

## Handoff / resume

Updated: 2026-10-21 (CEST)
Commit: branch graphics/tree-settings (the hand-over gives the SHA)
Implemented: all of the above.
Validation: above; gate logs /tmp/mume3d-gate-530087 and /tmp/mume3d-gate-574106 (ThinkPad).
Next action: the user looks at `mgoto 20700` with Kit 2k, and compares Tree shadows Near and All on the Intel GPU.
Blockers / unverified: no on-screen look and no frame-rate measure (nothing rendered without asking); Near's twin
relies on Godot culling shadow casters by the camera's visibility range. The Tree shadows row has three choices
(Off / Near / All); the user's words of 2026-10-21 ("if shadows are drawn or not") may want On / Off alone.
Proposed TODO / changelog text: Graphics: the Trees row picks the model set (Classic low poly, Kit 2k, Kit high; the
old Kit (light) and Kit (full) read as Kit 2k) and a new Tree shadows row (Off, Near, All) holds every tree's shadow;
with a Kit chosen every broadleaf on the map is a kit tree, not only the woods' (bands, hedgerows, borders, the forest
band, portals), conifers stay where the kit has none. Presets: Laptop classic/off, Balanced 2k/near, Full 2k/all. The
Settings window now reaches down to the screen's bottom. Unverified on screen and in frame rate.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
