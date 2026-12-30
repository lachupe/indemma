class_name DressingLook
extends RefCounted

const SHOWN: int = 0
const MATERIAL: int = 1
const PALETTE: int = 2

static func of(tone: RoomTone, kind: String, from_above: bool, ground_tint: Color) -> Array:
	var mesh: Mesh = TerrainDressing.mesh_for(kind)
	var toned: bool = mesh.get_surface_count() > 1 and not kind in TerrainPlacing.GROUND_PIECES
	var crown: bool = kind.begins_with("tree_") or mesh.has_meta(Palette.CANOPY_CUTOUT)
	var shown: Mesh = TerrainDressing.canopy_mesh(tone, mesh, from_above) if crown else TerrainDressing.toned_mesh(tone, mesh) if toned else mesh
	var material: Material = material_of(tone, kind, mesh, toned, crown, from_above, ground_tint)
	if not kind in TerrainPlacing.GROUND_PIECES and SightCone.Props.free_standing(mesh.get_aabb().size):
		if toned and not crown:
			Palette.loosen(shown)
		var worn := material as ShaderMaterial
		if worn != null:
			material = Palette.loose(worn)
	return [shown, material, DialRanks.palette_drawn(shown, material)]

static func material_of(tone: RoomTone, kind: String, mesh: Mesh, toned: bool, crown: bool, deep: bool, ground_tint: Color) -> Material:
	if kind in TerrainPlacing.GROUND_PIECES:
		return TerrainDressing.ground_material(tone, mesh, ground_tint)
	if crown:
		return null
	if NatureKit.is_kit_tree(kind):
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		var shaded: ShaderMaterial = Palette.shade(source, PlantColours.lean(source, tone.tint, RegionTint.of(tone.region, tone.id)), tone.saturation)
		return Palette.crowned(Palette.canopy(shaded) if deep else Palette.foliage(shaded), mesh, 0)
	if not toned:
		return tone.material(mesh)
	return null
