class_name PieceSurfaces
extends RefCounted

const STOREY_UNCUT: float = Palette.STOREY_UNCUT
const CUT_AT: StringName = &"storey_cut_y"
const DECK: StringName = &"deck_opacity"
const IN_WAY: StringName = &"faded"
const BASE: StringName = &"claimed_base"
const WORN: StringName = &"claimed_worn"

static func is_stair(piece: Node) -> bool:
	return piece.is_in_group(RoomWaysBuilder.STAIR_MODELS)

static func claim(stair: MeshInstance3D, name: StringName, value: Variant) -> void:
	if value != null:
		stair.set_meta(name, value)
	elif stair.has_meta(name):
		stair.remove_meta(name)
	var before: Array = stair.get_meta(BASE, [])
	var ours: Array = stair.get_meta(WORN, [])
	var claimed: bool = stair.has_meta(CUT_AT) or stair.has_meta(DECK) or stair.has_meta(IN_WAY)
	var base: Array[Material] = []
	var put: Array[Material] = []
	for surface: int in range(stair.get_surface_override_material_count()):
		var own: Material = stair.get_surface_override_material(surface)
		if surface < ours.size() and own == ours[surface]:
			own = before[surface]
		var shown: Material = claimed_look(stair, own if own != null else stair.mesh.surface_get_material(surface)) if claimed else null
		if shown == null or shown == stair.mesh.surface_get_material(surface):
			shown = own
		base.append(own)
		put.append(shown)
		stair.set_surface_override_material(surface, shown)
	if claimed:
		stair.set_meta(BASE, base)
		stair.set_meta(WORN, put)
		return
	if stair.has_meta(BASE):
		stair.remove_meta(BASE)
		stair.remove_meta(WORN)

static func claimed_look(stair: MeshInstance3D, look: Material) -> Material:
	if look == null:
		return null
	var shown: Material = look
	var faint: bool = false
	if stair.has_meta(DECK):
		if look is StandardMaterial3D or Palette.lies_over(look as ShaderMaterial):
			var opacity: float = stair.get_meta(DECK)
			shown = WallFade.over_head(look, opacity)
			faint = true
	elif stair.has_meta(IN_WAY):
		shown = Chamber.translucent_copy(look)
		faint = true
	if not stair.has_meta(CUT_AT):
		return shown
	var cut_y: float = stair.get_meta(CUT_AT)
	if faint or WallFade.is_fade_material(shown):
		return Palette.cut_fade(shown, cut_y)
	var shaded := shown as ShaderMaterial
	return Palette.cut(shaded, cut_y) if Palette.cuts(shaded) else Chamber.translucent_copy(shown)

static func clear_storey_cut(piece: MeshInstance3D) -> void:
	if is_stair(piece):
		if piece.has_meta(CUT_AT):
			claim(piece, CUT_AT, null)
		return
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
		if piece.material_override != null:
			Palette.wear(piece, Palette.cut_fade(piece.material_override, STOREY_UNCUT))
		for index: int in range(piece.get_surface_override_material_count()):
			var faint: Material = piece.get_surface_override_material(index)
			if faint != null:
				var whole: Material = Palette.cut_fade(faint, STOREY_UNCUT)
				piece.set_surface_override_material(index, null if whole == piece.mesh.surface_get_material(index) else whole)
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
		if worn(piece, slot) == entry[2]:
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
