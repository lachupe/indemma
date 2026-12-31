class_name MapProps
extends RefCounted

const TowerPassages = preload("res://src/runtime/rooms/tower_passages.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")

const HouseFurniture = preload("res://src/runtime/houses/house_furniture.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const AfloatBob = preload("res://src/runtime/bodies/afloat_bob.gd")


static func build(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Array[Dictionary]:
	FrameBudget.begin(&"props.items", room.id)
	room.set_meta(CATALOGUE_META, weakref(catalogue))
	var records: Array[Dictionary] = []
	var had_columns := not room.loose_hall_columns.is_empty()
	room.loose_hall_columns.clear()
	var fates: Dictionary = {}
	room.set_meta(PropFates.META, fates)
	room.remove_meta(DialRanks.THINNED)
	room.banned_styles = PropLooks.banned_styles(catalogue.layout.space_of(room.id))
	var said: Dictionary = RoomWords.room_texts(catalogue, room.id)
	room.water_runs = WordLists.rx("fountain.RUNS").search("%s. %s" % [said["description"], ". ".join(PackedStringArray(said["contents"]))]) != null
	var items: Array[Dictionary] = overlay.room_items(catalogue, room.id)
	var exact: Array[Dictionary] = []
	var loose: Array[Dictionary] = []
	for item: Dictionary in items:
		(exact if PropAnchor.exact(item) else loose).append(item)
	items = loose
	var front: Dictionary = waterfront_item(room, items)
	if not front.is_empty():
		items.append(front)
	var key: String = OverlayKeys.stable_key(catalogue, room.id)
	if not room.ground_facts.road_lines.is_empty():
		StreetDressing.embankment(room, PropLooks.bridge_room(key))
	var art: Dictionary = PropWallArt.mural_item(key, items)
	if not art.is_empty():
		items.append(art)
	var listed: Array[Dictionary] = items.duplicate()
	items = PropWallArt.settle_wall_art(room, catalogue, overlay, key, items)
	var art_dropped: Array[Dictionary] = []
	for gone: Dictionary in listed:
		if not items.has(gone):
			fates[str(gone["id"])] = "the room's wall art replaces it (settle_wall_art)"
			art_dropped.append(gone)
	var stand := TreeStand.new(room, catalogue, overlay)
	var moved: Dictionary = {}
	room.set_meta(PropFates.MOVED, moved)
	items = PropFates.lose(items, fates, "its words name no tree", NamedTrees.names_none.bind(stand.read))
	if not RoomTrees.trunk_taken(room).is_empty():
		items = PropFates.lose(items, fates, "the tree the room is up in is drawn whole", RoomTrees.is_the_tree.bind(stand.read))
	items = PropAmounts.expand(NamedTrees.told(items, stand.read, stand.wooded), key, PropAmounts.cells_of(room, catalogue))
	room.set_meta(PropFates.ASKED, PropFates.asked_of(exact, items, art_dropped))
	items = ZoneDressing.kept(catalogue, room.id, items, fates)
	if MallornFrames.laid(room.id):
		items = PropFates.lose(items, fates, "the parts of the city draw this room", func(_item: Dictionary) -> bool: return true)
	items = MallornFlet.undrawn(items, fates, key)
	if TerrainPlacing.words_rock_is_a_top(catalogue, room.id):
		items = PropFates.lose(items, fates, "the top of a single boulder or rock carries no stone", func(item: Dictionary) -> bool: return item["origin"] != "hand" and rock_item(item))
	items = DeckShape.one_deck(PropFates.lose(items, fates, "a settlement's ring prop, or the room's gem draws it (GemSchema.replaces_props)", func(item: Dictionary) -> bool: return item["origin"] != "hand" and ((str(item["prop"]).get_slice("@", 0) == "palisade" and catalogue.layout.ground.faces_ring(room.id, Grid.SIDES.find(str(item["prop"]).get_slice("@", 1)))) or GemSchema.replaces_props(catalogue.layout, room.id))), fates)
	FrameBudget.end(&"props.items")
	var furnishing := HouseFurniture.purpose(room, catalogue)
	var stable := furnishing == "stable"
	if items.is_empty() and exact.is_empty() and furnishing not in ["dining", "stable"]:
		if had_columns:
			RoomCeiling.refresh_columns(room, catalogue, overlay)
		return records
	var firm: Array[Vector3] = []
	var taken := PropSlots.placement_taken(room, firm)
	taken.append_array(WholeHouse.held_for(catalogue, room.id, items))
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append(BakedEdges.closure_on(catalogue, room.id, side))
	stand.sides = sides
	PropSlots.hold_faces(room, catalogue, sides)
	var group := Node3D.new()
	group.name = "Props"
	room.add_child(group)
	var unplaced: Array[String] = []
	var shared: Array[String] = []
	var stood: Array = []
	var hosts: Dictionary = {}
	var webbed: Array[Vector3] = []
	var murals: Array[Dictionary] = []
	for item: Dictionary in exact:
		var laid: Node3D = lay_exact(group, room, catalogue, overlay, item, fates, taken, webbed, unplaced, moved)
		if laid == null:
			continue
		if not hosts.has(str(item["prop"])):
			hosts[str(item["prop"])] = laid
		var laid_kind: String = PropNames.kind_of(str(item["prop"]))
		if laid_kind == PropWallArt.MURAL:
			PropWallArt.record_hand_mural(murals, room, laid, item)
		var footprint: Array[Vector3] = PropSlots.footprints(PropNames.kind_row(laid_kind), {"position": laid.position, "yaw": laid.rotation.y})
		taken.append_array(footprint)
		firm.append_array(footprint)
		if laid.has_meta(STRUNG):
			webbed.append_array(footprint)
		records.append({"name": item["prop"], "kind": laid_kind, "position": laid.position, "yaw": laid.rotation.y,
			"place": item["anchor"], "index": -1, "item": item["id"], "origin": item["origin"], "pinned": true, "exact": true})
		stood.append(PropAmounts.stood(laid, item))
	var grouped: Dictionary[String, int] = {}
	var spaced_memo: Dictionary = {}
	var floating_grid: PropSlots.FloatingGrid = null
	var dry_places := PropLand.DryPlaces.new(room, catalogue)
	var ground: Color = Color.WHITE
	for item: Dictionary in items:
		if item["origin"] == "seeded":
			ground = PropLooks.accent_ground(overlay.resolve(catalogue, room.id), room)
			break
	var order := placement_order(items)
	var pinned: Array[int] = []
	var leaders: Array[int] = []
	var hosts_first: Array[int] = []
	var guests: Array[int] = []
	var flanks: Array[int] = []
	var spares: Array[int] = []
	var furthers: Array[int] = []
	for index: int in order:
		if PropAmounts.further(items[index]):
			furthers.append(index)
		elif PropAmounts.spare(items[index]):
			spares.append(index)
		elif items[index].has("at"):
			pinned.append(index)
		elif items[index].has("flank"):
			flanks.append(index)
		elif NamedTrees.leads(items[index], stand.read):
			leaders.append(index)
		elif items[index].has("on"):
			guests.append(index)
		else:
			hosts_first.append(index)
	order = pinned
	for next: Array[int] in [leaders, hosts_first, guests, flanks, spares]:
		order.append_array(next)
	each_hold_first(items, order)
	var after_the_furniture: Array[int] = spares + furthers
	order.append_array(furthers)
	var hung: Dictionary = {}
	var before_art := taken.size()
	var covered: Array[Dictionary] = PropWallArt.place_wall_art(group, room, sides, items, taken, records, murals, unplaced, catalogue, overlay)
	if taken.size() > before_art and DwarvenHall.fitted(room, catalogue):
		firm.append_array(taken.slice(before_art))
	var cleared_for_art: Array[String] = []
	var carrying: Dictionary = carried(items)
	var carried_names: Array[String] = []
	var hay_piles := 0
	for index: int in order:
		if not after_the_furniture.is_empty() and index == after_the_furniture[0] and not furnishing.is_empty() and not WholeHouse.is_small(catalogue, room.id):
			var before := taken.size()
			HouseFurniture.build(room, group, furnishing, taken, catalogue, overlay)
			firm.append_array(taken.slice(before))
			furnishing = ""
		var item: Dictionary = items[index]
		var name: String = item["prop"]
		var seeded: bool = item["origin"] == "seeded"
		var kind: String = name if seeded else PropNames.kind_of(name)
		if stable and kind == "hay" and HouseFurniture.excess_hay(item, hay_piles):
			fates[str(item["id"])] = "the stable already has enough loose hay"
			continue
		if kind == "crops" and item["origin"] != "hand" and not bool(item.get("by_hand", false)) and not WholeHouse.plan_of(catalogue, room.id).is_empty():
			fates[str(item["id"])] = "crops do not grow under a house roof"
			continue
		if kind == "stall" and stable and item["origin"] != "hand" and not bool(item.get("by_hand", false)):
			fates[str(item["id"])] = "animal stalls are built from the stable wall bays"
			continue
		if not seeded and PropNames.side_owned(name):
			fates[str(item["id"])] = "a side's own arch or portcullis, not a prop"
			continue
		if (carrying["carried"] as Dictionary).has(index):
			carried_names.append(name)
			fates[str(item["id"])] = "drawn as a part of what carries it"
			continue
		var size: float = float(item.get("scale", 1.0))
		var spec: Dictionary = PropLooks.piece_spec(name, float(item.get("height", 1.0)), ground) if seeded else PropNames.kind_row(kind)
		if spec.is_empty():
			fates[str(item["id"])] = "no kind spec for %s" % name
			continue
		if not seeded and spec.has("at_a_quay") and PropSlots.quay(catalogue, room.id):
			spec = PropNames.kind_row(str(spec["at_a_quay"]))
		if not seeded and PropLooks.bare(str(item.get("state", ""))):
			spec = PropLooks.bare_spec()
		if not seeded:
			spec = PropSlots.under_roof(spec, room.sky, PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture))
			spec = stand.spec_of(NatureKit.trial_spec(kind, spec, room.id), item)
		if not is_equal_approx(size, 1.0):
			spec = spec.duplicate()
			spec["footprint"] = float(spec.get("footprint", 0.5)) * size
		var carries: Array = (carrying["carriers"] as Dictionary).get(index, [])
		if not carries.is_empty():
			spec = spec.duplicate()
			var with: Array = (spec.get("pieces", []) as Array).duplicate()
			for carried_kind: Variant in carries:
				with.append_array((PropNames.kind_row(kind)["carries"] as Dictionary)[carried_kind].get("pieces", []))
			spec["pieces"] = with
		var on_host: Dictionary = {}
		if not seeded and item.has("on") and not item.has("at") and spec.get("on_top") is Dictionary:
			on_host = top_slot(hosts.get(str(item["on"])), spec["on_top"])
			if not on_host.is_empty():
				spec = on_top_spec(spec)
		if PropAmounts.further(item):
			spec = spec.merged({PropAmounts.KEEPS_WAYS: true})
		spec = MallornFlet.placed_spec(spec, kind, key)
		var place_kind: String = str(spec.get("place", "edge"))
		var way: bool = place_kind == "span" or bool(spec.get("sided", false))
		var side: int = BakedRooms.SIDES.find(PropNames.side_of(name)) if way else -1
		var toward: String = "" if way or seeded else WholeHouse.toward(catalogue, room.id, kind, PropNames.side_of(name))
		var planned: Dictionary = {} if seeded or item.has("at") else WholeHouse.seat_of(catalogue, room.id, kind)
		if not seeded and PropAmounts.arranged(spec) and not item.has("at") and on_host.is_empty():
			if not grouped.has(kind):
				var before: int = group.get_child_count()
				grouped[kind] = arrange(group, room, catalogue, overlay, items, kind, spec, name, item, index, taken, firm, records)
				if int(grouped[kind]) > 0:
					if group.get_child_count() > before and not hosts.has(name):
						hosts[name] = group.get_child(before)
					continue
			elif int(grouped[kind]) > 0:
				fates[str(item["id"])] = "part of the arranged set of %s" % kind
				continue
		if (side >= 0 and place_kind != "span" and PropSlots.built_across(room, catalogue, overlay, kind, side)) or edge_shared(catalogue, overlay, room.id, kind, spec, toward) or walled_across(catalogue, room.id, kind, PropNames.side_of(name)):
			shared.append(name)
			fates[str(item["id"])] = "shared: built by the neighbouring room"
			continue
		var fixed: bool = (item.has("at") and place_kind != "span") or not planned.is_empty()
		var floats: bool = bool(spec.get("floats", false))
		var slot: Dictionary = on_host.duplicate()
		var measured: bool = bool(spec.get("holds", false)) and room.has_meta(CaveRoomField.SHELL) and not bool(item.get("by_hand", false))
		if not on_host.is_empty() or floats:
			pass
		elif measured:
			slot = web_seat(room, spec, taken, webbed, not hung.has(name), side, toward)
			if slot.is_empty():
				PropAmounts.unplaced(item, name, unplaced, fates, CaveWebSeats.why_none(room, spec, side, toward))
				continue
		elif not planned.is_empty():
			slot = planned
		elif fixed and seeded and not bool(item.get("by_hand", false)):
			slot = PropSlots.tucked_slot(room, sides, item["at"], float(spec.get("footprint", 0.5)), taken)
			if not slot.is_empty() and PropWallArt.art_clears(covered, slot["position"]):
				cleared_for_art.append(name)
				fates[str(item["id"])] = "an accent covered by the wall art"
				continue
		elif fixed:
			slot = PropPlan.pinned(room.prop_plan, item)
		elif kind == PropWallArt.MURAL:
			slot = PropWallArt.fresco_slot(room, sides, taken, toward)
		FrameBudget.begin(&"props.slot", room.id)
		var tree: bool = spec.has(NamedTrees.STATE)
		var asked_at: Dictionary = spec
		var centred: bool = tree and place_kind == NamedTrees.MIDDLE
		if slot.is_empty() and item.has("flank") and spec.has(TreeStand.TRUNK):
			slot = stand.beside(int(item["flank"]))
			if not slot.is_empty():
				spec = NamedTrees.standing_at(spec, TreeStand.PAIR)
				PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
		if slot.is_empty():
			var rng := RandomNumberGenerator.new()
			rng.seed = PropPlan.slot_seed(key, item)
			if floats:
				if floating_grid == null:
					floating_grid = PropSlots.FloatingGrid.new(room, catalogue)
				slot = PropSlots.floating_slot(floating_grid, sides, spec, taken, rng, toward, item.get("at", []))
			elif place_kind == "water":
				slot = PropSlots.water_slot(room, catalogue, spec, taken, rng)
			elif item.has("strewn"):
				slot = PropAmounts.strewn_on_holds(room, sides, spec, taken, item, key, spaced_memo, [catalogue, overlay] if ceiling_named(catalogue, room, items, spec, item, spaced_memo) else [])
			elif centred:
				slot = stand.searched(spec, firm, rng, toward)
			else:
				slot = PropSlots.spaced_slot(room.id, catalogue, overlay, room, sides, kind, spec, stand.around(taken, spec), rng, PropPlan.slot_seed(key, item), side, toward, spaced_memo)
			if centred and not slot.is_empty():
				PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
			if tree and slot.is_empty():
				var other: Dictionary = stand.otherwise(spec, firm, PropPlan.slot_seed(key, item), toward)
				if not other.is_empty():
					slot = other["slot"]
					spec = other["spec"]
					PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
			var crowded_out: bool = slot.is_empty() and not seeded and place_kind != "water" and not floats and not PropAmounts.spare(item)
			if (bool(spec.get("clears", false)) and (slot.is_empty() or not PropSlots.on_named_side(slot, toward))) or crowded_out:
				var cleared: Dictionary = PropAmounts.room_for(room, sides, spec, firm, rng, side, toward, item, key, spaced_memo)
				if not cleared.is_empty() and (slot.is_empty() or PropSlots.on_named_side(cleared, toward)):
					slot = cleared
					PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
		var flank: Dictionary = stand.awaited(items, item) if on_host.is_empty() and not floats and place_kind in PropAmounts.STREWN_PLACES and not measured else {}
		if not flank.is_empty():
			slot = stand.between(slot, spec, toward, flank, taken, firm)
		if on_host.is_empty() and not measured:
			slot = PropLand.off_water(room, catalogue, sides, spec, taken, item, slot, PropPlan.slot_seed(key, item), dry_places)
		if kind == "fence" and not slot.is_empty() and not bool(item.get("by_hand", false)) and item["origin"] != "hand" \
				and StreetDressing.replaces_fence(catalogue, room.id, slot["position"]):
			FrameBudget.end(&"props.slot")
			fates[str(item["id"])] = "the street boundary already draws this fence"
			continue
		if kind in ["lamp", "signpost"] and place_kind == "approach" and on_host.is_empty() and not bool(item.get("by_hand", false)) \
				and StreetDressing.is_street(catalogue, room.id):
			if kind == "lamp":
				slot = PropSlots.street_lamp_slot(room.id, catalogue, overlay, room, spec, taken, slot, spaced_memo)
			else:
				slot = StreetDressing.post_slot(room.id, room, catalogue, spec, taken, slot)
		if not slot.is_empty() and ((room.bridge and room.deck_front.is_empty() and place_kind != "span" and not bool(item.get("by_hand", false)) \
				and PropSlots.over_air(room, PropSlots.span_slot(room), slot, float(spec.get("footprint", 0.5)), place_kind)) or (bool(spec.get("closed_only", false)) \
				and (SidePieces.in_interface(catalogue, room.id, int(slot.get("side", -1))) or SidePieces.drawn_in(catalogue, room.id, int(slot.get("side", -1)))))):
			slot = {}
			fates[str(item["id"])] = "left out on a bridge's air or a closed side a city or the bake draws"
		FrameBudget.end(&"props.slot")
		if slot.is_empty():
			if floats:
				fates[str(item["id"])] = "no open water in the room"
			PropAmounts.unplaced(item, name, unplaced, fates, "no free place in the room")
			continue
		if item.has("facing") and place_kind != "span" and not measured:
			slot["yaw"] = Compass.yaw_of(float(item["facing"]))
		var appearance: String = "" if seeded else PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture)
		if not seeded and PropNames.appearance_of(name).is_empty() and spec.get("facets") is Dictionary:
			appearance = PropLooks.facet_appearance(spec, room, catalogue, overlay, key)
		if not seeded:
			appearance = PropLooks.material_look(spec, appearance, str(item.get("material", "")))
		if not seeded and kind in PropLooks.BRIDGE_KINDS:
			appearance = PropLooks.bridge_look(catalogue, room.id, key, kind, appearance, slot)
		if bool(spec.get("square", false)) and not item.has("facing") and not fixed and not measured:
			slot["yaw"] = snappedf(float(slot["yaw"]), PI / 2.0)
		if place_kind == "span" and not room.deck_front.is_empty():
			slot["deck_level"] = deck_level(catalogue, room.id)
		if tree:
			place_kind = str(spec["place"])
			var why: String = stand.moved_from(asked_at, spec, slot, toward, item.has("flank")) if not fixed else ""
			if not why.is_empty():
				moved[str(item["id"])] = why
			spec = stand.fitted(spec, slot, size, not item.has("facing") and not fixed, taken)
		if bool(spec.get("holds", false)) and not measured:
			slot["hang_top"] = PropSlots.held_top(room, catalogue, overlay, slot)
			var web_width: float = RoomObjectView.cobweb_height(float(slot["hang_top"]), float(slot.get("hang_clear", 0.0))) * RoomObjectView.COBWEB_ASPECT
			if bool(spec.get("spans", false)):
				slot = PropSlots.corner_touched(room, slot, web_width)
			slot = PropSlots.on_face(room, slot)
			if not fixed:
				lift_over_way(room, spec, slot, side if side >= 0 else Grid.SIDES.find(PropNames.side_of(name)))
		var holder: Node3D = place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
		if kind in PropLooks.BRIDGE_KINDS:
			LandRock.clothe(holder, LandRock.skin_of(LandRock.at(catalogue, room)))
		if slot.has("fresco"):
			PropWallArt.lay_fresco(holder, float(slot["fresco"]))
		if place_kind == "wall" and not fixed and floor_piece_in_air(room, holder, slot, float(spec.get("footprint", 0.5))):
			group.remove_child(holder)
			holder.free()
			fates[str(item["id"])] = "it stands on the floor by a wall, and a bridge has air there"
			continue
		if place_kind == "wall" and mounted(holder) and not walled_slot(room, slot, fixed):
			group.remove_child(holder)
			holder.free()
			var again := RandomNumberGenerator.new()
			again.seed = PropPlan.slot_seed(key, item)
			slot = PropSlots.find_slot(room, sides, spec, taken, again, side, toward, true)
			if slot.is_empty():
				var alone: Dictionary = standing(PropNames.kind_row(kind), spec)
				if alone.is_empty():
					fates.erase(str(item["id"]))
					PropAmounts.unplaced(item, name, unplaced, fates, "mounted on a wall and the room has none")
					continue
				spec = alone
				place_kind = str(spec.get("place", "edge"))
				again.seed = PropPlan.slot_seed(key, item)
				slot = PropSlots.find_slot(room, sides, spec, taken, again, side, toward)
				if slot.is_empty():
					fates.erase(str(item["id"]))
					PropAmounts.unplaced(item, name, unplaced, fates, "mounted on a wall and the room has none; no place standing")
					continue
			if item.has("facing"):
				slot["yaw"] = Compass.yaw_of(float(item["facing"]))
			holder = place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
			holder.set_meta("standing", place_kind != "wall")
		var from_roof: bool = bool(spec.get("from_roof", false)) and not fixed and on_host.is_empty()
		if from_roof:
			var extent: AABB = extent_of(holder)
			fit_exact(holder, extent)
			var ceiling: float = RoomCeiling.height_over(room, catalogue, overlay, holder.position)
			if extent.size.y > 0.0:
				size = minf(size, ceiling * 0.8 / extent.size.y)
			var anchor := Placement.spot(Callable())
			anchor.level = ceiling - extent.size.y * size
			Placement.place(holder, anchor, Placement.Footing.HANG)
			holder.set_meta("hung", true)
			holder.set_meta(ANCHOR_META, "ceiling")
			holder.set_meta("standing", false)
			slot["position"] = holder.position
		elif place_kind != "span" and not bool(slot.get("portal", false)):
			size = under_eaves(room, holder, size)
		holder.scale = Vector3.ONE * (1.0 if bool(spec.get("holds", false)) else size)
		if not fixed:
			holder = PropSlots.kept_clear(group, spec, appearance, slot, item, room, taken, holder, catalogue, records)
			if holder == null:
				fates.erase(str(item["id"]))
				PropAmounts.unplaced(item, name, unplaced, fates, "no free wall clear of a way")
				continue
		var fitted_column := false
		if not from_roof and ((spec.get("arranged") is bool and bool(spec["arranged"])) or bool(spec.get("to_ceiling", false))):
			fitted_column = fit_standing(holder, room, catalogue, overlay, kind, item)
		if tree:
			stand.stood(holder, spec, slot)
			if RoomTrees.is_climbed(item, stand.read) and RoomTrees.under_a_deck(room, catalogue):
				holder.set_meta(RoomTrees.CLIMBED, true)
		if not fitted_column and not place_kind in ["span", "water"] and not bool(slot.get("portal", false)) and not holder.has_meta("hung") and on_host.is_empty():
			seat(holder, room)
		if stable and kind == "hay":
			hay_piles += 1
		holder.name = kind
		holder.set_meta("name", name)
		if on_host.is_empty() and not hosts.has(name):
			hosts[name] = holder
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
			HungOnRock.set_on(holder, hosts[str(item["on"])])
		holder.set_meta("scenery", seeded)
		holder.set_meta("movable", not fitted_column and place_kind != "span" and not bool(slot.get("portal", false)))
		taken.append_array(PropSlots.footprints(spec, slot))
		if measured:
			webbed.append_array(PropSlots.footprints(spec, slot))
			hung[name] = true
		firm.append_array(PropSlots.footprints(spec, slot))
		records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"],
			"place": place_kind, "index": index, "item": item["id"], "origin": item["origin"],
			"pinned": bool(item.get("by_hand", false))})
		HungSeat.keep(holder, records[-1], spec, slot, sides, taken)
		if item.has(PropAmounts.DIAL_END) and DialRanks.on_dial(room, catalogue):
			DialRanks.thin(room, holder, float(item[PropAmounts.DIAL_END]))
		stood.append(PropAmounts.stood(holder, item))
	WholeHouse.gather(catalogue, room.id, group, records)
	if WholeHouse.is_small(catalogue, room.id):
		taken = WholeHouse.held_for(catalogue, room.id, items)
	HouseFurniture.build(room, group, furnishing, taken, catalogue, overlay)
	WholeHouse.settle(catalogue, room, group, records, room.get_children().filter(func(node: Node) -> bool: return node is HouseFurniture.Layout))
	if had_columns or not room.loose_hall_columns.is_empty():
		RoomCeiling.refresh_columns(room, catalogue, overlay)
	DialRanks.mark_landmark(room, DialRanks.landmark_of(DistanceDial.numbers(catalogue), stood) if DialRanks.on_dial(room, catalogue) else null)
	HungOnRock.hang_all(group, room, catalogue)
	group.set_meta("records", records)
	group.set_meta("unplaced", unplaced)
	group.set_meta("shared", shared)
	group.set_meta("carried", carried_names)
	group.set_meta("cleared_for_art", cleared_for_art)
	return records

