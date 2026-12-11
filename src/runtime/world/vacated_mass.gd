class_name VacatedMass
extends RefCounted

const WALL_SHADE: Color = Color(0.82, 0.78, 0.72)
const ROOF_SHADE: Color = Color(0.63, 0.47, 0.33)
const GABLE_SHADE: Color = Color(0.58, 0.53, 0.45)

static func build(parent: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, buildings: BuildingIndex, frame: StringName,
		cell: Vector3i, at: Vector3, evidence: String) -> Node3D:
	var mass := Node3D.new()
	mass.name = "VacatedMass_%d_%d_%d" % [cell.x, cell.y, cell.z]
	mass.set_meta("vacated_cell", cell)
	mass.set_meta("origin", "vacated")
	mass.set_meta("evidence", evidence)
	parent.add_child(mass)
	mass.position = at
	var record: Dictionary = BuildingIndex.hole(catalogue, frame, cell)
	var flanking: Array = TypedRead.arr_of(record.get("flanking", []))
	var flank: String = str(flanking[0]) if not flanking.is_empty() else ""
	var colours: Array = Palette.for_room(overlay.resolve(catalogue, flank) if not flank.is_empty() else {})
	var tint: Color = (colours[0] as Color).lerp(Color.WHITE, 0.35)
	var walls := MeshInstance3D.new()
	walls.name = "Walls"
	walls.mesh = ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, MapRoof.BASE, Grid.SIZE - 0.1))
	walls.position = Vector3(0.0, MapRoof.BASE * 0.5, 0.0)
	walls.material_override = Palette.shade(null, tint * WALL_SHADE, 1.0, 0.0, Palette.DETAIL_ROCK)
	walls.set_meta("opaque_material", walls.material_override)
	mass.add_child(walls)
	var eaves: Array = []
	var own: Array[Vector3i] = [cell]
	for side: int in range(4):
		eaves.append(buildings.eave_reaches(cell + Grid.OFFSETS[side], own, frame) if buildings != null else true)
	var roof := MapRoof.new()
	roof.map_catalogue = catalogue
	roof.map_overlay = overlay
	mass.set_meta("lid", roof)
	mass.add_child(roof)
	roof.build({"rooms": [], "cells": [cell], "anchor": SpaceRead.hole_key(cell), "ridge_x": true,
		"place": MapRoof.flank_place(catalogue, overlay, flanking), "roof": TypedRead.dict_of(record.get("roof", {})),
		"capped": [false], "eaves": [eaves]},
		{"tint": colours[0], "saturation": float(colours[1]), "roof": ROOF_SHADE * tint, "gable": GABLE_SHADE * tint})
	MaterialLibrary.keep_under(mass)
	return mass
