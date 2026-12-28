# tier: map
extends "res://tests/room_materials_smoke.gd"

const STRIP: float = 1.79
const STEP: float = 0.1

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(argument.trim_prefix("--map="))
			BuildingIndex.new().configure(result.catalogue, HouseKitCrown.wall_plans(result.catalogue), SideKitDraw.site_facts)
			dump(result.catalogue, result.overlay)
	end_test(0)

func dump(map: MapCatalogue, overlay: MapOverlay) -> void:
	var sides := 0
	var soiled := 0
	var lanes := 0
	for id: String in map.room_table.ids():
		if not map.layout.room_table.has(id) or HouseKitCrown.street_widths(id).y <= 0.0 or BakedRooms.sky(map, id) != BakedRooms.OPEN:
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		var inputs := view.floor_inputs
		if inputs.has("street_widths"):
			lanes += 1
			var widths: Vector4 = inputs["street_widths"]
			var kept: Vector4 = inputs["kept_sides"]
			var scale: Vector2 = inputs.get("room_scale", Vector2.ONE)
			if id == "1616":
				print("SOIL row %s widths %s bend %s kept %s scale %s half %s at %s grime %s feet %s" % [id, widths, inputs["street_bend"], kept, scale,
					inputs["entry_half_widths"], inputs["entry_centres"], inputs.get("wall_grime_sides", Vector4.ZERO), inputs["wall_feet"]])
				for x: float in [-7.5, -6.5, -5.0, -3.0]:
					for z: float in [-4.0, -2.0, 0.0, 2.0]:
						var at := soil(inputs, Vector2(x, z))
						print("SOIL point x %.1f z %.1f side %d margin %.2f" % [x, z, int(at.x), at.y])
			var found := {0: Vector2.ZERO, 1: Vector2.ZERO, 2: Vector2.ZERO, 3: Vector2.ZERO}
			var east_west := widths.w > 0.5
			var extent := 8.0 * (scale if east_west else Vector2(scale.y, scale.x))
			var along := -extent.x + STEP * 0.5
			while along < extent.x:
				var out := -extent.y + STEP * 0.5
				while out < extent.y:
					var at := soil(inputs, Vector2(along, out) if east_west else Vector2(out, along))
					if at.y >= 0.5:
						var side := int(at.x)
						var deep := extent.y - (-out if side < 2 else out) if side != 1 and side != 3 else extent.y - (-out if side == 1 else out)
						var seen: Vector2 = found[side]
						found[side] = Vector2(maxf(seen.x, deep), seen.y + STEP * STEP)
					out += STEP
				along += STEP
			for side: int in range(4):
				if side % 2 != int(widths.w):
					continue
				sides += 1
				var seen: Vector2 = found[side]
				if kept[side] > 0.5 and seen.x > STRIP + 0.3:
					soiled += 1
					print("SOIL side %s %d reach %.2f area %.1f half %.2f bend %s" % [id, side, seen.x, seen.y, (inputs["entry_half_widths"] as Vector4)[side], inputs["street_bend"]])
				elif kept[side] <= 0.5:
					print("SOIL loose %s %d reach %.2f area %.1f" % [id, side, seen.x, seen.y])
		view.free()
	print("SOIL total lanes %d flank sides %d kept sides soiled past the kerb %d" % [lanes, sides, soiled])

func soil(inputs: Dictionary, real: Vector2) -> Vector2:
	var widths: Vector4 = inputs["street_widths"]
	var bend: Vector2 = inputs["street_bend"]
	var scale: Vector2 = inputs.get("room_scale", Vector2.ONE)
	var east_west := widths.w > 0.5
	var line := real if east_west else Vector2(real.y, real.x)
	var extent := 8.0 * (scale if east_west else Vector2(scale.y, scale.x))
	var along := line.x / extent.x
	var offset := bend.x if line.x < 0.0 else bend.y
	var end := widths.x if line.x < 0.0 else widths.z
	var reach := maxf(extent.x - end * 0.5, extent.x * 0.5)
	var t := clampf(absf(line.x) / reach, 0.0, 1.0)
	var lean := offset * 6.0 * t * (1.0 - t) / reach
	var u := clampf(absf(line.x) / reach, 0.0, 1.0)
	var from_street := line.y - offset * u * u * (3.0 - 2.0 * u)
	var opening := 0.0 if end > 0.0 else smoothstep(0.0, 1.0, absf(along))
	var width := lerpf(widths.y, end if end > 0.0 else widths.y, absf(along))
	var verge := absf(from_street) - 0.5 * width * sqrt(1.0 + lean * lean) - opening * 3.0
	var side := (1 if from_street < 0.0 else 3) if east_west else (0 if from_street < 0.0 else 2)
	var grime: Vector4 = inputs.get("wall_grime_sides", Vector4.ZERO)
	var gap := maxf((inputs["entry_half_widths"] as Vector4)[side], 0.85 * (1.0 - grime[side]))
	var centre: float = (inputs["entry_centres"] as Vector4)[side]
	var access := smoothstep(gap, gap + 0.85, absf(line.x - centre)) if gap > 0.0 else 1.0
	return Vector2(side, smoothstep(-0.15, 0.25, verge) * (1.0 - opening) * access * smoothstep(0.0, 0.8, extent.y - absf(line.y)))