static func top_slot(host: Node3D, on_top: Dictionary) -> Dictionary:
	if host == null:
		return {}
	var top: AABB = host.transform * extent_of(host)
	if top.size.x < 2.0 * float(on_top.get("footprint", 0.2)) or top.size.z < 2.0 * float(on_top.get("footprint", 0.2)):
		return {}
	var middle: Vector3 = top.get_center()
	return {"position": Vector3(middle.x, top.end.y, middle.z), "yaw": host.rotation.y, "on_top": true, "side": -1}

static func on_top_spec(spec: Dictionary) -> Dictionary:
	var result: Dictionary = spec.duplicate()
	var form: Dictionary = spec["on_top"]
	for key: String in ["arranged", "indoor", "on_top", "appearances"]:
		result.erase(key)
	result.merge(form, true)
	result["place"] = "on"
	return result

static func placement_order(items: Array[Dictionary]) -> Array[int]:
	var order: Array[int] = []
	var spaced: Array[int] = []
	var ordinary: Array[int] = []
	var murals: Array[int] = []
	for index: int in items.size():
		var item := items[index]
		if item.has("art"):
			continue
		if item.has("at"):
			order.append(index)
		elif PropNames.kind_of(str(item["prop"])) == PropWallArt.MURAL:
			murals.append(index)
		elif PropPlan.spaced(item):
			spaced.append(index)
		else:
			ordinary.append(index)
	order.append_array(spaced)
	order.append_array(ordinary)
	order.append_array(murals)
	return order

