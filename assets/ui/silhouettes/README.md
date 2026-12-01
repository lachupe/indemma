# Inventory silhouettes

Original SVG artwork created for this project's 2D equipment UI. No downloaded
art or character models are embedded. The six frames use normalized UI proportions,
not a literal height scale. Dwarf beard, elf/orc ears and hobbit feet are stylistic
cues; subraces and bear forms are not represented.

How the inventory uses them: `docs/current/hud-and-input.md`, "Inventory and equipment doll"; its remaining work is in task records.

Edit the SVG contours directly. Godot imports them as textures; `paperdoll.gd`
selects the race and draws the background guide. The standalone preview that
rendered a contact sheet was removed with the inventory demo; the window is now
checked by `tests/inventory_visual_smoke.gd` on its test fixture.
