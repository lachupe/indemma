class_name RoomCliffs
extends RefCounted
const LapSpy_room_cliffs = preload("res://tools/lap_spy.gd")



const FACE_BREAK: float = 0.22

const LEDGE_FACE_BREAK: float = 0.5

const FACE_BUTTRESS: float = 1.5

const LEDGE_FACE_ROWS: int = 7

const FACE_ROCKS: int = 7

const FACE_CREST: float = 0.8

const FACE_CREST_BACK: Vector2 = Vector2(0.3, 0.75)

const CLIFF_LOOK_LEAST: float = ReliefMaths.CLIFF_LEAST

const CLIFF_ROW: float = 2.3

const CLIFF_ROWS_MOST: int = 12

const CLIFF_REACH: Vector3 = ElevationRead.CLIFF_REACH

const CLIFF_BENCH_EVERY: float = 2.0 * Grid.LEVEL_HEIGHT

const CLIFF_TALUS: Vector3 = Vector3(0.25, 0.6, 3.5)

const CLIFF_FOOT_SHADE: float = 0.78

const CLIFF_SLIDE: float = 0.34

const FACE_LEAST: float = 0.12

const FACE_BEHIND: Vector3 = Vector3(0.5, 1.2, 2.0)

const LIP_LEAST: float = 0.75

const CLIFF_CREST: Vector3 = Vector3(0.10, 0.3, 4.0)

const CLIFF_BATTER: Vector2 = Vector2(0.6, 1.15)

const FACE_SLIDE: float = 0.34

const CLIFF_FORWARD: float = ElevationRead.CLIFF_FORWARD

const CLIFF_SHOULDER: Vector2 = ElevationRead.CLIFF_SHOULDER

const CLIFF_SHOULDER_PLAIN: float = ElevationRead.CLIFF_SHOULDER_PLAIN

const CLIFF_LEDGE: float = 2.2

const FALL_REACH: float = ElevationRead.FALL_REACH

const FALL_FORWARD: float = 0.3

const FALL_TREAD: float = 0.35

const CLIFF_RIB: Vector3 = Vector3(2.0, 3.5, 0.08)

const CLIFF_TONE: Vector2 = Vector2(5.0, 10.0)

const CLIFF_TONE_WHOLE: float = 0.8

const RELIEF_FROM: Vector3 = Vector3(-0.55, 0.75, -0.55)

const RELIEF_FILL: float = 0.62

const RELIEF_GAIN: float = 0.5

const CLIFF_WAVE: Vector2 = Vector2(60.0, 0.08)

const CLIFF_STREAK: Vector2 = Vector2(2.6, 0.07)

const CLIFF_LIGHT_MOST: float = 1.16 * 1.08 * 1.07

const CLIFF_SHADE_MEAN: float = 0.81

const FACE_BREAK_STEP: float = 3.0

const FACE_END_RIB: float = 1.5

static func build_corner_lips(view: MapRoomView, side: int) -> void:
	LapSpy_room_cliffs.lap("room_cliffs:87")
	var spans: Array = view.side_facts.face_spans
	LapSpy_room_cliffs.lap("room_cliffs:88")
	if spans.size() < 4 or view._catalogue == null or side % 2 != 0 or view.miniature or view.aloft or view.bridge or view.surfaced:
		LapSpy_room_cliffs.lap("room_cliffs:89")
		return
	LapSpy_room_cliffs.lap("room_cliffs:90")
	var layout: MapLayout = view._catalogue.layout
	LapSpy_room_cliffs.lap("room_cliffs:91")
	var cell: Vector3i = view.cell()
	LapSpy_room_cliffs.lap("room_cliffs:92")
	var input: FaceInput = view.face_input(view.segment)
	LapSpy_room_cliffs.lap("room_cliffs:93")
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	LapSpy_room_cliffs.lap("room_cliffs:94")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_cliffs.lap("room_cliffs:95")
	var least: float = CLIFF_LOOK_LEAST if ElevationRead.water_level(layout, view.id) else LIP_LEAST
	LapSpy_room_cliffs.lap("room_cliffs:96")
	for stretch: Vector2 in spans[side]:
		LapSpy_room_cliffs.lap("room_cliffs:97")
		if stretch.y - stretch.x > 0.001 or absf(absf(stretch.x) - half) > 0.001:
			LapSpy_room_cliffs.lap("room_cliffs:98")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:99")
		var corner := Vector3(view.normals[side].x * half, 0.0, stretch.x)
		LapSpy_room_cliffs.lap("room_cliffs:100")
		var along_side := Vector3(0.0, 0.0, -signf(stretch.x))
		LapSpy_room_cliffs.lap("room_cliffs:101")
		var along_other: Vector3 = -view.normals[side]
		LapSpy_room_cliffs.lap("room_cliffs:102")
		var points: Array[Vector3] = []
		LapSpy_room_cliffs.lap("room_cliffs:103")
		var owns: Array[float] = []
		LapSpy_room_cliffs.lap("room_cliffs:104")
		var lands: Array[float] = []
		LapSpy_room_cliffs.lap("room_cliffs:105")
		var apart: float = 0.0
		LapSpy_room_cliffs.lap("room_cliffs:106")
		for k: int in range(7):
			LapSpy_room_cliffs.lap("room_cliffs:107")
			var angle: float = k * PI / 12.0
			LapSpy_room_cliffs.lap("room_cliffs:108")
			var way: Vector3 = along_side * cos(angle) + along_other * sin(angle)
			LapSpy_room_cliffs.lap("room_cliffs:109")
			var reach: float = 0.0
			LapSpy_room_cliffs.lap("room_cliffs:110")
			for step: int in range(15):
				LapSpy_room_cliffs.lap("room_cliffs:111")
				reach = step * 0.3
				LapSpy_room_cliffs.lap("room_cliffs:112")
				var p: Vector3 = corner + way * reach
				LapSpy_room_cliffs.lap("room_cliffs:113")
				if RoomFaces.face_to_land(spans, Vector2(p.x, p.z)) >= ReliefMaths.edge_reach(origin + Vector2(p.x, p.z)) - 0.001:
					LapSpy_room_cliffs.lap("room_cliffs:114")
					break
			LapSpy_room_cliffs.lap("room_cliffs:115")
			if k == 0 or k == 6:
				LapSpy_room_cliffs.lap("room_cliffs:116")
				var broken: float = RoomFaces.face_break(input, spans, Vector2(corner.x, corner.z), corner, way, along_other if k == 0 else along_side)
				LapSpy_room_cliffs.lap("room_cliffs:117")
				if broken > 0.0:
					LapSpy_room_cliffs.lap("room_cliffs:118")
					reach = broken + 0.15
			LapSpy_room_cliffs.lap("room_cliffs:119")
			var at: Vector3 = corner + way * maxf(reach - 0.15, 0.0)
			LapSpy_room_cliffs.lap("room_cliffs:120")
			points.append(at)
			LapSpy_room_cliffs.lap("room_cliffs:121")
			owns.append(input.floor_at(at))
			LapSpy_room_cliffs.lap("room_cliffs:122")
			lands.append(RoomFaces.face_land(input, at))
			LapSpy_room_cliffs.lap("room_cliffs:123")
			apart = maxf(apart, absf(owns[k] - lands[k]))
		LapSpy_room_cliffs.lap("room_cliffs:124")
		if apart < least:
			LapSpy_room_cliffs.lap("room_cliffs:125")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:126")
		var tool := SurfaceTool.new()
		LapSpy_room_cliffs.lap("room_cliffs:127")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_room_cliffs.lap("room_cliffs:128")
		var rng := RandomNumberGenerator.new()
		LapSpy_room_cliffs.lap("room_cliffs:129")
		rng.seed = ("%s:corner-lip:%d:%d" % [view.id, side, roundi(stretch.x)]).hash()
		LapSpy_room_cliffs.lap("room_cliffs:130")
		var columns: Array[Array] = []
		LapSpy_room_cliffs.lap("room_cliffs:131")
		for k: int in range(7):
			LapSpy_room_cliffs.lap("room_cliffs:132")
			var inward: Vector3 = (points[k] - corner).normalized() if points[k].distance_to(corner) > 0.01 else (along_side + along_other).normalized()
			LapSpy_room_cliffs.lap("room_cliffs:133")
			var low: float = minf(owns[k], lands[k])
			LapSpy_room_cliffs.lap("room_cliffs:134")
			var high: float = maxf(owns[k], lands[k])
			LapSpy_room_cliffs.lap("room_cliffs:135")
			var gap: float = high - low
			LapSpy_room_cliffs.lap("room_cliffs:136")
			var floor_over: bool = owns[k] > lands[k]
			LapSpy_room_cliffs.lap("room_cliffs:137")
			var out: Vector3 = -inward if floor_over else inward
			LapSpy_room_cliffs.lap("room_cliffs:138")
			var foot: float = minf(0.25 * gap, 1.2)
			LapSpy_room_cliffs.lap("room_cliffs:139")
			var column: Array[Vector3] = []
			LapSpy_room_cliffs.lap("room_cliffs:140")
			column.append(points[k] + out * (foot + 0.3) + Vector3.UP * (low - 0.3 - 0.4 * foot))
			LapSpy_room_cliffs.lap("room_cliffs:141")
			column.append(points[k] + out * foot * rng.randf_range(0.5, 1.0) + Vector3.UP * lerpf(low, high, 0.35))
			LapSpy_room_cliffs.lap("room_cliffs:142")
			column.append(points[k] + out * foot * rng.randf_range(0.0, 0.4) + Vector3.UP * lerpf(low, high, 0.75))
			LapSpy_room_cliffs.lap("room_cliffs:143")
			column.append(points[k] + Vector3.UP * (high + minf(0.25 * gap, 0.3) * rng.randf_range(0.2, 1.0)))
			LapSpy_room_cliffs.lap("room_cliffs:144")
			column.append(points[k] - out * 1.1 + Vector3.UP * (high - 0.06))
			LapSpy_room_cliffs.lap("room_cliffs:145")
			columns.append(column)
		LapSpy_room_cliffs.lap("room_cliffs:146")
		var triangles: int = 0
		LapSpy_room_cliffs.lap("room_cliffs:147")
		for k: int in range(6):
			LapSpy_room_cliffs.lap("room_cliffs:148")
			if absf(owns[k] - lands[k]) < FACE_LEAST and absf(owns[k + 1] - lands[k + 1]) < FACE_LEAST:
				LapSpy_room_cliffs.lap("room_cliffs:149")
				continue
			LapSpy_room_cliffs.lap("room_cliffs:150")
			var floor_over: bool = (owns[k] - lands[k]) + (owns[k + 1] - lands[k + 1]) > 0.0
			LapSpy_room_cliffs.lap("room_cliffs:151")
			var middle: Vector3 = (points[k] + points[k + 1]) * 0.5
			LapSpy_room_cliffs.lap("room_cliffs:152")
			var seen_from: Vector3 = (corner - middle).normalized() if floor_over else (middle - corner).normalized()
			LapSpy_room_cliffs.lap("room_cliffs:153")
			for row: int in range(4):
				LapSpy_room_cliffs.lap("room_cliffs:154")
				var a: Vector3 = columns[k][row]
				LapSpy_room_cliffs.lap("room_cliffs:155")
				var b: Vector3 = columns[k + 1][row]
				LapSpy_room_cliffs.lap("room_cliffs:156")
				var d: Vector3 = columns[k][row + 1]
				LapSpy_room_cliffs.lap("room_cliffs:157")
				var e: Vector3 = columns[k + 1][row + 1]
				LapSpy_room_cliffs.lap("room_cliffs:158")
				for triangle: Array in [[a, b, e], [a, e, d]]:
					LapSpy_room_cliffs.lap("room_cliffs:159")
					var p0: Vector3 = triangle[0]
					LapSpy_room_cliffs.lap("room_cliffs:160")
					var p1: Vector3 = triangle[1]
					LapSpy_room_cliffs.lap("room_cliffs:161")
					var p2: Vector3 = triangle[2]
					LapSpy_room_cliffs.lap("room_cliffs:162")
					if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
						LapSpy_room_cliffs.lap("room_cliffs:163")
						continue
					LapSpy_room_cliffs.lap("room_cliffs:164")
					var front: Vector3 = Vector3.UP if row == 3 else seen_from + Vector3.UP * 0.2
					LapSpy_room_cliffs.lap("room_cliffs:165")
					if (p2 - p0).cross(p1 - p0).dot(front) < 0.0:
						LapSpy_room_cliffs.lap("room_cliffs:166")
						var swap: Vector3 = p1
						LapSpy_room_cliffs.lap("room_cliffs:167")
						p1 = p2
						LapSpy_room_cliffs.lap("room_cliffs:168")
						p2 = swap
					LapSpy_room_cliffs.lap("room_cliffs:169")
					var shade: float = rng.randf_range(0.8, 1.0)
					LapSpy_room_cliffs.lap("room_cliffs:170")
					var lit: Vector3 = RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized())
					LapSpy_room_cliffs.lap("room_cliffs:171")
					tool.set_normal(lit)
					LapSpy_room_cliffs.lap("room_cliffs:172")
					tool.set_color(cliff_colour(shade, relief_normal((p2 - p0).cross(p1 - p0).normalized(), lean_of(cliff_steep(apart / (2.0 * CLIFF_LEAN_ACROSS)))), 1.0, clampf((apart - CLIFF_TONE.x) / (CLIFF_TONE.y - CLIFF_TONE.x), 0.0, 1.0) if apart > CLIFF_TONE.x else -1.0))
					LapSpy_room_cliffs.lap("room_cliffs:173")
					for point: Vector3 in [p0, p1, p2]:
						LapSpy_room_cliffs.lap("room_cliffs:174")
						tool.add_vertex(point)
					LapSpy_room_cliffs.lap("room_cliffs:175")
					triangles += 1
		LapSpy_room_cliffs.lap("room_cliffs:176")
		if triangles == 0:
			LapSpy_room_cliffs.lap("room_cliffs:177")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:178")
		var holder := Node3D.new()
		LapSpy_room_cliffs.lap("room_cliffs:179")
		holder.name = "CornerLip%d%s" % [side, "n" if stretch.x < 0.0 else "s"]
		LapSpy_room_cliffs.lap("room_cliffs:180")
		holder.set_meta("face_rise", apart)
		LapSpy_room_cliffs.lap("room_cliffs:181")
		var node := MeshInstance3D.new()
		LapSpy_room_cliffs.lap("room_cliffs:182")
		node.name = "Rock"
		LapSpy_room_cliffs.lap("room_cliffs:183")
		SightLand.mark(node)
		LapSpy_room_cliffs.lap("room_cliffs:184")
		node.mesh = GpuReadback.made(tool)
		LapSpy_room_cliffs.lap("room_cliffs:185")
		DrawReach.none(node)
		LapSpy_room_cliffs.lap("room_cliffs:186")
		node.material_override = view.face_material(false, apart > CLIFF_TONE.x)
		LapSpy_room_cliffs.lap("room_cliffs:187")
		holder.add_child(node)
		LapSpy_room_cliffs.lap("room_cliffs:188")
		RoomGroundFrame.ground_node(view).add_child(holder)

