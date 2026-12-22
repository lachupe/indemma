# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

const LEAST_RISE: float = 1.0

var failed: bool = false

static func height_of(layout: MapLayout, id: String) -> float:
	return layout.cell_of(id).z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id)

static func least_rise(layout: MapLayout, low: String, high: String) -> float:
	return LEAST_RISE * minf(layout.scale_of(low), layout.scale_of(high))

func run() -> void:
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if not result.error.is_empty():
		end_test(1)
		return
	var layout: MapLayout = result.layout
	var catalogue: MapCatalogue = result.catalogue
	var pairs: int = 0
	var reversed: Array[String] = []
	var flat: Array[String] = []
	var stacked: Array[String] = []
	var one_cell: Array[String] = []
	var seen: Dictionary = {}
	var skipped: Dictionary = {}
	var frames: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		var exits: Dictionary = catalogue.room_table.exits(id)

		for direction: String in ["up", "down"]:
			if not exits.has(direction):
				continue
			for other: String in catalogue.room_table.leads(id, direction):
				if other == id or not catalogue.room_table.has(other):
					continue
				if layout.frame_of(other) != layout.frame_of(id):
					skipped["another frame"] = int(skipped.get("another frame", 0)) + 1
					continue
				var key: String = "%s>%s" % [id, other] if direction == "up" else "%s>%s" % [other, id]
				if seen.has(key):
					continue
				seen[key] = true
				var low: String = id if direction == "up" else other
				var high: String = other if direction == "up" else id
				var rise: float = height_of(layout, high) - height_of(layout, low)
				if is_nan(rise):
					skipped["no floor"] = int(skipped.get("no floor", 0)) + 1
					continue
				pairs += 1
				var frame: String = "world" if layout.frame_of(low) == MapLayout.WORLD else "space"
				frames[frame] = int(frames.get(frame, 0)) + 1
				var line: String = "%s up to %s (%s) %.2f" % [low, high, layout.frame_of(low) if layout.frame_of(low) != MapLayout.WORLD else "world", rise]
				var least: float = least_rise(layout, low, high)
				if rise < 0.0:
					reversed.append(line)
				elif rise < least:
					flat.append(line)
				if rise < least and layout.cell_of(low) == layout.cell_of(high):
					if layout.realised(low) and layout.space_of(low) == layout.space_of(high):
						stacked.append(line)
					else:
						one_cell.append(line)
	print("ways_climb_smoke: %d ways up in one frame, %d go down, %d climb under %.1f at their scale" % [pairs, reversed.size(), flat.size(), LEAST_RISE])
	print("ways_climb_smoke: by frame %s, skipped %s" % [frames, skipped])
	print("ways_climb_smoke: reversed %s" % [reversed])
	print("ways_climb_smoke: flat %s" % [flat])
	print("ways_climb_smoke: %d stacked in one cell climb nothing %s" % [stacked.size(), stacked])
	print("ways_climb_smoke: %d others in one cell climb nothing (FIX.716 (c)) %s" % [one_cell.size(), one_cell])
	check(stacked.is_empty(), "every way up between two storeys of one miniature in one cell climbs a step at their scale: %s" % [stacked])
	end_test(1 if failed else 0)
