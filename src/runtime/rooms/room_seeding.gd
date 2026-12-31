class_name RoomSeeding
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")


static func seeded_items(overlay: MapOverlay, catalogue: MapCatalogue, id: String, patch: Dictionary) -> Array[Dictionary]:
	LapSpy.lap("room_seeding:6")
	var result: Array[Dictionary] = []
	LapSpy.lap("room_seeding:7")
	if (patch.get("accents", []) as Array).is_empty():
		LapSpy.lap("room_seeding:8")
		return result
	LapSpy.lap("room_seeding:9")
	var rng := RandomNumberGenerator.new()
	LapSpy.lap("room_seeding:10")
	rng.seed = (OverlayKeys.stable_key(catalogue, id) + ":terrain-v1").hash()
	LapSpy.lap("room_seeding:11")
	var region: String = overlay.region_of(catalogue, id)
	LapSpy.lap("room_seeding:12")
	var counted: Dictionary[String, int] = {}
	LapSpy.lap("room_seeding:13")
	for draw: Dictionary in TerrainPlacing.accent_draws(patch, rng, RoomArea.plain()):
		LapSpy.lap("room_seeding:14")
		var point: Vector3 = draw["point"]
		LapSpy.lap("room_seeding:15")
		var piece: String = draw["piece"]
		LapSpy.lap("room_seeding:16")
		result.append({"id": MapOverlay.numbered("seed", piece, counted), "prop": piece, "origin": "seeded",
			"evidence": "one of the things %s leaves lying about" % (region if not region.is_empty() else "the region"),
			"authored": false, "at": [snappedf(point.x, 0.01), snappedf(-point.z, 0.01)],
			"facing": snappedf(Compass.bearing_of(float(draw["yaw"])), 0.1), "height": draw["height"]})
	LapSpy.lap("room_seeding:20")
	return result
