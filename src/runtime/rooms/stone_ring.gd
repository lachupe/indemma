class_name StoneRing
extends RefCounted
const LapSpy_stone_ring = preload("res://tools/lap_spy.gd")
## The head of a way down into a natural place (a cave, a mine, a barrow; a climb or a hole) on the open land: a low ring of rough
## stones of the country's rock round the dark hole, each lying on the land (ModelFooting.on_land() drapes them), open toward the
## room where the way is a stair. Never a kerb of dressed stone with posts nor the castle kit's battlement ring on a foot of rock
## (FIX.518, the user, 2026-11-14/15: "This exit down also sucks. Like fully square, ugly"; MAPEDIT.344: "circles of stones marking
## exits down"), and never a cave's mouth standing upright over the hole.

## The meta a ring's icon carries.
const META: StringName = &"stone_ring"
## The stones a ring is laid of (NatureKit), the ones present.
const STONES: Array[String] = ["boulder", "rock", "grey_boulder", "boulder_round_b", "cobble_b", "rock_flat", "boulder_round_a"]
## How wide and tall a stone is (units), and how far apart their middles lie along the ring.
const WIDE := Vector2(0.8, 1.25)
const TALL := Vector2(0.25, 0.5)
const PITCH: float = 0.95
## How far outside the hole's edge the stones' middles lie, how much of a stone stands in the ground, and the share of the ring left
## open before a stair (toward -Z, the room).
const OUT: float = 0.45
const SINK: float = 0.15
const OPEN_SHARE: float = 0.22

## How wide and how high the flat border of a built place's way down is (border()): flush with the ground, nothing to step over.
const BORDER := Vector2(0.4, 0.1)

## The head of a way down into a built place: a flat border of dressed stone round `hole`, flush with the ground (the user, 2026-11-15,
## of the kerbs and rings: "Most of the time the grey dressing looks like blocking the exit down"). No kerb, no posts, no ring.
static func border(icon: PortalIcon, hole: Rect2, material: Material) -> void:
	LapSpy_stone_ring.lap("stone_ring:29")
	var middle: Vector2 = hole.get_center()
	LapSpy_stone_ring.lap("stone_ring:30")
	var long: float = hole.size.y + BORDER.x * 2.0
	LapSpy_stone_ring.lap("stone_ring:31")
	for edge: Array in [[Vector3(BORDER.x, BORDER.y, long), Vector3(hole.position.x - BORDER.x * 0.5, 0.0, middle.y)],
			[Vector3(BORDER.x, BORDER.y, long), Vector3(hole.end.x + BORDER.x * 0.5, 0.0, middle.y)],
			[Vector3(hole.size.x, BORDER.y, BORDER.x), Vector3(middle.x, 0.0, hole.position.y - BORDER.x * 0.5)],
			[Vector3(hole.size.x, BORDER.y, BORDER.x), Vector3(middle.x, 0.0, hole.end.y + BORDER.x * 0.5)]]:
		LapSpy_stone_ring.lap("stone_ring:35")
		icon.add_piece(ShapeLibrary.make_box(edge[0]), Transform3D(Basis(), (edge[1] as Vector3) + Vector3.UP * BORDER.y * 0.5), material, "Border")
	LapSpy_stone_ring.lap("stone_ring:36")
	icon.earthen = true
	LapSpy_stone_ring.lap("stone_ring:37")
	icon.set_meta(META, true)

## Lays the ring round `hole` (the stairwell's, in the way's frame) on `icon`; `open_front` leaves the side toward the room clear (always
## asked: nothing stands across the way down).
static func build(icon: PortalIcon, hole: Rect2, look: Dictionary, open_front: bool) -> void:
	LapSpy_stone_ring.lap("stone_ring:42")
	var pool: Array[String] = NatureKit.present(STONES)
	LapSpy_stone_ring.lap("stone_ring:43")
	if pool.is_empty():
		LapSpy_stone_ring.lap("stone_ring:44")
		return
	LapSpy_stone_ring.lap("stone_ring:45")
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.9, 0.89, 0.87)
	LapSpy_stone_ring.lap("stone_ring:46")
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_stone_ring.lap("stone_ring:47")
	var radius := Vector2(hole.size.x * 0.5 + OUT, hole.size.y * 0.5 + OUT)
	LapSpy_stone_ring.lap("stone_ring:48")
	var centre: Vector2 = hole.get_center()
	LapSpy_stone_ring.lap("stone_ring:49")
	var around: float = PI * (3.0 * (radius.x + radius.y) - sqrt((3.0 * radius.x + radius.y) * (radius.x + 3.0 * radius.y)))
	LapSpy_stone_ring.lap("stone_ring:50")
	var count: int = maxi(7, roundi(around / PITCH))
	LapSpy_stone_ring.lap("stone_ring:51")
	var rng := RandomNumberGenerator.new()
	LapSpy_stone_ring.lap("stone_ring:52")
	rng.seed = hash(icon.look_seed() + ":ring")
	LapSpy_stone_ring.lap("stone_ring:53")
	for k: int in range(count):
		LapSpy_stone_ring.lap("stone_ring:54")
		var angle: float = TAU * (float(k) + rng.randf_range(-0.2, 0.2)) / float(count)
		# -Z is the room's side: the stair's mouth.
		LapSpy_stone_ring.lap("stone_ring:56")
		if open_front and absf(angle_difference(angle, -PI * 0.5)) < PI * OPEN_SHARE:
			LapSpy_stone_ring.lap("stone_ring:57")
			continue
		LapSpy_stone_ring.lap("stone_ring:58")
		var name: String = pool[rng.randi() % pool.size()]
		LapSpy_stone_ring.lap("stone_ring:59")
		var mesh: Mesh = NatureMeshes.mesh(name)
		LapSpy_stone_ring.lap("stone_ring:60")
		if mesh == null:
			LapSpy_stone_ring.lap("stone_ring:61")
			continue
		LapSpy_stone_ring.lap("stone_ring:62")
		var wide: float = rng.randf_range(WIDE.x, WIDE.y)
		LapSpy_stone_ring.lap("stone_ring:63")
		var high: float = rng.randf_range(TALL.x, TALL.y)
		LapSpy_stone_ring.lap("stone_ring:64")
		var sx: float = wide / NatureKit.width_of(name)
		LapSpy_stone_ring.lap("stone_ring:65")
		var at := Vector3(centre.x + cos(angle) * radius.x, -SINK, centre.y + sin(angle) * radius.y)
		LapSpy_stone_ring.lap("stone_ring:66")
		icon.add_piece(mesh, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(sx, high / NatureKit.height_of(name), sx)), at),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Ring")
	LapSpy_stone_ring.lap("stone_ring:68")
	icon.earthen = true
	LapSpy_stone_ring.lap("stone_ring:69")
	icon.set_meta(META, true)
