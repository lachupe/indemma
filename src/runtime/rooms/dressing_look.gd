class_name DressingLook
extends RefCounted
## What a batch of a room's dressing is drawn with (TerrainDressing.lay_groups()), moved out of it for FEAT.294, which needs
## the material before the batch is filled: whether it goes through the palette says whether it is on the distance dial.

## The material over a batch of `kind` drawn with `mesh` (null: the mesh's own surfaces', a toned piece's or a dark wood's
## crown's). `toned`: drawn by TerrainDressing.toned_mesh(); `crown`: a dark wood's tree, its crown opening from above;
## `deep`: in a dark wood.
static func material_of(room: MapRoomView, kind: String, mesh: Mesh, toned: bool, crown: bool, deep: bool, ground_tint: Color) -> Material:
	if kind in TerrainDressing.GROUND_PIECES:
		return TerrainDressing.ground_material(room, mesh, ground_tint)
	if crown:
		return null
	if NatureKit.is_kit_tree(kind):
		# A kit's tree is one textured surface, drawn through the room's palette like every kit piece, and for the
		# trial with the `tint`, `saturation` and `lift` of the trial's wood the room stands in, else its region's (TreeSpecies.tone()), over it (white, 1
		# and 0: the palette alone). In a dark wood it is the roof too, and opens from above as the wood's own do; elsewhere
		# its leaves open where they stand in front of the room the figure is in (Palette.foliage()).
		var wood: Dictionary = NatureKit.trial_wood(room.id)
		var shaded: ShaderMaterial = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
			room.kit_tint * Color(str(TreeSpecies.tone(wood, room.region, "tint", "ffffff"))),
			room.kit_saturation * float(TreeSpecies.tone(wood, room.region, "saturation", 1.0)),
			clampf(float(TreeSpecies.tone(wood, room.region, "lift", 0.0)), -0.4, 0.4))
		return Palette.crowned(Palette.canopy(shaded) if deep else Palette.foliage(shaded), mesh, 0)
	if not toned:
		return room.kit_material(mesh)
	return null