const CORNER_MASS: int = 9

static func build_corner_masses(view: MapRoomView) -> void:
	LapSpy_room_cliffs.lap("room_cliffs:193")
	if view._catalogue == null or view._overlay == null or view.miniature or view.aloft or view.bridge or view.surfaced or view.side_steps.size() < 4 or view.wall_groups.size() < 4:
		LapSpy_room_cliffs.lap("room_cliffs:194")
		return
	LapSpy_room_cliffs.lap("room_cliffs:195")
	var layout: MapLayout = view._catalogue.layout
	LapSpy_room_cliffs.lap("room_cliffs:196")
	var cell: Vector3i = view.cell()
	LapSpy_room_cliffs.lap("room_cliffs:197")
	var input: FaceInput = view.face_input(view.segment)
	LapSpy_room_cliffs.lap("room_cliffs:198")
	for corner: int in range(4):
		LapSpy_room_cliffs.lap("room_cliffs:199")
		var at2: Vector2 = GroundKinds.CORNER_POINTS[corner]
		LapSpy_room_cliffs.lap("room_cliffs:200")
		var side_x: int = 0 if at2.x < 0.0 else 2
		LapSpy_room_cliffs.lap("room_cliffs:201")
		var side_y: int = 1 if at2.y < 0.0 else 3
		LapSpy_room_cliffs.lap("room_cliffs:202")
		if int((view.side_steps[side_x] as Dictionary).get("cliffed", 0)) <= 0 or int((view.side_steps[side_y] as Dictionary).get("cliffed", 0)) <= 0:
			LapSpy_room_cliffs.lap("room_cliffs:203")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:204")
		var hip_x: Dictionary = corner_hip(view, side_x, 0 if at2.y < 0.0 else 1)
		LapSpy_room_cliffs.lap("room_cliffs:205")
		var hip_y: Dictionary = corner_hip(view, side_y, 0 if at2.x < 0.0 else 1)
		LapSpy_room_cliffs.lap("room_cliffs:206")
		if hip_x.is_empty() or hip_y.is_empty():
			LapSpy_room_cliffs.lap("room_cliffs:207")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:208")
		var diagonal: Vector3i = cell + GroundKinds.CORNER_WAYS[corner]
		LapSpy_room_cliffs.lap("room_cliffs:209")
		var there: Array = layout.rooms_at(MapLayout.WORLD, diagonal)
		LapSpy_room_cliffs.lap("room_cliffs:210")
		if there.size() > 1 or (there.size() == 1 and layout.ground.room_floor(view.id) - layout.ground.room_floor(str(there[0])) <= CLIFF_LOOK_LEAST) \
				or (there.is_empty() and not GroundHeight.open_cell(layout, diagonal)):
			LapSpy_room_cliffs.lap("room_cliffs:212")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:213")
		var corner_at := Vector3(at2.x, 0.0, at2.y)
		LapSpy_room_cliffs.lap("room_cliffs:214")
		var hip: Vector3 = hip_x["top"]
		LapSpy_room_cliffs.lap("room_cliffs:215")
		var top: float = maxf(float(hip_x["rim"]), float(hip_y["rim"]))
		LapSpy_room_cliffs.lap("room_cliffs:216")
		var out_x: Vector3 = view.normals[side_x]
		LapSpy_room_cliffs.lap("room_cliffs:217")
		var out_y: Vector3 = view.normals[side_y]
		LapSpy_room_cliffs.lap("room_cliffs:218")
		var world := Vector2(cell.x * Grid.SIZE + at2.x, -cell.y * Grid.SIZE + at2.y)
		LapSpy_room_cliffs.lap("room_cliffs:219")
		var reach: float = ReliefMaths.toe_reach(world, GroundKinds.LAND_PAST)
		LapSpy_room_cliffs.lap("room_cliffs:220")
		var rng := RandomNumberGenerator.new()
		LapSpy_room_cliffs.lap("room_cliffs:221")
		rng.seed = ("corner-mass:%d:%d" % [roundi(world.x), roundi(world.y)]).hash()
		LapSpy_room_cliffs.lap("room_cliffs:222")
		var swell: float = rng.randf_range(0.05, 0.3)
		LapSpy_room_cliffs.lap("room_cliffs:223")
		var hip_in: float = maxf((corner_at - hip).dot(out_x), 0.0)
		LapSpy_room_cliffs.lap("room_cliffs:224")
		var grounds: Dictionary = {}
		LapSpy_room_cliffs.lap("room_cliffs:225")
		var lows: Array[float] = []
		LapSpy_room_cliffs.lap("room_cliffs:226")
		var toes: Array[Vector3] = []
		LapSpy_room_cliffs.lap("room_cliffs:227")
		var highest: float = 0.0
		LapSpy_room_cliffs.lap("room_cliffs:228")
		for k: int in range(CORNER_MASS):
			LapSpy_room_cliffs.lap("room_cliffs:229")
			var angle: float = deg_to_rad(-15.0 + 120.0 * k / float(CORNER_MASS - 1))
			LapSpy_room_cliffs.lap("room_cliffs:230")
			var way: Vector3 = out_x * cos(angle) + out_y * sin(angle)
			LapSpy_room_cliffs.lap("room_cliffs:231")
			var between: float = clampf(sin(2.0 * angle), 0.0, 1.0)
			LapSpy_room_cliffs.lap("room_cliffs:232")
			var steep: float = lerpf(minf(reach, maxf(RoomFaces.CLIFF_STEEP.x * float(hip_x["gap"]) - hip_in, RoomFaces.CLIFF_STEEP.y)), minf(reach, maxf(RoomFaces.CLIFF_STEEP.x * float(hip_y["gap"]) - hip_in, RoomFaces.CLIFF_STEEP.y)),
				clampf(angle / (PI / 2.0), 0.0, 1.0))
			LapSpy_room_cliffs.lap("room_cliffs:234")
			var out: float = steep * (1.0 + swell * between) * (0.8 if angle < 0.0 or angle > PI / 2.0 else 1.0)
			LapSpy_room_cliffs.lap("room_cliffs:235")
			var toe: Vector3 = corner_at + way * out
			LapSpy_room_cliffs.lap("room_cliffs:236")
			var ground: float = corner_ground(input, toe, grounds)
			LapSpy_room_cliffs.lap("room_cliffs:237")
			toes.append(toe)
			LapSpy_room_cliffs.lap("room_cliffs:238")
			lows.append(ground)
			LapSpy_room_cliffs.lap("room_cliffs:239")
			highest = maxf(highest, top - ground)
		LapSpy_room_cliffs.lap("room_cliffs:240")
		if highest < FACE_END_RIB:
			LapSpy_room_cliffs.lap("room_cliffs:241")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:242")
		var toned: bool = highest > CLIFF_TONE.x
		LapSpy_room_cliffs.lap("room_cliffs:243")
		var tone: float = clampf((highest - CLIFF_TONE.x) / (CLIFF_TONE.y - CLIFF_TONE.x), 0.0, 1.0) if toned else -1.0
		LapSpy_room_cliffs.lap("room_cliffs:244")
		var light: float = (float(hip_x["light"]) + float(hip_y["light"])) * 0.5
		LapSpy_room_cliffs.lap("room_cliffs:245")
		var rows: int = clampi(ceili(highest / CLIFF_ROW), 3, CLIFF_ROWS_MOST)
		LapSpy_room_cliffs.lap("room_cliffs:246")
		var columns: Array[Array] = []
		LapSpy_room_cliffs.lap("room_cliffs:247")
		for k: int in range(CORNER_MASS):
			LapSpy_room_cliffs.lap("room_cliffs:248")
			var column: Array[Vector3] = []
			LapSpy_room_cliffs.lap("room_cliffs:249")
			var low: float = lows[k]
			LapSpy_room_cliffs.lap("room_cliffs:250")
			column.append(Vector3(toes[k].x, low - 0.25, toes[k].z))
			LapSpy_room_cliffs.lap("room_cliffs:251")
			for row: int in range(1, rows + 1):
				LapSpy_room_cliffs.lap("room_cliffs:252")
				var t: float = clampf((row + (rng.randf_range(-0.3, 0.3) if row < rows else 0.0)) / rows, 0.0, 1.0)
				LapSpy_room_cliffs.lap("room_cliffs:253")
				var lean: float = pow(1.0 - t, 1.3) * (1.0 + rng.randf_range(-0.12, 0.12) * (1.0 - t))
				LapSpy_room_cliffs.lap("room_cliffs:254")
				column.append(Vector3(lerpf(hip.x, toes[k].x, lean), lerpf(low, top, t), lerpf(hip.z, toes[k].z, lean)))
			LapSpy_room_cliffs.lap("room_cliffs:255")
			columns.append(column)
		LapSpy_room_cliffs.lap("room_cliffs:256")
		var tool := SurfaceTool.new()
		LapSpy_room_cliffs.lap("room_cliffs:257")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_room_cliffs.lap("room_cliffs:258")
		var triangles: int = 0
		LapSpy_room_cliffs.lap("room_cliffs:259")
		for k: int in range(CORNER_MASS - 1):
			LapSpy_room_cliffs.lap("room_cliffs:260")
			for row: int in range(rows):
				LapSpy_room_cliffs.lap("room_cliffs:261")
				var a: Vector3 = columns[k][row]
				LapSpy_room_cliffs.lap("room_cliffs:262")
				var b: Vector3 = columns[k + 1][row]
				LapSpy_room_cliffs.lap("room_cliffs:263")
				var d: Vector3 = columns[k][row + 1]
				LapSpy_room_cliffs.lap("room_cliffs:264")
				var e: Vector3 = columns[k + 1][row + 1]
				LapSpy_room_cliffs.lap("room_cliffs:265")
				for triangle: Array in ([[a, b, e], [a, e, d]] if rng.randi() % 2 == 0 else [[a, b, d], [b, e, d]]):
					LapSpy_room_cliffs.lap("room_cliffs:266")
					var p0: Vector3 = triangle[0]
					LapSpy_room_cliffs.lap("room_cliffs:267")
					var p1: Vector3 = triangle[1]
					LapSpy_room_cliffs.lap("room_cliffs:268")
					var p2: Vector3 = triangle[2]
					LapSpy_room_cliffs.lap("room_cliffs:269")
					if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
						LapSpy_room_cliffs.lap("room_cliffs:270")
						continue
					LapSpy_room_cliffs.lap("room_cliffs:271")
					var centre: Vector3 = (p0 + p1 + p2) / 3.0
					LapSpy_room_cliffs.lap("room_cliffs:272")
					var outward: Vector3 = Vector3(centre.x - hip.x, 0.0, centre.z - hip.z).normalized() + Vector3.UP * 0.3
					LapSpy_room_cliffs.lap("room_cliffs:273")
					if (p2 - p0).cross(p1 - p0).dot(outward) < 0.0:
						LapSpy_room_cliffs.lap("room_cliffs:274")
						var swap: Vector3 = p1
						LapSpy_room_cliffs.lap("room_cliffs:275")
						p1 = p2
						LapSpy_room_cliffs.lap("room_cliffs:276")
						p2 = swap
					LapSpy_room_cliffs.lap("room_cliffs:277")
					var own: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
					LapSpy_room_cliffs.lap("room_cliffs:278")
					var shade: float = rng.randf_range(0.82, 1.0) * lerpf(CLIFF_FOOT_SHADE, 1.0, minf(1.0, (row + 0.5) / rows))
					LapSpy_room_cliffs.lap("room_cliffs:279")
					tool.set_normal(RoomWaysBuilder.lit_normal(own))
					LapSpy_room_cliffs.lap("room_cliffs:280")
					tool.set_color(cliff_colour(shade, relief_normal(own, maxf(float(hip_x["lean"]), float(hip_y["lean"]))), light, tone))
					LapSpy_room_cliffs.lap("room_cliffs:281")
					for point: Vector3 in [p0, p1, p2]:
						LapSpy_room_cliffs.lap("room_cliffs:282")
						tool.add_vertex(point)
					LapSpy_room_cliffs.lap("room_cliffs:283")
					triangles += 1
		LapSpy_room_cliffs.lap("room_cliffs:284")
		if triangles == 0:
			LapSpy_room_cliffs.lap("room_cliffs:285")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:286")
		var holder := Node3D.new()
		LapSpy_room_cliffs.lap("room_cliffs:287")
		holder.name = "CornerMass%d" % corner
		LapSpy_room_cliffs.lap("room_cliffs:288")
		holder.set_meta("face_rise", highest)
		LapSpy_room_cliffs.lap("room_cliffs:289")
		holder.set_meta("mass_toes", PackedVector3Array(toes))
		LapSpy_room_cliffs.lap("room_cliffs:290")
		var node := MeshInstance3D.new()
		LapSpy_room_cliffs.lap("room_cliffs:291")
		node.name = "Rock"
		LapSpy_room_cliffs.lap("room_cliffs:292")
		SightLand.mark(node)
		LapSpy_room_cliffs.lap("room_cliffs:293")
		node.mesh = GpuReadback.made(tool)
		LapSpy_room_cliffs.lap("room_cliffs:294")
		DrawReach.none(node)
		LapSpy_room_cliffs.lap("room_cliffs:295")
		node.material_override = view.face_material(false, toned)
		LapSpy_room_cliffs.lap("room_cliffs:296")
		holder.add_child(node)
		LapSpy_room_cliffs.lap("room_cliffs:297")
		RoomGroundFrame.ground_node(view).add_child(holder)

static func corner_hip(view: MapRoomView, side: int, end: int) -> Dictionary:
	LapSpy_room_cliffs.lap("room_cliffs:300")
	for holder: Node in (view.ground_sides[side].get_children() if view.ground_sides[side] != null else []):
		LapSpy_room_cliffs.lap("room_cliffs:301")
		if str(holder.name).begins_with("Face") and holder is FaceHolder and not (holder as FaceHolder).hips.is_empty():
			LapSpy_room_cliffs.lap("room_cliffs:302")
			return (holder as FaceHolder).hips.get(end, {})
	LapSpy_room_cliffs.lap("room_cliffs:303")
	return {}

