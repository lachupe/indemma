extends RefCounted

## The props layer for a synthetic map (FEAT.126 stage 3). The client draws the props layer (data/overlays/props.json.gz) and
## decides nothing from a room's words; a test map has no bake. lay() writes into an overlay what the bake would hold for each
## room of the map: the word rules' answer (RoomProps.derive(), the engine the props bake runs), as `baked_props` with
## origin words, and a forest's look as `variant`. The stand-in of tools/props_bake.py for a test, never a second source.
##
##   PropsLayerFixture.lay(overlay, catalogue)               every room of the map
##   PropsLayerFixture.lay(overlay, catalogue, ["20", "21"]) those rooms
##
## Call it after the room entries a test sets (set_room_entry() replaces a room's whole entry, baked props included).

static func lay(overlay: MapOverlay, catalogue: MapCatalogue, ids: Array = []) -> void:
	var which: Array = ids if not ids.is_empty() else catalogue.room_table.ids()
	for id: String in which:
		var baked: Array = []
		for record: Dictionary in RoomProps.derive(catalogue, id):
			baked.append({"prop": PropNames.name_of(record), "origin": "words", "builder": "props",
				"evidence": "%s: %s" % [record["source"], record["evidence"]]})
		var variant: int = RoomProps.derive_variant(catalogue, id) if catalogue.field(id, "terrain", "") == "FOREST" else -1
		# A layer under the edited file (`base`) as well as the merged `data`: Reset room goes back to what the layers say.
		for held: Dictionary in [overlay.data, overlay.base]:
			var rooms: Dictionary = held["rooms"]
			var entry: Dictionary = (rooms.get(id, {}) as Dictionary).duplicate(true)
			if not baked.is_empty():
				entry["baked_props"] = baked.duplicate(true)
			if variant >= 0 and not entry.has("variant"):
				entry["variant"] = variant
			if not entry.is_empty():
				rooms[id] = entry
	overlay.forget_resolved()