static func each_hold_first(items: Array[Dictionary], order: Array[int]) -> void:
	var places: Array[int] = []
	var firsts: Array[int] = []
	var repeats: Array[int] = []
	var seen: Dictionary = {}
	for place: int in order.size():
		var name: String = str(items[order[place]]["prop"])
		if not bool(PropNames.kind_row(PropNames.kind_of(name)).get("holds", false)):
			continue
		places.append(place)
		(repeats if seen.has(name) else firsts).append(order[place])
		seen[name] = true
	firsts.append_array(repeats)
	for index: int in places.size():
		order[places[index]] = firsts[index]

static func web_seat(room: MapRoomView, spec: Dictionary, taken: Array[Vector3], webbed: Array[Vector3], share: bool, side: int, toward: String,
		near: Vector3 = Vector3.INF) -> Dictionary:
	var slot: Dictionary = CaveWebSeats.take(room, spec, taken, side, toward, near)
	if slot.is_empty() and share:
		slot = CaveWebSeats.take(room, spec, taken.filter(func(circle: Vector3) -> bool: return not webbed.has(circle)), side, toward, near)
	return slot

static func lay_exact(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, item: Dictionary, fates: Dictionary = {},
		taken: Array[Vector3] = [], webbed: Array[Vector3] = [], unplaced: Array[String] = [], moved: Dictionary = {}) -> Node3D:
	var name: String = str(item["prop"])
	var kind: String = PropNames.kind_of(name)
	var kind_spec: Dictionary = PropNames.kind_row(kind)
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
		if piece.has("mound"):
			piece["mound"] = PropNames.appearance_of(name)
		pieces.append(piece)
	var resolved: Dictionary = PropAnchor.resolve(item, room, catalogue, overlay)
	if resolved.is_empty():
		fates[str(item["id"])] = "exact anchor did not resolve"
		return null
	var slot: Dictionary = {"position": resolved["position"], "yaw": resolved["yaw"], "side": resolved["side"], "exact": true, "hung": resolved["hung"]}
	var spec: Dictionary = {"place": str(item["anchor"]), "pieces": pieces, "footprint": float(kind_spec.get("footprint", 0.5))}
	var strung: bool = str(item["anchor"]) == "floor" and bool(kind_spec.get("holds", false)) and PropNames.appearance_of(name) != "ground" and room != null and room.has_meta(CaveRoomField.SHELL)
	if strung:
		var seat_slot: Dictionary = web_seat(room, kind_spec, taken, webbed, true, -1, PropNames.side_of(name), resolved["position"])
		if seat_slot.is_empty():
			PropAmounts.unplaced(item, name, unplaced, fates, CaveWebSeats.why_none(room, kind_spec, -1, PropNames.side_of(name), resolved["position"]))
			return null
		slot.merge(seat_slot, true)
	var holder: Node3D = place(group, spec, "", PropLooks.tagged_slot(slot, item, room), room)
	var extent: AABB = extent_of(holder)
	if extent.size.y <= 0.0:
		push_error("MapProps: the exact hand item %s of room %s draws nothing (pieces %s)" % [item["id"], room.id if room != null else "", item["pieces"]])
		fates[str(item["id"])] = "exact hand item drew no geometry"
		group.remove_child(holder)
		holder.free()
		return null
	var first: Dictionary = pieces[0]
	var sunk: bool = first.has("mound")
	if not sunk:
		fit_exact(holder, extent)
	var stood: float = MoundModel.rise_of(PropNames.appearance_of(name)) if sunk else extent.size.y
	holder.scale = Vector3.ONE * (float(item["height"]) / stood)
	mark(holder, kind, name, PropNames.appearance_of(name), -1, item, float(spec["footprint"]), "")
	holder.set_meta("pinned", true)
	holder.set_meta("exact", true)
	holder.set_meta(ANCHOR_META, str(item["anchor"]))
	if bool(resolved["hung"]):
		holder.set_meta("hung", true)
	if strung:
		var drawn: float = string_up(holder, slot, float(item["height"]))
		if drawn < float(item["height"]):
			moved[str(item["id"])] = "hung %.2f m high, authored %.2f m: its seat on the rock holds no more" % [drawn, float(item["height"])]
	else:
		PropAnchor.meet_the_rock(holder, str(item["anchor"]), room, group, float(item.get("facing", 0.0)))
	return holder

