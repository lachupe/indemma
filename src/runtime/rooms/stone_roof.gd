class_name StoneRoof
extends RefCounted
const LapSpy_stone_roof = preload("res://tools/lap_spy.gd")

const KIND: String = "stone"
const DECK_SHADE: float = 0.14

static func build(roof: MapRoof, cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, look: Dictionary) -> void:
	LapSpy_stone_roof.lap("stone_roof:9")
	var sides: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	LapSpy_stone_roof.lap("stone_roof:10")
	var half: float = Grid.SIZE / 2.0
	LapSpy_stone_roof.lap("stone_roof:11")
	var base: float = roof.base
	LapSpy_stone_roof.lap("stone_roof:12")
	var y_deck: float = base + MapRoof.STONE_DECK_HEIGHT
	LapSpy_stone_roof.lap("stone_roof:13")
	var y_top: float = base + roof.rise
	LapSpy_stone_roof.lap("stone_roof:14")
	var parapet := SurfaceTool.new()
	LapSpy_stone_roof.lap("stone_roof:15")
	parapet.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_stone_roof.lap("stone_roof:16")
	var deck := SurfaceTool.new()
	LapSpy_stone_roof.lap("stone_roof:17")
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_stone_roof.lap("stone_roof:18")
	for cell: Vector3i in cells:
		LapSpy_stone_roof.lap("stone_roof:19")
		var origin: Vector3 = MapRoof.offset(cell - anchor)
		LapSpy_stone_roof.lap("stone_roof:20")
		var reach: Array = eaves.get(cell, [true, true, true, true])
		LapSpy_stone_roof.lap("stone_roof:21")
		var exposed: Array[bool] = []
		LapSpy_stone_roof.lap("stone_roof:22")
		var out_reach: Array[float] = []
		LapSpy_stone_roof.lap("stone_roof:23")
		for side: int in range(4):
			LapSpy_stone_roof.lap("stone_roof:24")
			var is_out: bool = not present.has(cell + Grid.OFFSETS[side])
			LapSpy_stone_roof.lap("stone_roof:25")
			exposed.append(is_out)
			LapSpy_stone_roof.lap("stone_roof:26")
			out_reach.append(MapRoof.STONE_CORNICE if is_out and bool(reach[side]) else 0.0)
		LapSpy_stone_roof.lap("stone_roof:27")
		var x0: float = origin.x - (half + out_reach[0])
		LapSpy_stone_roof.lap("stone_roof:28")
		var x1: float = origin.x + (half + out_reach[2])
		LapSpy_stone_roof.lap("stone_roof:29")
		var z0: float = origin.z - (half + out_reach[1])
		LapSpy_stone_roof.lap("stone_roof:30")
		var z1: float = origin.z + (half + out_reach[3])
		LapSpy_stone_roof.lap("stone_roof:31")
		face(deck, Vector3(x0, origin.y + y_deck, z0), Vector3(x1, origin.y + y_deck, z0),
			Vector3(x1, origin.y + y_deck, z1), Vector3(x0, origin.y + y_deck, z1), Vector3.UP)
		LapSpy_stone_roof.lap("stone_roof:33")
		face(deck, Vector3(x0, origin.y + base, z0), Vector3(x1, origin.y + base, z0),
			Vector3(x1, origin.y + base, z1), Vector3(x0, origin.y + base, z1), Vector3.DOWN)
		LapSpy_stone_roof.lap("stone_roof:35")
		for side: int in range(4):
			LapSpy_stone_roof.lap("stone_roof:36")
			var normal: Vector3 = sides[side]
			LapSpy_stone_roof.lap("stone_roof:37")
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			LapSpy_stone_roof.lap("stone_roof:38")
			if not exposed[side]:
				LapSpy_stone_roof.lap("stone_roof:39")
				if not cells.has(cell + Grid.OFFSETS[side]):
					LapSpy_stone_roof.lap("stone_roof:40")
					var foot: Vector3 = origin + normal * half + Vector3.UP * base
					LapSpy_stone_roof.lap("stone_roof:41")
					var lift: Vector3 = Vector3.UP * MapRoof.STONE_DECK_HEIGHT
					LapSpy_stone_roof.lap("stone_roof:42")
					face(deck, foot - tangent * half, foot + tangent * half, foot + tangent * half + lift, foot - tangent * half + lift, normal)
				LapSpy_stone_roof.lap("stone_roof:43")
				continue
			LapSpy_stone_roof.lap("stone_roof:44")
			var before_side: int = sides.find(-tangent)
			LapSpy_stone_roof.lap("stone_roof:45")
			var after_side: int = sides.find(tangent)
			LapSpy_stone_roof.lap("stone_roof:46")
			var outer_dist: float = half + out_reach[side]
			LapSpy_stone_roof.lap("stone_roof:47")
			var inner_dist: float = outer_dist - MapRoof.STONE_PARAPET_THICK
			LapSpy_stone_roof.lap("stone_roof:48")
			var out_before: float = half + out_reach[before_side]
			LapSpy_stone_roof.lap("stone_roof:49")
			var out_after: float = half + out_reach[after_side]
			LapSpy_stone_roof.lap("stone_roof:50")
			var in_before: float = out_before - (MapRoof.STONE_PARAPET_THICK if exposed[before_side] else 0.0)
			LapSpy_stone_roof.lap("stone_roof:51")
			var in_after: float = out_after - (MapRoof.STONE_PARAPET_THICK if exposed[after_side] else 0.0)
			LapSpy_stone_roof.lap("stone_roof:52")
			var a_out: Vector3 = origin + normal * outer_dist - tangent * out_before
			LapSpy_stone_roof.lap("stone_roof:53")
			var b_out: Vector3 = origin + normal * outer_dist + tangent * out_after
			LapSpy_stone_roof.lap("stone_roof:54")
			var a_in: Vector3 = origin + normal * inner_dist - tangent * in_before
			LapSpy_stone_roof.lap("stone_roof:55")
			var b_in: Vector3 = origin + normal * inner_dist + tangent * in_after
			LapSpy_stone_roof.lap("stone_roof:56")
			face(parapet, a_out + Vector3.UP * base, b_out + Vector3.UP * base,
				b_out + Vector3.UP * y_top, a_out + Vector3.UP * y_top, normal)
			LapSpy_stone_roof.lap("stone_roof:58")
			face(parapet, a_in + Vector3.UP * y_deck, b_in + Vector3.UP * y_deck,
				b_in + Vector3.UP * y_top, a_in + Vector3.UP * y_top, -normal)
			LapSpy_stone_roof.lap("stone_roof:60")
			face(parapet, a_out + Vector3.UP * y_top, b_out + Vector3.UP * y_top,
				b_in + Vector3.UP * y_top, a_in + Vector3.UP * y_top, Vector3.UP)
			LapSpy_stone_roof.lap("stone_roof:62")
			if not exposed[before_side]:
				LapSpy_stone_roof.lap("stone_roof:63")
				face(parapet, a_out + Vector3.UP * base, a_in + Vector3.UP * base,
					a_in + Vector3.UP * y_top, a_out + Vector3.UP * y_top, -tangent)
			LapSpy_stone_roof.lap("stone_roof:65")
			if not exposed[after_side]:
				LapSpy_stone_roof.lap("stone_roof:66")
				face(parapet, b_out + Vector3.UP * base, b_in + Vector3.UP * base,
					b_in + Vector3.UP * y_top, b_out + Vector3.UP * y_top, tangent)
	LapSpy_stone_roof.lap("stone_roof:68")
	roof.add_surface(parapet, material(roof, look, 0.0), "StoneRoof")
	LapSpy_stone_roof.lap("stone_roof:69")
	roof.add_surface(deck, material(roof, look, DECK_SHADE), "StoneDeck")
	LapSpy_stone_roof.lap("stone_roof:70")
	roof.build_fascia(cells, present, eaves, anchor, look, MapRoof.STONE_CORNICE)

