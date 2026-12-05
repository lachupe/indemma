class_name MapProps
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const AfloatBob = preload("res://src/runtime/bodies/afloat_bob.gd")


# Puts a room's props on its floor.
#
# RoomProps says what a room has -- a chest, a fountain, two barrels, a notice -- and the
# overlay may say so directly. This decides where each one stands and builds it, from the
# asset packs where a piece exists and procedurally where it does not.
#
# Where a thing goes follows from what it is. Furniture stands against a wall, and a wall
# is a side the map closes off, so a chest never floats at the edge of an open field. A
# landmark -- a fountain, a well, a statue, a camp -- takes one of the four quarters of the
# floor. A lamp-post or a signpost stands beside the way in. Growing things go wherever
# there is room at the edge. Nothing stands in the middle or in the approaches: that is
# where the player, the mobs and any fight between them are staged, the same rule the
# terrain scatter follows.
#
# Props also keep out of what the terrain has already put down. A chest inside a tree
# trunk is worse than no chest, so what the scatter placed is read back and treated as
# taken, and so are a town's buildings and street furniture. Nothing moves for a prop:
# props are added to a room after it is built, so a room looks the same with props off as
# it did before they existed.

## Builds the room's props under a "Props" node and returns what was placed.
##
## Every prop is an item of the room's (MapOverlay.room_items), and its node carries what the
## item says about it: its id, why it is in the room and the evidence for that, and whether a
## hand decided where it stands. That is what the tooltip and the editor read back, so that
## nothing about a prop's provenance lives anywhere but in the overlay and the room's text.
static func build(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	# Why an item of the room's list stands nowhere (item id -> reason), kept on the room as meta PropFates.META for tools/props_placed_dump.gd.
	var fates: Dictionary = {}
	room.set_meta(PropFates.META, fates)
	room.remove_meta(DialRanks.THINNED)   # (built again, a room's props mark their spares again: FIX.754)
	room.banned_styles = PropLooks.banned_styles(catalogue.layout.space_of(room.id))
	var items: Array[Dictionary] = overlay.room_items(catalogue, room.id)
	# An exact hand item (ADR 0210: a line with an `anchor`) is laid where its line says by lay_exact() and by nothing else: no
	# spot search, look, amount, culling rule or drop below sees it.
	var exact: Array[Dictionary] = []
	var loose: Array[Dictionary] = []
	for item: Dictionary in items:
		(exact if PropAnchor.exact(item) else loose).append(item)
	items = loose
	var front: Dictionary = waterfront_item(room, items)
	if not front.is_empty():
		items.append(front)
	var key: String = OverlayKeys.stable_key(catalogue, room.id)
	var art: Dictionary = PropWallArt.mural_item(key, items)
	if not art.is_empty():
		items.append(art)
	var listed: Array[Dictionary] = items.duplicate()
	items = PropWallArt.settle_wall_art(room, catalogue, overlay, key, items)
	for gone: Dictionary in listed:
		if not items.has(gone):
			fates[str(gone["id"])] = "the room's wall art replaces it (settle_wall_art)"
	# As many of a thing as the words say (`amount`, `n`; FEAT.126, FEAT.306 step 2b): copies placed like the item (PropAmounts).
	items = ZoneDressing.kept(room.id, PropAmounts.expand(items, key, PropAmounts.cells_of(room, catalogue)), fates)   # (a bare play zone: FEAT.268)
	# The top of a single boulder or rock carries no stone (the user at 101929: "remove ALL rocks from the top of the boulder"): the
	# boulder its words name, or a room's below it, is that rock itself, not a prop (TerrainDressing.words_rock_is_a_top()). A hand's prop stays.
	if TerrainDressing.words_rock_is_a_top(catalogue, room.id):
		items = PropFates.lose(items, fates, "the top of a single boulder or rock carries no stone", func(item: Dictionary) -> bool: return item["origin"] != "hand" and rock_item(item))
	items = DeckShape.one_deck(PropFates.lose(items, fates, "a settlement's ring prop (Settlements.ring_prop), or the room's gem draws it (GemSchema.replaces_props)", func(item: Dictionary) -> bool: return item["origin"] != "hand" and (Settlements.ring_prop(catalogue, overlay, room.id, str(item["prop"])) or GemSchema.replaces_props(catalogue.layout, room.id))), fates)   # one deck a room (FEAT.120)
	if items.is_empty() and exact.is_empty():
		return records
	var taken: Array[Vector3] = PropSlots.occupied(room)
	# The same without the terrain's scatter: where a kind that `clears` its ground (a hut, TODO Y.13) may stand.
	var firm: Array[Vector3] = PropSlots.occupied(room, false)
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append(BakedEdges.closure_on(catalogue, room.id, side))
	var group := Node3D.new()
	group.name = "Props"
	room.add_child(group)
	var unplaced: Array[String] = []
	var shared: Array[String] = []
	var stood: Array = []   # [holder, item] of each that stood: the room's landmark is found among them (PiecePlacer.landmark_of())
	var hosts: Dictionary = {}   # FIX.786: name -> holder of each thing that stood on the floor: a guest's host (top_slot())
	# The hand's exact items first: their places are final, and whatever the rules place afterwards keeps out of their way.
	for item: Dictionary in exact:
		var laid: Node3D = lay_exact(group, room, catalogue, overlay, item)
		if laid == null:
			continue
		if not hosts.has(str(item["prop"])):
			hosts[str(item["prop"])] = laid
		var laid_kind: String = RoomProps.kind_of(str(item["prop"]))
		var footprint: Array[Vector3] = PropSlots.footprints(RoomProps.kinds().get(laid_kind, {}), {"position": laid.position, "yaw": laid.rotation.y})
		taken.append_array(footprint)
		firm.append_array(footprint)
		records.append({"name": item["prop"], "kind": laid_kind, "position": laid.position, "yaw": laid.rotation.y,
			"place": item["anchor"], "index": -1, "item": item["id"], "origin": item["origin"], "pinned": true, "exact": true})
		stood.append(PropAmounts.stood(laid, item))
	# The arranged kinds met so far (arrange()): how many stand, 0 for one the words name in the singular, -1 for one
	# the words say nothing of.
	var grouped: Dictionary[String, int] = {}
	# Where the neighbours' props of a kind kept apart across a border stand (spaced_slot(), FIX.184), worked out once.
	var spaced_memo: Dictionary = {}
	# The ground the room's accents are toned towards, read only where the room has one.
	var ground: Color = Color.WHITE
	for item: Dictionary in items:
		if item["origin"] == "seeded":
			ground = PropLooks.accent_ground(overlay.resolve(catalogue, room.id), room)
			break
	# What already has a place goes down first -- what a hand put somewhere, and the accents where they were scattered. Those
	# places are final, and whatever the rules place afterwards keeps out of their way.
	var order: Array[int] = []
	for fixed: bool in [true, false]:
		for index: int in range(items.size()):
			if items[index].has("art"):
				continue
			if items[index].has("at") == fixed and (fixed or RoomProps.kind_of(str(items[index]["prop"])) != PropWallArt.MURAL):
				order.append(index)
	# The wall art last: it takes the stretch of wall nothing stands in front of (fresco_slot()).
	for index: int in range(items.size()):
		if not items[index].has("at") and not items[index].has("art") and RoomProps.kind_of(str(items[index]["prop"])) == PropWallArt.MURAL:
			order.append(index)
	# What the words put on another thing of the room (a baked prop's `on`, FIX.786) goes down after its host has stood.
	var hosts_first: Array[int] = []
	var guests: Array[int] = []
	for index: int in order:
		(guests if items[index].has("on") and not items[index].has("at") else hosts_first).append(index)
	hosts_first.append_array(guests)
	order = hosts_first
	# The art of the room's reading of its words first of all (place_wall_art()): it outranks what the rules stand
	# about, and a seeded accent against the wall it covers goes (the user, 2026-10-17).
	var covered: Array[Dictionary] = PropWallArt.place_wall_art(group, room, sides, items, taken, records, unplaced, catalogue, overlay)
	var cleared_for_art: Array[String] = []
	# What one thing of the room carries of another (a kind's `carries`, carried()): the gallows its hanged body.
	var carrying: Dictionary = carried(items)
	var carried_names: Array[String] = []
	for index: int in order:
		var item: Dictionary = items[index]
		var name: String = item["prop"]
		var seeded: bool = item["origin"] == "seeded"
		var kind: String = name if seeded else RoomProps.kind_of(name)
		# An archway or a portcullis named on a side is the side's own look (RoomArches), never a prop standing in the room (FEAT.144 T2).
		if not seeded and RoomProps.side_owned(name):
			fates[str(item["id"])] = "a side's own arch or portcullis, not a prop"
			continue
		# Drawn as a part of what carries it (the body under the gallows' noose), not on a place of its own.
		if (carrying["carried"] as Dictionary).has(index):
			carried_names.append(name)
			fates[str(item["id"])] = "drawn as a part of what carries it"
			continue
		var size: float = float(item.get("scale", 1.0))
		var spec: Dictionary = PropLooks.piece_spec(name, float(item.get("height", 1.0)), ground) if seeded else RoomProps.kinds().get(kind, {})
		if spec.is_empty():
			fates[str(item["id"])] = "no kind spec for %s" % name
			continue
		# A kind that is another thing under a roof or rock (its `indoor`): a lamp is a post beside the way in a street
		# and a lantern hung at a wall in a house or a cave.
		if not seeded:
			spec = PropSlots.under_roof(spec, room.sky, PropLooks.culture_appearance(spec, RoomProps.appearance_of(name), room.things_culture))
			# The kit-trees trial (NatureKit.tree_trial(), off as shipped): a `tree` in its one wood is a kit's tree.
			spec = NatureKit.trial_spec(kind, spec, room.id)
		if not is_equal_approx(size, 1.0):
			spec = spec.duplicate()
			spec["footprint"] = float(spec.get("footprint", 0.5)) * size
		# A carrier stands with the pieces of what it carries added to its own.
		var carries: Array = (carrying["carriers"] as Dictionary).get(index, [])
		if not carries.is_empty():
			spec = spec.duplicate()
			var with: Array = (spec.get("pieces", []) as Array).duplicate()
			for carried_kind: Variant in carries:
				with.append_array(((RoomProps.kinds()[kind] as Dictionary)["carries"] as Dictionary)[carried_kind].get("pieces", []))
			spec["pieces"] = with
		# FIX.786: a thing the words put on another of the room's things (its `on`: the lantern on 116785's mine cart) stands on that
		# thing's top in its kind's `on_top` form, neither set along the walls nor hung, where its host stood and the top holds it
		# (top_slot()); else it is placed as its kind is.
		var on_host: Dictionary = {}
		if not seeded and item.has("on") and not item.has("at") and spec.get("on_top") is Dictionary:
			on_host = top_slot(hosts.get(str(item["on"])), spec["on_top"])
			if not on_host.is_empty():
				spec = on_top_spec(spec)
		var place_kind: String = str(spec.get("place", "edge"))
		# A side named on a way through (a `sided` kind) or a span is the side it is the way through on; on anything
		# else the side or the corner named (`lumber@north`, `pot@southeast`) is where in the room it stands, as the
		# room's words put it ("charred pieces of lumber lie against the northern wall"): toward_slots().
		var way: bool = place_kind == "span" or bool(spec.get("sided", false))
		var side: int = MapPresentation.SIDES.find(RoomProps.side_of(name)) if way else -1
		var toward: String = "" if way or seeded else RoomProps.side_of(name)
		# What the words set out as architecture (a kind's `arranged`: columns) stands as they say, as many as they say
		# (arrange()), under the first of the kind's items; the others of the kind are part of it. A hand's place stays.
		if not seeded and spec.has("arranged") and (spec["arranged"] is Dictionary or bool(spec["arranged"])) and not item.has("at") and on_host.is_empty():
			if not grouped.has(kind):
				var before: int = group.get_child_count()
				grouped[kind] = arrange(group, room, catalogue, overlay, items, kind, spec, name, item, index, taken, firm, records)
				if int(grouped[kind]) > 0:
					# FIX.786 (w8's props bake: the pottery on 110455's shelf, the lamp on 113710's crate stood on the floor): an arranged kind
					# (a shelf, a crate) is a host too, its first piece the one a guest named by it stands on.
					if group.get_child_count() > before and not hosts.has(name):
						hosts[name] = group.get_child(before)
					continue
			elif int(grouped[kind]) >= 0:
				fates[str(item["id"])] = "part of the arranged set of %s" % kind
				continue
		# A way through on a side, or an edge thing the words put on one (RoomProps.edge_shared(): a palisade), is one thing
		# between two rooms, and both rooms' words may name it. The lower-numbered room builds it, as shared walls are owned
		# (an edge thing not where its side is drawn as it); the other room lists it as shared and builds nothing.
		if (side >= 0 and place_kind != "span" and PropSlots.built_across(room, catalogue, overlay, kind, side)) or RoomProps.edge_shared(catalogue, overlay, room.id, kind, spec, toward) or RoomProps.walled_across(catalogue, room.id, kind, RoomProps.side_of(name)):
			shared.append(name)
			fates[str(item["id"])] = "shared: built by the neighbouring room"
			continue
		# A deck fills the room whatever a hand says; everything else stands where it is put.
		var fixed: bool = item.has("at") and place_kind != "span"
		# An accent is scenery, and scenery keeps out of the way: where it was drawn only says which
		# corner of the floor it belongs to and how far along the side, and it stands against that
		# side, or in the corner, clear of the ways out and the stairs (tucked_slot()). Failing that
		# it finds a place along the edge like anything else scattered. Where a hand put one, it stays.
		var slot: Dictionary = on_host.duplicate()
		if not on_host.is_empty():
			pass
		elif fixed and seeded and not bool(item.get("by_hand", false)):
			slot = PropSlots.tucked_slot(room, sides, item["at"], float(spec.get("footprint", 0.5)), taken)
			if not slot.is_empty() and PropWallArt.art_clears(covered, slot["position"]):
				cleared_for_art.append(name)
				fates[str(item["id"])] = "an accent covered by the wall art"
				continue
		elif fixed:
			slot = PropSlots.pinned_slot(item["at"])
		elif kind == PropWallArt.MURAL:
			slot = PropWallArt.fresco_slot(room, sides, taken, toward)
		if slot.is_empty():
			# Each prop draws from a generator of its own, seeded from the room and the prop's own
			# place in the room's list. One generator shared down the list would hand every prop
			# after a changed one a different sequence, so that moving a chest by hand sent the
			# barrels somewhere else; this way a prop only moves when something is in its way.
			var rng := RandomNumberGenerator.new()
			rng.seed = slot_seed(key, item)
			if place_kind == "water":
				slot = PropSlots.water_slot(room, catalogue, spec, taken, rng)
			elif item.has("strewn"):   # a littered copy: anywhere on the floor outside the clear places
				slot = PropAmounts.strewn_slot(room, spec, taken, item, key, spaced_memo)
			else:
				slot = PropSlots.spaced_slot(room.id, catalogue, overlay, room, sides, kind, spec, taken, rng, slot_seed(key, item), side, toward, spaced_memo)
			# A building the words put on a side (a hut, `clears`) stands there though bushes or trees grew there: it
			# takes the place among the scatter, and the scatter under it goes (clear_scatter()). And whatever the words
			# or the rules name that found no place among the scatter does the same: the terrain's growth is scenery and
			# gathers by the closed sides and in the corners (FEAT.62 B, cbe9ce8a7), where the fountain, the stable's
			# hay and the gallows stand, so the thing the room has wins over the bushes grown where it stands (not a boat: it
			# lies on water or nowhere).
			var crowded_out: bool = slot.is_empty() and not seeded and place_kind != "water" and not PropAmounts.spare(item)
			if (bool(spec.get("clears", false)) and (slot.is_empty() or not PropSlots.on_named_side(slot, toward))) or crowded_out:
				var cleared: Dictionary = PropAmounts.room_for(room, sides, spec, firm, rng, side, toward, item, key, spaced_memo)
				if not cleared.is_empty() and (slot.is_empty() or PropSlots.on_named_side(cleared, toward)):
					slot = cleared
					PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
		# What grows on land (`on_land`) stands on a river's bank, never in its water (PropLand). A hand's place stays.
		if on_host.is_empty():
			slot = PropLand.off_water(room, catalogue, sides, spec, taken, item, slot, slot_seed(key, item))
		# In a bridge's room nothing stands in the air beside the deck (PropSlots.on_deck(), FEAT.124): on it or left out. Nor a closer (closed_only: a hedge, a fence
		if not slot.is_empty() and ((room.bridge and room.deck_front.is_empty() and place_kind != "span" and not bool(item.get("by_hand", false)) \
				and not PropSlots.on_deck(room, PropSlots.span_slot(room), slot, float(spec.get("footprint", 0.5)))) or (bool(spec.get("closed_only", false)) \
				and (SidePieces.by_city(catalogue, overlay, room.id, int(slot.get("side", -1))) or SidePieces.drawn_in(catalogue, overlay, room.id, int(slot.get("side", -1)))))):   # run) on a side a city or the bake draws: it draws the words' kind there
			slot = {}
			fates[str(item["id"])] = "left out on a bridge's air or a closed side a city or the bake draws"
		if slot.is_empty():
			PropAmounts.unplaced(item, name, unplaced, fates, "no free place in the room")
			continue
		if item.has("facing") and place_kind != "span":
			slot["yaw"] = Compass.yaw_of(float(item["facing"]))
		ArchBearing.face_loose(slot, spec, item, place_kind, catalogue, room.id)
		var appearance: String = "" if seeded else PropLooks.culture_appearance(spec, RoomProps.appearance_of(name), room.things_culture)
		# A kind whose look goes by what the room says of it and who built the place (its `facets`: a statue).
		if not seeded and RoomProps.appearance_of(name).is_empty() and spec.get("facets") is Dictionary:
			appearance = PropLooks.facet_appearance(spec, room, catalogue, overlay, key)
		# A bridge whose own words name no material takes the one the rooms at its ends give it (banks_look()).
		if appearance.is_empty() and not seeded and kind in PropLooks.BRIDGE_KINDS:
			appearance = PropLooks.banks_look(catalogue, room.id)
		# A bridge of a kind the catalogue has a stand-in for is drawn as that kind (FEAT.124, PropLooks.catalogue_look()).
		if not seeded and kind == "bridge":
			appearance = PropLooks.catalogue_look(key, appearance, slot)
		# A bridge the words call a natural span of rock is drawn as one (D4, the user, 2026-10-17): a rough slab, no rails, whatever
		# stone or planks a token or the banks' words gave it (natural_bridge()).
		if not seeded and kind in PropLooks.BRIDGE_KINDS and PropLooks.natural_bridge(catalogue, room.id):
			appearance = "natural_turf" if MapPresentation.room_text(catalogue, room.id).containsn("grass") else "natural"
		# A kind turned square to the room's sides (`square`: the gallows, whose platform turned to the middle from a
		# quadrant reached into the hedge of 10965 with a corner), unless a hand or the words turned it.
		if bool(spec.get("square", false)) and not item.has("facing") and not fixed:
			slot["yaw"] = snappedf(float(slot["yaw"]), PI / 2.0)
		if place_kind == "span" and not room.deck_front.is_empty():
			slot["deck_level"] = deck_level(catalogue, room.id)
		var holder: Node3D = place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
		if slot.has("fresco"):
			PropWallArt.lay_fresco(holder, float(slot["fresco"]))
		# What is mounted on a wall needs a wall standing behind it (mounted(), walled_slot(); TODO MAPEDIT.18): at a
		# side with none it looks again among the sides that have one, and where the room has none it is not drawn.
		# A hand's place is the hand's (no side).
		if place_kind == "wall" and mounted(holder) and not walled_slot(room, slot, fixed):
			group.remove_child(holder)
			holder.free()
			var again := RandomNumberGenerator.new()
			again.seed = slot_seed(key, item)
			slot = PropSlots.find_slot(room, sides, spec, taken, again, side, toward, true)
			# No wall in the room: the kind as it stands by itself (its `standing`: a torch a brazier on the ground, a
			# hanged body its gibbet, ivy a clump on the ground, a banner its pole), where it has such a form.
			if slot.is_empty():
				var alone: Dictionary = standing(RoomProps.kinds().get(kind, {}), spec)
				if alone.is_empty():
					fates.erase(str(item["id"]))
					PropAmounts.unplaced(item, name, unplaced, fates, "mounted on a wall and the room has none")
					continue
				spec = alone
				place_kind = str(spec.get("place", "edge"))
				again.seed = slot_seed(key, item)
				slot = PropSlots.find_slot(room, sides, spec, taken, again, side, toward)
				if slot.is_empty():
					fates.erase(str(item["id"]))
					PropAmounts.unplaced(item, name, unplaced, fates, "mounted on a wall and the room has none; no place standing")
					continue
			if item.has("facing"):
				slot["yaw"] = Compass.yaw_of(float(item["facing"]))
			holder = place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
			holder.set_meta("standing", place_kind != "wall")
		# Under a building's lid nothing stands up into it (FIX.85); a deck and a way through are the room's own build.
		if place_kind != "span" and not bool(slot.get("portal", false)):
			size = under_eaves(room, holder, size)
		holder.scale = Vector3.ONE * size
		if spec.get("arranged") is bool and bool(spec["arranged"]):
			reach_ceiling(holder, room, catalogue, overlay)
		# On the lowest ground drawn under it (seat(), TODO FIX.82); a deck and a boat have their own levels, and a way
		# through stands in its doorway.
		if not place_kind in ["span", "water"] and not bool(slot.get("portal", false)) and not holder.has_meta("hung") and on_host.is_empty():
			seat(holder, room)
		holder.name = kind
		holder.set_meta("name", name)
		if on_host.is_empty() and not hosts.has(name):
			hosts[name] = holder        # the first of a name (a littered kind stands as many copies of one name: 113710's crates)
		holder.set_meta("kind", kind)
		holder.set_meta("appearance", appearance)
		holder.set_meta("index", index)
		holder.set_meta("item", item["id"])
		holder.set_meta("origin", item["origin"])
		holder.set_meta("evidence", str(item.get("evidence", "")))
		holder.set_meta("authored", bool(item["authored"]))
		holder.set_meta("pinned", bool(item.get("by_hand", false)))
		holder.set_meta("footprint", float(spec.get("footprint", 0.5)))
		holder.set_meta("carries", carries)
		if not on_host.is_empty():
			holder.set_meta("on", str(item["on"]))
		# An accent is scenery: nothing in the game, so play neither names it under the mouse nor picks it (PropTooltip.pick()); the editor still takes hold of it.
		holder.set_meta("scenery", seeded)
		# A deck and a way through stand where they do because of what the room is -- across it, and in its doorway -- so a hand may take them out or change them, not drag them.
		holder.set_meta("movable", place_kind != "span" and not bool(slot.get("portal", false)))
		taken.append_array(PropSlots.footprints(spec, slot))
		firm.append_array(PropSlots.footprints(spec, slot))
		records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"],
			"place": place_kind, "index": index, "item": item["id"], "origin": item["origin"],
			"pinned": bool(item.get("by_hand", false))})
		if item.has(PropAmounts.DIAL_END) and DialRanks.on_dial(room, catalogue):   # a spare that thins out far off (FIX.754)
			DialRanks.thin(room, holder, float(item[PropAmounts.DIAL_END]))
		stood.append(PropAmounts.stood(holder, item))
	DialRanks.mark_landmark(room, PiecePlacer.landmark_of(DistanceDial.numbers(catalogue), stood) if DialRanks.on_dial(room, catalogue) else null)   # its one striking thing (FEAT.328)
	group.set_meta("records", records)
	group.set_meta("unplaced", unplaced)
	group.set_meta("shared", shared)
	group.set_meta("carried", carried_names)
	group.set_meta("cleared_for_art", cleared_for_art)
	return records