static func string_up(holder: Node3D, slot: Dictionary, wanted: float) -> float:
	var fitted: AABB = extent_of(holder)
	var top: float = float(slot["hang_top"])
	var tallest: float = top - float(slot.get("hang_clear", 0.0)) if top > 0.0 else RoomObjectView.COBWEB_HEIGHT
	top = top if top > 0.0 else RoomObjectView.COBWEB_TOP
	var drawn: float = minf(wanted, tallest)
	holder.scale = Vector3.ONE * (drawn / fitted.size.y)
	for child: Node in holder.get_children():
		if child is Node3D:
			(child as Node3D).position += Vector3(-fitted.get_center().x, (top - drawn) / holder.scale.y, -fitted.position.z)
	holder.set_meta("extent", extent_of(holder))
	holder.set_meta(STRUNG, true)
	return drawn

static func fit_exact(holder: Node3D, extent: AABB) -> void:
	for child: Node in holder.get_children():
		if child is Node3D:
			(child as Node3D).position -= Vector3(0.0, extent.position.y, 0.0)
	holder.set_meta("extent", extent_of(holder))

const ANCHOR_META: String = "anchor"
const CATALOGUE_META: StringName = &"props_catalogue"
const STRUNG: StringName = &"strung"
const EXACT_PIECE_KEYS: Array[String] = ["dx", "dy", "dz", "yaw", "roll", "height", "width", "stretch", "centred", "mound"]

const ROCK_KINDS: Array[String] = ["boulder"]

static func rock_item(item: Dictionary) -> bool:
	var name: String = str(item["prop"])
	return NatureKit.is_rock(name) if item["origin"] == "seeded" else PropNames.kind_of(name) in ROCK_KINDS

static func carried(items: Array[Dictionary]) -> Dictionary:
	var carriers: Dictionary = {}
	var taken: Dictionary = {}
	for index: int in range(items.size()):
		if items[index]["origin"] == "seeded" or taken.has(index):
			continue
		var spec: Dictionary = PropNames.kind_row(PropNames.kind_of(str(items[index]["prop"])))
		if not spec.get("carries") is Dictionary:
			continue
		for carried_kind: Variant in spec["carries"]:
			if str(carried_kind).begins_with("_"):
				continue
			for other: int in range(items.size()):
				if other == index or taken.has(other) or carriers.has(other) or items[other]["origin"] == "seeded" \
						or PropNames.kind_of(str(items[other]["prop"])) != str(carried_kind):
					continue
				taken[other] = true
				if not carriers.has(index):
					carriers[index] = []
				(carriers[index] as Array).append(str(carried_kind))
				break
	return {"carriers": carriers, "carried": taken}

static func arrange(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, items: Array[Dictionary], kind: String,
		spec: Dictionary, name: String, item: Dictionary, index: int, taken: Array[Vector3], firm: Array[Vector3], records: Array[Dictionary]) -> int:
	var text: String = str(RoomWords.room_texts(catalogue, room.id)["description"])
	var told: String = ""
	var told_count: int = 0
	for other: Dictionary in items:
		if other["origin"] != "seeded" and PropNames.kind_of(str(other["prop"])) == kind and str(other["origin"]) != "words":
			text += ". " + RoomWords.normalize(str(other.get("evidence", "")))
			if other.has("where"):
				told += " " + RoomWords.normalize(str(other["where"]))
			told_count = maxi(told_count, int(other.get("n", 0)))
	var counted: int = told_count
	var set_of: Dictionary = spec["arranged"] if spec["arranged"] is Dictionary else {}
	told_count = maxi(told_count, PropAmounts.arranged_count(items, kind, spec, set_of, room, catalogue, item))
	var plan: Dictionary = PropArrangement.read(text) if set_of.is_empty() \
		else PropArrangement.read(text, str(set_of["words"]), str(set_of["plural"]))
	plan["stated"] = maxi(counted, int(plan["count"]))
	if not told.strip_edges().is_empty():
		var placed_by: Dictionary = PropArrangement.place_of(told, true)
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
	var piled: bool = (spec.get("appearances", {}) as Dictionary).has("pier") and room.terrain in Vocab.terrain("water_and_under") \
			and PropArrangement.pier_words(told, "%s %s" % [RoomWords.room_texts(catalogue, room.id)["name"], text])
	if piled:
		if told_count == 0:
			told_count = PiecePlacer.pieces(PropAmounts.of(item), int(spec.get("max", 1)), PropAmounts.cells_of(room, catalogue),
				PropAmounts.seed_of(OverlayKeys.stable_key(catalogue, room.id), item))
		if told_count < 2:
			return -1
		plan["count"] = told_count
		plan["kind"] = "pier"
	elif not bool(plan["named"]) or room.terrain in Vocab.terrain("water_and_under") \
			or (room.sky == BakedRooms.OPEN and not room.terrain in ["CITY", "INDOORS"]):
		return -1
	var walled: Array[bool] = []
	var open: Array[bool] = []
	var wide: Array[bool] = []
	for side: int in range(4):
		var closure: Dictionary = BakedEdges.closure_on(catalogue, room.id, side)
		open.append((side < room.open_sides.size() and room.open_sides[side]) or bool(closure["opening"]))
		walled.append(side < room.open_sides.size() and room.boundary_styles[side] != "none"
			and RoomSides.walled(room, side, open[side], room.doors.has(Grid.SIDES[side]) or bool(closure["door"])))
		wide.append(side < room.wide_sides.size() and room.wide_sides[side])
	var rect: Vector2 = RectIndex.authored_rect(catalogue.layout, room.id).size
	var small: bool = minf(rect.x, rect.y) < PropArrangement.SMALL or room.scale.x < PropArrangement.SMALL
	var spots: Array[Dictionary] = PropArrangement.pier(told_count, open, text, catalogue.layout.dims_of(room.id)) if piled \
		else PropArrangement.spots(plan, room.normals, walled, open, wide, small, catalogue.layout.dims_of(room.id))
	if spots.is_empty():
		return 0
	var appearance: String = "pier" if piled else PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture)
	var radius: float = float(spec.get("footprint", 0.5))
	var stretch: Vector2 = catalogue.layout.dims_of(room.id)
	var standing: Array[Dictionary] = standing_at(room, spots, spec, radius, taken, stretch, false)
	var held_as: Dictionary = spec
	var wanted: int = 0 if piled else int(plan["stated"])
	if wanted > 1 and standing.size() < wanted:
		plan["round"] = WordLists.rx("prop_arrangement.ROUND_ROOM").search(text) != null
		var narrow: float = minf(radius, PropArrangement.ARRANGED_WIDEST * 0.5)
		var slender: Dictionary = spec.merged({"footprint": narrow}, true)
		var more: Array[Dictionary] = PropArrangement.fullest(PropArrangement.fuller(plan, room.normals, walled, open, wide, stretch), wanted,
			func(layout: Array) -> Array[Dictionary]: return standing_at(room, layout, slender, narrow, taken, stretch, true))
		if more.size() > standing.size():
			standing = more
			radius = narrow
			held_as = slender
	var stood: int = 0
	for slot: Dictionary in standing:
		var holder: Node3D = place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
		var column := own_pillar(holder, room, catalogue, text) if not piled else null
		if column != null:
			room.loose_hall_columns.append(holder.position)
		if not piled:
			reach_ceiling(holder, room, catalogue, overlay, column)
		if column == null:
			PropArrangement.slim(holder)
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
		taken.append_array(PropSlots.footprints(held_as, slot))
		firm.append_array(PropSlots.footprints(held_as, slot))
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

static func standing_at(room: MapRoomView, spots: Array, spec: Dictionary, radius: float, taken: Array[Vector3], stretch: Vector2,
		apart: bool) -> Array[Dictionary]:
	var held: Array[Vector3] = taken.duplicate()
	var area: ActiveArea = RoomArea.dressing_of(room)
	var ramps: Array[Rect2] = []
	if apart:
		for flight: BedStair.Flight in BedStair.flights(room.ground_facts.relief):
			var space: AABB = flight.space()
			ramps.append(Rect2(space.position.x, space.position.z, space.size.x, space.size.z))
	var found: Array[Dictionary] = []
	for spot: Dictionary in spots:
		var slot: Dictionary = spot.duplicate()
		var clear: Vector3 = CaveRoomField.clear_of_rock(room, slot["position"], radius)
		if clear == Vector3.INF or ((apart or clear != slot["position"]) and not PropSlots.unoccupied(clear, radius, held)):
			continue
		slot["position"] = clear
		if PropSlots.in_stairwell(room, clear, radius):
			continue
		if apart and (area.on_way(clear, radius) or KeptClear.in_wells(ramps, clear, radius) or found.any(func(other: Dictionary) -> bool:
				var theirs: Vector3 = other["position"]
				var from: Vector3 = theirs - clear
				return Vector2(from.x * stretch.x, from.z * stretch.y).length() < PropArrangement.APART)):
			continue
		held.append_array(PropSlots.footprints(spec, slot))
		found.append(slot)
	return found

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
	var dims: Vector2 = catalogue.layout.dims_of(room.id)
	var grow := Vector3(maxf(dims.x, 1.0), 1.0, maxf(dims.y, 1.0))
	if int(plan["count"]) > 1:
		most = mini(int(plan["count"]), PropArrangement.MOST)
		each = maxi(each, ceili(most / 2.0)) if most > each * 2 else each
	elif maxf(grow.x, grow.z) > 1.0:
		most = mini(roundi(most * maxf(grow.x, grow.z)), PropArrangement.MOST)
	var had: Array[int] = [group.get_child_count(), taken.size(), firm.size(), records.size()]
	var lay: Callable = func(per: int) -> int:
		while group.get_child_count() > had[0]:
			var dropped: Node = group.get_child(had[0])
			group.remove_child(dropped)
			dropped.free()
		taken.resize(had[1])
		firm.resize(had[2])
		records.resize(had[3])
		return _along_walls(group, room, catalogue, kind, spec, most, per, name, item, index, taken, firm, records)
	var stood: int = lay.call(each)
	var wanted: int = mini(int(plan["stated"]), most)
	if int(plan["stated"]) > 1 and stood < wanted:
		var best: int = stood
		var best_each: int = each
		for per: int in range(each + 1, each + PropArrangement.DENSEST):
			var now: int = lay.call(per)
			if now > best:
				best = now
				best_each = per
			if now >= wanted:
				break
		stood = lay.call(best_each)
	if stood > 0:
		group.set_meta("arranged_" + kind, plan)
	return stood if stood > 0 else -1