static func material(roof: MapRoof, look: Dictionary, shade: float) -> Material:
	LapSpy_stone_roof.lap("stone_roof:73")
	var own := Color(TypedRead.text(TypedRead.dict(TypedRead.dict(HouseScans.spec_doc(), "materials"), KIND), "tint"))
	LapSpy_stone_roof.lap("stone_roof:74")
	var room: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * roof.weathering()
	LapSpy_stone_roof.lap("stone_roof:75")
	var painted: String = (own * room).darkened(shade).to_html(false)
	LapSpy_stone_roof.lap("stone_roof:76")
	var values := HouseScans.scan_values(KIND, painted)
	LapSpy_stone_roof.lap("stone_roof:77")
	if values.is_empty():
		LapSpy_stone_roof.lap("stone_roof:78")
		return HouseScans.plain_for(KIND, painted)
	LapSpy_stone_roof.lap("stone_roof:79")
	values["wear_foot"] = 0.0
	LapSpy_stone_roof.lap("stone_roof:80")
	return MaterialLibrary.shaded_with(HouseScans.RELIEF_SHADER, values)

static func face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	LapSpy_stone_roof.lap("stone_roof:83")
	half_face(surface, a, b, c, toward)
	LapSpy_stone_roof.lap("stone_roof:84")
	half_face(surface, a, c, d, toward)

static func half_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	LapSpy_stone_roof.lap("stone_roof:87")
	var turned: Vector3 = (b - a).cross(c - a)
	LapSpy_stone_roof.lap("stone_roof:88")
	if turned.length_squared() < 1e-10:
		LapSpy_stone_roof.lap("stone_roof:89")
		return
	LapSpy_stone_roof.lap("stone_roof:90")
	var outward: bool = turned.dot(toward) > 0.0
	LapSpy_stone_roof.lap("stone_roof:91")
	var normal: Vector3 = (turned if outward else -turned).normalized()
	LapSpy_stone_roof.lap("stone_roof:92")
	for point: Vector3 in ([a, c, b] if outward else [a, b, c]):
		LapSpy_stone_roof.lap("stone_roof:93")
		surface.set_normal(normal)
		LapSpy_stone_roof.lap("stone_roof:94")
		surface.add_vertex(point)