## FIX.786: the slot on the top of `host` (the holder of the room's thing a guest stands on, stood already; null where none stood):
## its top's middle at its top's height, turned as it is; {} where no such thing stands or its top is narrower than the guest's
## footprint (`on_top`'s, both ways), so the guest is placed as its kind is. `on_top` slots go down at the given level (place()).
static func top_slot(host: Node3D, on_top: Dictionary) -> Dictionary:
	if host == null:
		return {}
	var top: AABB = host.transform * extent_of(host)
	if top.size.x < 2.0 * float(on_top.get("footprint", 0.2)) or top.size.z < 2.0 * float(on_top.get("footprint", 0.2)):
		return {}
	var middle: Vector3 = top.get_center()
	return {"position": Vector3(middle.x, top.end.y, middle.z), "yaw": host.rotation.y, "on_top": true, "side": -1}

## A kind's spec as it stands on another thing's top: its `on_top` form laid over it (rules.json; place "on"), never arranged,
## never hung, no indoor form.
static func on_top_spec(spec: Dictionary) -> Dictionary:
	var result: Dictionary = spec.duplicate()
	var form: Dictionary = spec["on_top"]
	for key: String in ["arranged", "indoor", "on_top", "appearances"]:
		result.erase(key)
	result.merge(form, true)
	result["place"] = "on"
	return result