static func _along_walls(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, kind: String, spec: Dictionary, most: int, each: int,
		name: String, item: Dictionary, index: int, taken: Array[Vector3], firm: Array[Vector3], records: Array[Dictionary]) -> int:
	var dims: Vector2 = catalogue.layout.dims_of(room.id)
	var grow := Vector3(maxf(dims.x, 1.0), 1.0, maxf(dims.y, 1.0))
	var radius: float = float(spec.get("footprint", 0.5))
	var backs: Array[float] = PropSlots.room_backs(room, spec)
	var appearance: String = PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture)
	var by_side: Array[Array] = []
	var closures: Array[Dictionary] = []
	for side: int in range(4):
		var slots: Array[Dictionary] = []
		var closure: Dictionary = BakedEdges.closure_on(catalogue, room.id, side)
		var open: bool = (side < room.open_sides.size() and room.open_sides[side]) or bool(closure["opening"])
		closures.append(closure.merged({"opening": open}, true))
		if side < room.boundary_styles.size() and (room.boundary_styles[side] != "none" or room.bridge) \
				and RoomSides.walled(room, side, open, room.doors.has(Grid.SIDES[side]) or bool(closure["door"])):
			var normal: Vector3 = room.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var rough: bool = room.boundary_styles[side] != "stone" or not room.cave_sides[side].is_empty() or room.cave
			var wide: bool = side < room.wide_sides.size() and room.wide_sides[side]
			var longer: float = absf(tangent.dot(grow))
			var inset: float = PropSlots.ROUGH_INSET if rough else PropSlots.WALL_INSET
			var keep: float = CaveRoomField.WALL_KEEP
			if str(spec.get("place", "edge")) != "wall":
				inset = maxf(inset, radius + 0.3)
				keep = maxf(keep, radius + 0.3)
			for offset: float in PropArrangement.along_side(each if longer <= 1.0 else roundi(each * longer), open, wide):
				var clear := PropSlots.beside_pier(room, side, offset, radius)
				var slot: Dictionary = PropSlots.wall_slot(room, normal, clear, maxf(inset / absf(normal.dot(grow)), 0.0 if rough else backs[side]), {"side": side, "lane_ok": true}, keep)
				if not slot.is_empty() and not WholeHouse.before_glass_drawn(room, slot, radius):
					slots.append(slot)
		by_side.append(slots)
	var queue: Array[Dictionary] = PropSlots.in_turn(by_side, maxf(grow.x, grow.z) > 1.0)
	var stood: int = 0
	while stood < most and not queue.is_empty():
		var slot: Dictionary = queue.pop_front()
		var holder: Node3D = null
		if slot.has("refused"):
			holder = PropSlots.reseat(group, spec, appearance, slot, item, room, taken, records, catalogue)
		elif PropSlots.clear_of_opening(room, [], slot, radius) and not PropSlots.way_through(room, slot["side"]) and not PropSlots.in_stairwell(room, slot["position"], radius) \
				and unoccupied_by(PropSlots.footprints(spec, slot), taken):
			holder = PropSlots.tried(group, spec, appearance, slot, item, room)
			if holder != null and PropSlots.reaches_way(catalogue, room, holder):
				queue.append(slot.merged({"refused": true}))
				holder.free()
				continue
		if holder == null:
			continue
		if not holder.has_meta("hung"):
			seat(holder, room)
		mark(holder, kind, name, appearance, index, item, radius, "walls")
		taken.append_array(PropSlots.footprints(spec, slot))
		firm.append_array(PropSlots.footprints(spec, slot))
		records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"], "place": "arranged",
			"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
		HungSeat.keep(holder, records[-1], spec, slot, closures, taken)
		stood += 1
	return stood

static func unoccupied_by(wanted: Array[Vector3], taken: Array[Vector3]) -> bool:
	for circle: Vector3 in wanted:
		if not PropSlots.unoccupied(Vector3(circle.x, 0.0, circle.y), circle.z, taken):
			return false
	return true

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

static func fit_standing(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, item: Dictionary) -> bool:
	var column: DwarvenHall.Column
	if kind == "column" and not item.has("pieces") and DwarvenHall.fitted(room, catalogue):
		var words := RoomWords.normalize(str(item.get("evidence", "")))
		if catalogue.room_table.has(room.id):
			words = str(RoomWords.room_texts(catalogue, room.id)["description"]) + ". " + words
		column = own_pillar(holder, room, catalogue, words)
		if not item.has("at"):
			room.loose_hall_columns.append(holder.position)
	reach_ceiling(holder, room, catalogue, overlay, column)
	return column != null

static func own_pillar(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue, text: String) -> DwarvenHall.Column:
	if room == null:
		return null
	if DwarvenHall.fitted(room, catalogue):
		for child: Node in holder.get_children():
			holder.remove_child(child)
			child.free()
		var column := DwarvenHall.Column.new()
		column.name = "HallColumn"
		var finish := DwarvenHall.finish_of(text)
		column.mesh = DwarvenHall.column(RoomCeiling.standard_edge(), finish)
		column.finish = finish
		var stretch := catalogue.layout.dims_of(room.id)
		var width := minf(DwarvenHall.SHAFT_WIDTH, PropArrangement.ARRANGED_WIDEST * maxf(1.0, minf(stretch.x, stretch.y)))
		var factor := width / DwarvenHall.SHAFT_WIDTH
		column.scale = Vector3(factor, 1, factor)
		holder.add_child(column)
		holder.set_meta("extent", extent_of(holder))
		holder.set_meta("bed", "")
		seat(holder, room)
		return column
	var parts: Array[Mesh] = pillar_parts_of(room, catalogue)
	if not parts.is_empty():
		holder.set_meta("pillar_parts", parts)
		stand_parts(holder, room, parts, parts[0].get_aabb().end.y + parts[1].get_aabb().end.y + parts[2].get_aabb().end.y)
		return null
	if room.wall_kit.is_empty() or WallKits.base(room.wall_kit) != room.masonry or not WallKits.has_piece(room.wall_kit, "pillar"):
		return null
	var mesh: Mesh = CaveKit.mesh("pillar", room.masonry, room.wall_kit, OverlayKeys.stable_key(catalogue, room.id))
	if mesh == null:
		return null
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.free()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Palette.loose(room.kit_material(mesh))
	node.scale = Vector3(0.85, 1.0, 0.85)
	node.position = Vector3(-mesh.get_aabb().get_center().x * 0.85, -mesh.get_aabb().position.y, -mesh.get_aabb().get_center().z * 0.85)
	holder.add_child(node)
	holder.set_meta("extent", extent_of(holder))
	holder.set_meta("bed", BED_STONE)
	return null

static func pillar_parts_of(room: MapRoomView, catalogue: MapCatalogue) -> Array[Mesh]:
	if not room.wall_kit.is_empty():
		var of_kit: Array[Mesh] = CaveKit.pillar_parts(room.wall_kit, OverlayKeys.stable_key(catalogue, room.id) if catalogue != null else "")
		if not of_kit.is_empty():
			return of_kit
	if room.built_facts.has_overlay and not room.built_facts.wall_look.is_empty():
		return CaveKit.look_pillar_parts(room.built_facts.wall_look)
	return []

static func stand_parts(holder: Node3D, room: MapRoomView, parts: Array[Mesh], height: float) -> void:
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.free()
	var middle: Vector3 = parts[0].get_aabb().get_center()
	for piece: Array in CaveKit.pillar_stack(parts, height):
		var node := MeshInstance3D.new()
		node.mesh = piece[0]
		node.material_override = Palette.loose(room.kit_material(node.mesh))
		node.scale = Vector3(0.85, float(piece[2]), 0.85)
		node.position = Vector3(-middle.x * 0.85, float(piece[1]), -middle.z * 0.85)
		holder.add_child(node)
	holder.set_meta("extent", extent_of(holder))
	holder.set_meta("bed", BED_STONE)

static func reach_ceiling(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, column: DwarvenHall.Column) -> void:
	if room == null or catalogue == null or overlay == null or room.sky == BakedRooms.OPEN or room.aloft:
		return
	var extent: AABB = holder.get_meta("extent", AABB())
	if extent.size.y <= 0.0:
		return
	var top := RoomCeiling.height_over(room, catalogue, overlay, holder.position, column != null) - holder.position.y
	if column != null:
		top /= RoomCeiling.scale_of_view(room, catalogue)
	if top < 1.5:
		return
	if holder.has_meta("pillar_parts") or column != null:
		var tall: float = (top + CEILING_INTO) / holder.scale.y
		if room.sky == BakedRooms.ROOFED and BakedRooms.flag(catalogue, room.id, "encloses"):
			tall = minf(tall, extent.end.y)
		if column != null:
			column.mesh = DwarvenHall.column(tall, column.finish)
			holder.set_meta("extent", extent_of(holder))
			return
		var parts: Array[Mesh] = []
		parts.assign(holder.get_meta("pillar_parts"))
		stand_parts(holder, room, parts, tall)
		return
	top = lowest_ceiling(holder, extent, room, catalogue, overlay) - holder.position.y
	var ratio: float = (top + CEILING_INTO) / (extent.end.y * holder.scale.y)
	if room.sky != BakedRooms.OPEN and BakedRooms.flag(catalogue, room.id, "encloses"):
		ratio = minf(ratio, 1.0)
	holder.scale = Vector3(holder.scale.x, holder.scale.y * ratio, holder.scale.z)

const CEILING_INTO: float = 0.15
const FOOTPRINT_STEPS := Vector2i(4, 2)
const DRAWN_FROM: float = 1.5
const DRAWN_TO: float = 30.0

static func footprint_points(holder: Node3D, extent: AABB) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for i: int in range(FOOTPRINT_STEPS.x + 1):
		for j: int in range(FOOTPRINT_STEPS.y + 1):
			var local := Vector3(lerpf(extent.position.x, extent.end.x, float(i) / FOOTPRINT_STEPS.x), 0.0,
				lerpf(extent.position.z, extent.end.z, float(j) / FOOTPRINT_STEPS.y))
			var at: Vector3 = holder.transform * local
			points.append(Vector3(at.x, holder.position.y, at.z))
	return points

