class_name StoneRoof
extends RefCounted

const KIND: String = "stone"
const DECK_SHADE: float = 0.14

static func build(roof: MapRoof, cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, look: Dictionary) -> void:
	var sides: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	var half: float = Grid.SIZE / 2.0
	var base: float = roof.base
	var y_deck: float = base + MapRoof.STONE_DECK_HEIGHT
	var y_top: float = base + roof.rise
	var parapet := SurfaceTool.new()
	parapet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector3i in cells:
		var origin: Vector3 = MapRoof.offset(cell - anchor)
		var reach: Array = eaves.get(cell, [true, true, true, true])
		var exposed: Array[bool] = []
		var out_reach: Array[float] = []
		for side: int in range(4):
			var is_out: bool = not present.has(cell + Grid.OFFSETS[side])
			exposed.append(is_out)
			out_reach.append(MapRoof.STONE_CORNICE if is_out and bool(reach[side]) else 0.0)
		var x0: float = origin.x - (half + out_reach[0])
		var x1: float = origin.x + (half + out_reach[2])
		var z0: float = origin.z - (half + out_reach[1])
		var z1: float = origin.z + (half + out_reach[3])
		face(deck, Vector3(x0, origin.y + y_deck, z0), Vector3(x1, origin.y + y_deck, z0),
			Vector3(x1, origin.y + y_deck, z1), Vector3(x0, origin.y + y_deck, z1), Vector3.UP)
		face(deck, Vector3(x0, origin.y + base, z0), Vector3(x1, origin.y + base, z0),
			Vector3(x1, origin.y + base, z1), Vector3(x0, origin.y + base, z1), Vector3.DOWN)
		for side: int in range(4):
			var normal: Vector3 = sides[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			if not exposed[side]:
				if not cells.has(cell + Grid.OFFSETS[side]):
					var foot: Vector3 = origin + normal * half + Vector3.UP * base
					var lift: Vector3 = Vector3.UP * MapRoof.STONE_DECK_HEIGHT
					face(deck, foot - tangent * half, foot + tangent * half, foot + tangent * half + lift, foot - tangent * half + lift, normal)
				continue
			var before_side: int = sides.find(-tangent)
			var after_side: int = sides.find(tangent)
			var outer_dist: float = half + out_reach[side]
			var inner_dist: float = outer_dist - MapRoof.STONE_PARAPET_THICK
			var out_before: float = half + out_reach[before_side]
			var out_after: float = half + out_reach[after_side]
			var in_before: float = out_before - (MapRoof.STONE_PARAPET_THICK if exposed[before_side] else 0.0)
			var in_after: float = out_after - (MapRoof.STONE_PARAPET_THICK if exposed[after_side] else 0.0)
			var a_out: Vector3 = origin + normal * outer_dist - tangent * out_before
			var b_out: Vector3 = origin + normal * outer_dist + tangent * out_after
			var a_in: Vector3 = origin + normal * inner_dist - tangent * in_before
			var b_in: Vector3 = origin + normal * inner_dist + tangent * in_after
			face(parapet, a_out + Vector3.UP * base, b_out + Vector3.UP * base,
				b_out + Vector3.UP * y_top, a_out + Vector3.UP * y_top, normal)
			face(parapet, a_in + Vector3.UP * y_deck, b_in + Vector3.UP * y_deck,
				b_in + Vector3.UP * y_top, a_in + Vector3.UP * y_top, -normal)
			face(parapet, a_out + Vector3.UP * y_top, b_out + Vector3.UP * y_top,
				b_in + Vector3.UP * y_top, a_in + Vector3.UP * y_top, Vector3.UP)
			if not exposed[before_side]:
				face(parapet, a_out + Vector3.UP * base, a_in + Vector3.UP * base,
					a_in + Vector3.UP * y_top, a_out + Vector3.UP * y_top, -tangent)
			if not exposed[after_side]:
				face(parapet, b_out + Vector3.UP * base, b_in + Vector3.UP * base,
					b_in + Vector3.UP * y_top, b_out + Vector3.UP * y_top, tangent)
	roof.add_surface(parapet, material(roof, look, 0.0), "StoneRoof")
	roof.add_surface(deck, material(roof, look, DECK_SHADE), "StoneDeck")
	roof.build_fascia(cells, present, eaves, anchor, look, MapRoof.STONE_CORNICE)

static func material(roof: MapRoof, look: Dictionary, shade: float) -> Material:
	var own := Color(TypedRead.text(TypedRead.dict(TypedRead.dict(HouseScans.spec_doc(), "materials"), KIND), "tint"))
	var room: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * roof.weathering()
	var painted: String = (own * room).darkened(shade).to_html(false)
	var values := HouseScans.scan_values(KIND, painted)
	if values.is_empty():
		return HouseScans.plain_for(KIND, painted)
	values["wear_foot"] = 0.0
	return MaterialLibrary.shaded_with(HouseScans.RELIEF_SHADER, values)

static func face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	half_face(surface, a, b, c, toward)
	half_face(surface, a, c, d, toward)

static func half_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	var turned: Vector3 = (b - a).cross(c - a)
	if turned.length_squared() < 1e-10:
		return
	var outward: bool = turned.dot(toward) > 0.0
	var normal: Vector3 = (turned if outward else -turned).normalized()
	for point: Vector3 in ([a, c, b] if outward else [a, b, c]):
		surface.set_normal(normal)
		surface.add_vertex(point)