## Lays one exact hand item (ADR 0210) as its line says and returns its holder, or null where none of its pieces could be
## drawn (a push_error, never a quiet fate): PropAnchor.resolve()'s place and turn; the line's own `pieces` (each at the
## offsets the kind gives its piece of that order, no `any` pick, no look); its `tint` on every piece ("none": undyed);
## scaled so its drawn top stands `height` over its base, its base at the holder's origin. A floor item is stood on the
## ground under its origin, upright; a wall or ceiling item hangs at its own height. Nothing else moves, shrinks or drops it.
static func lay_exact(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, item: Dictionary) -> Node3D:
	var name: String = str(item["prop"])
	var kind: String = RoomProps.kind_of(name)
	var kind_spec: Dictionary = RoomProps.kinds().get(kind, {})
	var own: Array = kind_spec.get("pieces", [])
	var pieces: Array = []
	for index: int in range((item["pieces"] as Array).size()):
		var piece: Dictionary = {"piece": str(item["pieces"][index])}
		if index < own.size() and own[index] is Dictionary:
			for key: String in EXACT_PIECE_KEYS:
				if (own[index] as Dictionary).has(key):
					piece[key] = own[index][key]
		if str(item["tint"]) != "none":
			piece["tint"] = str(item["tint"])
		pieces.append(piece)
	var resolved: Dictionary = PropAnchor.resolve(item, room, catalogue, overlay)
	if resolved.is_empty():
		return null
	var slot: Dictionary = {"position": resolved["position"], "yaw": resolved["yaw"], "side": resolved["side"], "exact": true, "hung": resolved["hung"]}
	var spec: Dictionary = {"place": str(item["anchor"]), "pieces": pieces, "footprint": float(kind_spec.get("footprint", 0.5))}
	var holder: Node3D = place(group, spec, "", slot, room)
	var extent: AABB = extent_of(holder)
	if extent.size.y <= 0.0:
		push_error("MapProps: the exact hand item %s of room %s draws nothing (pieces %s)" % [item["id"], room.id if room != null else "", item["pieces"]])
		group.remove_child(holder)
		holder.free()
		return null
	# Its drawn base at the holder's origin (its pieces moved within its own frame), then scaled to its height.
	for child: Node in holder.get_children():
		if child is Node3D:
			(child as Node3D).position -= Vector3(0.0, extent.position.y, 0.0)
	holder.set_meta("extent", extent_of(holder))
	holder.scale = Vector3.ONE * (float(item["height"]) / extent.size.y)
	mark(holder, kind, name, RoomProps.appearance_of(name), -1, item, float(spec["footprint"]), "")
	holder.set_meta("pinned", true)
	holder.set_meta("exact", true)
	holder.set_meta("anchor", str(item["anchor"]))
	return holder

## What lay_exact() keeps of the kind's own piece entry of the same order: where the piece stands in the composition and its
## size there, never which model or look.
const EXACT_PIECE_KEYS: Array[String] = ["dx", "dy", "dz", "yaw", "roll", "height", "width", "stretch", "centred"]

## The prop kinds that are loose rock, kept off the top of a single boulder or rock (rock_item()).
const ROCK_KINDS: Array[String] = ["boulder"]

## Whether a prop item is a loose rock: a seeded accent of a rock piece (NatureKit.is_rock()) or a kind of ROCK_KINDS.
static func rock_item(item: Dictionary) -> bool:
	var name: String = str(item["prop"])
	return NatureKit.is_rock(name) if item["origin"] == "seeded" else RoomProps.kind_of(name) in ROCK_KINDS

## What the room's things carry of each other (a kind's `carries` in data/props/rules.json, TODO MAPEDIT.18): a gallows
## carries the room's hanged body under its noose, and the noose the words name (`rope`), so that the body hangs from
## the gallows the room is named for and not from a gibbet of its own beside it (A Hangman's Gallows, 10965; the
## user, 2026-10-15). The first item of a carrying kind carries the first item of each kind it names that nothing
## carries yet; accents carry nothing. {"carriers": item index -> the kinds it carries, "carried": item index -> true}.
static func carried(items: Array[Dictionary]) -> Dictionary:
	var carriers: Dictionary = {}
	var taken: Dictionary = {}
	for index: int in range(items.size()):
		if items[index]["origin"] == "seeded" or taken.has(index):
			continue
		var spec: Dictionary = RoomProps.kinds().get(RoomProps.kind_of(str(items[index]["prop"])), {})
		if not spec.get("carries") is Dictionary:
			continue
		for carried_kind: Variant in spec["carries"]:
			if str(carried_kind).begins_with("_"):
				continue
			for other: int in range(items.size()):
				if other == index or taken.has(other) or carriers.has(other) or items[other]["origin"] == "seeded" \
						or RoomProps.kind_of(str(items[other]["prop"])) != str(carried_kind):
					continue
				taken[other] = true
				if not carriers.has(index):
					carriers[index] = []
				(carriers[index] as Array).append(str(carried_kind))
				break
	return {"carriers": carriers, "carried": taken}

