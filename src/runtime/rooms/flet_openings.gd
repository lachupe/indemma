class_name FletOpenings
extends RefCounted

const TRUNKS: StringName = &"flet_trunks"
const DECKS: StringName = &"flet_decks"
const SIDES: int = 8
const FELLED: float = 0.001
const CROWDING: Array[String] = ["flowers", "beehive"]

static func trunks_of(catalogue: MapCatalogue, room: String, site: DressingSite, laid: Array[DressingRows]) -> PackedVector4Array:
	var out := PackedVector4Array()
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(room) != MapLayout.WORLD:
		return out
	var middle: Vector2 = layout.centre_of(room)
	var drawn: Vector2 = layout.dims_of(room) * site.relief_scale
	var floor_height: float = DressingKeepOuts.height_of(layout, room)
	for rows: DressingRows in laid:
		if not rows.kind.contains(DressingKeepOuts.THROUGH_DECKS):
			continue
		var natural: float = NatureKit.height_of(rows.kind, site.light)
		for i: int in rows.own:
			var offset: int = i * rows.stride
			var tall: float = natural * Vector3(rows.laid[offset + 1], rows.laid[offset + 5], rows.laid[offset + 9]).length()
			var girth: float = natural * Vector3(rows.laid[offset], rows.laid[offset + 4], rows.laid[offset + 8]).length()
			var point := middle + Vector2(rows.laid[offset + 3], -rows.laid[offset + 11]) / Grid.SIZE * drawn
			var top: float = floor_height + rows.laid[offset + 7] + tall
			out.append(Vector4(point.x, point.y, DressingKeepOuts.trunk_radius(girth), top))
	return out

static func spared_by(catalogue: MapCatalogue, room: String, kind: String) -> String:
	if not CROWDING.has(kind) or catalogue.layout.frame_of(room) != MapLayout.WORLD:
		return ""
	return "" if DressingKeepOuts.flets_above(catalogue, room).is_empty() else DressingKeepOuts.THROUGH_DECKS

static func note(catalogue: MapCatalogue, room: String, trunks: PackedVector4Array) -> void:
	var known: Dictionary = catalogue.get_meta(TRUNKS, {})
	if known.get(room, PackedVector4Array()) == trunks:
		return
	known[room] = trunks
	catalogue.set_meta(TRUNKS, known)
	var decks: Dictionary = catalogue.get_meta(DECKS, {})
	for flet: String in decks:
		cut_again(catalogue, flet)

static func fell(catalogue: MapCatalogue, view: MapRoomView) -> void:
	var known: Dictionary = catalogue.get_meta(TRUNKS, {})
	if not known.has(view.id):
		return
	var layout: MapLayout = catalogue.layout
	var middle: Vector2 = layout.centre_of(view.id)
	var drawn: Vector2 = layout.dims_of(view.id) * layout.ground.relief_scale(view.id)
	var gone := PackedVector2Array()
	for node: Node in view.get_children():
		var batch := node as MultiMeshInstance3D
		if batch == null or not str(batch.name).contains(DressingKeepOuts.THROUGH_DECKS):
			continue
		for pose: Transform3D in BatchPoses.of(batch):
			if pose.basis.get_scale().x < FELLED:
				gone.append(middle + Vector2(pose.origin.x, -pose.origin.z) / Grid.SIZE * drawn)
	var standing := PackedVector4Array()
	for trunk: Vector4 in known[view.id]:
		var at := Vector2(trunk.x, trunk.y)
		if not Array(gone).any(func(foot: Vector2) -> bool: return foot.is_equal_approx(at)):
			standing.append(trunk)
	note(catalogue, view.id, standing)

static func keep(catalogue: MapCatalogue, view: MapRoomView, holes: Array[PackedVector3Array]) -> void:
	var deck := view.get_node_or_null("Deck") as MeshInstance3D
	if deck == null:
		return
	var flet: String = view.id
	var decks: Dictionary = catalogue.get_meta(DECKS, {})
	var kept: Array = decks.get(flet, [])
	kept = kept.filter(func(entry: Array) -> bool: return (entry[0] as WeakRef).get_ref() != null)
	kept.append([weakref(deck), holes])
	decks[flet] = kept
	catalogue.set_meta(DECKS, decks)
	cut_again(catalogue, flet)

static func cut_again(catalogue: MapCatalogue, flet: String) -> void:
	var openings: Array[PackedVector3Array] = holes_of(catalogue, flet)
	var decks: Dictionary = catalogue.get_meta(DECKS, {})
	for entry: Array in decks.get(flet, []):
		var deck := (entry[0] as WeakRef).get_ref() as MeshInstance3D
		if deck == null:
			continue
		var all: Array[PackedVector3Array] = []
		all.assign(entry[1])
		all.append_array(openings)
		deck.mesh = TreeDeck.deck_mesh(MallornFlet.FOLDER + MallornFlet.DECK, all)

static func holes_of(catalogue: MapCatalogue, flet: String) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var known: Dictionary = catalogue.get_meta(TRUNKS, {})
	var layout: MapLayout = catalogue.layout
	var floor_top: float = DressingKeepOuts.height_of(layout, flet) + TreeDeck.TOP
	var rooms: Array = known.keys()
	rooms.sort()
	for room: String in rooms:
		for trunk: Vector4 in known[room]:
			if trunk.w <= floor_top:
				continue
			var spot: Vector2 = DressingKeepOuts.deck_spot(Vector2(trunk.x, trunk.y), layout.centre_of(flet), layout.dims_of(flet))
			if DressingKeepOuts.on_deck(spot, trunk.z):
				out.append(opening(spot, trunk.z))
	return out

static func opening(at: Vector2, radius: float) -> PackedVector3Array:
	var bounds := PackedVector3Array()
	for side: int in SIDES:
		var out := Vector2.from_angle(TAU * side / SIDES)
		bounds.append(Vector3(-out.x, -out.y, -out.dot(at) - radius))
	return bounds