static func corner_ground(input: FaceInput, point: Vector3, known: Dictionary) -> float:
	LapSpy_room_cliffs.lap("room_cliffs:306")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_cliffs.lap("room_cliffs:307")
	var east: int = floori((point.x + half) / Grid.SIZE)
	LapSpy_room_cliffs.lap("room_cliffs:308")
	var south: int = floori((point.z + half) / Grid.SIZE)
	LapSpy_room_cliffs.lap("room_cliffs:309")
	if east == 0 and south == 0:
		LapSpy_room_cliffs.lap("room_cliffs:310")
		return input.floor_at(point)
	LapSpy_room_cliffs.lap("room_cliffs:311")
	var layout: MapLayout = input.catalogue.layout
	LapSpy_room_cliffs.lap("room_cliffs:312")
	var there: Array = layout.rooms_at(MapLayout.WORLD, input.cell() + Vector3i(east, -south, 0))
	LapSpy_room_cliffs.lap("room_cliffs:313")
	if there.size() != 1 or not layout.ground.land_cell(str(there[0])):
		LapSpy_room_cliffs.lap("room_cliffs:314")
		return RoomFaces.face_land(input, point)
	LapSpy_room_cliffs.lap("room_cliffs:315")
	var other: String = str(there[0])
	LapSpy_room_cliffs.lap("room_cliffs:316")
	if not known.has(other):
		LapSpy_room_cliffs.lap("room_cliffs:317")
		var indoor: bool = BakedRooms.indoor(input.catalogue, other)
		LapSpy_room_cliffs.lap("room_cliffs:318")
		known[other] = [input.catalogue.layout.ground.relief(other),
			PackedFloat32Array() if indoor or layout.realised(other) else input.catalogue.layout.ground.edge(other)]
	LapSpy_room_cliffs.lap("room_cliffs:320")
	return layout.ground.room_floor(other) - layout.ground.room_floor(input.id) + GroundHeight.room_drawn_at(known[other][0], known[other][1],
		Vector2(point.x - east * Grid.SIZE, point.z - south * Grid.SIZE))