## Stands a kind the words set out (its `arranged`: columns) as the room's words say: several against the walls, in two
## rows, flanking a way, in the corners, in a ring, the stated number, or one in the middle (PropArrangement; TODO
## FIX.119, the user, 2026-10-08: "descriptions mention "columns at the walls" and in the room there is like exactly one
## column randomly somewhere"). The words are the room's description and what the kind's items say of it (a reading's
## what and where, in their evidence). Each stands as a prop of the first item `item`, not to be dragged, in the place's
## own pillar where its wall kit has one (own_pillar()), up to the ceiling (reach_ceiling()), no wider than PropArrangement.slim() lets
## it; what the rules stood in a worked hall with no words (TerrainDressing.colonnade()) gives way to it. They are the room's
## architecture: the words' count stands whatever the rules' limit of props a room (rules.json `max_props`, `max`), which bounds
## the items, and PropArrangement.MOST bounds them.
## How many stand; 0 where the words name one and place none (the caller stands one, as before); -1 where the words do
## not name the kind at all (every item of it is stood as before).
static func arrange(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, items: Array[Dictionary], kind: String,
		spec: Dictionary, name: String, item: Dictionary, index: int, taken: Array[Vector3], firm: Array[Vector3], records: Array[Dictionary]) -> int:
	var text: String = str(RoomProps.room_texts(catalogue, room.id)["description"])
	# What a reading said of it: its place and its count as the layer hands them on (`where`, `n`; FIX.119), which
	# stand for the words where the item has them; else what its evidence quotes.
	var told: String = ""
	var told_count: int = 0
	for other: Dictionary in items:
		if other["origin"] != "seeded" and RoomProps.kind_of(str(other["prop"])) == kind and str(other["origin"]) != "words":
			text += ". " + RoomWords.normalize(str(other.get("evidence", "")))
			if other.has("where"):
				told += " " + RoomWords.normalize(str(other["where"]))
			told_count = maxi(told_count, int(other.get("n", 0)))
	var set_of: Dictionary = spec["arranged"] if spec["arranged"] is Dictionary else {}
	told_count = maxi(told_count, PropAmounts.arranged_count(items, kind, spec, set_of, room, catalogue, item))
	var plan: Dictionary = PropArrangement.read(text) if set_of.is_empty() \
		else PropArrangement.read(text, str(set_of["words"]), str(set_of["plural"]))
	if not told.strip_edges().is_empty():
		var placed_by: Dictionary = PropArrangement.read("things " + told, "\\b(things)\\b", "^things$")
		if not str(placed_by["kind"]).is_empty():
			plan["kind"] = placed_by["kind"]
			plan["toward"] = placed_by["toward"]
			plan["named"] = true
	if told_count > 0:
		plan["count"] = told_count
		plan["plural"] = bool(plan["plural"]) or told_count > 1
		plan["named"] = true
	if not set_of.is_empty():
		return arrange_along(group, room, catalogue, overlay, kind, spec, set_of, plan, name, item, index, taken, firm, records)
	# Under a roof or rock, or in a town's street: what a river's, a field's or a road's words call pillars are a
	# bridge's piers, a ruin's stumps or rocks, and keep the one piece the rules gave them.
	if not bool(plan["named"]) or room.terrain in Vocab.terrain("water_and_under") \
			or (room.sky == BakedRooms.OPEN and not room.terrain in ["CITY", "INDOORS"]):
		return -1
	var walled: Array[bool] = []
	var open: Array[bool] = []
	var wide: Array[bool] = []
	for side: int in range(4):
		open.append(side < room.open_sides.size() and room.open_sides[side])
		walled.append(side < room.open_sides.size() and room.boundary_styles[side] != "none"
			and RoomSides.walled(room, side, open[side], room.doors.has(Grid.SIDES[side])))
		wide.append(side < room.wide_sides.size() and room.wide_sides[side])
	var rect: Vector2 = RectIndex.authored_rect(catalogue.layout, room.id).size
	var small: bool = minf(rect.x, rect.y) < PropArrangement.SMALL or room.scale.x < PropArrangement.SMALL
	# A room drawn over more than a cell stands more, as far apart as in a cell (FIX.119).
	var spots: Array[Dictionary] = PropArrangement.spots(plan, room.normals, walled, open, wide, small, catalogue.layout.dims_of(room.id))
	if spots.is_empty():
		return 0
	var appearance: String = PropLooks.culture_appearance(spec, RoomProps.appearance_of(name), room.things_culture)
	var radius: float = float(spec.get("footprint", 0.5))
	var stood: int = 0
	for slot: Dictionary in spots:
		if PropSlots.in_stairwell(room, slot["position"], radius):
			continue
		var holder: Node3D = place(group, spec, appearance, slot, room)
		own_pillar(holder, room, catalogue)
		reach_ceiling(holder, room, catalogue, overlay); PropArrangement.slim(holder)
		holder.name = kind
		holder.set_meta("name", name)
		holder.set_meta("kind", kind)
		holder.set_meta("appearance", appearance)
		holder.set_meta("index", index)
		holder.set_meta("item", item["id"])
		holder.set_meta("origin", item["origin"])
		holder.set_meta("evidence", str(item.get("evidence", "")))
		holder.set_meta("authored", bool(item["authored"]))
		holder.set_meta("pinned", false)
		holder.set_meta("footprint", radius)
		holder.set_meta("scenery", false)
		holder.set_meta("movable", false)
		holder.set_meta("arranged", str(plan["kind"]))
		taken.append_array(PropSlots.footprints(spec, slot))
		firm.append_array(PropSlots.footprints(spec, slot))
		records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"], "place": "arranged",
			"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
		stood += 1
	if stood > 0:
		for label: String in TerrainDressing.PILLAR_BATCHES:
			var ruled: Node = room.get_node_or_null(label)
			if ruled != null:
				room.remove_child(ruled)
				ruled.free()
		group.set_meta("arranged_" + kind, plan)
	return stood

## Stands a set of a kind the words put along the walls (its `arranged` entry: torches, lamps, shelves, banners and
## tapestries, benches, tables, statues; TODO FIX.119, the user's remark of 2026-10-08 on columns holds for them: "in
## the room there is like exactly one ... randomly somewhere"): `each` to a walled side, evenly, a doorway's width left
## free, one fewer a side in a small room, the stated number where the words or a reading give one, `most` at the most.
## Each is built as the kind is anywhere (place(), under the eaves, seated on the ground); what is mounted (mounted())
## hangs only where a wall stands (walled_slot(), TODO MAPEDIT.18). The set is one item of the room: the others of the
## kind are part of it, so a set takes no more of the room's limit of props than one did.
## How many stand; -1 where the words do not set several along the walls, or none found a place (the kind is then
## stood as before, by its own place or its standing form).
static func arrange_along(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, spec: Dictionary,
		set_of: Dictionary, plan: Dictionary, name: String, item: Dictionary, index: int, taken: Array[Vector3], firm: Array[Vector3],
		records: Array[Dictionary]) -> int:
	if not bool(plan["named"]) or not bool(plan["plural"]) or str(plan["kind"]) != "walls" \
			or (room.sky == BakedRooms.OPEN and not room.terrain in ["CITY", "INDOORS"]):
		return -1
	var rect: Vector2 = RectIndex.authored_rect(catalogue.layout, room.id).size
	var small: bool = minf(rect.x, rect.y) < PropArrangement.SMALL or room.scale.x < PropArrangement.SMALL
	var each: int = maxi(int(set_of.get("each", 2)) - int(small), 1)
	var most: int = int(set_of.get("most", 6))
	# A room drawn over more than a cell (MapLayout.dims_of()): more along its longer walls, as far apart as in a cell,
	# and as far off them (FIX.119/FIX.120: "the count does not grow with a room larger than a cell").
	var dims: Vector2 = catalogue.layout.dims_of(room.id)
	var grow := Vector3(maxf(dims.x, 1.0), 1.0, maxf(dims.y, 1.0))
	if int(plan["count"]) > 1:
		most = mini(int(plan["count"]), PropArrangement.MOST)
		each = maxi(each, ceili(most / 2.0)) if most > each * 2 else each
	elif maxf(grow.x, grow.z) > 1.0:
		most = mini(roundi(most * maxf(grow.x, grow.z)), PropArrangement.MOST)
	var radius: float = float(spec.get("footprint", 0.5))
	var hung: bool = PropSlots.hangs(spec)
	var appearance: String = PropLooks.culture_appearance(spec, RoomProps.appearance_of(name), room.things_culture)
	# Side by side in turn, so that a stated number is spread over the walls.
	var by_side: Array[Array] = []
	for side: int in range(4):
		var slots: Array[Dictionary] = []
		var open: bool = side < room.open_sides.size() and room.open_sides[side]
		if side < room.boundary_styles.size() and room.boundary_styles[side] != "none" \
				and RoomSides.walled(room, side, open, room.doors.has(Grid.SIDES[side])):
			var normal: Vector3 = room.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var rough: bool = room.boundary_styles[side] != "stone" or not room.cave_sides[side].is_empty() or CaveRule.applies_to(room.terrain)
			var wide: bool = side < room.wide_sides.size() and room.wide_sides[side]
			var longer: float = absf(tangent.dot(grow))
			for offset: float in PropArrangement.along_side(each if longer <= 1.0 else roundi(each * longer), open, wide):
				# A thing that is not a wall's own (a table, a statue) stands clear of the wall by its own width.
				var inset: float = PropSlots.ROUGH_INSET if rough else PropSlots.WALL_INSET
				var keep: float = CaveRoomField.WALL_KEEP
				if str(spec.get("place", "edge")) != "wall":
					inset = maxf(inset, radius + 0.3)
					keep = maxf(keep, radius + 0.3)
				# On a cave shell's rock, or none where the rock fills the line (FIX.667: the set stood at the cell's wall, inside the rock).
				var slot: Dictionary = PropSlots.wall_slot(room, normal, offset, inset / absf(normal.dot(grow)), {"side": side, "lane_ok": true}, keep)
				if not slot.is_empty():
					slots.append(slot)
		by_side.append(slots)
	var stood: int = 0
	var round: int = 0
	# Four a side at the most, more along the longer walls of a room larger than a cell.
	var rounds: int = 4
	if maxf(grow.x, grow.z) > 1.0:
		for slots: Array in by_side:
			rounds = maxi(rounds, slots.size())
	while stood < most and round < rounds:
		for side: int in range(4):
			if round >= by_side[side].size() or stood >= most:
				continue
			var slot: Dictionary = by_side[side][round]
			if (hung and not PropSlots.clear_of_opening(room, [], slot, radius)) or PropSlots.way_through(room, side) or PropSlots.in_stairwell(room, slot["position"], radius) \
					or not unoccupied_by(PropSlots.footprints(spec, slot), taken):
				continue
			var holder: Node3D = place(group, spec, appearance, slot, room)
			if mounted(holder) and not walled_slot(room, slot):
				group.remove_child(holder)
				holder.free()
				continue
			var size: float = under_eaves(room, holder, float(item.get("scale", 1.0)))
			holder.scale = Vector3.ONE * size
			if not holder.has_meta("hung"):
				seat(holder, room)
			mark(holder, kind, name, appearance, index, item, radius, "walls")
			taken.append_array(PropSlots.footprints(spec, slot))
			firm.append_array(PropSlots.footprints(spec, slot))
			records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"], "place": "arranged",
				"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
			stood += 1
		round += 1
	if stood > 0:
		group.set_meta("arranged_" + kind, plan)
	return stood if stood > 0 else -1

