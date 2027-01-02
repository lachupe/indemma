# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	for dims: Vector2 in [Vector2(0.5, 1.0), Vector2(1.0, 0.5), Vector2(2.0, 1.0), Vector2(0.25, 0.25), Vector2(0.625, 0.8)]:
		var scale: float = minf(1.0, sqrt(dims.x * dims.y))
		var back: Basis = RectIndex.shape_back(dims, scale)
		var stretch := Basis.from_scale(Vector3(dims.x, 1.0, dims.y))
		for yaw: float in [0.0, PI / 2, PI, -PI / 2]:
			var deck := Node3D.new()
			deck.name = "bridge"
			deck.rotation.y = yaw
			var drawn: Basis = stretch * DeckShape.turned("bridge", deck.basis, Basis.IDENTITY, back) * deck.basis
			var length: Vector3 = drawn.x
			var along_room: float = dims.x if absf(cos(yaw)) > 0.5 else dims.y
			check(is_equal_approx(length.length(), along_room), "a deck at yaw %.2f in a room of %s is drawn %.3f long, the room %.3f" % [yaw, dims, length.length(), along_room])
			check(is_equal_approx(drawn.y.length(), scale), "a deck in a room of %s is drawn %.3f high, the room's scale %.3f" % [dims, drawn.y.length(), scale])
			deck.free()
		var cross := Node3D.new()
		cross.name = "bridge_cross"
		var both: Basis = stretch * DeckShape.turned("bridge_cross", Basis.IDENTITY, Basis.IDENTITY, back)
		check(is_equal_approx(both.x.length(), dims.x) and is_equal_approx(both.z.length(), dims.y), "a crossing of bridges in a room of %s reaches all four sides" % dims)
		cross.free()
		var other := Node3D.new()
		other.name = "barrel"
		check(DeckShape.turned("barrel", Basis.IDENTITY, Basis.IDENTITY, back) == back, "a prop that is no deck keeps its shape in a room of %s" % dims)
		other.free()
	print("Deck length smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
