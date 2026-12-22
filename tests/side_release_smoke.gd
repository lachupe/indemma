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

func put(storey: int) -> void:
	window.cache.put(PLACE, storey, FrameState.new(PLACE))

func run() -> void:
	window = MapWindow.new()
	draw = SideDraw.new()
	draw.pieces = SidePieces.new()
	draw.pieces.frames = PackedStringArray(["", str(PLACE)])
	draw.attach(window)
	var stood: Dictionary[Vector4i, Node3D] = stand_tiles()
	var rock: Node = stand_shell()
	check(rock != null, "a piece of the cave shell stands")
	window.active_frame = PLACE
	put(1)
	window.cache.evict(window.cache.peek(PLACE, 1))
	check(stands(stood), "the walls of the place the body is in stay when the cache lets go of another storey of it")
	put(0)
	put(1)
	window.cache.drop_all()
	check(stands(stood), "they stay when the cache lets go of everything")
	check(not rock.is_queued_for_deletion(), "so does the rock of a cave the body is in")
	put(0)
	put(1)
	window.active_frame = MapLayout.WORLD
	window.cache.evict(window.cache.peek(PLACE, 1))
	check(stands(stood), "a place the body left keeps its walls while the cache holds a storey of it")
	window.cache.evict(window.cache.peek(PLACE, 0))
	check(draw.built.is_empty() and rock.is_queued_for_deletion(), "the last storey let go frees the walls and the rock of a place the body left")
	draw.free()
	window.free()
	end_test(1 if failed else 0)