## Whether every circle of `wanted` (x, z, radius) is clear of the circles `taken`.
static func unoccupied_by(wanted: Array[Vector3], taken: Array[Vector3]) -> bool:
	for circle: Vector3 in wanted:
		if not PropSlots.unoccupied(Vector3(circle.x, 0.0, circle.y), circle.z, taken):
			return false
	return true

## What a prop of an arranged set says of itself, as build() says it of any prop; not to be dragged one by one.
static func mark(holder: Node3D, kind: String, name: String, appearance: String, index: int, item: Dictionary, radius: float, arranged: String) -> void:
	holder.name = kind
	holder.set_meta("name", name)
	holder.set_meta("kind", kind)
	holder.set_meta("appearance", appearance)
	holder.set_meta("index", index)
	holder.set_meta("item", item["id"])
	holder.set_meta("origin", item["origin"])
	holder.set_meta("evidence", str(item.get("evidence", "")))
	holder.set_meta("authored", bool(item["authored"]))
	holder.set_meta("pinned", false)
	holder.set_meta("footprint", radius)
	holder.set_meta("scenery", false)
	holder.set_meta("movable", false)
	holder.set_meta("arranged", arranged)

## A column in the place's own stone: the pillar of the room's wall kit where the kit has one (WallKitRule: the
## dwarven and the defiled dwarven kits), in place of the kind's own models, which are other places' stone. The elven,
## mannish, orcish and timber kits have no pillar piece yet, and their rooms keep the kind's models.
static func own_pillar(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue) -> void:
	if room == null:
		return
	# In three parts where the place has its pillar so (a wall kit's, or a timber hall's post by its walls' look):
	# stood at the parts' own height here, and to the ceiling by reach_ceiling().
	var parts: Array[Mesh] = pillar_parts_of(room, catalogue)
	if not parts.is_empty():
		holder.set_meta("pillar_parts", parts)
		stand_parts(holder, room, parts, parts[0].get_aabb().end.y + parts[1].get_aabb().end.y + parts[2].get_aabb().end.y)
		return
	if room.wall_kit.is_empty() or WallKitRule.base(room.wall_kit) != room.masonry or not WallKitRule.has_piece(room.wall_kit, "pillar"):
		return
	var mesh: Mesh = CaveKit.mesh("pillar", room.masonry, room.wall_kit, OverlayKeys.stable_key(catalogue, room.id))
	if mesh == null:
		return
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.free()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = room.kit_material(mesh)
	# As TerrainDressing.colonnade() stands them: a little slimmer than the file.
	node.scale = Vector3(0.85, 1.0, 0.85)
	node.position = Vector3(-mesh.get_aabb().get_center().x * 0.85, -mesh.get_aabb().position.y, -mesh.get_aabb().get_center().z * 0.85)
	holder.add_child(node)
	holder.set_meta("extent", extent_of(holder))
	holder.set_meta("bed", BED_STONE)

## The place's pillar in three parts (CaveKit.pillar_parts()): its wall kit's, or its walls' look's, or none.
static func pillar_parts_of(room: MapRoomView, catalogue: MapCatalogue) -> Array[Mesh]:
	if not room.wall_kit.is_empty() and WallKitRule.base(room.wall_kit) == room.masonry:
		var of_kit: Array[Mesh] = CaveKit.pillar_parts(room.wall_kit, OverlayKeys.stable_key(catalogue, room.id) if catalogue != null else "")
		if not of_kit.is_empty():
			return of_kit
	if room._overlay != null and catalogue != null and catalogue.rooms.has(room.id):
		return CaveKit.look_pillar_parts(MaterialRule.wall_look(room._overlay.resolve(catalogue, room.id).get("materials")))
	return []

## `holder`'s pillar as `parts` stood `height` tall in the holder's own units (CaveKit.pillar_stack()), in place of
## whatever it held.
static func stand_parts(holder: Node3D, room: MapRoomView, parts: Array[Mesh], height: float) -> void:
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.free()
	var middle: Vector3 = parts[0].get_aabb().get_center()
	for piece: Array in CaveKit.pillar_stack(parts, height):
		var node := MeshInstance3D.new()
		node.mesh = piece[0]
		node.material_override = room.kit_material(node.mesh)
		node.scale = Vector3(0.85, float(piece[2]), 0.85)
		node.position = Vector3(-middle.x * 0.85, float(piece[1]), -middle.z * 0.85)
		holder.add_child(node)
	holder.set_meta("extent", extent_of(holder))
	holder.set_meta("bed", BED_STONE)

## Stands a column up to the ceiling over it (RoomCeiling.height_over()) in a room under a roof or rock: taller, no
## thicker (the user's coordinator, 2026-10-09: a 17-tall column is not half again as thick), or shorter under a low ceiling. The rooms'
## ceilings rise since 2026-10-08 (FEAT.15), and a column of the old height ended in the air under a risen hall.
## A pillar in three parts (own_pillar()) is stood again at that height, its shaft repeated, and not stretched.
static func reach_ceiling(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if room == null or catalogue == null or overlay == null or room.sky == BakedRooms.OPEN or room.aloft:
		return
	var extent: AABB = holder.get_meta("extent", AABB())
	if extent.size.y <= 0.0:
		return
	var top: float = RoomCeiling.height_over(room, catalogue, overlay, Vector3(holder.position.x, 0.0, holder.position.z)) - holder.position.y
	if top < 1.5:
		return
	if holder.has_meta("pillar_parts"):
		var parts: Array[Mesh] = []
		parts.assign(holder.get_meta("pillar_parts"))
		var tall: float = (top + CEILING_INTO) / holder.scale.y
		# Not taller in a house under a roof (below): its lid lies lower than the room's own ceiling rises.
		if room.sky == BakedRooms.ROOFED and MapBuildings.encloses(catalogue, overlay, room.id):
			tall = minf(tall, extent.end.y)
		stand_parts(holder, room, parts, tall)
		return
	var ratio: float = (top + CEILING_INTO) / (extent.end.y * holder.scale.y)
	# In a house under a roof a column is not made taller: the house's lid lies on its walls, lower than the room's own ceiling
	# rises, and a column grown to that ceiling stood through the lid (buildings_smoke, building 120745: four columns
	# 1.93 into it). Under rock there is no lid and it grows to the vault.
	# So is a cellar: a room under the ground that a layer states a room of its building (a place reading's cellar).
	if room.sky != BakedRooms.OPEN and MapBuildings.encloses(catalogue, overlay, room.id):
		ratio = minf(ratio, 1.0)
	holder.scale = Vector3(holder.scale.x, holder.scale.y * ratio, holder.scale.z)

## How far into the ceiling a column's head goes, so that no gap shows over it where the ceiling is rough.
const CEILING_INTO: float = 0.15

## The seed of the generator a prop's place is drawn from: the room and the prop's own place in the room's list.
static func slot_seed(key: String, item: Dictionary) -> int:
	return ("%s:props-v2:%s" % [key, item.get("place_key", item["id"])]).hash()

## How far off the floor the lowest thing a prop draws is, for the prop to be one mounted on its wall (mounted()).
const MOUNTED_OFF: float = 0.25

## Whether a prop as place() built it is mounted on the wall behind its slot: everything it draws is off the floor (a
## carved relief, a painting, a torch in its bracket, hanging ivy, chains, a shield, a banner on its pole, a hanged
## body on its rope), read off what was built (`extent`), not from a list of kinds. Such a thing with no wall behind it
## hangs in the air: the two carved reliefs and the torch of the Marble Staircase (86), an open road whose closed south
## side is a band of boulders, 1.4 to 1.9 over the ground (the user, 2026-10-08, from End of the Worn Trail: "Hanging
## items (torch, stone blocks) on the left side"). Map-wide 205 props in 180 rooms before (143 of them ivy at a hedge).
static func mounted(holder: Node3D) -> bool:
	var extent: AABB = holder.get_meta("extent", AABB())
	return extent.size.y > 0.0 and extent.position.y >= MOUNTED_OFF

## A kind as it stands by itself in a room with no wall to carry it (build(), TODO MAPEDIT.18): `placed`, the kind as
## the room would draw it, with the kind's `standing` entry laid over it (place, footprint, pieces, appearances:
## whatever the entry says, as `indoor` is laid over a kind under a roof). A kind hung under a roof only by its
## `indoor` entry (a lamp) stands as the kind itself, its post. {} for a kind with no such form.
static func standing(kind_spec: Dictionary, placed: Dictionary) -> Dictionary:
	if kind_spec.get("standing") is Dictionary:
		var result: Dictionary = placed.duplicate()
		result.erase("indoor")
		result.erase("standing")
		result.erase("closed_only")
		result.merge(kind_spec["standing"] as Dictionary, true)
		return result
	if kind_spec.get("indoor") is Dictionary and str(kind_spec.get("place", "edge")) != "wall":
		var own: Dictionary = kind_spec.duplicate()
		own.erase("indoor")
		return own
	return {}

## Whether a wall stands behind a slot (RoomSides.walled(), by the side as the room built it); a slot of no side, a
## hand's place, is the hand's.
static func walled_slot(room: MapRoomView, slot: Dictionary, by_hand: bool = false) -> bool:   # a free slot (no side, not a hand's: FIX.597) by its nearest side
	var side: int = int(slot.get("side", -1)) if by_hand or room == null or int(slot.get("side", -1)) >= 0 or not slot.has("position") 		else PropSlots.side_towards(room, Vector3(signf((slot["position"] as Vector3).x), 0, 0) if absf((slot["position"] as Vector3).x) >= absf((slot["position"] as Vector3).z) else Vector3(0, 0, signf((slot["position"] as Vector3).z)))
	return room == null or side < 0 or side >= room.open_sides.size() or RoomSides.walled(room, side, room.open_sides[side], room.doors.has(Grid.SIDES[side]))

## The size a prop is drawn at in a room under a building's lid (MapRoomView.lidded), so that it stays under the eaves
## (TODO FIX.85): its own size, or smaller where it would stand up into the lid -- the tree the words of Ranger's
## Quarters (#8040, a house of Rivendell) list in the room, 5.36 tall under a lid at 4.55. The lid is never lower than
## MapRoof.eave_height() and its fit only lifts it, so a prop kept MapRoof.CLEARANCE under that is clear of every lid.
static func under_eaves(room: MapRoomView, holder: Node3D, size: float) -> float:
	if room == null or not room.lidded or not holder.has_meta("extent"):
		return size
	var top: float = (holder.get_meta("extent") as AABB).end.y
	var room_for: float = MapRoof.eave_height() - MapRoof.CLEARANCE - holder.position.y
	if top <= 0.0 or room_for <= 0.0 or top * size <= room_for:
		return size
	return room_for / top

## The deck of a room drawn as a waterfront's deck (MapRoomView.deck_front, MapPresentation.waterfront_deck(), TODO
## FIX.73) as an item of the room's: a bridge prop, "bridge:pier" (planks on pilings) or "bridge:jetty" (stone), from the
## reading, so that it is built, walked and read back as any deck is (Props/bridge, Walker.floor_rect()). Made here rather
## than in the overlay, so that the layout's own reading of spans (LayoutLand.decks_among(), PathRules.is_bridge())
## stays as it is. {} where the room is no such deck or already has a span of its own.
static func waterfront_item(room: MapRoomView, items: Array[Dictionary]) -> Dictionary:
	if room.deck_front.is_empty():
		return {}
	for item: Dictionary in items:
		if item["origin"] != "seeded" and MapOverlay.is_span(RoomProps.kind_of(str(item["prop"]))):
			return {}
	var look: String = PropLooks.deck_look(room.deck_front)
	# The Elves' pier is edged with the elven jetty (RoomObjectView "elven_pier", TODO FEAT.3); a ruined one keeps its gaps.
	if look == "pier" and room.culture == MapRoof.ELVEN_CULTURE:
		look = "elven_pier"
	return {"prop": "bridge:" + look, "id": "reading:bridge#waterfront", "origin": "reading",
		"evidence": str(room.deck_front.get("evidence", "")), "authored": false}

## How much of its height a prop may sink into sloping ground so that its low side stands on it (seat()): a thing set
## down on the ground, and a stone, which breaks through the turf (TerrainDressing.settle_on_ground()): on a bank a stone beds
## into the slope to its low side's ground, its top still over the ground at its middle (FIX.268: 0.6 left a boulder 0.4 over a
## bank falling 1.7 under its 0.9 units at 15161, where the land's face now wanders through its slot).
const SEAT_SINK := Vector2(0.3, 0.9)
## What a prop beds into the ground as (seat(), the holder's meta "bed", by the kind of every piece it holds): a stone breaks
## through the turf (seat_stone()); a plant (NatureKit.is_plant(): a bush, a hedge, grass, ferns, flowers, scrub) grows out of it,
## its base let into sloping ground as far as a stone's (SEAT_SINK.y), so its low side stands on the ground (FIX.841, the
## coordinator 2026-12-03: "a plant's base goes into sloping ground, as roots do"; a bush at 15257 stood 0.25 over its way's slope,
## SEAT_SINK.x of its height let down at most). Anything else, furniture, a tree on its trunk, is set down (SEAT_SINK.x).
const BED_STONE: String = "stone"
const BED_PLANT: String = "plant"
## The built shapes that are stone (seat()).
const STONE_SHAPES: Array[String] = ["rubble", "stone_blocks"]
## How far round its middle a prop's foot is read at the most (seat()), along each of its own axes.
const SEAT_REACH: float = 1.6
## The share of its half width and half depth out from its middle at which seat() reads the ground under a prop's footprint: near
## its edges, on its own axes (FIX.268: read 0.8 of the narrower half width all round, a long boulder's ends on a bank steeper
## than the reads stood 0.4 over the ground at 15161).
const SEAT_EDGE: float = 0.9
## A stone (every piece of it rock: boulders, rocks, rubble) leans with the slope under its footprint instead of sinking upright into it
## (seat_stone(); the user, 2026-11-29, option A: two boulders on Pebbled Path 8536's bank sank 0.68 of their 0.76 into the slope, their
## mossy tops reading as flat green plates). It turns to the ground's normal at most STONE_LEAN (radians, 26 degrees), is let down only
## as far as its highest foot point stands over the ground (so no side floats: FIX.268) and beds STONE_BURY of its height deeper where
## the ground under it falls that far, never more than SEAT_SINK.y of its height: on a slope it can lean with, nearly all of it shows.
const STONE_LEAN: float = 0.45
const STONE_BURY: float = 0.12
## The offsets of the nine points seat() reads a footprint's ground at, as shares of its reach along the prop's own axes.
const SEAT_POINTS: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(1, -1),
	Vector2(-1, 1), Vector2(-1, -1)]

