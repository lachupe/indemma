class_name DressingLook
extends RefCounted
const LapSpy_dressing_look = preload("res://tools/lap_spy.gd")

const SHOWN: int = 0
const MATERIAL: int = 1
const PALETTE: int = 2

static func of(tone: RoomTone, kind: String, from_above: bool, ground_tint: Color) -> Array:
	LapSpy_dressing_look.lap("dressing_look:9")
	var mesh: Mesh = TerrainDressing.mesh_for(kind)
	LapSpy_dressing_look.lap("dressing_look:10")
	var toned: bool = mesh.get_surface_count() > 1 and not kind in TerrainPlacing.GROUND_PIECES
	LapSpy_dressing_look.lap("dressing_look:11")
	var crown: bool = kind.begins_with("tree_") or mesh.has_meta(Palette.CANOPY_CUTOUT)
	LapSpy_dressing_look.lap("dressing_look:12")
	var shown: Mesh = TerrainDressing.canopy_mesh(tone, mesh, from_above) if crown else TerrainDressing.toned_mesh(tone, mesh) if toned else mesh
	LapSpy_dressing_look.lap("dressing_look:13")
	var material: Material = material_of(tone, kind, mesh, toned, crown, from_above, ground_tint)
	LapSpy_dressing_look.lap("dressing_look:14")
	if not kind in TerrainPlacing.GROUND_PIECES and SightCone.Props.free_standing(mesh.get_aabb().size):
		LapSpy_dressing_look.lap("dressing_look:15")
		if toned and not crown:
			LapSpy_dressing_look.lap("dressing_look:16")
			Palette.loosen(shown)
		LapSpy_dressing_look.lap("dressing_look:17")
		var worn := material as ShaderMaterial
		LapSpy_dressing_look.lap("dressing_look:18")
		if worn != null:
			LapSpy_dressing_look.lap("dressing_look:19")
			material = Palette.loose(worn)
	LapSpy_dressing_look.lap("dressing_look:20")
	return [shown, material, DialRanks.palette_drawn(shown, material)]

static func material_of(tone: RoomTone, kind: String, mesh: Mesh, toned: bool, crown: bool, deep: bool, ground_tint: Color) -> Material:
	LapSpy_dressing_look.lap("dressing_look:23")
	if kind in TerrainPlacing.GROUND_PIECES:
		LapSpy_dressing_look.lap("dressing_look:24")
		return TerrainDressing.ground_material(tone, mesh, ground_tint)
	LapSpy_dressing_look.lap("dressing_look:25")
	if crown:
		LapSpy_dressing_look.lap("dressing_look:26")
		return null
	LapSpy_dressing_look.lap("dressing_look:27")
	if NatureKit.is_kit_tree(kind):
		LapSpy_dressing_look.lap("dressing_look:28")
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		LapSpy_dressing_look.lap("dressing_look:29")
		var shaded: ShaderMaterial = Palette.shade(source, PlantColours.lean(source, tone.tint, RegionTint.of(tone.region, tone.id)), tone.saturation)
		LapSpy_dressing_look.lap("dressing_look:30")
		return Palette.crowned(Palette.canopy(shaded) if deep else Palette.foliage(shaded), mesh, 0)
	LapSpy_dressing_look.lap("dressing_look:31")
	if not toned:
		LapSpy_dressing_look.lap("dressing_look:32")
		return tone.material(mesh)
	LapSpy_dressing_look.lap("dressing_look:33")
	return null
