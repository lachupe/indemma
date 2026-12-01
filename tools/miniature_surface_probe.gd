extends "res://tools/lib/tool_base.gd"

# The miniatures that open the land (height/mesh, 2026-10-18): every miniature of the world that does not stand on the land
# (GroundEdges.stands_on_land(): a cellar under its entrance), whose footprint the land is cut over (GroundDiscovery
# .spaces_index()), with how far the land drawn over its claimed cells (a grid a quarter of a cell apart) stands over its
# entrance's floor. Cut where it stood far over, the land opened into a hole with the miniature down in it (the Troll Cave
# 8564 under High Ledge 8604, made an instance by hand). Prints one line a space past --gap= (default 2.0 units), whether the
# land is now left whole over it (GroundEdges.under_land()), and the totals; --out= writes JSON.
# Headless.
#
#   ./run.sh --headless --script res://tools/miniature_surface_probe.gd -- --map=$(tools/store_paths.py map) [--gap=2.0] [--out=FILE]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func run() -> void:
	var out: String = ""
	var gap: float = 2.0
	out = HeadlessWorld.argument("out", out)
	gap = float(HeadlessWorld.argument("gap", str(gap)))
	var world: Node = load("res://scenes/world.tscn").instantiate()
	world.auto_load = false
	world.persist_settings = false
	root.add_child(world)
	world.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	if not await await_until(func() -> bool: return not world.loading, 300.0, "the map load"):
		end_test(1)
		return
	var catalogue: MapCatalogue = world.catalogue
	var layout: MapLayout = catalogue.layout
	var ground: GroundHeight = layout.ground
	var found: Array = []
	var spaces: int = 0
	var cut: int = 0
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	var cells_of: Dictionary[StringName, Array] = {}
	for cell: Vector3i in claims:
		if cell.z == 0:
			var owner := StringName(str(claims[cell]))
			if not cells_of.has(owner):
				cells_of[owner] = []
			cells_of[owner].append(cell)
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if not layout.miniature_space(id) or StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD:
			continue
		spaces += 1
		# A miniature standing on the land is not cut: the land runs over it (GroundDiscovery.spaces_index()).
		if GroundEdges.stands_on_land(layout, id) or not cells_of.has(id):
			continue
		cut += 1
		var entrance: int = int(record.get("front_level", 0))
		var top: float = (layout.frame_transform(id) * Vector3(0.0, RectIndex.units(Vector3i(0, 0, entrance)).y, 0.0)).y
		var highest: float = -INF
		var lowest: float = INF
		for cell: Vector3i in cells_of[id]:
			for j: int in range(5):
				for i: int in range(5):
					var land: float = ground.land_at_point((cell.x - 0.5 + i * 0.25) * Grid.SIZE, -(cell.y - 0.5 + j * 0.25) * Grid.SIZE)
					highest = maxf(highest, land)
					lowest = minf(lowest, land)
		var over: float = highest - TerrainFacts.LAND_UNDER - top
		var members: Array[String] = SpaceNesting.members_of(layout, id)
		var entry: Dictionary = {"space": str(id), "anchor": SpaceEntries.front_room(record), "rooms": members.size(),
			"first": members[0] if not members.is_empty() else "", "cells": (cells_of[id] as Array).map(func(c: Vector3i) -> Array: return [c.x, c.y]),
			"entrance_floor": snappedf(top, 0.1), "land_high": snappedf(highest, 0.1), "land_low": snappedf(lowest, 0.1),
			"over": snappedf(over, 0.1), "under": snappedf(top - (lowest - TerrainFacts.LAND_UNDER), 0.1),
			"left_whole": GroundEdges.under_land(layout, id, cells_of[id])}
		if over > gap:
			found.append(entry)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["over"]) > float(b["over"]))
	for entry: Dictionary in found:
		print("MS %s" % [JSON.stringify(entry)])
	print("MS miniatures of the world %d, cut in the land (not standing on it) %d; the land over the entrance's floor past %.1f: %d" % [spaces,
		cut, gap, found.size()])
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(found, " "))
		file.close()
	checks_run += 1
	end_test(0)
