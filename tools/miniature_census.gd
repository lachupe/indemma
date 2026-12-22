# ticket: FEAT.118
extends RefCounted

# The census of the miniatures (MapLayout.miniature_space()) of a loaded world, shared by tools/miniature_census_probe.gd and
# tests/miniature_census_smoke.gd (the miniatures study, docs/tasks/archive/space-model/miniatures-2026-10-26.md; FEAT.118). One
# Dictionary a miniature: its footprint (cells), scale, rooms, how it was chosen and sized, whether it stands on the land
# (LayoutLand.miniature_on_land()), the relief of the land over its footprint and under its rooms, and of its rooms on the
# world's storey 0:
# - held: the land draws its floor (GroundHeight.land_holds()); `worst_off` is the largest gap between such a room's floor
#   (room_floor(), where the body stands) and the land at its middle, `corner_spread` how far the land under one room varies;
# - lifted: off the miniature's ground, a plate of its own (GroundHeight.lifted_off_land());
# - built: a plate of its own (GroundHeight.built_floor()); `land_over` counts those the land stands over by more than
#   LAND_OVER at their middle or near a corner, `worst_over` the most it does; not a dug one (LayoutLand.UNDER_LAND), whose
#   hill stands over it.

## How far the land may stand over a built room's floor before the room counts as covered.
const LAND_OVER: float = 0.3

static func measure(layout: MapLayout) -> Array[Dictionary]:
	var ground: GroundHeight = layout.ground
	var found: Array[Dictionary] = []
	for id: StringName in SpaceRead.space_ids(layout):
		if not layout.miniature_space(id):
			continue
		var record: Dictionary = layout.space(id)
		var fit: Dictionary = record.get("front_fit", {})
		var size: Vector2 = fit.get("size", Vector2.ZERO)
		var foot: Rect2 = FootRead.footprint_rect(layout, id)
		var frame: StringName = layout.drawn_frame(id)
		var on_land: bool = LayoutLand.miniature_on_land(layout, id)
		var members: Array = record.get("members", [])
		var terrains: Dictionary = {}
		var held_off: Array[float] = []
		var spread: float = 0.0
		var lifted: int = 0
		var built: int = 0
		var land_over: int = 0
		var worst_over: float = 0.0
		var other: int = 0
		var room_lands: Array[float] = []
		for member: Variant in members:
			var room: String = str(member)
			if not layout.room_table.has(room):
				continue
			var terrain: String = layout.terrain_of(room)
			terrains[terrain] = int(terrains.get(terrain, 0)) + 1
			if layout.frame_of(room) != MapLayout.WORLD or layout.storey_of(room) != 0 or ground == null or not ground.owns_any():
				continue
			var rect: Rect2 = layout.rect_of(room)
			var middle: Vector2 = rect.get_center()
			var land: float = ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
			room_lands.append(land)
			var lo: float = land
			var hi: float = land
			for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
				var inset: Vector2 = middle + (corner - middle) * 0.8
				var h: float = ground.at(inset.x * Grid.SIZE, -inset.y * Grid.SIZE)
				lo = minf(lo, h)
				hi = maxf(hi, h)
			if GroundHeight.lifted_off_land(layout, room):
				lifted += 1
			elif ground.land_holds(room):
				held_off.append(ground.room_floor(room) - land)
				spread = maxf(spread, hi - lo)
			elif GroundHeight.built_floor(layout, room):
				built += 1
				# The land over a dug room is the hill it is dug in (LayoutLand.UNDER_LAND).
				var over: float = hi - ground.room_floor(room) if not terrain in LayoutLand.UNDER_LAND else 0.0
				if over > LAND_OVER:
					land_over += 1
				worst_over = maxf(worst_over, over)
			else:
				other += 1
		# The land over the footprint (a lattice a quarter of a cell apart) where the miniature stands in the world.
		var relief: float = -1.0
		if frame == MapLayout.WORLD and ground != null and ground.has_land() and size != Vector2.ZERO:
			var lo: float = INF
			var hi: float = -INF
			var steps := Vector2i(maxi(2, ceili(foot.size.x * 4.0)), maxi(2, ceili(foot.size.y * 4.0)))
			for j: int in range(steps.y + 1):
				for i: int in range(steps.x + 1):
					var p: Vector2 = foot.position + foot.size * Vector2(float(i) / steps.x, float(j) / steps.y)
					var h: float = ground.at(p.x * Grid.SIZE, -p.y * Grid.SIZE)
					lo = minf(lo, h)
					hi = maxf(hi, h)
			relief = hi - lo
		var worst: float = 0.0
		for off: float in held_off:
			if absf(off) > absf(worst):
				worst = off
		var level: Dictionary = record.get("level", {})
		found.append({"space": str(id), "name": str(record.get("name", "")), "frame": str(frame),
			"parent": str(record.get("parent", "")), "origin": str(record.get("origin", "")), "rule": str(record.get("rule", "")),
			"display_by": str(record.get("display_by", "")), "footprint_by": str(record.get("footprint_by", "")),
			"kind": str(record.get("kind", "")), "inside": bool(record.get("inside", false)), "stands": str(record.get("stands", "")),
			"scale": float(record.get("scale", 1.0)), "w": size.x, "h": size.y, "cells": ceili(size.x - 0.01) * ceili(size.y - 0.01),
			"rooms": members.size(), "terrains": terrains, "on_land": on_land, "floor_by": str(level.get("floor", "")),
			"relief": relief, "rooms_relief": (room_lands.max() - room_lands.min()) if room_lands.size() > 1 else 0.0,
			"held": held_off.size(), "lifted": lifted, "built": built, "land_over": land_over, "worst_over": worst_over,
			"other": other, "worst_off": worst, "corner_spread": spread})
	return found

## The census's totals: miniatures, in the world, on the land; spaces with a held room off the land by more than 0.25
## (`off`), with a built room the land stands over (`covered`), with lifted rooms (`lifted_spaces`) and those rooms
## (`lifted_rooms`); footprints over 2 units and over a storey of relief.
static func totals(census: Array[Dictionary]) -> Dictionary:
	var sums: Dictionary = {"miniatures": census.size(), "in_world": 0, "on_land": 0, "off": 0, "covered": 0, "covered_rooms": 0,
		"lifted_spaces": 0, "lifted_rooms": 0, "relief_over_2": 0, "relief_over_storey": 0}
	for line: Dictionary in census:
		if str(line["frame"]) == str(MapLayout.WORLD):
			sums["in_world"] += 1
		if bool(line["on_land"]):
			sums["on_land"] += 1
		if absf(float(line["worst_off"])) > 0.25:
			sums["off"] += 1
		if int(line["land_over"]) > 0:
			sums["covered"] += 1
			sums["covered_rooms"] += int(line["land_over"])
		if int(line["lifted"]) > 0:
			sums["lifted_spaces"] += 1
			sums["lifted_rooms"] += int(line["lifted"])
		if float(line["relief"]) > 2.0:
			sums["relief_over_2"] += 1
		if float(line["relief"]) > Grid.LEVEL_HEIGHT:
			sums["relief_over_storey"] += 1
	return sums
