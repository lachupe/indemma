extends "res://tools/bush_lineup.gd"

const Species = preload("res://src/runtime/rooms/thorn_meshes.gd")
const NAMES: Array[String] = ["blackthorn", "hawthorn", "wild_rose", "blackberry"]
const LEVEL: Array[String] = ["near", "middle", "far"]

func run() -> void:
	var out: String = HeadlessWorld.argument("out", HeadlessWorld.scratch())
	for piece: String in NAMES:
		var mesh: ArrayMesh = Species.mesh(piece)
		if mesh == null or mesh.get_surface_count() != 2 or not mesh.has_meta(GpuReadback.WHOLE):
			push_error("Missing mesh or distance levels for " + piece)
			quit(1)
			return
		var whole: Array = mesh.get_meta(GpuReadback.WHOLE)
		var items: Array[Array] = []
		var previous := 1000000
		for detail: int in LEVEL.size():
			var made := ArrayMesh.new()
			for surface: int in mesh.get_surface_count():
				var arrays: Array = GpuReadback.arrays(mesh, surface)
				var lods: Dictionary = whole[surface]
				var keys: Array = lods.keys()
				keys.sort()
				if keys.size() != 2:
					push_error("Missing levels for " + piece)
					quit(1)
					return
				if detail > 0:
					arrays[Mesh.ARRAY_INDEX] = lods[keys[detail - 1]]
				GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
				made.surface_set_material(surface, mesh.surface_get_material(surface))
			var count: int = triangles(made)
			print("SPECIES ", piece, " ", LEVEL[detail], " ", count, " ", made.get_aabb())
			if count <= 0 or count >= previous or (detail == 1 and count > 2000) or (detail == 2 and count > 300):
				push_error("Triangle budget for " + piece)
				quit(1)
				return
			previous = count
			items.append([[piece.replace("_", " ") + " " + LEVEL[detail], "", made.get_aabb().size.y], made, 1.0, count, []])
		await photograph(items, out.path_join(piece + ".png"))
	quit(0)
