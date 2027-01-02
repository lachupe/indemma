class_name RoomSeeding
extends RefCounted


static func seeded_items(overlay: MapOverlay, catalogue: MapCatalogue, id: String, patch: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if (patch.get("accents", []) as Array).is_empty():
		return result
	var rng := RandomNumberGenerator.new()
	rng.seed = (OverlayKeys.stable_key(catalogue, id) + ":terrain-v1").hash()
	var region: String = overlay.region_of(catalogue, id)
	var counted: Dictionary[String, int] = {}
	var inside: bool = BakedRooms.indoor(catalogue, id) and not BakedRooms.flag(catalogue, id, "cave")
	for draw: Dictionary in TerrainPlacing.accent_draws(patch, rng, RoomArea.plain()):
		var point: Vector3 = draw["point"]
		var piece: String = draw["piece"]
		if inside and NatureKit.is_open_air(piece):
			continue
		result.append({"id": MapOverlay.numbered("seed", piece, counted), "prop": piece, "origin": "seeded",
			"evidence": "one of the things %s leaves lying about" % (region if not region.is_empty() else "the region"),
			"authored": false, "at": [snappedf(point.x, 0.01), snappedf(-point.z, 0.01)],
			"facing": snappedf(Compass.bearing_of(float(draw["yaw"])), 0.1), "height": draw["height"]})
	return result
