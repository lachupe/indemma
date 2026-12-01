class_name RoomSeeding
extends RefCounted

# The region's accents scattered in a room: the crate, the log, the stones a region leaves lying about,
# drawn from the terrain's own generator. This was MapOverlay.seeded_items(); it moved here as it was
# (docs/current/architecture.md, "Split files"), taking the overlay as its first parameter, because the draw
# (TerrainDressing.accent_draws()) is sized by NatureKit, a kit of meshes, and so belongs above the model: the
# overlay naming it was the last edge tying the model's files into the views' dependency cycle. The overlay is
# given it now by whoever builds one (MapOverlay.seeding = RoomSeeding.seeded_items, or LayoutPipeline's
# Options.seeding), and asks for it through that Callable without naming this class (package 3D2).
#
# Threads: nothing here keeps state. The draw reads constants only when no roads are given, as here, so the
# loader's thread may ask (MapOverlay.check_edits() from LayoutPipeline).

## The region's accents that fell in this room: at most two, and most rooms none.
##
## Drawn from the terrain's own generator, in the order the terrain once planted them, so that
## every accent is the piece it always was and stands where it always stood. The terrain still
## takes the same draws (TerrainDressing.accent_draws), so nothing it scatters afterwards moves.
static func seeded_items(overlay: MapOverlay, catalogue: MapCatalogue, id: String, patch: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if (patch.get("accents", []) as Array).is_empty():
		return result
	var rng := RandomNumberGenerator.new()
	rng.seed = (OverlayKeys.stable_key(catalogue, id) + ":terrain-v1").hash()
	var region: String = overlay.region_of(catalogue, id)
	var counted: Dictionary[String, int] = {}
	for draw: Dictionary in TerrainDressing.accent_draws(patch, rng, RoomArea.plain()):
		var point: Vector3 = draw["point"]
		var piece: String = draw["piece"]
		result.append({"id": MapOverlay.numbered("seed", piece, counted), "prop": piece, "origin": "seeded",
			"evidence": "one of the things %s leaves lying about" % (region if not region.is_empty() else "the region"),
			"authored": false, "at": [snappedf(point.x, 0.01), snappedf(-point.z, 0.01)],
			"facing": snappedf(Compass.bearing_of(float(draw["yaw"])), 0.1), "height": draw["height"]})
	return result
