class_name PieceSurfaces
extends RefCounted

const STOREY_UNCUT: float = 1.0e6

static func clear_storey_cut(piece: MeshInstance3D) -> void:
	if piece.has_meta("storey_cut_materials"):
		var kept: Array = piece.get_meta("storey_cut_materials")
		if Palette.is_cut(piece.material_override):
			piece.material_override = kept[0]
		for index: int in range(mini(kept.size() - 1, piece.get_surface_override_material_count())):
			if Palette.is_cut(piece.get_surface_override_material(index)):
				var solid: Material = kept[index + 1]
				piece.set_surface_override_material(index, solid)
		piece.remove_meta("storey_cut_materials")
	if piece.has_meta("storey_cut_fade"):
		piece.set_instance_shader_parameter(&"cut_y", STOREY_UNCUT)
		piece.remove_meta("storey_cut_fade")
	if piece.has_meta("storey_cut_y"):
		piece.remove_meta("storey_cut_y")
	if piece.has_meta("storey_faded"):
		var record: Array[Array] = piece.get_meta("storey_faded")
		restore_surfaces(piece, record)
		piece.remove_meta("storey_faded")

static func restore_surfaces(piece: MeshInstance3D, record: Array) -> void:
	for entry: Array in record:
		var slot: int = entry[0]
		if slot == -2:
			piece.set_instance_shader_parameter("house_cutaway", false)
		elif worn(piece, slot) == entry[2]:
			var kept: Material = entry[1]
			wear(piece, slot, kept)

static func wear(piece: MeshInstance3D, slot: int, material: Material) -> void:
	if slot < 0:
		piece.material_override = material
	else:
		piece.set_surface_override_material(slot, material)

static func worn(piece: MeshInstance3D, slot: int) -> Material:
	if slot < 0:
		return piece.material_override
	return piece.get_surface_override_material(slot) if slot < piece.get_surface_override_material_count() else null