static func cliff_rows(input: FaceInput, side: int, plane: Vector3, step: Dictionary, rise: float, grounds: Array = []) -> FaceRows:
	LapSpy_room_cliffs.lap("room_cliffs:324")
	if grounds.is_empty():
		LapSpy_room_cliffs.lap("room_cliffs:325")
		grounds = RoomFaces.face_grounds(input, side, plane, step, rise)
	LapSpy_room_cliffs.lap("room_cliffs:326")
	var owns: PackedFloat32Array = grounds[0]
	LapSpy_room_cliffs.lap("room_cliffs:327")
	var theirses: PackedFloat32Array = grounds[1]
	LapSpy_room_cliffs.lap("room_cliffs:328")
	var points: PackedVector3Array = grounds[2]
	LapSpy_room_cliffs.lap("room_cliffs:329")
	var spreads: PackedFloat32Array = grounds[3]
	LapSpy_room_cliffs.lap("room_cliffs:330")
	var breaks: PackedInt32Array = grounds[5]
	LapSpy_room_cliffs.lap("room_cliffs:331")
	var gone: Vector4 = grounds[6]
	LapSpy_room_cliffs.lap("room_cliffs:332")
	var cliffed: bool = grounds.size() > 7
	LapSpy_room_cliffs.lap("room_cliffs:333")
	var lines: PackedFloat32Array = grounds[7] if cliffed else PackedFloat32Array()
	LapSpy_room_cliffs.lap("room_cliffs:334")
	var knees: PackedFloat32Array = grounds[8] if grounds.size() > 8 else PackedFloat32Array()
	LapSpy_room_cliffs.lap("room_cliffs:335")
	var toes := PackedVector3Array()
	LapSpy_room_cliffs.lap("room_cliffs:336")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_cliffs.lap("room_cliffs:337")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_cliffs.lap("room_cliffs:338")
	var opened: Array[Vector3] = RoomFaces.face_openings(step, plane, tangent)
	LapSpy_room_cliffs.lap("room_cliffs:339")
	var footed: Array[Vector3] = RoomFaces.face_openings(step, plane, tangent, "footing", 0.0)
	LapSpy_room_cliffs.lap("room_cliffs:340")
	var run: float = tangent.x + tangent.z
	LapSpy_room_cliffs.lap("room_cliffs:341")
	var key: String = input.edge_key(side)
	LapSpy_room_cliffs.lap("room_cliffs:342")
	var height: float = absf(RoomFaces.face_gap(step, rise, grounds))
	LapSpy_room_cliffs.lap("room_cliffs:343")
	var land: bool = str(step.get("room", "")).is_empty()
	LapSpy_room_cliffs.lap("room_cliffs:344")
	var over_fall: bool = not cliffed and not land and input.catalogue != null and not input.id.is_empty() \
		and StoreyRead.fall_across(input.catalogue.layout, input.id, str(step["room"]))
	LapSpy_room_cliffs.lap("room_cliffs:346")
	var shaft: ShaftOutline = null
	LapSpy_room_cliffs.lap("room_cliffs:347")
	var stands: Vector3i = input.piece_cell()
	LapSpy_room_cliffs.lap("room_cliffs:348")
	var centre := Vector2(input.cell().x, -input.cell().y) * Grid.SIZE
	LapSpy_room_cliffs.lap("room_cliffs:349")
	if over_fall:
		LapSpy_room_cliffs.lap("room_cliffs:350")
		shaft = ShaftOutline.beside(input.catalogue, input.catalogue.layout.frame_of(input.id), stands, normal)
		LapSpy_room_cliffs.lap("room_cliffs:351")
		points = points.duplicate()
	LapSpy_room_cliffs.lap("room_cliffs:352")
	var look: String = RoomFaces.face_look(step, height)
	LapSpy_room_cliffs.lap("room_cliffs:353")
	if look.is_empty():
		LapSpy_room_cliffs.lap("room_cliffs:354")
		look = "crag"
	LapSpy_room_cliffs.lap("room_cliffs:355")
	var benches: int = mini(3, floori(height / CLIFF_BENCH_EVERY)) if look == "cliff" else 0
	LapSpy_room_cliffs.lap("room_cliffs:356")
	var per_bench: int = maxi(1, roundi(float(clampi(ceili(height / CLIFF_ROW), 3, CLIFF_ROWS_MOST)) / (benches + 1)))
	LapSpy_room_cliffs.lap("room_cliffs:357")
	var tread: float = clampf(0.3 + 0.02 * height, 0.4, 0.7)
	LapSpy_room_cliffs.lap("room_cliffs:358")
	var runs_on: Vector2 = step.get("runs_on", Vector2.ZERO)
	LapSpy_room_cliffs.lap("room_cliffs:359")
	var foot: Vector2 = step.get("foot", Vector2(-GroundKinds.LAND_PAST, GroundKinds.LAND_PAST))
	LapSpy_room_cliffs.lap("room_cliffs:360")
	if cliffed:
		LapSpy_room_cliffs.lap("room_cliffs:361")
		runs_on = Vector2(1.0 if foot.x < -Grid.SIZE else 0.0, 1.0 if foot.y > Grid.SIZE else 0.0)
	LapSpy_room_cliffs.lap("room_cliffs:362")
	var end_kinds: Vector2i = step.get("ends", Vector2i.ZERO) if cliffed else Vector2i.ZERO
	LapSpy_room_cliffs.lap("room_cliffs:363")
	var meets: Vector2 = step.get("meets", Vector2.ZERO)
	LapSpy_room_cliffs.lap("room_cliffs:364")
	if not cliffed:
		LapSpy_room_cliffs.lap("room_cliffs:365")
		runs_on = Vector2(maxf(runs_on.x, meets.x), maxf(runs_on.y, meets.y))
	LapSpy_room_cliffs.lap("room_cliffs:366")
	var toned: bool = height > CLIFF_TONE.x
	LapSpy_room_cliffs.lap("room_cliffs:367")
	var dresses: bool = rise < 0.0 and input.catalogue != null and not input.id.is_empty() \
		and input.catalogue.layout.terrain_of(input.id) in ["CITY", "ROAD"]
	LapSpy_room_cliffs.lap("room_cliffs:369")
	var downs: Array[bool] = []
	LapSpy_room_cliffs.lap("room_cliffs:370")
	var row: Array = RoomFaces.face_row(input, side)
	LapSpy_room_cliffs.lap("room_cliffs:371")
	var middle: float = row[1]
	LapSpy_room_cliffs.lap("room_cliffs:372")
	var waves := RandomNumberGenerator.new()
	LapSpy_room_cliffs.lap("room_cliffs:373")
	waves.seed = (str(row[0]) + ":cliff").hash()
	LapSpy_room_cliffs.lap("room_cliffs:374")
	var phases: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:375")
	for i: int in range(16):
		LapSpy_room_cliffs.lap("room_cliffs:376")
		phases.append(waves.randf_range(0.0, TAU))
	LapSpy_room_cliffs.lap("room_cliffs:377")
	var streak_seed: String = str(row[0]) + ":streak"
	LapSpy_room_cliffs.lap("room_cliffs:378")
	var tones: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:379")
	var lights: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:380")
	var leans: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:381")
	var steeps: Vector3 = cliff_steeps(input, side, int(step.get("cliffed", 0)), plane) if cliffed else Vector3.ZERO
	LapSpy_room_cliffs.lap("room_cliffs:382")
	var ends := RandomNumberGenerator.new()
	LapSpy_room_cliffs.lap("room_cliffs:383")
	ends.seed = (key + ":cliff").hash()
	LapSpy_room_cliffs.lap("room_cliffs:384")
	var end_width: float = ends.randf_range(1.0, 2.5)
	LapSpy_room_cliffs.lap("room_cliffs:385")
	var columns: Array[Array] = []
	LapSpy_room_cliffs.lap("room_cliffs:386")
	var shades: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:387")
	var looks: Array[Vector3] = []
	LapSpy_room_cliffs.lap("room_cliffs:388")
	var gaps: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:389")
	var rims: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:390")
	var first_at: float = -Grid.SIZE / 2.0 if cliffed else (points[0 if run > 0.0 else 16] - plane).dot(tangent) * run
	LapSpy_room_cliffs.lap("room_cliffs:391")
	var last_at: float = Grid.SIZE / 2.0 if cliffed else (points[16 if run > 0.0 else 0] - plane).dot(tangent) * run
	LapSpy_room_cliffs.lap("room_cliffs:392")
	for step_along: int in range(17):
		LapSpy_room_cliffs.lap("room_cliffs:393")
		var index: int = step_along if run > 0.0 else 16 - step_along
		LapSpy_room_cliffs.lap("room_cliffs:394")
		var map_along: int = -8 + step_along
		LapSpy_room_cliffs.lap("room_cliffs:395")
		var at: Vector3 = points[index]
		LapSpy_room_cliffs.lap("room_cliffs:396")
		var line_at: Vector3 = plane + tangent * lines[index] if cliffed else at
		LapSpy_room_cliffs.lap("room_cliffs:397")
		var map_at: float = (line_at - plane).dot(tangent) * run
		LapSpy_room_cliffs.lap("room_cliffs:398")
		var on_line: float = middle + map_at
		LapSpy_room_cliffs.lap("room_cliffs:399")
		var jamb: float = RoomFaces.face_jamb(opened, (at - plane).dot(tangent))
		LapSpy_room_cliffs.lap("room_cliffs:400")
		if not is_nan(jamb):
			LapSpy_room_cliffs.lap("room_cliffs:401")
			map_along = roundi(jamb * run)
		LapSpy_room_cliffs.lap("room_cliffs:402")
		var own: float = owns[index]
		LapSpy_room_cliffs.lap("room_cliffs:403")
		var theirs: float = theirses[index]
		LapSpy_room_cliffs.lap("room_cliffs:404")
		var low: float = minf(own, theirs)
		LapSpy_room_cliffs.lap("room_cliffs:405")
		var high: float = maxf(own, theirs)
		LapSpy_room_cliffs.lap("room_cliffs:406")
		var gap: float = high - low
		LapSpy_room_cliffs.lap("room_cliffs:407")
		var spread: float = (spreads[index] + 0.4) * clampf(gap / 0.5, 0.0, 1.0) if not spreads.is_empty() else 0.0
		LapSpy_room_cliffs.lap("room_cliffs:408")
		var toward: Vector3 = -normal if theirs > own else normal
		LapSpy_room_cliffs.lap("room_cliffs:409")
		looks.append(toward)
		LapSpy_room_cliffs.lap("room_cliffs:410")
		gaps.append(gap)
		LapSpy_room_cliffs.lap("room_cliffs:411")
		downs.append(theirs <= own)
		LapSpy_room_cliffs.lap("room_cliffs:412")
		tones.append(clampf((maxf(gap, CLIFF_TONE_WHOLE * height) - CLIFF_TONE.x) / (CLIFF_TONE.y - CLIFF_TONE.x), 0.0, 1.0) if toned else -1.0)
		LapSpy_room_cliffs.lap("room_cliffs:413")
		lights.append(row_light(on_line, phases[13], streak_seed))
		LapSpy_room_cliffs.lap("room_cliffs:414")
		if cliffed:
			LapSpy_room_cliffs.lap("room_cliffs:415")
			var from_first: float = map_at + Grid.SIZE / 2.0
			LapSpy_room_cliffs.lap("room_cliffs:416")
			leans.append(lean_of(maxf(steeps.z, maxf(steeps.x * (1.0 - smoothstep(0.0, CLIFF_LEAN_REACH, from_first)),
				steeps.y * (1.0 - smoothstep(0.0, CLIFF_LEAN_REACH, Grid.SIZE - from_first))))))
		else:
			LapSpy_room_cliffs.lap("room_cliffs:419")
			leans.append(lean_of(cliff_steep(land_lean(input, at, normal))) if land and RoomFaces.land_read(input) else CLIFF_LEAN_ROW)
		LapSpy_room_cliffs.lap("room_cliffs:420")
		var falls: bool = over_fall and own > theirs
		LapSpy_room_cliffs.lap("room_cliffs:421")
		var reach: float = clampf(CLIFF_REACH.x + CLIFF_REACH.y * gap, 1.0, CLIFF_REACH.z)
		LapSpy_room_cliffs.lap("room_cliffs:422")
		var scree: float = minf(clampf(CLIFF_TALUS.x * gap, CLIFF_TALUS.y, CLIFF_TALUS.z), gap * 0.45)
		LapSpy_room_cliffs.lap("room_cliffs:423")
		if falls:
			LapSpy_room_cliffs.lap("room_cliffs:424")
			reach = minf(reach, FALL_REACH)
			LapSpy_room_cliffs.lap("room_cliffs:425")
			scree = 0.0
		LapSpy_room_cliffs.lap("room_cliffs:426")
		var scree_run: float = minf(1.1 * scree, reach * 0.5)
		LapSpy_room_cliffs.lap("room_cliffs:427")
		var batter: float = lerpf(CLIFF_BATTER.x, CLIFF_BATTER.y, 0.5 + 0.5 * sin(on_line * 0.21 + phases[6]))
		LapSpy_room_cliffs.lap("room_cliffs:428")
		var end_of: int = 0 if step_along < 8 else 1
		LapSpy_room_cliffs.lap("room_cliffs:429")
		var joint: bool = (step_along == 0 or step_along == 16) and runs_on[end_of] > 0.5
		LapSpy_room_cliffs.lap("room_cliffs:430")
		var lean: float = maxf(0.4, reach - scree_run - benches * tread) * batter
		LapSpy_room_cliffs.lap("room_cliffs:431")
		var from_end: float = minf(map_at - first_at, last_at - map_at)
		LapSpy_room_cliffs.lap("room_cliffs:432")
		var closed: float = 1.0 if runs_on[end_of] > 0.5 else smoothstep(0.0, 1.0, from_end / end_width)
		LapSpy_room_cliffs.lap("room_cliffs:433")
		if cliffed:
			LapSpy_room_cliffs.lap("room_cliffs:434")
			var along_side: float = line_at.z if side % 2 == 0 else line_at.x
			LapSpy_room_cliffs.lap("room_cliffs:435")
			closed = smoothstep(0.0, ReliefMaths.CLIFF_CLOSE, minf(along_side - foot.x, foot.y - along_side))
		LapSpy_room_cliffs.lap("room_cliffs:436")
		var full: float = clampf(gap / CLIFF_LOOK_LEAST, 0.0, 1.0) * closed
		LapSpy_room_cliffs.lap("room_cliffs:437")
		var buttress: float = 0.55 + 0.3 * sin(on_line * 0.55 + phases[0]) + 0.15 * sin(on_line * 1.3 + phases[1])
		LapSpy_room_cliffs.lap("room_cliffs:438")
		var crested: bool = not (land and theirs > own)
		LapSpy_room_cliffs.lap("room_cliffs:439")
		var from_low: float = (line_at - plane).dot(tangent) + Grid.SIZE / 2.0
		LapSpy_room_cliffs.lap("room_cliffs:440")
		if (spreads.is_empty() or cliffed) and ((from_low < gone.z or Grid.SIZE - from_low < gone.w) if theirs > own else (from_low < gone.x or Grid.SIZE - from_low < gone.y)):
			LapSpy_room_cliffs.lap("room_cliffs:441")
			crested = false
			LapSpy_room_cliffs.lap("room_cliffs:442")
			if cliffed:
				LapSpy_room_cliffs.lap("room_cliffs:443")
				spread = 0.0
		LapSpy_room_cliffs.lap("room_cliffs:444")
		var forward: float = 0.0
		LapSpy_room_cliffs.lap("room_cliffs:445")
		if crested and spreads.is_empty():
			LapSpy_room_cliffs.lap("room_cliffs:446")
			forward = CLIFF_FORWARD * clampf(0.5 + 0.3 * sin(on_line * 0.157 + phases[8]) + 0.2 * sin(on_line * 0.23 + phases[9]), 0.0, 1.0)
			LapSpy_room_cliffs.lap("room_cliffs:447")
			if falls:
				LapSpy_room_cliffs.lap("room_cliffs:448")
				forward *= FALL_FORWARD
		LapSpy_room_cliffs.lap("room_cliffs:449")
		var treads: Array[float] = []
		LapSpy_room_cliffs.lap("room_cliffs:450")
		for bench: int in range(benches):
			LapSpy_room_cliffs.lap("room_cliffs:451")
			var deep: float = tread * 1.6 * maxf(0.0, sin(on_line * (0.35 + 0.17 * bench) + phases[2 + bench]))
			LapSpy_room_cliffs.lap("room_cliffs:452")
			if bench == benches / 2:
				LapSpy_room_cliffs.lap("room_cliffs:453")
				deep = lerpf(deep, CLIFF_LEDGE, smoothstep(0.55, 0.8, 0.5 + 0.5 * sin(on_line * 0.09 + phases[11])) * (1.0 - forward / CLIFF_FORWARD))
			LapSpy_room_cliffs.lap("room_cliffs:454")
			treads.append(deep * clampf(gap / CLIFF_BENCH_EVERY, 0.0, 1.0) * (FALL_TREAD if falls else 1.0))
		LapSpy_room_cliffs.lap("room_cliffs:455")
		var lean_way: Vector3 = toward
		LapSpy_room_cliffs.lap("room_cliffs:456")
		var lean_run: float = 0.0
		LapSpy_room_cliffs.lap("room_cliffs:457")
		var lean_scree: float = 0.0
		LapSpy_room_cliffs.lap("room_cliffs:458")
		var lean_base: float = 0.0
		LapSpy_room_cliffs.lap("room_cliffs:459")
		var tread_share: float = 1.0
		LapSpy_room_cliffs.lap("room_cliffs:460")
		if cliffed:
			LapSpy_room_cliffs.lap("room_cliffs:461")
			var toe_out: float = cliff_toe(input, side, line_at, foot)
			LapSpy_room_cliffs.lap("room_cliffs:462")
			for end: int in range(2):
				LapSpy_room_cliffs.lap("room_cliffs:463")
				if end_kinds[end] == GroundKinds.END_MEETS:
					LapSpy_room_cliffs.lap("room_cliffs:464")
					var along_here: float = line_at.z if side % 2 == 0 else line_at.x
					LapSpy_room_cliffs.lap("room_cliffs:465")
					var cell_here: Vector3i = input.cell()
					LapSpy_room_cliffs.lap("room_cliffs:466")
					toe_out = lerpf(minf(toe_out, ReliefMaths.edge_reach(Vector2(cell_here.x * Grid.SIZE + line_at.x, -cell_here.y * Grid.SIZE + line_at.z))), toe_out,
						smoothstep(0.0, ReliefMaths.CLIFF_TAPER, (along_here + Grid.SIZE / 2.0) if end == 0 else (Grid.SIZE / 2.0 - along_here)))
			LapSpy_room_cliffs.lap("room_cliffs:468")
			toe_out = minf(toe_out, maxf(RoomFaces.CLIFF_STEEP.x * gap - maxf((line_at - at).dot(toward), 0.0), RoomFaces.CLIFF_STEEP.y))
			LapSpy_room_cliffs.lap("room_cliffs:469")
			var toe_point: Vector3 = line_at + toward * toe_out * clampf(gap / CLIFF_LOOK_LEAST, 0.0, 1.0)
			LapSpy_room_cliffs.lap("room_cliffs:470")
			var to_toe := Vector3(toe_point.x - at.x, 0.0, toe_point.z - at.z)
			LapSpy_room_cliffs.lap("room_cliffs:471")
			lean_run = to_toe.length()
			LapSpy_room_cliffs.lap("room_cliffs:472")
			if lean_run > 0.01:
				LapSpy_room_cliffs.lap("room_cliffs:473")
				lean_way = to_toe / lean_run
			LapSpy_room_cliffs.lap("room_cliffs:474")
			lean_scree = minf(scree_run * full, 0.4 * lean_run)
			LapSpy_room_cliffs.lap("room_cliffs:475")
			var rock_run: float = lean_run - lean_scree * lerpf(0.6, 1.0, clampf(buttress, 0.0, 1.0))
			LapSpy_room_cliffs.lap("room_cliffs:476")
			var all_treads: float = 0.0
			LapSpy_room_cliffs.lap("room_cliffs:477")
			for deep: float in treads:
				LapSpy_room_cliffs.lap("room_cliffs:478")
				all_treads += deep
			LapSpy_room_cliffs.lap("room_cliffs:479")
			tread_share = minf(1.0, 0.5 * rock_run / maxf(all_treads, 0.001))
			LapSpy_room_cliffs.lap("room_cliffs:480")
			lean_base = rock_run - all_treads * tread_share
		LapSpy_room_cliffs.lap("room_cliffs:481")
		var column: Array[Vector3] = []
		LapSpy_room_cliffs.lap("room_cliffs:482")
		var rock_foot: float = low + scree * full
		LapSpy_room_cliffs.lap("room_cliffs:483")
		var first: bool = column.is_empty() and columns.is_empty()
		LapSpy_room_cliffs.lap("room_cliffs:484")
		for segment_index: int in range(benches + 1):
			LapSpy_room_cliffs.lap("room_cliffs:485")
			var above: float = 0.0
			LapSpy_room_cliffs.lap("room_cliffs:486")
			for bench: int in range(segment_index, benches):
				LapSpy_room_cliffs.lap("room_cliffs:487")
				above += treads[bench]
			LapSpy_room_cliffs.lap("room_cliffs:488")
			var from: float = float(segment_index) / (benches + 1) + (0.08 * sin(on_line * 0.4 + phases[5]) if segment_index > 0 else 0.0)
			LapSpy_room_cliffs.lap("room_cliffs:489")
			var to: float = float(segment_index + 1) / (benches + 1) + (0.08 * sin(on_line * 0.4 + phases[5]) if segment_index < benches else 0.0)
			LapSpy_room_cliffs.lap("room_cliffs:490")
			for row_index: int in range(per_bench + 1):
				LapSpy_room_cliffs.lap("room_cliffs:491")
				var rng := RandomNumberGenerator.new()
				LapSpy_room_cliffs.lap("room_cliffs:492")
				rng.seed = ("%s:cliff:%d:%d:%d" % [key, map_along, segment_index, row_index]).hash()
				LapSpy_room_cliffs.lap("room_cliffs:493")
				var inner: bool = row_index > 0 and row_index < per_bench
				LapSpy_room_cliffs.lap("room_cliffs:494")
				var jitter: float = rng.randf_range(-0.3, 0.3) if inner and not joint else 0.0
				LapSpy_room_cliffs.lap("room_cliffs:495")
				var t: float = lerpf(from, to, clampf((row_index + jitter) / per_bench, 0.0, 1.0))
				LapSpy_room_cliffs.lap("room_cliffs:496")
				var broken: float = 0.0 if joint else rng.randf_range(-1.0, 1.0) * LEDGE_FACE_BREAK * (1.0 - t)
				LapSpy_room_cliffs.lap("room_cliffs:497")
				var rock: float = maxf(lean * buttress - forward, 0.0) * pow(1.0 - t, 1.3) + above + broken
				LapSpy_room_cliffs.lap("room_cliffs:498")
				var out: float = (forward + clampf(rock, 0.0, (FALL_REACH if falls else CLIFF_REACH.z) - scree_run - forward)) * full
				LapSpy_room_cliffs.lap("room_cliffs:499")
				var way_out: Vector3 = toward
				LapSpy_room_cliffs.lap("room_cliffs:500")
				if cliffed:
					LapSpy_room_cliffs.lap("room_cliffs:501")
					way_out = lean_way
					LapSpy_room_cliffs.lap("room_cliffs:502")
					out = clampf(lean_base * pow(1.0 - t, 1.3) + above * tread_share + broken * minf(1.0, lean_run * 0.5),
						0.0, maxf(lean_run - 0.5 * lean_scree, 0.0))
					LapSpy_room_cliffs.lap("room_cliffs:504")
					if index < knees.size() and not is_nan(knees[index]) and high > knees[index] + 0.3:
						LapSpy_room_cliffs.lap("room_cliffs:505")
						var to_line: float = maxf((line_at - at).dot(toward), 0.0) / maxf(lean_way.dot(toward), 0.3)
						LapSpy_room_cliffs.lap("room_cliffs:506")
						var height_here: float = lerpf(rock_foot, high, t)
						LapSpy_room_cliffs.lap("room_cliffs:507")
						if height_here >= knees[index]:
							LapSpy_room_cliffs.lap("room_cliffs:508")
							out = minf(out, to_line * (high - height_here) / (high - knees[index]))
						else:
							LapSpy_room_cliffs.lap("room_cliffs:510")
							out = maxf(out, minf(to_line + 0.15, lean_run))
				LapSpy_room_cliffs.lap("room_cliffs:511")
				var slide: float = rng.randf_range(-CLIFF_SLIDE, CLIFF_SLIDE)
				LapSpy_room_cliffs.lap("room_cliffs:512")
				if column.is_empty():
					LapSpy_room_cliffs.lap("room_cliffs:513")
					var shut: bool = RoomFaces.face_in_opening(opened, (at - plane).dot(tangent))
					LapSpy_room_cliffs.lap("room_cliffs:514")
					var stood: bool = RoomFaces.face_on_wall(footed, (at - plane).dot(tangent))
					LapSpy_room_cliffs.lap("room_cliffs:515")
					var toe: float = out + scree_run * full * (1.0 if joint else rng.randf_range(0.8, 1.15))
					LapSpy_room_cliffs.lap("room_cliffs:516")
					var lump: float = out + scree_run * full * (0.5 if joint else rng.randf_range(0.3, 0.7))
					LapSpy_room_cliffs.lap("room_cliffs:517")
					if shut or stood:
						LapSpy_room_cliffs.lap("room_cliffs:518")
						toe = 0.0
						LapSpy_room_cliffs.lap("room_cliffs:519")
						lump = 0.0
					LapSpy_room_cliffs.lap("room_cliffs:520")
					if cliffed and not stood:
						LapSpy_room_cliffs.lap("room_cliffs:521")
						lump = out + (lean_run - out) * (lump - out) / maxf(toe - out, 0.001)
						LapSpy_room_cliffs.lap("room_cliffs:522")
						toe = lean_run
					LapSpy_room_cliffs.lap("room_cliffs:523")
					var toe_at: Vector3 = at + way_out * toe
					LapSpy_room_cliffs.lap("room_cliffs:524")
					var toe_ground: float = RoomFaces.face_ground_near(input, side, step, rise, toe_at, gone) if spreads.is_empty() or cliffed \
						else (input.floor_at(toe_at) if toward.dot(normal) < 0.0 else RoomFaces.face_land(input, toe_at))
					LapSpy_room_cliffs.lap("room_cliffs:526")
					column.append(Vector3(toe_at.x, rock_foot if shut else (low if stood else minf(toe_ground, rock_foot)) - 0.25, toe_at.z))
					LapSpy_room_cliffs.lap("room_cliffs:527")
					toes.append(toe_at)
					LapSpy_room_cliffs.lap("room_cliffs:528")
					column.append(Vector3(at.x, lerpf(low, rock_foot, 0.55 if joint else rng.randf_range(0.35, 0.75)), at.z) + way_out * lump)
					LapSpy_room_cliffs.lap("room_cliffs:529")
					if first:
						LapSpy_room_cliffs.lap("room_cliffs:530")
						shades.append_array([CLIFF_FOOT_SHADE * 0.94, CLIFF_FOOT_SHADE * 0.97])
				LapSpy_room_cliffs.lap("room_cliffs:531")
				column.append(Vector3(at.x, lerpf(rock_foot, high, t), at.z) + way_out * out
					+ tangent * run * slide * full * (0.0 if from_end < 0.5 or absf(map_at - roundf(map_at)) > 0.01 or not is_nan(jamb) else 1.0))
				LapSpy_room_cliffs.lap("room_cliffs:533")
				if first:
					LapSpy_room_cliffs.lap("room_cliffs:534")
					shades.append(lerpf(CLIFF_FOOT_SHADE, 1.0, t))
		LapSpy_room_cliffs.lap("room_cliffs:535")
		var ripple: float = 0.5 + 0.5 * sin(on_line * 0.33 + phases[7])
		LapSpy_room_cliffs.lap("room_cliffs:536")
		var crest_wave: float = clampf((0.25 * ripple + 0.35 * (0.5 + 0.5 * sin(on_line * 0.12 + phases[12]))
			+ 0.4 * (0.5 + 0.5 * sin(on_line * TAU / 90.0 + phases[14])) - 0.15) / 0.7, 0.0, 1.0)
		LapSpy_room_cliffs.lap("room_cliffs:538")
		crest_wave = 0.85 * crest_wave * crest_wave + 0.15 * ripple
		LapSpy_room_cliffs.lap("room_cliffs:539")
		var crest_most: float = clampf(CLIFF_CREST.x * gap, CLIFF_CREST.y, CLIFF_CREST.z) * crest_wave if crested else 0.0
		LapSpy_room_cliffs.lap("room_cliffs:540")
		crest_most = minf(crest_most, 0.25 * gap)
		LapSpy_room_cliffs.lap("room_cliffs:541")
		var crest_rng := RandomNumberGenerator.new()
		LapSpy_room_cliffs.lap("room_cliffs:542")
		crest_rng.seed = ("%s:crest:%d" % [key, map_along]).hash()
		LapSpy_room_cliffs.lap("room_cliffs:543")
		var crest: float = (0.9 if joint else crest_rng.randf_range(0.8, 1.0)) * crest_most * full
		LapSpy_room_cliffs.lap("room_cliffs:544")
		var peak_back: float = (FACE_CREST_BACK.x + 0.25 * crest + (0.0 if joint else crest_rng.randf_range(-0.12, 0.12))) * full
		LapSpy_room_cliffs.lap("room_cliffs:545")
		rims.append(high + crest)
		LapSpy_room_cliffs.lap("room_cliffs:546")
		if not crested:
			LapSpy_room_cliffs.lap("room_cliffs:547")
			var over_land: bool = RoomFaces.land_read(input) and gap >= FACE_LEAST and (cliffed or theirs > own)
			LapSpy_room_cliffs.lap("room_cliffs:548")
			if over_land:
				LapSpy_room_cliffs.lap("room_cliffs:549")
				var lip: float = RoomFaces.LAND_LIP.y * clampf(gap / 1.5, 0.0, 1.0)
				LapSpy_room_cliffs.lap("room_cliffs:550")
				column[column.size() - 1] += Vector3.UP * lip
				LapSpy_room_cliffs.lap("room_cliffs:551")
				rims[rims.size() - 1] = high + lip
				LapSpy_room_cliffs.lap("room_cliffs:552")
				var backs: Array[float] = [spread * 0.5, spread + RoomFaces.LAND_LIP.x * 0.5, spread + RoomFaces.LAND_LIP.x]
				LapSpy_room_cliffs.lap("room_cliffs:553")
				for k: int in range(3):
					LapSpy_room_cliffs.lap("room_cliffs:554")
					var behind: Vector3 = at - toward * backs[k]
					LapSpy_room_cliffs.lap("room_cliffs:555")
					var land_there: float = maxf(RoomFaces.face_land(input, behind), maxf(RoomFaces.face_land(input, behind + tangent * 0.5), RoomFaces.face_land(input, behind - tangent * 0.5)))
					LapSpy_room_cliffs.lap("room_cliffs:556")
					column.append(Vector3(behind.x, (maxf(land_there, high) + RoomFaces.LAND_LIP.z) if k < 2 else minf(RoomFaces.face_land(input, behind), land_there) - 0.3, behind.z))
			elif spread > 0.0:
				LapSpy_room_cliffs.lap("room_cliffs:558")
				var half_way: Vector3 = at - toward * spread * 0.5
				LapSpy_room_cliffs.lap("room_cliffs:559")
				var far: Vector3 = at - toward * spread
				LapSpy_room_cliffs.lap("room_cliffs:560")
				column.append(Vector3(half_way.x, maxf(RoomFaces.face_land(input, half_way), high) - 0.08, half_way.z))
				LapSpy_room_cliffs.lap("room_cliffs:561")
				column.append(Vector3(far.x, maxf(RoomFaces.face_land(input, far), high) - 0.08, far.z))
				LapSpy_room_cliffs.lap("room_cliffs:562")
				column.append(Vector3(far.x, maxf(RoomFaces.face_land(input, far), high) - 0.08, far.z))
			else:
				LapSpy_room_cliffs.lap("room_cliffs:564")
				column.append_array([Vector3(at.x, high, at.z), Vector3(at.x, high, at.z), Vector3(at.x, high, at.z)])
		elif not spreads.is_empty():
			LapSpy_room_cliffs.lap("room_cliffs:566")
			var half_way: Vector3 = at - toward * (peak_back + spread * 0.5)
			LapSpy_room_cliffs.lap("room_cliffs:567")
			var far: Vector3 = at - toward * (peak_back + (FACE_CREST_BACK.y - FACE_CREST_BACK.x) * full + spread)
			LapSpy_room_cliffs.lap("room_cliffs:568")
			column.append(Vector3(at.x, high + crest, at.z) - toward * peak_back)
			LapSpy_room_cliffs.lap("room_cliffs:569")
			var half_ground: float = high if spread <= 0.0 else RoomFaces.face_ground_near(input, side, step, rise, half_way, gone) if cliffed else input.floor_at(half_way)
			LapSpy_room_cliffs.lap("room_cliffs:570")
			var far_ground: float = high if spread <= 0.0 else RoomFaces.face_ground_near(input, side, step, rise, far, gone) if cliffed else input.floor_at(far)
			LapSpy_room_cliffs.lap("room_cliffs:571")
			column.append(Vector3(half_way.x, half_ground - 0.06, half_way.z))
			LapSpy_room_cliffs.lap("room_cliffs:572")
			column.append(Vector3(far.x, far_ground - 0.06, far.z))
		else:
			LapSpy_room_cliffs.lap("room_cliffs:574")
			var depth: float = clampf(0.6 + 0.25 * gap, CLIFF_SHOULDER.x, CLIFF_SHOULDER.y * lerpf(CLIFF_SHOULDER_PLAIN, 1.0, clampf(crest_most / CLIFF_CREST.z, 0.0, 1.0))) \
				* (0.45 + 0.55 * (0.5 + 0.5 * sin(on_line * 0.19 + phases[10]))) * full
			LapSpy_room_cliffs.lap("room_cliffs:576")
			var shoulder_at: Vector3 = at + toward * (forward * full - lerpf(peak_back, forward * full + depth, 0.5))
			LapSpy_room_cliffs.lap("room_cliffs:577")
			var back_at: Vector3 = at - toward * maxf(depth, peak_back - forward * full + 0.3 * full)
			LapSpy_room_cliffs.lap("room_cliffs:578")
			column.append(Vector3(at.x, high + crest, at.z) + toward * (forward * full - peak_back))
			LapSpy_room_cliffs.lap("room_cliffs:579")
			column.append(Vector3(shoulder_at.x, maxf(high + maxf(0.15, 0.45 * crest_most) * full, RoomFaces.face_ground_near(input, side, step, rise, shoulder_at, gone) + 0.1 * full), shoulder_at.z))
			LapSpy_room_cliffs.lap("room_cliffs:580")
			column.append(Vector3(back_at.x, RoomFaces.face_ground_near(input, side, step, rise, back_at, gone) - 0.1 * full if full > 0.0 else high, back_at.z))
		LapSpy_room_cliffs.lap("room_cliffs:581")
		if first:
			LapSpy_room_cliffs.lap("room_cliffs:582")
			shades.append_array([1.0, 1.0, 1.0])
		LapSpy_room_cliffs.lap("room_cliffs:583")
		if falls:
			LapSpy_room_cliffs.lap("room_cliffs:584")
			column = shaft.bent(column, at, toward, centre)
			LapSpy_room_cliffs.lap("room_cliffs:585")
			points[index] = shaft.bent([at], at, toward, centre)[0]
		LapSpy_room_cliffs.lap("room_cliffs:586")
		columns.append(FaceDressing.held_back(column, plane, toward, side, step["gate_hold"]) if step.has("gate_hold") else column)
	LapSpy_room_cliffs.lap("room_cliffs:587")
	var tool := SurfaceTool.new()
	LapSpy_room_cliffs.lap("room_cliffs:588")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_cliffs.lap("room_cliffs:589")
	var dressed := SurfaceTool.new()
	LapSpy_room_cliffs.lap("room_cliffs:590")
	dressed.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_cliffs.lap("room_cliffs:591")
	var last: int = columns[0].size() - 1
	LapSpy_room_cliffs.lap("room_cliffs:592")
	var counted: Array[int] = [0]
	LapSpy_room_cliffs.lap("room_cliffs:593")
	var worn: Array[int] = [0]
	LapSpy_room_cliffs.lap("room_cliffs:594")
	var emit := func(left: Array, right: Array, toward: Vector3, seed_text: String, c_left: int, c_right: int) -> void:
		LapSpy_room_cliffs.lap("room_cliffs:595")
		var turned: bool = (tangent * run).cross(Vector3.UP).dot(toward) > 0.0
		LapSpy_room_cliffs.lap("room_cliffs:596")
		var facets := RandomNumberGenerator.new()
		LapSpy_room_cliffs.lap("room_cliffs:597")
		facets.seed = seed_text.hash()
		LapSpy_room_cliffs.lap("room_cliffs:598")
		for row_index: int in range(last):
			LapSpy_room_cliffs.lap("room_cliffs:599")
			var a: Vector3 = left[row_index]
			LapSpy_room_cliffs.lap("room_cliffs:600")
			var b: Vector3 = right[row_index]
			LapSpy_room_cliffs.lap("room_cliffs:601")
			var d: Vector3 = left[row_index + 1]
			LapSpy_room_cliffs.lap("room_cliffs:602")
			var e: Vector3 = right[row_index + 1]
			LapSpy_room_cliffs.lap("room_cliffs:603")
			for triangle: Array in [[a, b, e, c_left, c_right, c_right], [a, e, d, c_left, c_right, c_left]]:
				LapSpy_room_cliffs.lap("room_cliffs:604")
				var p0: Vector3 = triangle[0]
				LapSpy_room_cliffs.lap("room_cliffs:605")
				var p1: Vector3 = triangle[1]
				LapSpy_room_cliffs.lap("room_cliffs:606")
				var p2: Vector3 = triangle[2]
				LapSpy_room_cliffs.lap("room_cliffs:607")
				var of: Array[int] = [triangle[3], triangle[4], triangle[5]]
				LapSpy_room_cliffs.lap("room_cliffs:608")
				var shade: float = facets.randf_range(0.82, 1.0) * (shades[row_index] + shades[row_index + 1]) * 0.5
				LapSpy_room_cliffs.lap("room_cliffs:609")
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					LapSpy_room_cliffs.lap("room_cliffs:610")
					continue
				LapSpy_room_cliffs.lap("room_cliffs:611")
				if turned:
					LapSpy_room_cliffs.lap("room_cliffs:612")
					var swap: Vector3 = p1
					LapSpy_room_cliffs.lap("room_cliffs:613")
					p1 = p2
					LapSpy_room_cliffs.lap("room_cliffs:614")
					p2 = swap
					LapSpy_room_cliffs.lap("room_cliffs:615")
					of = [of[0], of[2], of[1]]
				LapSpy_room_cliffs.lap("room_cliffs:616")
				var faced: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
				LapSpy_room_cliffs.lap("room_cliffs:617")
				var lit: Vector3 = RoomWaysBuilder.lit_normal(faced)
				LapSpy_room_cliffs.lap("room_cliffs:618")
				var corners: Array[Vector3] = [p0, p1, p2]
				LapSpy_room_cliffs.lap("room_cliffs:619")
				if dresses and downs[c_left] and downs[c_right] and (row_index >= last - 2 or (row_index == last - 3 and faced.y > 0.7)):
					LapSpy_room_cliffs.lap("room_cliffs:620")
					dressed.set_normal(lit)
					LapSpy_room_cliffs.lap("room_cliffs:621")
					dressed.set_color(Color(0.9, 0.9, 0.9))
					LapSpy_room_cliffs.lap("room_cliffs:622")
					for at: Vector3 in corners:
						LapSpy_room_cliffs.lap("room_cliffs:623")
						dressed.add_vertex(at)
					LapSpy_room_cliffs.lap("room_cliffs:624")
					worn[0] += 1
					LapSpy_room_cliffs.lap("room_cliffs:625")
					continue
				LapSpy_room_cliffs.lap("room_cliffs:626")
				tool.set_normal(lit)
				LapSpy_room_cliffs.lap("room_cliffs:627")
				for corner: int in range(3):
					LapSpy_room_cliffs.lap("room_cliffs:628")
					tool.set_color(cliff_colour(shade, relief_normal((p2 - p0).cross(p1 - p0).normalized(), leans[of[corner]]), lights[of[corner]], tones[of[corner]]))
					LapSpy_room_cliffs.lap("room_cliffs:629")
					tool.add_vertex(corners[corner])
				LapSpy_room_cliffs.lap("room_cliffs:630")
				counted[0] += 1
	LapSpy_room_cliffs.lap("room_cliffs:631")
	var broken_at: Array[int] = []
	LapSpy_room_cliffs.lap("room_cliffs:632")
	for index: int in breaks:
		LapSpy_room_cliffs.lap("room_cliffs:633")
		broken_at.append(index if run > 0.0 else 15 - index)
	LapSpy_room_cliffs.lap("room_cliffs:634")
	var ribs := PackedVector3Array()
	LapSpy_room_cliffs.lap("room_cliffs:635")
	var rib_triangles := PackedInt32Array()
	LapSpy_room_cliffs.lap("room_cliffs:636")
	var hollows := Vector2i.ZERO
	LapSpy_room_cliffs.lap("room_cliffs:637")
	var rib_reasons := PackedStringArray()
	LapSpy_room_cliffs.lap("room_cliffs:638")
	for c: int in range(columns.size() - 1):
		LapSpy_room_cliffs.lap("room_cliffs:639")
		if gaps[c] < FACE_LEAST and gaps[c + 1] < FACE_LEAST:
			LapSpy_room_cliffs.lap("room_cliffs:640")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:641")
		if c in broken_at:
			LapSpy_room_cliffs.lap("room_cliffs:642")
			var at_here: float = (points[c if run > 0.0 else 16 - c] - plane).dot(tangent)
			LapSpy_room_cliffs.lap("room_cliffs:643")
			var at_next: float = (points[c + 1 if run > 0.0 else 15 - c] - plane).dot(tangent)
			LapSpy_room_cliffs.lap("room_cliffs:644")
			if RoomFaces.face_opening_edge(opened, at_here, at_next):
				LapSpy_room_cliffs.lap("room_cliffs:645")
				continue
			LapSpy_room_cliffs.lap("room_cliffs:646")
			var taller: int = c if gaps[c] >= gaps[c + 1] else c + 1
			LapSpy_room_cliffs.lap("room_cliffs:647")
			var here: Vector3 = (points[c if run > 0.0 else 16 - c] + points[c + 1 if run > 0.0 else 15 - c]) * 0.5
			LapSpy_room_cliffs.lap("room_cliffs:648")
			var made: int = build_rib(input, tool, side, step, rise, here, maxf(rims[c], rims[c + 1]), looks[taller], gone, "%s:rib:%d" % [key, c],
				false, false, FACE_BREAK_STEP, tones[taller], lights[taller], leans[taller])
			LapSpy_room_cliffs.lap("room_cliffs:650")
			if made > 0:
				LapSpy_room_cliffs.lap("room_cliffs:651")
				ribs.append(Vector3(here.x, maxf(rims[c], rims[c + 1]), here.z))
				LapSpy_room_cliffs.lap("room_cliffs:652")
				rib_triangles.append_array([counted[0], made])
				LapSpy_room_cliffs.lap("room_cliffs:653")
				rib_reasons.append("break")
			LapSpy_room_cliffs.lap("room_cliffs:654")
			counted[0] += made
			LapSpy_room_cliffs.lap("room_cliffs:655")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:656")
		if gaps[c] >= FACE_LEAST and gaps[c + 1] >= FACE_LEAST and looks[c].dot(looks[c + 1]) < 0.0:
			LapSpy_room_cliffs.lap("room_cliffs:657")
			var where: float = gaps[c] / (gaps[c] + gaps[c + 1])
			LapSpy_room_cliffs.lap("room_cliffs:658")
			var index: int = c if run > 0.0 else 16 - c
			LapSpy_room_cliffs.lap("room_cliffs:659")
			var next_index: int = c + 1 if run > 0.0 else 15 - c
			LapSpy_room_cliffs.lap("room_cliffs:660")
			var met := Vector3(lerpf(points[index].x, points[next_index].x, where), lerpf(owns[index], owns[next_index], where),
				lerpf(points[index].z, points[next_index].z, where))
			LapSpy_room_cliffs.lap("room_cliffs:662")
			var pinch: Array[Vector3] = []
			LapSpy_room_cliffs.lap("room_cliffs:663")
			for row_index: int in range(last + 1):
				LapSpy_room_cliffs.lap("room_cliffs:664")
				pinch.append(met)
			LapSpy_room_cliffs.lap("room_cliffs:665")
			emit.call(columns[c], pinch, looks[c], "%s:facets:%d" % [key, c], c, c)
			LapSpy_room_cliffs.lap("room_cliffs:666")
			emit.call(pinch, columns[c + 1], looks[c + 1], "%s:facets:%d:b" % [key, c], c + 1, c + 1)
			LapSpy_room_cliffs.lap("room_cliffs:667")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:668")
		emit.call(columns[c], columns[c + 1], looks[c] if gaps[c] >= gaps[c + 1] else looks[c + 1], "%s:facets:%d" % [key, c], c, c + 1)
	LapSpy_room_cliffs.lap("room_cliffs:669")
	for end: int in range(2):
		LapSpy_room_cliffs.lap("room_cliffs:670")
		var c: int = 0 if end == 0 else columns.size() - 1
		LapSpy_room_cliffs.lap("room_cliffs:671")
		if (runs_on[end] > 0.5 and (spreads.is_empty() or cliffed)) or gaps[c] < FACE_END_RIB or meets[end] > 0.5:
			LapSpy_room_cliffs.lap("room_cliffs:672")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:673")
		if input.catalogue != null and StoreyRead.below_shown(input.catalogue.layout, input.catalogue.layout.frame_of(input.id)):
			LapSpy_room_cliffs.lap("room_cliffs:674")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:675")
		var here: Vector3 = points[c if run > 0.0 else 16 - c]
		LapSpy_room_cliffs.lap("room_cliffs:676")
		var made: int = build_rib(input, tool, side, step, rise, here, rims[c], looks[c], gone, "%s:end:%d" % [key, end], true, not spreads.is_empty() and not cliffed, FACE_END_RIB,
			tones[c], lights[c], leans[c])
		LapSpy_room_cliffs.lap("room_cliffs:678")
		if made > 0:
			LapSpy_room_cliffs.lap("room_cliffs:679")
			ribs.append(Vector3(here.x, rims[c], here.z))
			LapSpy_room_cliffs.lap("room_cliffs:680")
			rib_triangles.append_array([counted[0], made])
			LapSpy_room_cliffs.lap("room_cliffs:681")
			rib_reasons.append("cliff end" if cliffed else ("lip end" if bool(step.get("lip", false)) else "seam end"))
		LapSpy_room_cliffs.lap("room_cliffs:682")
		counted[0] += made
	LapSpy_room_cliffs.lap("room_cliffs:683")
	var cap := func(c: int, outward: Vector3, seed_text: String) -> void:
		LapSpy_room_cliffs.lap("room_cliffs:684")
		var line_index: int = c if run > 0.0 else 16 - c
		LapSpy_room_cliffs.lap("room_cliffs:685")
		var on_line: Vector3 = points[line_index]
		LapSpy_room_cliffs.lap("room_cliffs:686")
		var caps := RandomNumberGenerator.new()
		LapSpy_room_cliffs.lap("room_cliffs:687")
		caps.seed = seed_text.hash()
		LapSpy_room_cliffs.lap("room_cliffs:688")
		for row_index: int in range(last):
			LapSpy_room_cliffs.lap("room_cliffs:689")
			var a: Vector3 = columns[c][row_index]
			LapSpy_room_cliffs.lap("room_cliffs:690")
			var d: Vector3 = columns[c][row_index + 1]
			LapSpy_room_cliffs.lap("room_cliffs:691")
			var floor_line: float = minf(owns[line_index], theirses[line_index]) - 0.25
			LapSpy_room_cliffs.lap("room_cliffs:692")
			var a_line := Vector3(on_line.x, clampf(a.y, floor_line, rims[c]), on_line.z)
			LapSpy_room_cliffs.lap("room_cliffs:693")
			var d_line := Vector3(on_line.x, clampf(d.y, floor_line, rims[c]), on_line.z)
			LapSpy_room_cliffs.lap("room_cliffs:694")
			for triangle: Array in [[a, d, d_line], [a, d_line, a_line]]:
				LapSpy_room_cliffs.lap("room_cliffs:695")
				var p0: Vector3 = triangle[0]
				LapSpy_room_cliffs.lap("room_cliffs:696")
				var p1: Vector3 = triangle[1]
				LapSpy_room_cliffs.lap("room_cliffs:697")
				var p2: Vector3 = triangle[2]
				LapSpy_room_cliffs.lap("room_cliffs:698")
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					LapSpy_room_cliffs.lap("room_cliffs:699")
					continue
				LapSpy_room_cliffs.lap("room_cliffs:700")
				if (p2 - p0).cross(p1 - p0).dot(outward) < 0.0:
					LapSpy_room_cliffs.lap("room_cliffs:701")
					var swap: Vector3 = p1
					LapSpy_room_cliffs.lap("room_cliffs:702")
					p1 = p2
					LapSpy_room_cliffs.lap("room_cliffs:703")
					p2 = swap
				LapSpy_room_cliffs.lap("room_cliffs:704")
				var shade: float = caps.randf_range(0.82, 0.95) * (shades[row_index] + shades[row_index + 1]) * 0.5
				LapSpy_room_cliffs.lap("room_cliffs:705")
				var lit: Vector3 = RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized())
				LapSpy_room_cliffs.lap("room_cliffs:706")
				tool.set_normal(lit)
				LapSpy_room_cliffs.lap("room_cliffs:707")
				tool.set_color(cliff_colour(shade, relief_normal((p2 - p0).cross(p1 - p0).normalized(), leans[c]), lights[c], tones[c]))
				LapSpy_room_cliffs.lap("room_cliffs:708")
				for point: Vector3 in [p0, p1, p2]:
					LapSpy_room_cliffs.lap("room_cliffs:709")
					tool.add_vertex(point)
				LapSpy_room_cliffs.lap("room_cliffs:710")
				counted[0] += 1
	LapSpy_room_cliffs.lap("room_cliffs:711")
	var hips: Dictionary = {}
	LapSpy_room_cliffs.lap("room_cliffs:712")
	for end: int in range(2):
		LapSpy_room_cliffs.lap("room_cliffs:713")
		var c: int = 0 if end == 0 else columns.size() - 1
		LapSpy_room_cliffs.lap("room_cliffs:714")
		if not cliffed or gaps[c] < FACE_LEAST:
			LapSpy_room_cliffs.lap("room_cliffs:715")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:716")
		if end_kinds[end] == GroundKinds.END_HIP:
			LapSpy_room_cliffs.lap("room_cliffs:717")
			hips[end] = {"column": columns[c], "rim": rims[c], "gap": gaps[c], "tone": tones[c], "light": lights[c], "lean": leans[c], "top": points[c if run > 0.0 else 16 - c]}
		LapSpy_room_cliffs.lap("room_cliffs:718")
		if end_kinds[end] != GroundKinds.END_LAND:
			LapSpy_room_cliffs.lap("room_cliffs:719")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:720")
		var outward: Vector3 = tangent * run * (-1.0 if end == 0 else 1.0)
		LapSpy_room_cliffs.lap("room_cliffs:721")
		var before_column: Array = columns[c]
		LapSpy_room_cliffs.lap("room_cliffs:722")
		for k: int in range(1, int(RoomFaces.CLIFF_TAIL.y) + 1):
			LapSpy_room_cliffs.lap("room_cliffs:723")
			var share: float = float(k) / RoomFaces.CLIFF_TAIL.y
			LapSpy_room_cliffs.lap("room_cliffs:724")
			var into_land: float = smoothstep(0.0, 1.0, share)
			LapSpy_room_cliffs.lap("room_cliffs:725")
			var tail: Array[Vector3] = []
			LapSpy_room_cliffs.lap("room_cliffs:726")
			for point: Vector3 in columns[c]:
				LapSpy_room_cliffs.lap("room_cliffs:727")
				var across: float = (point - plane).dot(normal)
				LapSpy_room_cliffs.lap("room_cliffs:728")
				var moved: Vector3 = point - normal * across * RoomFaces.CLIFF_TAIL.z * share + outward * RoomFaces.CLIFF_TAIL.x * share
				LapSpy_room_cliffs.lap("room_cliffs:729")
				tail.append(Vector3(moved.x, lerpf(point.y, RoomFaces.face_land(input, moved) - 0.15 - 0.6 * share, into_land), moved.z))
			LapSpy_room_cliffs.lap("room_cliffs:730")
			for behind: int in range(tail.size() - 3, tail.size()):
				LapSpy_room_cliffs.lap("room_cliffs:731")
				tail[behind] = tail[tail.size() - 4]
			LapSpy_room_cliffs.lap("room_cliffs:732")
			if end == 0:
				LapSpy_room_cliffs.lap("room_cliffs:733")
				emit.call(tail, before_column, looks[c], "%s:tail:%d:%d" % [key, end, k], c, c)
			else:
				LapSpy_room_cliffs.lap("room_cliffs:735")
				emit.call(before_column, tail, looks[c], "%s:tail:%d:%d" % [key, end, k], c, c)
			LapSpy_room_cliffs.lap("room_cliffs:736")
			var rim_before: Vector3 = before_column[before_column.size() - 4]
			LapSpy_room_cliffs.lap("room_cliffs:737")
			var rim_here: Vector3 = tail[tail.size() - 4]
			LapSpy_room_cliffs.lap("room_cliffs:738")
			var down_before := Vector3(rim_before.x, minf(rim_before.y, RoomFaces.face_land(input, rim_before) - 0.3), rim_before.z)
			LapSpy_room_cliffs.lap("room_cliffs:739")
			var down_here := Vector3(rim_here.x, minf(rim_here.y, RoomFaces.face_land(input, rim_here) - 0.3), rim_here.z)
			LapSpy_room_cliffs.lap("room_cliffs:740")
			for triangle: Array in [[rim_before, rim_here, down_here], [rim_before, down_here, down_before]]:
				LapSpy_room_cliffs.lap("room_cliffs:741")
				var p0: Vector3 = triangle[0]
				LapSpy_room_cliffs.lap("room_cliffs:742")
				var p1: Vector3 = triangle[1]
				LapSpy_room_cliffs.lap("room_cliffs:743")
				var p2: Vector3 = triangle[2]
				LapSpy_room_cliffs.lap("room_cliffs:744")
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					LapSpy_room_cliffs.lap("room_cliffs:745")
					continue
				LapSpy_room_cliffs.lap("room_cliffs:746")
				if (p2 - p0).cross(p1 - p0).dot(-looks[c]) < 0.0:
					LapSpy_room_cliffs.lap("room_cliffs:747")
					var swap: Vector3 = p1
					LapSpy_room_cliffs.lap("room_cliffs:748")
					p1 = p2
					LapSpy_room_cliffs.lap("room_cliffs:749")
					p2 = swap
				LapSpy_room_cliffs.lap("room_cliffs:750")
				var back_normal: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
				LapSpy_room_cliffs.lap("room_cliffs:751")
				tool.set_normal(RoomWaysBuilder.lit_normal(back_normal))
				LapSpy_room_cliffs.lap("room_cliffs:752")
				tool.set_color(cliff_colour(shades[shades.size() - 1] * 0.9, relief_normal(back_normal, leans[c]), lights[c], tones[c]))
				LapSpy_room_cliffs.lap("room_cliffs:753")
				for point: Vector3 in [p0, p1, p2]:
					LapSpy_room_cliffs.lap("room_cliffs:754")
					tool.add_vertex(point)
				LapSpy_room_cliffs.lap("room_cliffs:755")
				counted[0] += 1
			LapSpy_room_cliffs.lap("room_cliffs:756")
			before_column = tail
	LapSpy_room_cliffs.lap("room_cliffs:757")
	for end: int in range(2):
		LapSpy_room_cliffs.lap("room_cliffs:758")
		var c: int = 0 if end == 0 else columns.size() - 1
		LapSpy_room_cliffs.lap("room_cliffs:759")
		if runs_on[end] > 0.5 and gaps[c] >= FACE_LEAST and not (cliffed and end_kinds[end] == GroundKinds.END_LAND):
			LapSpy_room_cliffs.lap("room_cliffs:760")
			cap.call(c, tangent * run * (-1.0 if end == 0 else 1.0), "%s:cap:%d" % [key, end])
	LapSpy_room_cliffs.lap("room_cliffs:761")
	for c: int in broken_at:
		LapSpy_room_cliffs.lap("room_cliffs:762")
		if gaps[c] >= FACE_LEAST:
			LapSpy_room_cliffs.lap("room_cliffs:763")
			cap.call(c, tangent * run, "%s:break:%d" % [key, c])
		LapSpy_room_cliffs.lap("room_cliffs:764")
		if gaps[c + 1] >= FACE_LEAST:
			LapSpy_room_cliffs.lap("room_cliffs:765")
			cap.call(c + 1, -tangent * run, "%s:break:%d:b" % [key, c])
	LapSpy_room_cliffs.lap("room_cliffs:766")
	for end: int in range(2):
		LapSpy_room_cliffs.lap("room_cliffs:767")
		if cliffed and end_kinds[end] == GroundKinds.END_HOLLOW:
			LapSpy_room_cliffs.lap("room_cliffs:768")
			hollows[end] = 1
	LapSpy_room_cliffs.lap("room_cliffs:769")
	var made := FaceRows.new()
	LapSpy_room_cliffs.lap("room_cliffs:770")
	made.nothing = false
	LapSpy_room_cliffs.lap("room_cliffs:771")
	made.cliff = true
	LapSpy_room_cliffs.lap("room_cliffs:772")
	made.lip = bool(step.get("lip", false))
	LapSpy_room_cliffs.lap("room_cliffs:773")
	made.toned = toned
	LapSpy_room_cliffs.lap("room_cliffs:774")
	made.key = key
	LapSpy_room_cliffs.lap("room_cliffs:775")
	made.metas = {&"face_rise": RoomFaces.face_gap(step, rise, grounds), &"face_look": look, &"face_line": points, &"face_ribs": ribs,
		&"face_rib_triangles": rib_triangles, &"face_rib_reasons": rib_reasons, &"face_hollows": hollows}
	LapSpy_room_cliffs.lap("room_cliffs:777")
	if cliffed:
		LapSpy_room_cliffs.lap("room_cliffs:778")
		made.metas[&"face_cliffed"] = true
		LapSpy_room_cliffs.lap("room_cliffs:779")
		made.metas[&"face_toes"] = toes
		LapSpy_room_cliffs.lap("room_cliffs:780")
		made.metas[&"face_ends"] = end_kinds
		LapSpy_room_cliffs.lap("room_cliffs:781")
		made.hips = hips
	LapSpy_room_cliffs.lap("room_cliffs:782")
	if counted[0] > 0:
		LapSpy_room_cliffs.lap("room_cliffs:783")
		made.arrays = tool.commit_to_arrays()
		LapSpy_room_cliffs.lap("room_cliffs:784")
		if worn[0] > 0:
			LapSpy_room_cliffs.lap("room_cliffs:785")
			made.crest = dressed.commit_to_arrays()
	LapSpy_room_cliffs.lap("room_cliffs:786")
	return made