static func lowest_ceiling(holder: Node3D, extent: AABB, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> float:
	var field: CaveRoomField = CaveRoomField.of(room)
	if field != null and field.rock.is_valid():
		var drawn: float = lowest_drawn(field, footprint_points(holder, extent))
		if drawn < INF:
			return drawn - CEILING_INTO
		return RoomCeiling.height_over(room, catalogue, overlay, holder.position)
	var lowest: float = INF
	for point: Vector3 in footprint_points(holder, extent):
		lowest = minf(lowest, RoomCeiling.height_over(room, catalogue, overlay, point))
	return lowest

static func lowest_drawn(field: CaveRoomField, points: Array[Vector3]) -> float:
	var lowest: float = INF
	var back: Transform3D = field.to_rock.affine_inverse()
	for point: Vector3 in points:
		if field.depth_at(point.x, point.z) < 0.0:
			continue
		var met: Variant = field.rock.call(field.to_rock * (point + Vector3.UP * DRAWN_FROM), field.to_rock * (point + Vector3.UP * DRAWN_TO))
		if met != null:
			lowest = minf(lowest, (back * (met as Vector3)).y)
	return lowest

const MOUNTED_OFF: float = 0.25

static func extent_kept(holder: Node3D) -> AABB:
	return holder.get_meta("extent", AABB())

static func on_ceiling(holder: Node3D) -> bool:
	return str(holder.get_meta(ANCHOR_META, "")) == "ceiling"

static func mounted(holder: Node3D) -> bool:
	var extent: AABB = extent_kept(holder)
	return extent.size.y > 0.0 and (extent.position.y >= MOUNTED_OFF or holder.has_meta("seated"))

static func floor_piece_in_air(room: MapRoomView, holder: Node3D, slot: Dictionary, radius: float) -> bool:
	return room.bridge and room.deck_front.is_empty() and not mounted(holder) \
		and not PropSlots.on_deck(room, PropSlots.span_slot(room), slot, radius)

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

static func walled_slot(room: MapRoomView, slot: Dictionary, by_hand: bool = false) -> bool:
	var side: int = int(slot.get("side", -1)) if by_hand or room == null or int(slot.get("side", -1)) >= 0 or not slot.has("position") 		else PropSlots.side_towards(room, Vector3(signf((slot["position"] as Vector3).x), 0, 0) if absf((slot["position"] as Vector3).x) >= absf((slot["position"] as Vector3).z) else Vector3(0, 0, signf((slot["position"] as Vector3).z)))
	return room == null or side < 0 or side >= room.open_sides.size() or RoomSides.walled(room, side, room.open_sides[side], room.doors.has(Grid.SIDES[side]))

static func ceiling_named(catalogue: MapCatalogue, room: MapRoomView, items: Array[Dictionary], spec: Dictionary, item: Dictionary,
		memo: Dictionary) -> bool:
	var asked: String = "ceiling|" + str(item.get("prop", ""))
	if not memo.has(asked):
		memo[asked] = names_ceiling(catalogue, room, items, spec, item)
	return bool(memo[asked])

static func names_ceiling(catalogue: MapCatalogue, room: MapRoomView, items: Array[Dictionary], spec: Dictionary, item: Dictionary) -> bool:
	if not bool(spec.get("holds", false)) or str(spec.get("hold_words", "")).is_empty():
		return false
	var told: String = str(RoomWords.room_texts(catalogue, room.id)["description"])
	for other: Dictionary in items:
		if str(other.get("prop", "")) == str(item.get("prop", "")):
			told += ". " + str(other.get("evidence", "")) + ". " + str(other.get("where", ""))
	var named: RegEx = WordLists.compiled("\\b(?:" + str(spec["hold_words"]) + ")\\b")
	var roofed: RegEx = WordLists.rx("map_props.CEILING_WORDS")
	for sentence: String in RoomWords.normalize(told).split(".", false):
		if named.search(sentence) != null and roofed.search(sentence) != null:
			return true
	return false

const HELD_ENDS: float = RoomObjectView.COBWEB_HEIGHT * RoomObjectView.COBWEB_ASPECT / 2.0
const HELD_DEEP: float = RoomObjectView.COBWEB_HEIGHT * 0.253

static func lift_over_way(room: MapRoomView, spec: Dictionary, slot: Dictionary, named: int) -> void:
	if room == null or slot.has("hang_clear"):
		return
	var yaw: float = float(slot.get("yaw", 0.0))
	var spans: bool = bool(spec.get("spans", false))
	var top: float = float(slot.get("hang_top", 0.0))
	var half: float = RoomObjectView.cobweb_height(top, 0.0) * RoomObjectView.COBWEB_ASPECT / 2.0 if spans else ObjectVariety.COCOON_HALF
	if not PropSlots.across_way(room, slot["position"], Vector3(sin(yaw), 0.0, cos(yaw)), half,
			Vector2(0.0, HELD_DEEP) if spans else Vector2(-ObjectVariety.COCOON_DEEP, ObjectVariety.COCOON_DEEP), named):
		return
	var clear: float = PropSlots.HEAD_HEIGHT
	var height: float = RoomObjectView.COBWEB_HEIGHT if top <= 0.0 else minf(RoomObjectView.COBWEB_HEIGHT, top - clear)
	if height >= PropSlots.HUNG_LEAST:
		var at: Vector3 = slot["position"]
		if spans and int(slot.get("side", -1)) < 0 and absf(at.x) >= 0.01 and absf(at.z) >= 0.01:
			var out_by: float = (half - height * RoomObjectView.COBWEB_ASPECT / 2.0) / sqrt(2.0)
			slot["position"] = at + Vector3(signf(at.x), 0.0, signf(at.z)) * out_by
		slot["hang_top"] = clear + height
		slot["hang_clear"] = clear

static func held_at(room: MapRoomView, slot: Dictionary) -> bool:
	if room == null or not slot.has("position"):
		return true
	if room.open_sides.is_empty() or room.has_meta(CaveRoomField.SHELL):
		return false
	if int(slot.get("side", -1)) >= 0:
		return walled_slot(room, slot)
	var at: Vector3 = slot["position"]
	return walled_slot(room, {"position": Vector3(signf(at.x), 0.0, 0.0)}) and walled_slot(room, {"position": Vector3(0.0, 0.0, signf(at.z))})

static func under_eaves(room: MapRoomView, holder: Node3D, size: float) -> float:
	if room == null or not room.lidded or not holder.has_meta("extent"):
		return size
	var top: float = (holder.get_meta("extent") as AABB).end.y
	var room_for: float = MapRoof.eave_height() - MapRoof.CLEARANCE - holder.position.y
	if top <= 0.0 or room_for <= 0.0 or top * size <= room_for:
		return size
	return room_for / top

static func waterfront_item(room: MapRoomView, items: Array[Dictionary]) -> Dictionary:
	if room.deck_front.is_empty():
		return {}
	for item: Dictionary in items:
		if item["origin"] != "seeded" and MapOverlay.is_span(PropNames.kind_of(str(item["prop"]))):
			return {}
	var look: String = PropLooks.deck_look(room.deck_front)
	if look == "pier" and room.culture == MapRoof.ELVEN_CULTURE:
		look = "elven_pier"
	return {"prop": "bridge:" + look, "id": "reading:bridge#waterfront", "origin": "reading",
		"evidence": str(room.deck_front.get("evidence", "")), "authored": false}

const SEAT_SINK := Vector2(0.3, 0.9)
const BED_STONE: String = "stone"
const BED_PLANT: String = "plant"
const STONE_SHAPES: Array[String] = ["rubble", "stone_blocks"]
const SEAT_REACH: float = 1.6
const SEAT_EDGE: float = 0.9
const STONE_LEAN: float = 0.45
const STONE_BURY: float = 0.12
const SEAT_POINTS: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(1, -1),
	Vector2(-1, 1), Vector2(-1, -1)]

static func seat(holder: Node3D, room: MapRoomView) -> void:
	if room == null or not (room.ground_facts.has_relief() or room.has_meta(Placement.LAND)):
		return
	var extent: AABB = holder.get_meta("extent", AABB())
	if extent.size.y <= 0.0 or int((holder.get_meta(Placement.META, {}) as Dictionary).get("footing", -1)) in [Placement.Footing.WALL, Placement.Footing.HANG]:
		return
	var parent: Node3D = holder.get_parent() as Node3D
	var ground: Callable = Placement.under_ground(room, parent if parent != null else room)
	var size: float = holder.scale.x
	var centre: Vector3 = extent.get_center()
	var reach_x: float = clampf(extent.size.x * 0.5 * SEAT_EDGE, 0.05, SEAT_REACH / maxf(size, 0.01))
	var reach_z: float = clampf(extent.size.z * 0.5 * SEAT_EDGE, 0.05, SEAT_REACH / maxf(size, 0.01))
	var here: float = float(ground.call(holder.position))
	var lift: float = holder.position.y - here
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
		var at: Vector3 = holder.position + holder.basis * Vector3(centre.x + offset.x * reach_x, 0.0, centre.z + offset.y * reach_z)
		lowest = minf(lowest, float(ground.call(Vector3(at.x, 0.0, at.z))))
	var most: float = extent.size.y * size * sink_share(bed)
	Placement.place(holder, Placement.spot(ground, Vector2.INF, lift - clampf(here - lowest, 0.0, most)), Placement.Footing.SLOPE)

static func sink_share(bed: String) -> float:
	return SEAT_SINK.y if bed == BED_PLANT else SEAT_SINK.x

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
	Placement.place(holder, Placement.spot(ground, Vector2.INF, lift - clampf(over + bury, 0.0, SEAT_SINK.y * height)), Placement.Footing.SLOPE)

static func deck_level(catalogue: MapCatalogue, id: String) -> float:
	var water: float = catalogue.layout.deck_water(id) if catalogue != null and catalogue.layout != null and catalogue.layout.ground != null else NAN
	return 0.0 if is_nan(water) else maxf(0.0, water + LandCodecs.DECK_OVER_WATER - catalogue.layout.ground.room_floor(id))

const FRONTAGE_SINK: float = 0.05

