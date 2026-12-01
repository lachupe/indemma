# tier: map
extends "res://tests/test_support.gd"

# The ice of the chasm of Unqalome (TODO FEAT.50; src/runtime/rooms/ice_coat.gd, src/runtime/world/shaders/ice_coat.gdshader). On the
# real map, the shipped layers, in the game itself:
#
#   ./run.sh --headless --script tests/ice_coat_smoke.gd -- --map=/path/to/adra.xml
#
#   - every room of the chasm's space gets some; the amount rises with depth, from the space's top to the Ice Mound, and
#     the words win where they say more (the iced and solid rooms) or less
#     (the Crypt Entrance, "preserved from the flow of ice");
#   - the warm caverns get a touch at most; no room outside the space gets any;
#   - drawn, from the rim and from the floor: every drawn piece of a chasm room wears the coat at its room's amount
#     (rock faces, floor, the curtains between the levels, props, ways), the mobs and labels do not, and no piece of a
#     room outside the space does.

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: MapExplorer
var catalogue: MapCatalogue

func _initialize() -> void:
	call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await create_timer(1.5).timeout
	for i: int in range(6):
		await process_frame
	app.window.plans.finish_all()
	for i: int in range(3):
		await process_frame

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()

## The drawn pieces of a view, but its mobs' and its labels'.
func pieces(view: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	_gather(view, found)
	return found

func _gather(node: Node, found: Array[GeometryInstance3D]) -> void:
	for child: Node in node.get_children():
		if str(child.name) == IceCoat.MOBS_GROUP or child is Label3D or child is SpriteBase3D:
			continue
		if child is GeometryInstance3D:
			found.append(child as GeometryInstance3D)
		_gather(child, found)

## The drawn rooms' coats: [the chasm rooms with a piece bare, the rooms outside with a piece coated, chasm rooms seen].
func drawn_coats(window: MapWindow) -> Array:
	var bare: Array[String] = []
	var stray: Array[String] = []
	var seen: Array[String] = []
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		var amount: float = IceCoat.amount_of(catalogue, id)
		var all: Array[GeometryInstance3D] = pieces(view)
		if amount > 0.0:
			seen.append(id)
			var missing: int = 0
			for shape: GeometryInstance3D in all:
				var over := shape.material_overlay as ShaderMaterial
				if not IceCoat.coated(shape) and over == null:
					missing += 1
				elif IceCoat.coated(shape) and absf(float(over.get_shader_parameter("amount")) - amount) > 0.001:
					missing += 1
			if missing > 0 or all.is_empty() or absf(float(view.get_meta("ice_coat", 0.0)) - amount) > 0.001:
				bare.append("%s (%d of %d)" % [id, missing, all.size()])
			var mobs: Node = view.get_node_or_null(IceCoat.MOBS_GROUP)
			if mobs != null:
				for shape: Node in mobs.find_children("*", "GeometryInstance3D", true, false):
					if IceCoat.coated(shape as GeometryInstance3D):
						stray.append("%s's mob" % id)
						break
		else:
			for shape: GeometryInstance3D in all:
				if IceCoat.coated(shape):
					stray.append(id)
					break
	return [bare, stray, seen]

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	catalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of("60190")

	# The space.
	check(IceCoat.space_of(catalogue) == frame, "The iced space is the chasm's: %s" % frame)
	var missing: Array[String] = []
	for key: String in IceCoat.WORDS:
		var id: String = SpaceNesting.resolve_key(layout, key)
		if id.is_empty() or layout.frame_of(id) != frame:
			missing.append(key)
		check(str(IceCoat.WORDS[key]) in IceCoat.KINDS, "%s's kind is one of the words' (%s)" % [key, IceCoat.WORDS[key]])
	check(missing.is_empty(), "Every room whose words win is on the map, in the space: %s" % [missing])
	var bare: Array[String] = []
	for id: String in SpaceNesting.members_of(layout, frame):
		if IceCoat.amount_of(catalogue, id) <= 0.0:
			bare.append(id)
	check(bare.is_empty(), "Every room of the space gets some: %s" % [bare])

	# By depth.
	var top: float = IceCoat.amount_of(catalogue, "60190")
	var floor_amount: float = IceCoat.amount_of(catalogue, "60221")
	check(top <= 0.2 and absf(floor_amount - 1.0) < 0.001,
		"The top of the chasm has a little (%.2f), the Ice Mound all (%.2f)" % [top, floor_amount])
	var plain: Array[String] = []
	for id: String in SpaceNesting.members_of(layout, frame):
		if IceCoat.kind_of(catalogue, id).is_empty():
			plain.append(id)
	plain.sort_custom(func(a: String, b: String) -> bool: return layout.ground.stand_height(a) > layout.ground.stand_height(b))
	var falls: Array[String] = []
	var amounts: Array[String] = []
	for i: int in range(plain.size()):
		amounts.append("%s %.1f:%.2f" % [plain[i], layout.ground.stand_height(plain[i]), IceCoat.amount_of(catalogue, plain[i])])
		if i > 0 and IceCoat.amount_of(catalogue, plain[i]) < IceCoat.amount_of(catalogue, plain[i - 1]) - 0.001:
			falls.append(plain[i])
	print("  amounts, top down: ", ", ".join(amounts))
	check(falls.is_empty(), "Down the space the ice never thins (rooms of the depth alone): %s" % [falls])
	var middle: float = IceCoat.amount_of(catalogue, "60838")
	check(middle > top + 0.2 and middle < floor_amount - 0.1, "Halfway down (60838) it is between: %.2f" % middle)
	check(IceCoat.amount_of(catalogue, "60819") >= IceCoat.ICED_LEAST and IceCoat.amount_of(catalogue, "60811") >= 0.999,
		"The words win where they say more: the iced path (60819) %.2f, the Icy Chamber (60811) %.2f" % [
		IceCoat.amount_of(catalogue, "60819"), IceCoat.amount_of(catalogue, "60811")])
	var crypt: float = IceCoat.amount_of(catalogue, "60222")
	var warm: float = IceCoat.amount_of(catalogue, "60828")
	check(crypt > 0.0 and crypt <= IceCoat.SPARED_MOST and warm > 0.0 and warm <= IceCoat.WARM_MOST,
		"and less: the Crypt Entrance, spared, a frost (%.2f); the warm Dark Cavern a touch (%.2f)" % [crypt, warm])
	var outside: Array[String] = []
	for id: Variant in catalogue.rooms:
		if layout.frame_of(str(id)) != frame and IceCoat.amount_of(catalogue, str(id)) != 0.0:
			outside.append(str(id))
	check(outside.is_empty(), "No room outside the space gets ice: %s" % [outside])

	# Drawn.
	var window: MapWindow = app.window
	for at: String in ["60816", "60221"]:
		await go(at)
		var found: Array = drawn_coats(window)
		check((found[2] as Array).size() >= (8 if at == "60816" else 5), "From %s the chasm's rooms are drawn: %d" % [at, (found[2] as Array).size()])
		check((found[0] as Array).is_empty(), "and every drawn piece of each wears its coat: %s" % [found[0]])
		check((found[1] as Array).is_empty(), "no piece of a room outside the space does, nor a mob: %s" % [found[1]])
		if at == "60816":
			var liners: int = 0
			var coated_liners: int = 0
			var bare_liners: Array[String] = []
			for id: String in window.views:
				for liner: Node in (window.views[id] as Node).find_children("Liner", "Node3D", true, false):
					for shape: Node in liner.find_children("*", "GeometryInstance3D", true, false) + ([liner] if liner is GeometryInstance3D else []):
						liners += 1
						if IceCoat.coated(shape as GeometryInstance3D):
							coated_liners += 1
						else:
							bare_liners.append("%s %s %s" % [id, shape.name, (shape as GeometryInstance3D).material_overlay])
			check(liners > 0 and coated_liners == liners, "The curtains of rock between the levels are iced: %d of %d %s" % [coated_liners, liners, bare_liners])
	var shared: ShaderMaterial = IceCoat.material(0.5)
	check(shared == IceCoat.material(0.5) and shared.shader == IceCoat.SHADER and shared != IceCoat.material(1.0),
		"One material an amount, shared")
	print("Ice coat smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