static func cliff_toe(input: FaceInput, side: int, line_at: Vector3, foot: Vector2) -> float:
	LapSpy_room_cliffs.lap("room_cliffs:789")
	var cell: Vector3i = input.cell()
	LapSpy_room_cliffs.lap("room_cliffs:790")
	var along: float = line_at.z if side % 2 == 0 else line_at.x
	LapSpy_room_cliffs.lap("room_cliffs:791")
	return ReliefMaths.toe_reach(Vector2(cell.x * Grid.SIZE + line_at.x, -cell.y * Grid.SIZE + line_at.z), minf(along - foot.x, foot.y - along))

static func cliff_clear(view: MapRoomView, local: Vector2, radius: float) -> bool:
	LapSpy_room_cliffs.lap("room_cliffs:794")
	var facts: Array = cliff_kept(view)
	LapSpy_room_cliffs.lap("room_cliffs:795")
	if facts.is_empty():
		LapSpy_room_cliffs.lap("room_cliffs:796")
		return true
	LapSpy_room_cliffs.lap("room_cliffs:797")
	var cell: Vector3i = view.cell()
	LapSpy_room_cliffs.lap("room_cliffs:798")
	return GroundKinds.cliff_clear(facts[0], facts[1], local, Vector2(cell.x * Grid.SIZE + local.x, -cell.y * Grid.SIZE + local.y), radius, facts[2])