## Stands a prop built by place() on the lowest ground drawn under its footprint (TODO FIX.82: "props and band pieces
## seated on the drawn ground"), where its room's ground is shaped. place() stands it at the ground under its origin,
## and on a slope its low side then hung in the air by the slope times half its width: a boulder 1.4 across on the
## bank of the Redhorn's trail (15161) 0.3 to 0.5 over the ground (the ground audit's "prop boulder", 10 of 26 over
## 0.1). The ground is read under the middle of what it draws (its `extent`) and eight points round it on its own axes,
## SEAT_EDGE of its half width and half depth out (the corners and the sides' middles, so a long prop on a slope reads its
## low end) and SEAT_REACH at the most, and the prop let down by what the lowest lies under its origin's: by SEAT_SINK of
## its height at the most, a stone (every piece of it rock) further than a thing set down. After its size is set
## (build_props()). Nothing on a level floor.
static func seat(holder: Node3D, room: MapRoomView) -> void:
	if room == null or not (room.ground_facts.has_relief() or room.has_meta(Placement.LAND)):
		return
	var extent: AABB = holder.get_meta("extent", AABB())
	# (a mural on its wall and what hangs at a height given, a waterfront's deck at its room's floor: place())
	if extent.size.y <= 0.0 or int((holder.get_meta(Placement.META, {}) as Dictionary).get("footing", -1)) in [Placement.Footing.WALL, Placement.Footing.HANG]:
		return
	var parent: Node3D = holder.get_parent() as Node3D
	var ground: Callable = Placement.under_ground(room, parent if parent != null else room)
	var size: float = holder.scale.x
	var centre: Vector3 = extent.get_center()
	var reach_x: float = clampf(extent.size.x * 0.5 * SEAT_EDGE, 0.05, SEAT_REACH / maxf(size, 0.01))
	var reach_z: float = clampf(extent.size.z * 0.5 * SEAT_EDGE, 0.05, SEAT_REACH / maxf(size, 0.01))
	var here: float = float(ground.call(holder.position))
	# What the slot itself lifts it by (a thing on a table, a step): kept over whatever rule it stands by.
	var lift: float = holder.position.y - here
	# A building beside the room (a frontage: a house, a barn, a hut, a stable, the kinds that clear their side) stands LEVEL on
	# the highest ground under it, its foot a few centimetres in: let down to the lowest, its door and ground floor went under the
	# land (the user, 2026-10-10, of 117338: "House is sinking in the ground").
	if bool(holder.get_meta("clears", false)):
		var where: Placement.Spot = Placement.spot(ground, Vector2.INF, lift + Placement.LEVEL_SINK - FRONTAGE_SINK)
		where.box = AABB(Vector3(extent.position.x, 0.0, extent.position.z), Vector3(extent.size.x, 0.001, extent.size.z))
		Placement.place(holder, where, Placement.Footing.LEVEL)
		return
	var bed: String = str(holder.get_meta("bed", ""))
	if bed == BED_STONE:
		seat_stone(holder, extent, ground, lift, reach_x, reach_z)
		return
	var lowest: float = here
	for offset: Vector2 in SEAT_POINTS:
		# on the prop's own axes (its basis carries its turn and its size): the footprint's edges, not a square round its middle
		var at: Vector3 = holder.position + holder.basis * Vector3(centre.x + offset.x * reach_x, 0.0, centre.z + offset.y * reach_z)
		lowest = minf(lowest, float(ground.call(Vector3(at.x, 0.0, at.z))))
	var most: float = extent.size.y * size * sink_share(bed)
	# SLOPE: on the ground under it, let down by what the lowest ground under its footprint lies under its origin's.
	Placement.place(holder, Placement.spot(ground, Vector2.INF, lift - clampf(here - lowest, 0.0, most)), Placement.Footing.SLOPE)

## How much of its height seat() lets a prop of bed `bed` down into sloping ground: a plant's base as far as a stone (SEAT_SINK.y), a
## thing set down SEAT_SINK.x.
static func sink_share(bed: String) -> float:
	return SEAT_SINK.y if bed == BED_PLANT else SEAT_SINK.x

## seat() of a stone (STONE_LEAN): on the ground under its origin (`lift` over it, the slot's own), turned to the ground's normal
## under its footprint (the ground read SEAT_EDGE of its half width out along its own axes, `reach_x`, `reach_z` in its own units),
## at most STONE_LEAN, then let down by what its foot's highest point stands over the ground there, and STONE_BURY of its height more
## where the ground under its footprint falls that far below its origin's (nothing on a level floor), SEAT_SINK.y of its height at the
## most. `ground`: a Callable(Vector3 in the holder's parent's frame) -> the land's height there.
static func seat_stone(holder: Node3D, extent: AABB, ground: Callable, lift: float, reach_x: float, reach_z: float) -> void:
	Placement.place(holder, Placement.spot(ground, Vector2.INF, lift), Placement.Footing.SLOPE)
	var size: float = holder.basis.get_scale().x
	var height: float = extent.size.y * size
	var centre: Vector3 = extent.get_center()
	var middle: Vector3 = holder.position + holder.basis * Vector3(centre.x, 0.0, centre.z)
	var across := Vector3(holder.basis.x.x, 0.0, holder.basis.x.z).normalized()
	var along := Vector3(holder.basis.z.x, 0.0, holder.basis.z.z).normalized()
	var dx: float = maxf(reach_x * size, 0.05)
	var dz: float = maxf(reach_z * size, 0.05)
	var gx: float = (float(ground.call(middle + across * dx)) - float(ground.call(middle - across * dx))) / (2.0 * dx)
	var gz: float = (float(ground.call(middle + along * dz)) - float(ground.call(middle - along * dz))) / (2.0 * dz)
	var normal: Vector3 = (Vector3.UP - across * gx - along * gz).normalized()
	var angle: float = Vector3.UP.angle_to(normal)
	if angle >= 0.01:
		holder.basis = Basis(Vector3.UP.cross(normal).normalized(), minf(angle, STONE_LEAN)) * holder.basis
	var here: float = float(ground.call(holder.position))
	var over: float = -INF
	var lowest: float = here
	for offset: Vector2 in SEAT_POINTS:
		var foot: Vector3 = holder.position + holder.basis * Vector3(centre.x + offset.x * reach_x, extent.position.y, centre.z + offset.y * reach_z)
		var land: float = float(ground.call(Vector3(foot.x, 0.0, foot.z)))
		over = maxf(over, foot.y - land)
		lowest = minf(lowest, land)
	var bury: float = minf(STONE_BURY * height, maxf(here - lowest, 0.0))
	# Bedded on the same ground, the sink kept as its lift: settled on a flat ground at the bedded height, the record said lift 0 and
	# the stone read as sunk under the land (placement_contract_smoke: 367 boulders 0.05-0.7 under at() + lift, FIX.763).
	Placement.place(holder, Placement.spot(ground, Vector2.INF, lift - clampf(over + bury, 0.0, SEAT_SINK.y * height)), Placement.Footing.SLOPE)