static func place(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, room: MapRoomView) -> Node3D:
	FrameBudget.begin(&"props.nodes", room.id if room != null else "")
	var holder := Node3D.new()
	holder.name = str(spec.get("place", "prop"))
	holder.position = slot["position"]
	holder.set_meta("clears", bool(spec.get("clears", false)))
	var afloat: bool = str(spec.get("place", "")) == "water"
	var waterfront: bool = room != null and str(spec.get("place", "")) == "span" and not room.deck_front.is_empty()
	if waterfront:
		var deck: Placement.Spot = Placement.spot(Callable())
		deck.level = holder.position.y + float(slot.get("deck_level", 0.0))
		Placement.place(holder, deck, Placement.Footing.HANG)
	elif bool(slot.get("on_top", false)) or bool(slot.get("floating", false)):
		var on_top: Placement.Spot = Placement.spot(Callable())
		on_top.level = holder.position.y
		Placement.place(holder, on_top, Placement.Footing.HANG)
	elif bool(slot.get("exact", false)) and bool(slot.get("hung", false)):
		var hung_at: Placement.Spot = Placement.spot(Callable())
		hung_at.level = holder.position.y
		Placement.place(holder, hung_at, Placement.Footing.HANG)
	elif slot.has("measured"):
		var seated: Placement.Spot = Placement.spot(Callable())
		seated.level = holder.position.y
		Placement.place(holder, seated, Placement.Footing.HANG)
	elif slot.has("fresco"):
		var on_wall: Placement.Spot = Placement.spot(Callable())
		on_wall.level = holder.position.y
		Placement.place(holder, on_wall, Placement.Footing.WALL)
	elif not afloat:
		Placement.place(holder, Placement.spot(Placement.under_ground(room, group) if room != null else Callable(), Vector2.INF, holder.position.y),
			Placement.Footing.SLOPE)
	holder.rotation.y = float(slot["yaw"])
	group.add_child(holder)
	dress(holder, spec, appearance, slot, room, true)
	FrameBudget.end(&"props.nodes")
	return holder

static func swapped_piece(entry: Dictionary, swaps: Dictionary) -> Dictionary:
	var piece: Dictionary = entry.duplicate()
	piece.merge(swaps, true)
	piece.erase("add")
	if swaps.get("of") is Dictionary:
		piece.erase("of")
		piece.merge(TypedRead.dict_of(TypedRead.dict_of(swaps["of"]).get(str(entry.get("piece", "")), {})), true)
	return piece

static func dress(holder: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, room: MapRoomView, watch: bool) -> void:
	var item_state: String = str(slot.get("item_state", ""))
	var paths := PackedStringArray()
	var parent: Node3D = holder
	var afloat: bool = str(spec.get("place", "")) == "water"
	if afloat:
		parent = AfloatBob.new()
		parent.name = "Afloat"
		holder.add_child(parent)
	var swaps: Dictionary = spec.get("appearances", {}).get(appearance, {})
	var pieces: Array = spec.get("pieces", [])
	pieces = [] if bool(spec.get("shell_grows", false)) and not swaps.has("procedural") and room != null and CaveRoomField.of(room) != null else pieces
	if swaps.get("pieces") is Array:
		pieces = swaps["pieces"]
		swaps = {}
	if swaps.get("add") is Array:
		pieces = pieces + (swaps["add"] as Array)
	if spec.get("thicket") is Dictionary and room != null and NatureKit.available():
		BandGrowth.build_prop_thicket(room, parent, float((spec["thicket"] as Dictionary).get("length", 6.0)),
			"%s:thicket:%s" % [room.id, str(slot["position"])])
		pieces = []
	var index: int = -1
	var stone: bool = not pieces.is_empty()
	var plant: bool = not pieces.is_empty()
	var laid: Array[String] = []
	var tint: String = "none"
	for entry: Variant in pieces:
		index += 1
		var piece: Dictionary = swapped_piece(entry as Dictionary, swaps)
		if piece.get("any") is Array and not (piece["any"] as Array).is_empty() and (not swaps.has("piece") or swaps.has("any")):
			piece["piece"] = PropLooks.any_piece(piece["any"], "%s|%s|%d" % [room.id if room != null else "", str(slot.get("position", "")), index],
				room.banned_styles if room != null else [], str(slot.get("item_culture", "")), item_state)
		if swaps.has("piece"):
			piece.erase("procedural")
		elif swaps.has("procedural"):
			piece.erase("piece")
		if bool(piece.get("fire", false)) and piece.has("procedural") and PropLooks.unlit(item_state):
			continue
		if bool(piece.get("runs", false)) and (room == null or not room.water_runs or PropLooks.unlit(item_state)):
			continue
		var offset := Vector3(float(piece.get("dx", 0.0)), float(piece.get("dy", 0.0)), float(piece.get("dz", 0.0)))
		if PropLooks.bare(item_state):
			if piece.has("hang"):
				PropSlots.add_bare_holder(parent, offset + Vector3(0.0, PropSlots.hang_top(float(piece["hang"])), 0.0), float(slot.get("off_wall", 0.0)))
				holder.set_meta("hung", true)
			continue
		var node: Node3D = null
		var board: MeshInstance3D = null
		var turn: float = 0.0
		var smial: Node3D = SmialModel.prop_piece(piece) if piece.has("smial") else null
		if smial != null:
			node = smial
		elif piece.has("mound"):
			node = MoundModel.stand(str(piece["mound"]))
		elif piece.has("town") and TownKit.mesh(str(piece["town"])) != null:
			node = town_piece(piece, room)
			turn = TownKit.facing(str(piece["town"]))
		elif piece.has("procedural") and str(piece["procedural"]) == "bridge" and BridgeModel.stands(appearance, slot):
			node = BridgeModel.stand(appearance, holder, int(slot.get("turn", 0)), slot.get(BridgeModel.FIT_SLOT, {}) as Dictionary)
		elif piece.has("procedural"):
			var view := RoomObjectView.new()
			view.openings.assign(slot.get("openings", []))
			view.turn = int(slot.get("turn", 0))
			view.hang_top = float(slot.get("hang_top", 0.0))
			view.hang_clear = float(slot.get("hang_clear", 0.0))
			hand_model(view, str(piece["procedural"]), str(piece.get("model", "")))
			view.variety = PropPrefabs.variety_of(("%s|%s|%d" % [room.id if room != null else "", str(slot.get("position", "")), index]).hash())
			PropPrefabs.build(view, str(piece["procedural"]), appearance)
			if str(piece["procedural"]) == "trade_sign" and appearance in SignKit.PAINTED:
				board = HouseKitParts.hang_sign(view, appearance)
			view.scale = Vector3.ONE * float(piece.get("scale", 1.0))
			node = view
		else:
			node = kit_piece(piece, room, item_state)
			if node == null and piece.has("built"):
				var stand_in := RoomObjectView.new()
				PropPrefabs.build(stand_in, str(piece["built"]), appearance)
				node = stand_in
			if node == null:
				continue
		var tower := room != null and node is MeshInstance3D and TypedRead.flag(piece, "tower_passages")
		if tower:
			offset.y -= TowerPassages.FOUNDATION
		node.rotation.y = float(piece.get("yaw", 0.0)) + turn
		node.rotation.z = float(piece.get("roll", 0.0))
		node.position = offset + Vector3(0.0, node.position.y + (FloorClear.lift(node, offset.y + node.position.y) if FloorClear.applies(spec) else 0.0), 0.0)
		if node.has_meta("hung"):
			node.position.z += float(node.get_meta("hung")) - float(slot.get("off_wall", 0.0))
			PropSlots.add_mount(parent, str(piece.get("mount", "")), Vector3(node.position.x, float(node.get_meta("hung_top")) + offset.y, node.position.z))
			holder.set_meta("hung", true)
		if bool(piece.get("centred", false)) and node is MeshInstance3D:
			var middle: Vector3 = Basis(Vector3.UP, node.rotation.y) * ((node as MeshInstance3D).mesh.get_aabb().get_center() * node.scale)
			node.position.x = offset.x - middle.x
			node.position.z = offset.z - middle.z
		if tower:
			TowerPassages.fit(room, holder, node as MeshInstance3D)
		laid.append(laid_name(piece, node, smial != null))
		if tint == "none" and piece.get("tint") is String:
			tint = str(piece["tint"])
		stone = stone and (piece.has("procedural") and str(piece["procedural"]) in STONE_SHAPES
			or not piece.has("procedural") and not piece.has("town")
			and (NatureKit.is_rock(str(piece.get("piece", ""))) or NatureKit.is_rock(str((entry as Dictionary).get("piece", "")))))
		plant = plant and not piece.has("procedural") and not piece.has("town") \
			and (NatureKit.is_plant(str(piece.get("piece", ""))) or NatureKit.is_plant(str((entry as Dictionary).get("piece", ""))))
		parent.add_child(node)
		var drawn: MeshInstance3D = board if board != null else node as MeshInstance3D
		if room != null and drawn != null and bool(slot.get("exact", false)) and pieces.size() == 1:
			var side := int(slot.get("side", -1))
			if side >= 0 and TypedRead.flag(NatureKit.entry_of(laid[0]), "wall_fade"):
				room.fade_with_side(side, drawn)
		if watch and room != null and room.queue_prop.is_valid() and drawn != null:
			var missing: PackedStringArray = KitLoad.paths_of(drawn.mesh)
			if not missing.is_empty():
				drawn.set_meta(ModelMeshes.LOCAL_RENEWAL, true)
				paths.append_array(missing)
	var extent: AABB = extent_of(holder, true)
	holder.set_meta("extent", extent)
	if bool(spec.get("seated", false)):
		holder.set_meta("seated", true)
	holder.set_meta("bed", BED_STONE if stone else BED_PLANT if plant else "")
	holder.set_meta("pieces", laid)
	holder.set_meta("tint", tint)
	PropLights.attach(holder, laid, extent, room, item_state)
	HungOnRock.note(holder, slot)
	RockHeld.hold(holder, room)
	if not paths.is_empty():
		var children: Array[int] = []
		for child: Node in holder.get_children():
			children.append(child.get_instance_id())
		var redraw: Callable = redress.bind(holder.get_instance_id(), children, spec, appearance, slot, extent.size.y)
		KitLoad.when_in(paths, room.queue_prop.bind(redraw))

static func hand_model(view: RoomObjectView, kind: String, named: String = "") -> void:
	var piece: String = named if not named.is_empty() else RoomObjectView.KIND_MODELS.get(kind, "")
	if not piece.is_empty():
		view.model = NatureMeshes.installed(piece)