static func cliff_kept(view: MapRoomView) -> Array:
	LapSpy_room_cliffs.lap("room_cliffs:801")
	var kept: Array = view.side_facts.cliff_facts
	LapSpy_room_cliffs.lap("room_cliffs:802")
	if kept.size() != 4 or str(kept[0]) != view.id or (kept[1] == Vector4.ZERO and kept[3] == Vector4.ZERO) or not view.ground_facts.has_cell():
		LapSpy_room_cliffs.lap("room_cliffs:803")
		return []
	LapSpy_room_cliffs.lap("room_cliffs:804")
	return [kept[1], kept[2], kept[3]]

static func cliff_taken(view: MapRoomView) -> Array[Vector3]:
	LapSpy_room_cliffs.lap("room_cliffs:807")
	var taken: Array[Vector3] = []
	LapSpy_room_cliffs.lap("room_cliffs:808")
	var facts: Array = cliff_kept(view)
	LapSpy_room_cliffs.lap("room_cliffs:809")
	if facts.is_empty():
		LapSpy_room_cliffs.lap("room_cliffs:810")
		return taken
	LapSpy_room_cliffs.lap("room_cliffs:811")
	var kept: Array = view.side_facts.cliff_taken
	LapSpy_room_cliffs.lap("room_cliffs:812")
	if kept.size() == 2 and str(kept[0]) == view.id:
		LapSpy_room_cliffs.lap("room_cliffs:813")
		taken.assign(kept[1])
		LapSpy_room_cliffs.lap("room_cliffs:814")
		return taken
	LapSpy_room_cliffs.lap("room_cliffs:815")
	view.side_facts.cliff_taken = [view.id, taken]
	LapSpy_room_cliffs.lap("room_cliffs:816")
	var sides: Vector4 = facts[0]
	LapSpy_room_cliffs.lap("room_cliffs:817")
	var cell: Vector3i = view.cell()
	LapSpy_room_cliffs.lap("room_cliffs:818")
	for corner: int in range(4):
		LapSpy_room_cliffs.lap("room_cliffs:819")
		if (facts[2] as Vector4)[corner] > 0.5:
			LapSpy_room_cliffs.lap("room_cliffs:820")
			var at: Vector2 = GroundKinds.CORNER_POINTS[corner]
			LapSpy_room_cliffs.lap("room_cliffs:821")
			var reach: float = ReliefMaths.CLIFF_TOE.y + GroundKinds.CLIFF_KEEP
			LapSpy_room_cliffs.lap("room_cliffs:822")
			for share: float in [0.3, 0.75]:
				LapSpy_room_cliffs.lap("room_cliffs:823")
				var middle: Vector2 = at - at.sign() * reach * share * 0.7
				LapSpy_room_cliffs.lap("room_cliffs:824")
				taken.append(Vector3(middle.x, middle.y, reach * 0.5))
	LapSpy_room_cliffs.lap("room_cliffs:825")
	for side: int in range(mini(4, view.normals.size())):
		LapSpy_room_cliffs.lap("room_cliffs:826")
		if sides[side] == 0.0 or (facts[1][side] as Array).is_empty():
			LapSpy_room_cliffs.lap("room_cliffs:827")
			continue
		LapSpy_room_cliffs.lap("room_cliffs:828")
		var stretch: Vector2 = facts[1][side][0]
		LapSpy_room_cliffs.lap("room_cliffs:829")
		var normal: Vector3 = view.normals[side]
		LapSpy_room_cliffs.lap("room_cliffs:830")
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_room_cliffs.lap("room_cliffs:831")
		for step: int in range(-8, 9):
			LapSpy_room_cliffs.lap("room_cliffs:832")
			var on_line: Vector3 = normal * Grid.SIZE / 2.0 + tangent * float(step)
			LapSpy_room_cliffs.lap("room_cliffs:833")
			var along: float = on_line.z if side % 2 == 0 else on_line.x
			LapSpy_room_cliffs.lap("room_cliffs:834")
			var inside: float = minf(along - stretch.x, stretch.y - along)
			LapSpy_room_cliffs.lap("room_cliffs:835")
			var world := Vector2(cell.x * Grid.SIZE + on_line.x, -cell.y * Grid.SIZE + on_line.z)
			LapSpy_room_cliffs.lap("room_cliffs:836")
			var deep: float = 0.0
			LapSpy_room_cliffs.lap("room_cliffs:837")
			for off: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				LapSpy_room_cliffs.lap("room_cliffs:838")
				var there: Vector2 = world + Vector2(tangent.x, tangent.z) * off
				LapSpy_room_cliffs.lap("room_cliffs:839")
				for back: float in [0.0, 1.5, 3.0, 4.5]:
					LapSpy_room_cliffs.lap("room_cliffs:840")
					var at: Vector2 = there - Vector2(normal.x, normal.z) * back
					LapSpy_room_cliffs.lap("room_cliffs:841")
					deep = maxf(deep, ReliefMaths.cut_reach(at, inside + absf(off)) if sides[side] > 0.0 else ReliefMaths.toe_reach(there, inside + absf(off)))
			LapSpy_room_cliffs.lap("room_cliffs:842")
			if deep < 0.2:
				LapSpy_room_cliffs.lap("room_cliffs:843")
				continue
			LapSpy_room_cliffs.lap("room_cliffs:844")
			deep += GroundKinds.CLIFF_KEEP
			LapSpy_room_cliffs.lap("room_cliffs:845")
			var rows: int = 2 if deep > 3.4 else 1
			LapSpy_room_cliffs.lap("room_cliffs:846")
			for row: int in range(rows):
				LapSpy_room_cliffs.lap("room_cliffs:847")
				var middle: Vector3 = on_line - normal * deep * (2.0 * row + 1.0) / (2.0 * rows)
				LapSpy_room_cliffs.lap("room_cliffs:848")
				taken.append(Vector3(middle.x, middle.z, maxf(deep / (2.0 * rows), 0.75)))
	LapSpy_room_cliffs.lap("room_cliffs:849")
	return taken