## The top of a waterfront's deck in its room's frame (TODO FIX.481): the room's floor (a dock's or pier's the bake decked: GroundHeight.decked()),
## never under LandCodecs.DECK_OVER_WATER over the water under it (MapLayout.deck_water()). Seated on the land, it went down to the bed under the
## planks: 709 On a Dock 0.3 under its water, 17143 and 105885 1.5 and 2.3 ("the pier is still under water").
static func deck_level(catalogue: MapCatalogue, id: String) -> float:
	var water: float = catalogue.layout.deck_water(id) if catalogue != null and catalogue.layout != null and catalogue.layout.ground != null else NAN
	return 0.0 if is_nan(water) else maxf(0.0, water + LandCodecs.DECK_OVER_WATER - catalogue.layout.ground.room_floor(id))

## How far a building beside the room (seat(), `clears`) is sunk into the highest ground under it.
const FRONTAGE_SINK: float = 0.05

## Builds one prop's pieces at a slot, under a node of their own, and returns that node.
##
## A kind is a small composition: each piece has an offset in the prop's own frame, where
## +Z is its front, and is either a pack piece stood at a height or laid at a width, or a
## procedural shape. An appearance may swap a piece: a tree mentioned as a pine is a conifer.
## The holder stands at the slot and turns with it, so its pieces keep their own offsets; it
## records the prop's extent, which is what a mouse over the room is tested against.
static func place(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, room: MapRoomView) -> Node3D:
	var holder := Node3D.new()
	holder.name = str(spec.get("place", "prop"))
	holder.position = slot["position"]
	holder.set_meta("clears", bool(spec.get("clears", false)))
	# Stood on the ground where the room's ground is shaped (hill country); see MapTerrain. A boat afloat lies on the
	# water, at the level water_slot() gave it, and rocks there (AfloatBob) under a node of its own, so that a hand
	# moving it in the editor moves the holder and not the swell.
	var afloat: bool = str(spec.get("place", "")) == "water"
	# A waterfront's deck (a pier, a dock, a landing) at its room's floor over its water (the slot's deck_level()), never on the bed under it.
	var waterfront: bool = room != null and str(spec.get("place", "")) == "span" and not room.deck_front.is_empty()
	if waterfront:
		var deck: Placement.Spot = Placement.spot(Callable())
		deck.level = holder.position.y + float(slot.get("deck_level", 0.0))
		Placement.place(holder, deck, Placement.Footing.HANG)
	elif bool(slot.get("on_top", false)):
		# HANG (Placement) at the given level: on another thing's top (MapProps.top_slot(), FIX.786), not on the ground under it.
		var on_top: Placement.Spot = Placement.spot(Callable())
		on_top.level = holder.position.y
		Placement.place(holder, on_top, Placement.Footing.HANG)
	elif bool(slot.get("exact", false)) and bool(slot.get("hung", false)):
		# HANG (Placement): an exact hand item on a wall or under the ceiling, at the height its line gives (PropAnchor).
		var hung_at: Placement.Spot = Placement.spot(Callable())
		hung_at.level = holder.position.y
		Placement.place(holder, hung_at, Placement.Footing.HANG)
	elif slot.has("fresco"):
		# WALL (Placement): a mural on its wall's face (fresco_slot()), at the slot's own height, not on the ground before it.
		var on_wall: Placement.Spot = Placement.spot(Callable())
		on_wall.level = holder.position.y
		Placement.place(holder, on_wall, Placement.Footing.WALL)
	elif not afloat:
		# SLOPE on the room's ground (Placement.view_ground(): the land itself where the land holds the room), the slot's own height over it.
		Placement.place(holder, Placement.spot(Placement.under_ground(room, group) if room != null else Callable(), Vector2.INF, holder.position.y),
			Placement.Footing.SLOPE)
	holder.rotation.y = float(slot["yaw"])
	group.add_child(holder)
	var parent: Node3D = holder
	if afloat:
		parent = AfloatBob.new()
		parent.name = "Afloat"
		holder.add_child(parent)
	var swaps: Dictionary = spec.get("appearances", {}).get(appearance, {})
	# A kind drawn as a stretch of thicket (the hedge the words name): the band's pieces (MapRoomView.build_prop_thicket()),
	# its `pieces` only where the kit is not there to grow it.
	var pieces: Array = spec.get("pieces", [])
	pieces = [] if bool(spec.get("shell_grows", false)) and not swaps.has("procedural") and room != null and CaveRoomField.of(room) != null else pieces   # CaveFormationDraw's
	# An appearance may be other pieces altogether (`pieces`), one model for all the kind's: the orcs' black cauldron, their altar with its bowl and skulls.
	if swaps.get("pieces") is Array:
		pieces = swaps["pieces"]
		swaps = {}
	# An appearance may stand pieces beside the kind's own (`add`): the statue on a fountain (Rivendell's Ulmo).
	if swaps.get("add") is Array:
		pieces = pieces + (swaps["add"] as Array)
	if spec.get("thicket") is Dictionary and room != null and NatureKit.available():
		BandGrowth.build_prop_thicket(room, parent, float((spec["thicket"] as Dictionary).get("length", 6.0)),
			"%s:thicket:%s" % [room.id, str(slot["position"])])
		pieces = []
	var index: int = -1
	# Whether everything it draws is rock (seat()): a stone beds into a slope further than a thing set down on it. By
	# the model standing or the piece its kind names: a kind's other models (`any`) are rocks of other packs.
	var stone: bool = not pieces.is_empty()
	var plant: bool = not pieces.is_empty()
	# What it laid, for whoever reads a drawn room back (the freeze of hand items, ADR 0210): each piece's model and its dye.
	var laid: Array[String] = []
	var tint: String = "none"
	for entry: Variant in pieces:
		index += 1
		var piece: Dictionary = (entry as Dictionary).duplicate()
		piece.merge(swaps, true)
		piece.erase("add")
		# An appearance may swap one piece among a kind's several, by the name the kind gives it (`of`): the dwarven
		# pickaxe among a mine's timbering, ore and pick.
		if swaps.get("of") is Dictionary:
			piece.erase("of")
			piece.merge((swaps["of"] as Dictionary).get(str((entry as Dictionary).get("piece", "")), {}), true)
		# Variety that stays put (docs/current/assets-and-models.md, "Meshy kits"): a piece may name several models (`any`, the kits that draw the
		# kind), one standing per room, slot and piece by a hash of them, the same every time the room is drawn.
		# An appearance that swaps the piece stands as swapped, unless it names several models of its own (red flowers).
		if piece.get("any") is Array and not (piece["any"] as Array).is_empty() and (not swaps.has("piece") or swaps.has("any")):
			piece["piece"] = PropLooks.any_piece(piece["any"], "%s|%s|%d" % [room.id if room != null else "", str(slot.get("position", "")), index],
				room.banned_styles if room != null else [], str(slot.get("item_culture", "")), str(slot.get("item_state", "")))
		# An appearance may swap a built shape for a pack piece or the other way round; what
		# it swapped in is what stands.
		if swaps.has("piece"):
			piece.erase("procedural")
		elif swaps.has("procedural"):
			piece.erase("piece")
		var offset := Vector3(float(piece.get("dx", 0.0)), float(piece.get("dy", 0.0)), float(piece.get("dz", 0.0)))
		var node: Node3D = null
		var turn: float = 0.0
		# A town piece stands where the town pack is installed; without it, the built shape or the pack piece named
		# beside it (a cauldron: the pack's soup cauldron, else a built one).
		var smial: Node3D = SmialModel.prop_piece(piece) if piece.has("smial") else null
		if smial != null:
			node = smial
		elif piece.has("town") and TownKit.mesh(str(piece["town"])) != null:
			node = town_piece(piece, room)
			turn = TownKit.facing(str(piece["town"]))
		elif piece.has("procedural") and str(piece["procedural"]) == "bridge" and BridgeModel.stands(appearance, slot):   # a model as the deck (FIX.491)
			node = BridgeModel.stand(appearance, holder, int(slot.get("turn", 0)), slot.get(BridgeModel.FIT_SLOT, {}) as Dictionary)
		elif piece.has("procedural"):
			var view := RoomObjectView.new()
			view.openings.assign(slot.get("openings", []))
			view.turn = int(slot.get("turn", 0))
			view.variety = ("%s|%s|%d" % [room.id if room != null else "", str(slot.get("position", "")), index]).hash()
			view.build(str(piece["procedural"]), appearance)
			# A built shape at another size, uniformly: a dwarf's bed (the `dwarven` appearance, data/props/rules.json).
			view.scale = Vector3.ONE * float(piece.get("scale", 1.0))
			node = view
		else:
			# Without the town pack (it is installed, not committed), a town piece stands as the
			# pack piece named beside it, or not at all.
			node = kit_piece(piece, room)
			# A model that took a built shape's place (FEAT.28) names that shape (`built`): where the model is not
			# there to load, the old shape stands in its stead rather than nothing.
			if node == null and piece.has("built"):
				var stand_in := RoomObjectView.new()
				stand_in.build(str(piece["built"]), appearance)
				node = stand_in
			if node == null:
				continue
		node.rotation.y = float(piece.get("yaw", 0.0)) + turn
		# A piece may lean over sideways: a wrecked cart down on a broken wheel.
		node.rotation.z = float(piece.get("roll", 0.0))
		# A pack piece arrives already lifted onto the floor; keep that under the offset, and no face of it turned up in the floor's
		# plane, where the two would fight (FloorClear, FIX.571): a flower bed's ground patch, a fountain's base rise by the clearance.
		node.position = offset + Vector3(0.0, node.position.y + (FloorClear.lift(node, offset.y + node.position.y) if FloorClear.applies(spec) else 0.0), 0.0)
		# A hung piece (kit_piece()) hangs in front of the wall behind the slot, its back on it (a cave's slot is `off_wall` its rock).
		if node.has_meta("hung"):
			node.position.z += float(node.get_meta("hung")) - float(slot.get("off_wall", 0.0))
			PropSlots.add_mount(parent, str(piece.get("mount", "")), Vector3(node.position.x, float(node.get_meta("hung_top")) + offset.y, node.position.z))
			holder.set_meta("hung", true)
		# The pack's models are not centred on their origins (MapRoomView.seated()): a pack piece that must stand where
		# its kind's footprint is -- the town pack's hovel as a hut backed onto a side (TODO Y.13) -- is `centred` on its
		# place, across and along, as it is turned.
		if bool(piece.get("centred", false)) and node is MeshInstance3D:
			var middle: Vector3 = Basis(Vector3.UP, node.rotation.y) * ((node as MeshInstance3D).mesh.get_aabb().get_center() * node.scale)
			node.position.x = offset.x - middle.x
			node.position.z = offset.z - middle.z
		laid.append(laid_name(piece, node, smial != null))
		if tint == "none" and piece.get("tint") is String:
			tint = str(piece["tint"])
		stone = stone and (piece.has("procedural") and str(piece["procedural"]) in STONE_SHAPES
			or not piece.has("procedural") and not piece.has("town")
			and (NatureKit.is_rock(str(piece.get("piece", ""))) or NatureKit.is_rock(str((entry as Dictionary).get("piece", "")))))
		plant = plant and not piece.has("procedural") and not piece.has("town") \
			and (NatureKit.is_plant(str(piece.get("piece", ""))) or NatureKit.is_plant(str((entry as Dictionary).get("piece", ""))))
		parent.add_child(node)
	var extent: AABB = extent_of(holder)
	holder.set_meta("extent", extent)
	holder.set_meta("bed", BED_STONE if stone else BED_PLANT if plant else "")
	holder.set_meta("pieces", laid)
	holder.set_meta("tint", tint)
	# Small clutter casts no shadow and fades out with distance (PropDetail; the user's decisions, TODO P.1 L2).
	PropDetail.apply(holder, extent)
	return holder