static func redress(room: MapRoomView, id: int, children: Array[int], spec: Dictionary, appearance: String,
		slot: Dictionary, height: float) -> bool:
	var holder := instance_from_id(id) as Node3D
	if holder == null or not room.is_ancestor_of(holder) or holder.is_queued_for_deletion():
		return false
	for key: int in children:
		var child := instance_from_id(key) as Node
		if child == null or child.get_parent() != holder:
			return false
	for key: int in children:
		var child := instance_from_id(key) as Node
		holder.remove_child(child)
		child.queue_free()
	dress(holder, spec, appearance, slot, room, false)
	if slot.has("fresco"):
		PropWallArt.lay_fresco(holder, float(slot["fresco"]))
	elif slot.has("wall_art"):
		PropWallArt.hang(holder, slot["wall_art"])
	if holder.has_meta("exact"):
		var extent: AABB = extent_of(holder)
		if extent.size.y > 0.0:
			fit_exact(holder, extent)
			holder.scale *= height / extent.size.y
			if holder.has_meta(STRUNG):
				string_up(holder, slot, holder.scale.y * extent.size.y)
	var known: WeakRef = room.get_meta(CATALOGUE_META) if room.has_meta(CATALOGUE_META) else weakref(null)
	HungOnRock.hang(holder, room, known.get_ref() as MapCatalogue)
	RockHeld.hold(holder, room)
	var landmark: Array = room.get_meta(DialRanks.LANDMARK, [])
	if not landmark.is_empty() and (landmark[0] as WeakRef).get_ref() == holder:
		landmark[3] = holder.find_children("*", "MeshInstance3D", true, false)
		PropDetail.keep(holder)
	if room.sky == BakedRooms.UNDERGROUND:
		RenderLayers.set_rock(holder, true)
	if room.has_meta(IceCoat.META):
		IceCoat.coat_under(holder, IceCoat.material(float(room.get_meta(IceCoat.META))))
	MaterialLibrary.keep_under(holder)
	return true

static func laid_name(piece: Dictionary, node: Node3D, smial: bool) -> String:
	if smial:
		return "smial"
	if piece.has("mound"):
		return "procedural:mound"
	if node is MeshInstance3D and piece.has("town") and TownKit.mesh(str(piece["town"])) != null:
		return "town:%s" % piece["town"]
	if node is MeshInstance3D and not piece.has("procedural") and piece.has("piece"):
		return str(piece["piece"])
	return "procedural:%s" % piece.get("procedural", piece.get("built", ""))

static func extent_of(holder: Node3D, apply_detail: bool = false) -> AABB:
	var extent := AABB()
	var meshes: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
	var measured: bool = false
	var sizes := PackedFloat64Array()
	if apply_detail:
		sizes.resize(meshes.size())
	for i: int in meshes.size():
		var drawn := meshes[i] as MeshInstance3D
		if PropLights.source_effect(drawn):
			continue
		var local: AABB = NatureMeshes.relative_transform(drawn, holder) * drawn.get_aabb()
		extent = extent.merge(local) if measured else local
		measured = true
		if apply_detail:
			sizes[i] = local.size[local.size.max_axis_index()]
	if apply_detail:
		PropDetail.apply_measured(holder, extent, meshes, sizes)
	return extent

static func kit_piece(piece: Dictionary, room: MapRoomView, item_state: String = "") -> MeshInstance3D:
	var name: String = str(piece.get("piece", ""))
	var mesh: Mesh = NatureMeshes.mesh(name)
	if mesh == null:
		return null
	var scale: float = 1.0
	var drawn: float = NatureKit.drawn_height(name)
	if drawn > 0.0:
		scale = NatureKit.scale_for(name, drawn)
	elif piece.has("height"):
		scale = NatureKit.scale_for(name, float((piece.get("height_of", {}) as Dictionary).get(name, piece["height"])))
	elif piece.has("width"):
		var reach: float = NatureMeshes.drawn_radius_of(name)
		scale = (float(piece["width"]) * 0.5) / reach if reach > 0.0 else 1.0
	var widest: float = float((piece.get("widest_of", {}) as Dictionary).get(name, piece.get("widest", 0.0)))
	if drawn <= 0.0 and widest > 0.0 and NatureMeshes.drawn_radius_of(name) > 0.0:
		scale = minf(scale, (widest * 0.5) / NatureMeshes.drawn_radius_of(name))
	var hung: bool = piece.has("hang") and PropSlots.model_hangs(name)
	if hung and piece.has("drop"):
		scale = NatureKit.scale_for(name, float(piece["drop"]))
		if widest > 0.0 and NatureMeshes.drawn_radius_of(name) > 0.0:
			scale = minf(scale, (widest * 0.5) / NatureMeshes.drawn_radius_of(name))
	if piece.has("tallest") and NatureKit.height_of(name) > 0.0 and not hung:
		scale = minf(scale, float(piece["tallest"]) / NatureKit.height_of(name))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = Vector3(scale * float(piece.get("stretch", 1.0)), scale, scale)
	node.position.y = -NatureKit.base_of(name) * scale
	if hung:
		var hung_box: AABB = mesh.get_aabb()
		var top: float = PropSlots.hang_top(float(piece["hang"]))
		node.position.y = top - hung_box.end.y * scale
		node.set_meta("hung", maxf(hung_box.size.x, hung_box.size.z) * scale * 0.5 + PropSlots.HANG_GAP)
		node.set_meta("hung_top", top)
	var model := NatureKit.entry_of(name)
	if room != null:
		var dyed: bool = piece.get("tint") is String and PlantColours.takes_dye(mesh.surface_get_material(0) as StandardMaterial3D)
		var dye: Color = Color(str(piece["tint"])) if dyed else Color.WHITE
		var tint: Color = room.kit_tint * dye
		var saturation: float = room.kit_saturation
		if piece.get("ground") is String:
			var accent: Dictionary = PropLooks.look()
			var vary: float = float(piece.get("vary", 0.0)) * PropLooks.ACCENT_VARIATION
			tint = tint.lerp(Color(str(piece["ground"])), clampf(float(accent["ground"]) + vary, 0.0, 1.0))
			saturation *= clampf(float(accent["saturation"]) - vary, 0.0, 1.0)
		var of_walls: bool = bool(piece.get("of_walls", false)) and room.in_rock() and WallKits.packs().has(room.masonry) \
			and CaveKit.mesh("wall", room.masonry, room.wall_kit) != null
		var keep_emission: bool = TypedRead.flag(model, "keep_emission")
		var land_skin: ShaderMaterial = LandRock.skin_of(LandRock.under(room)) if TypedRead.flag(model, "land_rock") else null
		for surface: int in range(mesh.get_surface_count()):
			var source := mesh.surface_get_material(surface) as StandardMaterial3D
			if keep_emission and source != null and source.emission_enabled:
				continue
			if land_skin != null:
				node.set_surface_override_material(surface, land_skin)
				continue
			if of_walls:
				node.set_surface_override_material(surface, room.wall_rock_material(mesh, surface, room.masonry))
				continue
			if piece.has("crown"):
				node.set_surface_override_material(surface, TreeStand.crown_material(room.kit_surface_material(mesh, surface), str(piece["crown"]), mesh, surface))
				continue
			node.set_surface_override_material(surface, room.kit_surface_material(mesh, surface) if tint == room.kit_tint and saturation == room.kit_saturation
				else Palette.shade(source, PlantColours.lean(source, tint, RegionTint.of(room.region)), saturation))
		if not of_walls and SightCone.Props.free_standing(mesh.get_aabb().size * node.scale):
			for surface: int in range(mesh.get_surface_count()):
				var worn := node.get_surface_override_material(surface) as ShaderMaterial
				if worn != null:
					node.set_surface_override_material(surface, Palette.loose(worn))
	if model.has("jewel_sockets") and not ModelMeshes.is_stand_in(mesh):
		const JewelFruit = preload("res://src/runtime/rooms/jewel_fruit.gd")
		JewelFruit.hang(node, name, TypedRead.arr(model, "jewel_sockets"))
	var burns: Variant = FIRE_PIECES.get(name, model.get("fire"))
	if burns is Dictionary and not PropLooks.unlit(item_state):
		var box: AABB = mesh.get_aabb()
		var spec: Dictionary = burns
		var fire: FireView
		if spec.has("point"):
			var point: Array = spec["point"]
			var size: Array = spec["size"]
			fire = FireView.make(str(spec["kind"]), float(size[0]), float(size[1]))
			fire.position = Vector3(float(point[0]), float(point[1]), float(point[2]))
			fire.set_meta(PropLights.SOURCE_POINT, true)
		else:
			fire = FireView.make(str(spec["kind"]), box.size.x * float(spec["width"]), box.size.x * float(spec["height"]))
			fire.position = box.position + box.size * Vector3(float(spec.get("x", 0.5)), float(spec["at"]), float(spec.get("z", 0.5)))
		node.add_child(fire)
	return node

static func town_piece(piece: Dictionary, room: MapRoomView) -> MeshInstance3D:
	var name: String = str(piece["town"])
	var mesh: Mesh = TownKit.mesh(name)
	if mesh == null:
		return null
	var scale: float = float(piece.get("height", 0.6)) / TownKit.height_of(name)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	if not TownKit.own_material(name):
		node.material_override = RoomTown.town_material(room) if room != null else TownKit.source_material()
	node.scale = Vector3.ONE * scale
	node.position.y = -mesh.get_aabb().position.y * scale
	return node

const FIRE_PIECES: Dictionary = {
	"brazier": {"kind": "brazier", "width": 0.5, "height": 0.8, "at": 0.75},
	"campfire": {"kind": "campfire", "width": 0.42, "height": 0.7, "at": 0.35},
}

const GEM_WALL_KINDS: Array[String] = ["palisade", "town_wall"]

const GEM_WALL_STEP: Dictionary = {"north": Vector2i(0, 1), "south": Vector2i(0, -1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}

static func walled_across(catalogue: MapCatalogue, id: String, kind: String, side: String) -> bool:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if not kind in GEM_WALL_KINDS or not GEM_WALL_STEP.has(side) or layout == null or layout.ground == null or layout.ground.land.surface == null:
		return false
	var cell: Vector3i = layout.cell_of(id)
	var step: Vector2i = GEM_WALL_STEP[side]
	for row: Dictionary in layout.ground.land.surface.sockets:
		if row.get("piece") is String and "sides" in (row.get("replaces", []) as Array):
			for at: Variant in row.get("cells", []):
				if int((at as Array)[0]) == cell.x + step.x and int((at as Array)[1]) == cell.y + step.y:
					return true
	return false

static func edge_shared(catalogue: MapCatalogue, overlay: MapOverlay, id: String, kind: String, spec: Dictionary, toward: String) -> bool:
	var side: int = BakedRooms.SIDES.find(toward)
	if not spec.has("edge") or side < 0:
		return false
	var facing: String = BakedRooms.SIDES[(side + 2) % 4]
	for other: Variant in catalogue.layout.beside(id, side):
		if str(other) != id and int(str(other)) < int(id) and overlay.room_props(catalogue, str(other)).any(
				func(name: Variant) -> bool: return PropNames.kind_of(str(name)) == kind and PropNames.side_of(str(name)) == facing):
			return true
	var styles: Array = BakedRooms.items(catalogue, id, "edge_styles")
	return side < styles.size() and str(spec["edge"]) in (styles[side] as Array)