static func relief_light(normal: Vector3) -> float:
	LapSpy_room_cliffs.lap("room_cliffs:852")
	var from: Vector3 = RELIEF_FROM.normalized()
	LapSpy_room_cliffs.lap("room_cliffs:853")
	return (RELIEF_FILL + RELIEF_GAIN * maxf(normal.dot(from), 0.0)) / (RELIEF_FILL + RELIEF_GAIN * from.y)

const CLIFF_RELIEF_LEAN: float = 1000.0

const CLIFF_LEAN_ROW: float = 0.8391

const CLIFF_LEAN_STEEP: float = 1.5

const CLIFF_LEAN_REACH: float = 8.0

static func relief_normal(own: Vector3, lean: float = CLIFF_LEAN_ROW) -> Vector3:
	LapSpy_room_cliffs.lap("room_cliffs:864")
	return RoomWaysBuilder.lit_normal(own, lean)

static func cliff_shade_mean() -> float:
	LapSpy_room_cliffs.lap("room_cliffs:867")
	return CLIFF_SHADE_MEAN

static func lean_of(steep: float) -> float:
	LapSpy_room_cliffs.lap("room_cliffs:870")
	return minf(tan(deg_to_rad(lerpf(rad_to_deg(atan(CLIFF_LEAN_ROW)), 89.9, clampf(steep, 0.0, 1.0)))), CLIFF_RELIEF_LEAN)

static func cliff_steep(slope: float) -> float:
	LapSpy_room_cliffs.lap("room_cliffs:873")
	return smoothstep(CLIFF_LEAN_ROW, CLIFF_LEAN_STEEP, slope)

const CLIFF_LEAN_ACROSS: float = 4.0

static func land_lean(input: FaceInput, point: Vector3, normal: Vector3) -> float:
	LapSpy_room_cliffs.lap("room_cliffs:878")
	if input.catalogue == null:
		LapSpy_room_cliffs.lap("room_cliffs:879")
		return 0.0
	LapSpy_room_cliffs.lap("room_cliffs:880")
	return absf(RoomFaces.face_land(input, point + normal * CLIFF_LEAN_ACROSS) - RoomFaces.face_land(input, point - normal * CLIFF_LEAN_ACROSS)) / (2.0 * CLIFF_LEAN_ACROSS)

static func cell_lean(input: FaceInput, east: int, north: int) -> float:
	LapSpy_room_cliffs.lap("room_cliffs:883")
	if input.catalogue == null or not GroundHeight.open_cell(input.catalogue.layout, input.cell() + Vector3i(east, north, 0)):
		LapSpy_room_cliffs.lap("room_cliffs:884")
		return 0.0
	LapSpy_room_cliffs.lap("room_cliffs:885")
	var middle := Vector3(east * Grid.SIZE, 0.0, -north * Grid.SIZE)
	LapSpy_room_cliffs.lap("room_cliffs:886")
	var steepest: float = 0.0
	LapSpy_room_cliffs.lap("room_cliffs:887")
	for off: Vector3 in [Vector3.ZERO, Vector3(-4.0, 0.0, -4.0), Vector3(4.0, 0.0, -4.0), Vector3(4.0, 0.0, 4.0), Vector3(-4.0, 0.0, 4.0)]:
		LapSpy_room_cliffs.lap("room_cliffs:888")
		var at: Vector3 = middle + off
		LapSpy_room_cliffs.lap("room_cliffs:889")
		steepest = maxf(steepest, Vector2(RoomFaces.face_land(input, at + Vector3(4.0, 0.0, 0.0)) - RoomFaces.face_land(input, at - Vector3(4.0, 0.0, 0.0)),
			RoomFaces.face_land(input, at + Vector3(0.0, 0.0, 4.0)) - RoomFaces.face_land(input, at - Vector3(0.0, 0.0, 4.0))).length() / 8.0)
	LapSpy_room_cliffs.lap("room_cliffs:891")
	return steepest

