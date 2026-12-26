# tier: fast
extends "res://tests/test_support.gd"

const PLACE: StringName = &"space:release-smoke"

var failed: bool = false
var window: MapWindow
var draw: SideDraw

func stand_tiles() -> Dictionary[Vector4i, Node3D]:
	var stood: Dictionary[Vector4i, Node3D] = {}
	for key: Vector4i in [Vector4i(1, 0, 0, 0), Vector4i(1, 1, 0, 0)]:
		var tile := Node3D.new()
		draw.add_child(tile)
		draw.built[key] = tile
		stood[key] = tile
	return stood

func stands(stood: Dictionary[Vector4i, Node3D]) -> bool:
	for key: Vector4i in stood:
		if not draw.built.has(key) or not is_same(draw.built[key], stood[key]):
			return false
	return true

func stand_shell() -> Node:
	var shell := draw.get_node("CaveShellDraw") as CaveShellDraw
	shell.follow(TileStore.new(), str(PLACE), [0], Vector3i.ZERO, Vector3.ZERO, null)
	var bare: Array = [ArrayMesh.new(), PackedInt32Array()]
	shell.attach([bare, bare], str(PLACE) + "|0|0,0")
	return shell.get_node_or_null("Shell_0")

func shell_takes_paint() -> bool:
	var rock := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.UP, Vector3.RIGHT])
	rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var one: Array = [rock, PackedInt32Array([0])]
	var shell := CaveShellDraw.new()
	root.add_child(shell)
	shell.follow(TileStore.new(), str(PLACE), [0], Vector3i.ZERO, Vector3.ZERO, null)
	shell.attach([one, one], str(PLACE) + "|0|0,0")
	var parts: Array[Node] = shell.find_children("*", "MeshInstance3D", true, false)
	var painted: bool = parts.size() == 2 and parts.all(func(part: Node) -> bool:
		return (part as MeshInstance3D).layers & RenderLayers.PAINTED_ROCK_LAYER != 0 and (part as MeshInstance3D).layers & 1 != 0)
	shell.queue_free()
	return painted

func gone(node: Variant) -> bool:
	return not is_instance_valid(node) or (node as Node).is_queued_for_deletion()

func put(storey: int) -> void:
	window.cache.put(PLACE, storey, FrameState.new(PLACE))

func step() -> void:
	await process_frame
	await process_frame

func evict(storey: int) -> void:
	window.cache.evict(window.cache.peek(PLACE, storey))
	await step()

func run() -> void:
	check(shell_takes_paint(), "the cave rock is on the layer a painting colours, beside its own")
	window = MapWindow.new()
	draw = SideDraw.new()
	draw.pieces = SidePieces.new()
	draw.pieces.frames = PackedStringArray(["", str(PLACE)])
	draw.attach(window)
	get_root().add_child(draw)
	var stood: Dictionary[Vector4i, Node3D] = stand_tiles()
	var rock: Variant = stand_shell()
	check(rock != null, "a piece of the cave shell stands")
	window.active_frame = PLACE
	put(1)
	await evict(1)
	check(stands(stood), "the walls of the place the body is in stay when the cache lets go of another storey of it")
	put(0)
	put(1)
	window.cache.drop_all()
	await step()
	check(stands(stood), "they stay when the cache lets go of everything")
	check(not gone(rock), "so does the rock of a cave the body is in")
	put(0)
	put(1)
	window.active_frame = MapLayout.WORLD
	await evict(1)
	check(stands(stood), "a place the body left keeps its walls while the cache holds a storey of it")
	await evict(0)
	check(draw.built.is_empty() and gone(rock), "the last storey let go frees the walls and the rock of a place the body left")
	window.active_frame = PLACE
	await step()
	stood = stand_tiles()
	rock = stand_shell()
	var most: int = window.cache.entries_most
	window.cache.entries_most = 0
	put(0)
	await step()
	check(stands(stood), "a release while the frame is still drawn takes no walls")
	window.active_frame = MapLayout.WORLD
	await step()
	check(draw.built.is_empty() and gone(rock), "a place let go in the switch away from it frees its walls and its rock once it is left")
	window.cache.entries_most = most
	window.active_frame = PLACE
	await step()
	stood = stand_tiles()
	window.active_frame = MapLayout.WORLD
	await step()
	check(draw.built.is_empty(), "a place left with nothing in the cache keeps no walls")
	window.active_frame = PLACE
	await step()
	stood = stand_tiles()
	rock = stand_shell()
	put(0)
	window.active_frame = MapLayout.WORLD
	await step()
	check(stands(stood), "a place just left keeps its walls while its rooms are kept")
	window.cache.drop_all()
	put(0)
	window.cache.peek(PLACE, 0).speculative = true
	await step()
	check(draw.built.is_empty() and gone(rock), "a place let go and built ahead again before the next frame frees the walls of the visit")
	draw.free()
	window.free()
	end_test(1 if failed else 0)
