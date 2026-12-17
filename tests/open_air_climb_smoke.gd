# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

const UP_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "hole", "climb", "tree"]

func run() -> void:
	way_checks()
	rim_checks()
	end_test(1 if failed else 0)

func built(kind: String, open_air: bool) -> RoomWaysBuilder.Mesher:
	var anchor: Dictionary = {"way": kind, WayMouth.FINISH: WayMouth.NATURAL, WayMouth.SEED: 0,
		WayShape.REACH: WayShape.reach("up"), WayMouth.OPEN_AIR: open_air}
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(m, kind, "up", WayShape.size_of(anchor), RoomWays.material_for(kind, "", ["FIELD"]), "rock", false, anchor)
	return m

func way_checks() -> void:
	check(not WayShape.open_air_faced().is_empty(), "the kinds drawn as a rock face under open sky are named")
	for kind: String in WayShape.open_air_faced():
		var m: RoomWaysBuilder.Mesher = built(kind, true)
		check(m.timber_mesh() == null, "%s up under open sky: no rope, frame or slab" % kind)
		var face: AABB = m.plain_mesh().get_aabb() if m.plain_mesh() != null else AABB()
		check(face.end.y >= WayShape.reach("up") * 0.5, "%s up under open sky: a rock face to climb (%s)" % [kind, face])
		check(WayMouth.rock_faced(kind, "up", {WayMouth.OPEN_AIR: true}), "%s up under open sky is rock-faced" % kind)
		check(not WayMouth.rock_faced(kind, "down", {WayMouth.OPEN_AIR: true}), "%s down is never rock-faced" % kind)
	for kind: String in UP_KINDS:
		if kind in WayShape.open_air_faced():
			check(not WayMouth.rock_faced(kind, "up", {WayMouth.OPEN_AIR: false}), "%s up under a roof keeps its own look" % kind)
	var roofed: RoomWaysBuilder.Mesher = built("rope", false)
	check(roofed.timber_mesh() != null, "a rope up under a roof is still a rope")

func rim_checks() -> void:
	for kind: String in WayShape.open_air_faced():
		for open_air: bool in [true, false]:
			var icon := PortalIcon.new()
			root.add_child(icon)
			icon.build_shaft_rim({"way": "up", "kind": kind, WayMouth.OPEN_AIR: open_air}, {}, "")
			var rails: int = 0
			for piece: MeshInstance3D in icon.pieces:
				rails += 1 if str(piece.get_meta("label", "")) == "Rail" else 0
			if open_air or kind == "climb":
				check(rails == 0, "%s up under %s: no frame or rail in the air (%d)" % [kind, "open sky" if open_air else "a roof", rails])
			else:
				check(rails > 0, "%s up under a roof keeps its landing rails" % kind)
			icon.queue_free()