static func cliff_steeps(input: FaceInput, side: int, cliffed: int, plane: Vector3) -> Vector3:
	LapSpy_room_cliffs.lap("room_cliffs:894")
	var found := Vector3.ZERO
	LapSpy_room_cliffs.lap("room_cliffs:895")
	if input.catalogue == null:
		LapSpy_room_cliffs.lap("room_cliffs:896")
		return found
	LapSpy_room_cliffs.lap("room_cliffs:897")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_cliffs.lap("room_cliffs:898")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_cliffs.lap("room_cliffs:899")
	var run: float = tangent.x + tangent.z
	LapSpy_room_cliffs.lap("room_cliffs:900")
	var across: Vector3i = Grid.OFFSETS[side]
	LapSpy_room_cliffs.lap("room_cliffs:901")
	var lower: Vector3i = across if cliffed > 0 else Vector3i.ZERO
	LapSpy_room_cliffs.lap("room_cliffs:902")
	var upper: Vector3i = Vector3i.ZERO if cliffed > 0 else across
	LapSpy_room_cliffs.lap("room_cliffs:903")
	var before: Vector3i = across * 2 if cliffed > 0 else -across
	LapSpy_room_cliffs.lap("room_cliffs:904")
	found.z = cliff_steep(cell_lean(input, before.x, before.y))
	LapSpy_room_cliffs.lap("room_cliffs:905")
	for end: int in range(2):
		LapSpy_room_cliffs.lap("room_cliffs:906")
		var along: Vector3i = Grid.OFFSETS[([1, 3] if side % 2 == 0 else [0, 2])[end]]
		LapSpy_room_cliffs.lap("room_cliffs:907")
		var past: Vector3 = plane + tangent * run * (-1.0 if end == 0 else 1.0) * (Grid.SIZE / 2.0 + CLIFF_LEAN_ACROSS)
		LapSpy_room_cliffs.lap("room_cliffs:908")
		var steepest: float = maxf(land_lean(input, past, normal) if GroundHeight.open_cell(input.catalogue.layout, input.cell() + lower + along) \
			or GroundHeight.open_cell(input.catalogue.layout, input.cell() + upper + along) else 0.0,
			maxf(cell_lean(input, lower.x + along.x, lower.y + along.y), cell_lean(input, upper.x + along.x, upper.y + along.y)))
		LapSpy_room_cliffs.lap("room_cliffs:911")
		found[end] = cliff_steep(steepest)
	LapSpy_room_cliffs.lap("room_cliffs:912")
	return found

static func row_light(on_line: float, phase: float, row_seed: String) -> float:
	LapSpy_room_cliffs.lap("room_cliffs:915")
	var at: float = on_line / CLIFF_STREAK.x
	LapSpy_room_cliffs.lap("room_cliffs:916")
	var whole: int = floori(at)
	LapSpy_room_cliffs.lap("room_cliffs:917")
	var part: float = at - whole
	LapSpy_room_cliffs.lap("room_cliffs:918")
	part = part * part * (3.0 - 2.0 * part)
	LapSpy_room_cliffs.lap("room_cliffs:919")
	var low: float = float(("%s:%d" % [row_seed, whole]).hash() % 1000) / 999.0
	LapSpy_room_cliffs.lap("room_cliffs:920")
	var high: float = float(("%s:%d" % [row_seed, whole + 1]).hash() % 1000) / 999.0
	LapSpy_room_cliffs.lap("room_cliffs:921")
	return (1.0 + CLIFF_WAVE.y * sin(on_line * TAU / CLIFF_WAVE.x + phase)) * (1.0 + CLIFF_STREAK.y * (lerpf(low, high, part) * 2.0 - 1.0))

static func cliff_colour(shade: float, lit: Vector3, light: float, blend: float) -> Color:
	LapSpy_room_cliffs.lap("room_cliffs:924")
	if blend < 0.0:
		LapSpy_room_cliffs.lap("room_cliffs:925")
		return Color(shade, shade, shade)
	LapSpy_room_cliffs.lap("room_cliffs:926")
	var neutral: Color = NatureKit.ROCK_TONES["neutral"]
	LapSpy_room_cliffs.lap("room_cliffs:927")
	var cliff: Color = NatureKit.ROCK_TONES["cliff"]
	LapSpy_room_cliffs.lap("room_cliffs:928")
	var land: float = shade * light * relief_light(lit) / CLIFF_LIGHT_MOST
	LapSpy_room_cliffs.lap("room_cliffs:929")
	return Color(lerpf(shade * neutral.r / cliff.r, land, blend), lerpf(shade * neutral.g / cliff.g, land, blend),
		lerpf(shade * neutral.b / cliff.b, land, blend))

static func build_rib(input: FaceInput, tool: SurfaceTool, side: int, step: Dictionary, rise: float, axis: Vector3, top: float, toward: Vector3, gone: Vector4,
		seed_text: String, at_end: bool = false, on_seam: bool = false, least: float = FACE_BREAK_STEP, blend: float = -1.0, light: float = 1.0,
		lean: float = CLIFF_LEAN_ROW) -> int:
	LapSpy_room_cliffs.lap("room_cliffs:935")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_cliffs.lap("room_cliffs:936")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_cliffs.lap("room_cliffs:937")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_cliffs.lap("room_cliffs:938")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_cliffs.lap("room_cliffs:939")
	rng.seed = seed_text.hash()
	LapSpy_room_cliffs.lap("room_cliffs:940")
	var held := func(point: Vector3) -> Vector3:
		LapSpy_room_cliffs.lap("room_cliffs:941")
		var along: float = point.dot(tangent) if at_end else clampf(point.dot(tangent), -half + 0.05, half - 0.05)
		LapSpy_room_cliffs.lap("room_cliffs:942")
		var across: float = clampf((point - axis).dot(toward), -1.0, CLIFF_REACH.z)
		LapSpy_room_cliffs.lap("room_cliffs:943")
		return tangent * along + normal * axis.dot(normal) + toward * across
	LapSpy_room_cliffs.lap("room_cliffs:944")
	var footed: Array[Vector3] = RoomFaces.face_openings(step, normal * half, tangent, "footing", 0.0)
	LapSpy_room_cliffs.lap("room_cliffs:945")
	var stood: float = footed[0].z if RoomFaces.face_on_wall(footed, clampf(axis.dot(tangent), -half, half)) else -INF
	LapSpy_room_cliffs.lap("room_cliffs:946")
	var ground := func(point: Vector3) -> float:
		LapSpy_room_cliffs.lap("room_cliffs:947")
		if stood > -INF:
			LapSpy_room_cliffs.lap("room_cliffs:948")
			return maxf(RoomFaces.face_ground_near(input, side, step, rise, point, gone), minf(stood, top))
		LapSpy_room_cliffs.lap("room_cliffs:949")
		if on_seam:
			LapSpy_room_cliffs.lap("room_cliffs:950")
			var inside := Vector3(clampf(point.x, -half + 0.01, half - 0.01), 0.0, clampf(point.z, -half + 0.01, half - 0.01))
			LapSpy_room_cliffs.lap("room_cliffs:951")
			return minf(input.floor_at(inside), RoomFaces.face_land(input, point))
		LapSpy_room_cliffs.lap("room_cliffs:952")
		return RoomFaces.face_ground_near(input, side, step, rise, point, gone)
	LapSpy_room_cliffs.lap("room_cliffs:953")
	var ways: Array[Vector3] = []
	LapSpy_room_cliffs.lap("room_cliffs:954")
	var feet: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:955")
	var wide: Array[float] = []
	LapSpy_room_cliffs.lap("room_cliffs:956")
	var lowest: float = top
	LapSpy_room_cliffs.lap("room_cliffs:957")
	for k: int in range(6):
		LapSpy_room_cliffs.lap("room_cliffs:958")
		var angle: float = TAU * k / 6.0 + 0.35
		LapSpy_room_cliffs.lap("room_cliffs:959")
		ways.append(Vector3(cos(angle), 0.0, sin(angle)))
		LapSpy_room_cliffs.lap("room_cliffs:960")
		wide.append(rng.randf_range(0.75, 1.25))
		LapSpy_room_cliffs.lap("room_cliffs:961")
		lowest = minf(lowest, ground.call(held.call(axis + ways[k] * CLIFF_RIB.x)))
	LapSpy_room_cliffs.lap("room_cliffs:962")
	var drop: float = top - lowest
	LapSpy_room_cliffs.lap("room_cliffs:963")
	if drop < least:
		LapSpy_room_cliffs.lap("room_cliffs:964")
		return 0
	LapSpy_room_cliffs.lap("room_cliffs:965")
	var base: float = minf(clampf(1.5 + CLIFF_RIB.z * drop, CLIFF_RIB.x, CLIFF_RIB.y), 0.6 + 0.9 * drop)
	LapSpy_room_cliffs.lap("room_cliffs:966")
	var crown: float = minf(rng.randf_range(0.9, 1.2), 0.3 + 0.25 * drop)
	LapSpy_room_cliffs.lap("room_cliffs:967")
	for k: int in range(6):
		LapSpy_room_cliffs.lap("room_cliffs:968")
		var foot_at: Vector3 = held.call(axis + ways[k] * base * wide[k])
		LapSpy_room_cliffs.lap("room_cliffs:969")
		var foot: float = ground.call(foot_at)
		LapSpy_room_cliffs.lap("room_cliffs:970")
		if at_end and RoomFaces.land_read(input):
			LapSpy_room_cliffs.lap("room_cliffs:971")
			foot = maxf(minf(foot, RoomFaces.face_land(input, foot_at)), lowest - 6.0)
		LapSpy_room_cliffs.lap("room_cliffs:972")
		feet.append(minf(foot - 0.3, top))
	LapSpy_room_cliffs.lap("room_cliffs:973")
	var deepest: float = top
	LapSpy_room_cliffs.lap("room_cliffs:974")
	for foot: float in feet:
		LapSpy_room_cliffs.lap("room_cliffs:975")
		deepest = minf(deepest, foot)
	LapSpy_room_cliffs.lap("room_cliffs:976")
	var rings: int = clampi(ceili((top - deepest) / 6.0), 1, 9)
	LapSpy_room_cliffs.lap("room_cliffs:977")
	var levels: Array[Array] = []
	LapSpy_room_cliffs.lap("room_cliffs:978")
	for ring: int in range(rings + 1):
		LapSpy_room_cliffs.lap("room_cliffs:979")
		var t: float = float(ring) / rings
		LapSpy_room_cliffs.lap("room_cliffs:980")
		var level: Array[Vector3] = []
		LapSpy_room_cliffs.lap("room_cliffs:981")
		for k: int in range(6):
			LapSpy_room_cliffs.lap("room_cliffs:982")
			var radius: float = crown + (base * wide[k] - crown) * pow(1.0 - t, 1.6)
			LapSpy_room_cliffs.lap("room_cliffs:983")
			var at: Vector3 = held.call(axis + ways[k] * radius)
			LapSpy_room_cliffs.lap("room_cliffs:984")
			level.append(Vector3(at.x, lerpf(deepest, top, t), at.z))
		LapSpy_room_cliffs.lap("room_cliffs:985")
		levels.append(level)
	LapSpy_room_cliffs.lap("room_cliffs:986")
	var made: int = 0
	LapSpy_room_cliffs.lap("room_cliffs:987")
	var middle := Vector3(axis.x, top, axis.z)
	LapSpy_room_cliffs.lap("room_cliffs:988")
	for ring: int in range(rings + 1):
		LapSpy_room_cliffs.lap("room_cliffs:989")
		for k: int in range(6):
			LapSpy_room_cliffs.lap("room_cliffs:990")
			var next: int = (k + 1) % 6
			LapSpy_room_cliffs.lap("room_cliffs:991")
			var corners: Array[Array] = []
			LapSpy_room_cliffs.lap("room_cliffs:992")
			if ring < rings:
				LapSpy_room_cliffs.lap("room_cliffs:993")
				corners = [[levels[ring][k], levels[ring][next], levels[ring + 1][next]], [levels[ring][k], levels[ring + 1][next], levels[ring + 1][k]]]
			else:
				LapSpy_room_cliffs.lap("room_cliffs:995")
				corners = [[levels[ring][k], levels[ring][next], middle]]
			LapSpy_room_cliffs.lap("room_cliffs:996")
			for triangle: Array in corners:
				LapSpy_room_cliffs.lap("room_cliffs:997")
				var p0: Vector3 = triangle[0]
				LapSpy_room_cliffs.lap("room_cliffs:998")
				var p1: Vector3 = triangle[1]
				LapSpy_room_cliffs.lap("room_cliffs:999")
				var p2: Vector3 = triangle[2]
				LapSpy_room_cliffs.lap("room_cliffs:1000")
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					LapSpy_room_cliffs.lap("room_cliffs:1001")
					continue
				LapSpy_room_cliffs.lap("room_cliffs:1002")
				var centre: Vector3 = (p0 + p1 + p2) / 3.0
				LapSpy_room_cliffs.lap("room_cliffs:1003")
				var outward: Vector3 = Vector3(centre.x - axis.x, 0.0, centre.z - axis.z).normalized() + Vector3.UP * (0.3 if ring < rings else 3.0)
				LapSpy_room_cliffs.lap("room_cliffs:1004")
				if (p2 - p0).cross(p1 - p0).dot(outward) < 0.0:
					LapSpy_room_cliffs.lap("room_cliffs:1005")
					var swap: Vector3 = p1
					LapSpy_room_cliffs.lap("room_cliffs:1006")
					p1 = p2
					LapSpy_room_cliffs.lap("room_cliffs:1007")
					p2 = swap
				LapSpy_room_cliffs.lap("room_cliffs:1008")
				var shade: float = rng.randf_range(0.82, 1.0) * lerpf(CLIFF_FOOT_SHADE, 1.0, minf(1.0, (ring + 0.5) / rings))
				LapSpy_room_cliffs.lap("room_cliffs:1009")
				var lit: Vector3 = RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized())
				LapSpy_room_cliffs.lap("room_cliffs:1010")
				tool.set_normal(lit)
				LapSpy_room_cliffs.lap("room_cliffs:1011")
				tool.set_color(cliff_colour(shade, relief_normal((p2 - p0).cross(p1 - p0).normalized(), lean), light, blend))
				LapSpy_room_cliffs.lap("room_cliffs:1012")
				for point: Vector3 in [p0, p1, p2]:
					LapSpy_room_cliffs.lap("room_cliffs:1013")
					tool.add_vertex(point)
				LapSpy_room_cliffs.lap("room_cliffs:1014")
				made += 1
	LapSpy_room_cliffs.lap("room_cliffs:1015")
	return made
