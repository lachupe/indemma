# 0544 — The prop editor is retired; map edits are requests applied by place_by_hand
Status: accepted
Date: 2026-12-24   Decided by: the user
Tags: editor, props, overlay, tests   Tickets: FEAT.765, FEAT.371, FEAT.364

## Evidence
The user, 2026-12-24, asked whether to retire the prop editor: "Retire, remove all of its testa" (tests).
It takes back the user's decision of 2026-11-29, "Keep the props editor, retire geometry editor" (FEAT.371).

## Context
FEAT.364 retired the geometry editor and FEAT.371 kept the prop editor (`OverlayEditor`, its panel, its undo, save and recovery
file, behind the developer switch). The game never read the file the editor wrote: it fills its overlay from the baked one, and the
bake does not name `data/world_overlay.json`. Hand placements reach the world through `tools/place_by_hand.py` into the shipped
hand layers.

## Decision
The game has no editor of the map's overlay: no class, menu line, key, binding, command, window name, test, allowlist row or fact
row for it. A change to what stands in a room or where a room is drawn is sent as a request (`#createticket`, the map-edit
requests) and applied by `tools/place_by_hand.py` into the hand layer. The baked world, the shipped and hand layers, the props
and places already set by hand and the bake stay as they are. No player's saved overlay file is deleted from disk; nothing reads it.
Demo studio read the same kind of file (`user://demo-studio/overlay.json`): props placed there no longer load, and the file stays on disk.

## Why
Not recorded beyond the user's word.

## Consequences
Takes back the decision to keep the prop editor (FEAT.371, 2026-11-29). `docs/current/editor-and-map-edits.md` names the tools that stay:
`tools/geo.gd` scripts, `place_by_hand.py`, `#createticket`. Left in the shared map code for a later bake: the parts of
`MapOverlay` and `OverlayIO` that only the editor called (`bake_rooms`, `bake_entry`, the `_removed` mode of `portable()`). `tests/test_prop_editor_split.py` also
kept the names of FEAT.364's geometry editor out of the code; that guard is gone with it (the user: remove all of its tests).

## Sources
FEAT.765, FEAT.371, FEAT.364; docs/current/editor-and-map-edits.md.