## What place() laid for one piece, as its "pieces" meta lists it: the catalogue key of a pack piece, "town:NAME" for a
## town piece, "procedural:SHAPE" for a built one (a model's stand-in included), "smial" for a smial's.
static func laid_name(piece: Dictionary, node: Node3D, smial: bool) -> String:
	if smial:
		return "smial"
	if node is MeshInstance3D and piece.has("town") and TownKit.mesh(str(piece["town"])) != null:
		return "town:%s" % piece["town"]
	if node is MeshInstance3D and not piece.has("procedural") and piece.has("piece"):
		return str(piece["piece"])
	return "procedural:%s" % piece.get("procedural", piece.get("built", ""))

## The box around everything a prop's pieces draw, in the prop's own frame.
static func extent_of(holder: Node3D) -> AABB:
	var extent := AABB()
	var first: bool = true
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		var local: AABB = NatureKit.relative_transform(drawn, holder) * drawn.get_aabb()
		extent = local if first else extent.merge(local)
		first = false
	return extent

## One pack piece, scaled to the size the composition asks for and stood on the floor.
static func kit_piece(piece: Dictionary, room: MapRoomView) -> MeshInstance3D:
	var name: String = str(piece.get("piece", ""))
	var mesh: Mesh = NatureKit.mesh(name)
	if mesh == null:
		return null
	var scale: float = 1.0
	if piece.has("height"):
		scale = NatureKit.scale_for(name, float(piece["height"]))
	elif piece.has("width"):
		var reach: float = NatureKit.radius_of(name)
		scale = (float(piece["width"]) * 0.5) / reach if reach > 0.0 else 1.0
	# A kind drawn by several models (`any`) of unlike shapes: one stood at the kind's height may not spread wider
	# than `widest` (or its own `widest_of` entry: a wide signboard let out to reach the kind's height), one laid at
	# its width not rise above `tallest` (a low bush among tall ones, a planter among herbs).
	var widest: float = float((piece.get("widest_of", {}) as Dictionary).get(name, piece.get("widest", 0.0)))
	if widest > 0.0 and NatureKit.radius_of(name) > 0.0:
		scale = minf(scale, (widest * 0.5) / NatureKit.radius_of(name))
	# A model that hangs (model_hangs()) in a piece with a `hang` height: `drop` long where the piece says so (a kind
	# whose other models stand on the floor at its `height` or `width`: a brazier and a fire basket).
	var hung: bool = piece.has("hang") and PropSlots.model_hangs(name)
	if hung and piece.has("drop"):
		scale = NatureKit.scale_for(name, float(piece["drop"]))
		if widest > 0.0 and NatureKit.radius_of(name) > 0.0:
			scale = minf(scale, (widest * 0.5) / NatureKit.radius_of(name))
	if piece.has("tallest") and NatureKit.height_of(name) > 0.0 and not hung:
		scale = minf(scale, float(piece["tallest"]) / NatureKit.height_of(name))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = Vector3(scale * float(piece.get("stretch", 1.0)), scale, scale)
	# A piece modelled around its middle would otherwise stand half in the floor.
	node.position.y = -NatureKit.base_of(name) * scale
	# Hung: its top at the hang height (hang_top()), and place() moves it off the wall by half its own reach.
	if hung:
		var hung_box: AABB = mesh.get_aabb()
		var top: float = PropSlots.hang_top(float(piece["hang"]))
		node.position.y = top - hung_box.end.y * scale
		node.set_meta("hung", maxf(hung_box.size.x, hung_box.size.z) * scale * 0.5 + PropSlots.HANG_GAP)
		node.set_meta("hung_top", top)
	# Drawn through the room's palette like every other pack mesh, so a chest in Moria is
	# grey stone-lit oak and not the survival kit's own sunny orange. Surface by surface: a
	# flat-coloured piece is one surface per colour, and one material over all of them would
	# paint a red-capped mushroom the colour of its stalk.
	if room != null:
		# A piece may be dyed -- a guild's banner in its colours -- through the same palette, so the
		# dye is muted with the room like everything else. The dye multiplies: white cloth takes it
		# whole.
		var dye: Color = Color(str(piece["tint"])) if piece.get("tint") is String else Color.WHITE
		var tint: Color = room.kit_tint * dye
		var saturation: float = room.kit_saturation
		# An accent is scenery, drawn in the room's ground so that it sits back (ACCENT_LOOKS).
		if piece.get("ground") is String:
			var accent: Dictionary = PropLooks.look()
			var vary: float = float(piece.get("vary", 0.0)) * PropLooks.ACCENT_VARIATION
			tint = tint.lerp(Color(str(piece["ground"])), clampf(float(accent["ground"]) + vary, 0.0, 1.0))
			saturation *= clampf(float(accent["saturation"]) - vary, 0.0, 1.0)
		# A piece of the hall's own stone (`of_walls`: a column) under rock, among the cave kit's walls: the colour those
		# walls come out in under its own light and dark (MapRoomView.wall_rock()). The columns' models are dark
		# stone of their own, and stood near black between the pale ashlar of Moria's White Colonnade (37275).
		var of_walls: bool = bool(piece.get("of_walls", false)) and room.in_rock() and CaveKit.FAMILIES.has(room.masonry) \
			and CaveKit.mesh("wall", room.masonry, room.wall_kit) != null
		for surface: int in range(mesh.get_surface_count()):
			if of_walls:
				node.set_surface_override_material(surface, room.wall_rock_material(mesh, surface, room.masonry))
				continue
			node.set_surface_override_material(surface, room.kit_surface_material(mesh, surface) if tint == room.kit_tint and saturation == room.kit_saturation
				else Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, tint, saturation))
	# A piece that holds a fire burns (FireView): the fire basket of a brazier, a campfire's pit. Sized in
	# the piece's own units, so it scales with it.
	var burns: Variant = FIRE_PIECES.get(name, NatureKit.entry_of(name).get("fire"))
	if burns is Dictionary:
		var box: AABB = mesh.get_aabb()
		var spec: Dictionary = burns
		var fire: FireView = FireView.make(str(spec["kind"]), box.size.x * float(spec["width"]), box.size.x * float(spec["height"]))
		fire.position = Vector3(box.get_center().x, box.position.y + box.size.y * float(spec["at"]), box.get_center().z)
		node.add_child(fire)
	return node

## One piece of the town pack (TownKit) as part of a kind, `town` naming it: a sack, a basket, a
## stack of firewood, stood `height` tall on the floor and drawn in the room's town colours, as its
## buildings are. A kind that names one also names the pack piece to stand in its place where the
## town pack is not installed. These are props like any other, placed by the rules and moved by a
## hand; nothing of the town pack is scattered at random (TownKit.STREET_PROPS stays empty).
static func town_piece(piece: Dictionary, room: MapRoomView) -> MeshInstance3D:
	var name: String = str(piece["town"])
	var mesh: Mesh = TownKit.mesh(name)
	if mesh == null:
		return null
	var scale: float = float(piece.get("height", 0.6)) / TownKit.height_of(name)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	# A piece of our own (a Meshy cottage as a house beside the room, wire what's read package 5) keeps its texture.
	if not TownKit.own_material(name):
		node.material_override = RoomTown.town_material(room) if room != null else TownKit.source_material()
	node.scale = Vector3.ONE * scale
	# Its foot on the floor by its own bounds: the Meshy cottages are centred on their origin, and stood by the table's
	# `base` (0) half of each was under the ground.
	node.position.y = -mesh.get_aabb().position.y * scale
	return node

## The pack pieces that hold a fire, and the fire each burns: its kind, its flame's width and height as
## shares of the piece's width, and how high in the piece it stands, as a share of its height. An imported piece says
## the same in its own entry (`fire`, from its catalogue item: a hanging lantern's candle, a fire basket's embers).
const FIRE_PIECES: Dictionary = {
	"brazier": {"kind": "brazier", "width": 0.5, "height": 0.8, "at": 0.75},
	"campfire": {"kind": "campfire", "width": 0.42, "height": 0.7, "at": 0.35},
}
