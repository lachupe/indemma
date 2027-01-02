class_name PropLaying
extends RefCounted

enum Phase { GATHER, STAND, EXACT, ORDER, ITEMS, LAST_FURNITURE, HANG, FINISH, DONE }

const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const HouseFurniture = preload("res://src/runtime/houses/house_furniture.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var room: MapRoomView
var catalogue: MapCatalogue
var overlay: MapOverlay
var records: Array[Dictionary] = []
var phase: Phase = Phase.GATHER
var had_columns: bool = false
var fates: Dictionary = {}
var items: Array[Dictionary] = []
var exact: Array[Dictionary] = []
var key: String = ""
var stand: TreeStand
var moved: Dictionary = {}
var furnishing: String = ""
var stable: bool = false
var firm: Array[Vector3] = []
var taken: Array[Vector3] = []
var sides: Array[Dictionary] = []
var group: Node3D
var unplaced: Array[String] = []
var shared: Array[String] = []
var stood: Array = []
var hosts: Dictionary = {}
var webbed: Array[Vector3] = []
var murals: Array[Dictionary] = []
var grouped: Dictionary[String, int] = {}
var set_out: StandingSet
var spaced_memo: Dictionary = {}
var spaced_ahead: SpacedProps
var floating_grid: FloatingGrid
var dry_places: PropLand.DryPlaces
var ground: Color = Color.WHITE
var order: Array[int] = []
var after_the_furniture: Array[int] = []
var hung: Dictionary = {}
var covered: Array[Dictionary] = []
var cleared_for_art: Array[String] = []
var carrying: Dictionary = {}
var carried_names: Array[String] = []
var hay_piles: int = 0
var reached: int = 0

func _init(view: MapRoomView, map: MapCatalogue, layers: MapOverlay) -> void:
	room = view
	catalogue = map
	overlay = layers

static func advance(view: MapRoomView, map: MapCatalogue, layers: MapOverlay, until: int) -> bool:
	var laying: PropLaying = view.laying
	if laying == null:
		laying = PropLaying.new(view, map, layers)
		view.laying = laying
	if laying.run(until):
		return true
	view.laying = null
	return false

func run(until: int) -> bool:
	while phase != Phase.DONE:
		_step(until)
		if phase != Phase.DONE and Time.get_ticks_usec() >= until:
			return true
	return false

func _step(until: int) -> void:
	match phase:
		Phase.GATHER:
			_gather()
			phase = Phase.STAND
		Phase.STAND:
			_stand()
		Phase.EXACT:
			if reached < exact.size():
				_lay_exact(exact[reached])
				reached += 1
			else:
				_next_phase(Phase.ORDER)
		Phase.ORDER:
			_order()
			_next_phase(Phase.ITEMS)
		Phase.ITEMS:
			if reached >= order.size():
				_next_phase(Phase.LAST_FURNITURE)
			elif not furnishing.is_empty() and not after_the_furniture.is_empty() and order[reached] == after_the_furniture[0] \
					and not WholeHouse.is_small(catalogue, room.id):
				_furnish()
			elif _lay_item(order[reached], until):
				reached += 1
		Phase.LAST_FURNITURE:
			_furnish_whole()
			_finish_columns()
			_next_phase(Phase.HANG)
		Phase.HANG:
			if reached < group.get_child_count():
				if HungOnRock.hang(group.get_child(reached) as Node3D, room, catalogue, until):
					reached += 1
			else:
				_next_phase(Phase.FINISH)
		Phase.FINISH:
			_finish()
			phase = Phase.DONE

func _next_phase(to: Phase) -> void:
	phase = to
	reached = 0

func _neighbours_spaced(kind: String, spec: Dictionary, until: int) -> bool:
	if float(spec.get("spacing", 0.0)) <= 0.0:
		return true
	if spaced_ahead == null or spaced_ahead.kind != kind:
		spaced_ahead = SpacedProps.new(room.id, catalogue, overlay, kind, spaced_memo)
	return spaced_ahead.run(until)

func _gather() -> void:
	FrameBudget.begin(&"props.items", room.id)
	room.set_meta(MapProps.CATALOGUE_META, weakref(catalogue))
	had_columns = not room.loose_hall_columns.is_empty()
	room.loose_hall_columns.clear()
	room.set_meta(PropFates.META, fates)
	room.remove_meta(DialRanks.THINNED)
	room.banned_styles = PropLooks.banned_styles(catalogue.layout.space_of(room.id))
	var said: Dictionary = RoomWords.room_texts(catalogue, room.id)
	room.water_runs = WordLists.rx("fountain.RUNS").search("%s. %s" % [said["description"], ". ".join(PackedStringArray(said["contents"]))]) != null
	items = overlay.room_items(catalogue, room.id)
	var loose: Array[Dictionary] = []
	for item: Dictionary in items:
		(exact if PropAnchor.exact(item) else loose).append(item)
	items = loose
	var front: Dictionary = MapProps.waterfront_item(room, items)
	if not front.is_empty():
		items.append(front)
	key = OverlayKeys.stable_key(catalogue, room.id)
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
	stand = TreeStand.new(room, catalogue, overlay)
	room.set_meta(PropFates.MOVED, moved)
	items = PropFates.lose(items, fates, "its words name no tree", NamedTrees.names_none.bind(stand.read))
	if not RoomTrees.trunk_taken(room).is_empty():
		items = PropFates.lose(items, fates, "the tree the room is up in is drawn whole", RoomTrees.is_the_tree.bind(stand.read))
	items = PropAmounts.expand(NamedTrees.told(items, stand.read, stand.wooded), key, PropAmounts.cells_of(room, catalogue))
	room.set_meta(PropFates.ASKED, PropFates.asked_of(exact, items, art_dropped))
	items = ZoneDressing.kept(catalogue, room.id, items, fates)
	if MallornFrames.laid(room.id):
		items = PropFates.lose(items, fates, "the parts of the city draw this room", func(_item: Dictionary) -> bool: return true)
	if catalogue.layout.model_floor(room.id):
		items = PropFates.lose(items, fates, "the room's floor is a model: only hand props stand on it", func(item: Dictionary) -> bool: return item["origin"] != "hand")
	items = MallornFlet.undrawn(items, fates, key)
	if TerrainPlacing.words_rock_is_a_top(catalogue, room.id):
		items = PropFates.lose(items, fates, "the top of a single boulder or rock carries no stone", func(item: Dictionary) -> bool: return item["origin"] != "hand" and MapProps.rock_item(item))
	items = DeckShape.one_deck(PropFates.lose(items, fates, "a settlement's ring prop, or the room's gem draws it (GemSchema.replaces_props)",
		func(item: Dictionary) -> bool: return item["origin"] != "hand" and ((str(item["prop"]).get_slice("@", 0) == "palisade" and catalogue.layout.ground.faces_ring(room.id, Grid.SIDES.find(str(item["prop"]).get_slice("@", 1)))) or GemSchema.replaces_props(catalogue.layout, room.id))), fates)
	FrameBudget.end(&"props.items")

func _stand() -> void:
	furnishing = HouseFurniture.purpose(room, catalogue)
	stable = furnishing == "stable"
	if items.is_empty() and exact.is_empty() and furnishing not in ["dining", "stable"]:
		if had_columns:
			RoomCeiling.refresh_columns(room, catalogue, overlay)
		phase = Phase.DONE
		return
	taken = PropSlots.placement_taken(room, firm)
	taken.append_array(WholeHouse.held_for(catalogue, room.id, items))
	for side: int in range(4):
		sides.append(BakedEdges.closure_on(catalogue, room.id, side))
	stand.sides = sides
	PropSlots.hold_faces(room, catalogue, sides)
	group = Node3D.new()
	group.name = "PropsLaying"
	group.visible = false
	room.add_child(group)
	phase = Phase.EXACT

func _lay_exact(item: Dictionary) -> void:
	var laid: Node3D = MapProps.lay_exact(group, room, catalogue, overlay, item, fates, taken, webbed, unplaced, moved)
	if laid == null:
		return
	if not hosts.has(str(item["prop"])):
		hosts[str(item["prop"])] = laid
	var laid_kind: String = PropNames.kind_of(str(item["prop"]))
	if laid_kind == PropWallArt.MURAL:
		PropWallArt.record_hand_mural(murals, room, laid, item)
	var footprint: Array[Vector3] = PropSlots.footprints(PropNames.kind_row(laid_kind), {"position": laid.position, "yaw": laid.rotation.y})
	taken.append_array(footprint)
	firm.append_array(footprint)
	if laid.has_meta(MapProps.STRUNG):
		webbed.append_array(footprint)
	records.append({"name": item["prop"], "kind": laid_kind, "position": laid.position, "yaw": laid.rotation.y,
		"place": item["anchor"], "index": -1, "item": item["id"], "origin": item["origin"], "pinned": true, "exact": true})
	stood.append(PropAmounts.stood(laid, item))

func _order() -> void:
	dry_places = PropLand.DryPlaces.new(room, catalogue)
	for item: Dictionary in items:
		if item["origin"] == "seeded":
			ground = PropLooks.accent_ground(overlay.resolve(catalogue, room.id), room)
			break
	order = MapProps.placement_order(items)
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
	MapProps.each_hold_first(items, order)
	after_the_furniture = spares + furthers
	order.append_array(furthers)
	for index: int in order.duplicate():
		if MapProps.buried_accent(room, sides, items[index], ground):
			order.erase(index)
			order.append(index)
	var before_art := taken.size()
	covered = PropWallArt.place_wall_art(group, room, sides, items, taken, records, murals, unplaced, catalogue, overlay)
	if taken.size() > before_art and DwarvenHall.fitted(room, catalogue):
		firm.append_array(taken.slice(before_art))
	carrying = MapProps.carried(items)

func _furnish() -> void:
	var before: int = taken.size()
	HouseFurniture.build(room, group, furnishing, taken, catalogue, overlay)
	firm.append_array(taken.slice(before))
	furnishing = ""
	var furniture := room.get_node_or_null("HouseFurniture") as Node3D
	if furniture != null:
		furniture.visible = false

func _furnish_whole() -> void:
	WholeHouse.gather(catalogue, room.id, group, records)
	if WholeHouse.is_small(catalogue, room.id):
		taken = WholeHouse.held_for(catalogue, room.id, items, true)
	_furnish()
	WholeHouse.settle(catalogue, room, group, records, room.get_children().filter(func(node: Node) -> bool: return node is HouseFurniture.Layout))
	WholeHouse.raise_pipe(catalogue, room.id, group, items)

func _finish_columns() -> void:
	if had_columns or not room.loose_hall_columns.is_empty():
		RoomCeiling.refresh_columns(room, catalogue, overlay)
	DialRanks.mark_landmark(room, DialRanks.landmark_of(DistanceDial.numbers(catalogue), stood) if DialRanks.on_dial(room, catalogue) else null)

func _lay_item(index: int, until: int) -> bool:
	var item: Dictionary = items[index]
	var name: String = item["prop"]
	var seeded: bool = item["origin"] == "seeded"
	var kind: String = name if seeded else PropNames.kind_of(name)
	if stable and kind == "hay" and HouseFurniture.excess_hay(item, hay_piles):
		fates[str(item["id"])] = "the stable already has enough loose hay"
		return true
	if kind == "crops" and item["origin"] != "hand" and not bool(item.get("by_hand", false)) and not WholeHouse.plan_of(catalogue, room.id).is_empty():
		fates[str(item["id"])] = "crops do not grow under a house roof"
		return true
	if kind == "stall" and stable and item["origin"] != "hand" and not bool(item.get("by_hand", false)):
		fates[str(item["id"])] = "animal stalls are built from the stable wall bays"
		return true
	if not seeded and PropNames.side_owned(name):
		fates[str(item["id"])] = "a side's own arch or portcullis, not a prop"
		return true
	if (carrying["carried"] as Dictionary).has(index):
		carried_names.append(name)
		fates[str(item["id"])] = "drawn as a part of what carries it"
		return true
	var size: float = float(item.get("scale", 1.0))
	var spec: Dictionary = PropLooks.piece_spec(name, float(item.get("height", 1.0)), ground) if seeded else PropNames.kind_row(kind)
	if spec.is_empty():
		fates[str(item["id"])] = "no kind spec for %s" % name
		return true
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
		on_host = MapProps.top_slot(hosts.get(str(item["on"])), spec["on_top"])
		if not on_host.is_empty():
			spec = MapProps.on_top_spec(spec)
	if PropAmounts.further(item):
		spec = spec.merged({PropAmounts.KEEPS_WAYS: true})
	spec = MallornFlet.placed_spec(spec, kind, key)
	var place_kind: String = str(spec.get("place", "edge"))
	var way: bool = place_kind == "span" or bool(spec.get("sided", false))
	var side: int = BakedRooms.SIDES.find(PropNames.side_of(name)) if way else -1
	var toward: String = "" if way or seeded else WholeHouse.toward(catalogue, room.id, kind, PropNames.side_of(name))
	var planned: Dictionary = {} if seeded or item.has("at") else WholeHouse.seat_of(catalogue, room.id, kind, items)
	if not seeded and PropAmounts.arranged(spec) and not item.has("at") and on_host.is_empty():
		if not grouped.has(kind):
			if set_out == null:
				set_out = MapProps.arrange(group, room, catalogue, overlay, items, kind, spec, name, item, index, taken, firm, records)
			if not set_out.run(until):
				return false
			var laid: StandingSet = set_out
			set_out = null
			grouped[kind] = laid.stood
			if laid.stood > 0:
				if group.get_child_count() > laid.first and not hosts.has(name):
					hosts[name] = group.get_child(laid.first)
				return true
		elif int(grouped[kind]) > 0:
			fates[str(item["id"])] = "part of the arranged set of %s" % kind
			return true
	if (side >= 0 and place_kind != "span" and PropSlots.built_across(room, catalogue, overlay, kind, side)) \
			or MapProps.edge_shared(catalogue, overlay, room.id, kind, spec, toward) or MapProps.walled_across(catalogue, room.id, kind, PropNames.side_of(name)):
		shared.append(name)
		fates[str(item["id"])] = "shared: built by the neighbouring room"
		return true
	var fixed: bool = (item.has("at") and place_kind != "span") or not planned.is_empty()
	var floats: bool = bool(spec.get("floats", false))
	var slot: Dictionary = on_host.duplicate()
	var measured: bool = bool(spec.get("holds", false)) and room.has_meta(CaveRoomField.SHELL) and not bool(item.get("by_hand", false))
	if not on_host.is_empty() or floats:
		pass
	elif measured:
		slot = MapProps.web_seat(room, spec, taken, webbed, not hung.has(name), side, toward)
		if slot.is_empty():
			PropAmounts.unplaced(item, name, unplaced, fates, CaveWebSeats.why_none(room, spec, side, toward))
			return true
	elif not planned.is_empty():
		slot = planned
	elif fixed and seeded and not bool(item.get("by_hand", false)):
		slot = PropSlots.tucked_slot(room, sides, item["at"], float(spec.get("footprint", 0.5)), taken)
		if not slot.is_empty() and PropWallArt.art_clears(covered, slot["position"]):
			cleared_for_art.append(name)
			fates[str(item["id"])] = "an accent covered by the wall art"
			return true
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
				floating_grid = FloatingGrid.new(room, catalogue)
			if (item.get("at", []) as Array).is_empty() and floating_grid.remembers() and not floating_grid.sample(spec, until):
				FrameBudget.end(&"props.slot")
				return false
			slot = PropSlots.floating_slot(floating_grid, sides, spec, taken, rng, toward, item.get("at", []))
		elif place_kind == "water":
			slot = PropSlots.water_slot(room, catalogue, spec, taken, rng)
		elif item.has("strewn"):
			if not PropAmounts.strewn_places(room, spec, item, key, spaced_memo, bool(spec.get("holds", false))).run(until):
				FrameBudget.end(&"props.slot")
				return false
			slot = PropAmounts.strewn_on_holds(room, sides, spec, taken, item, key, spaced_memo, [catalogue, overlay] if MapProps.ceiling_named(catalogue, room, items, spec, item, spaced_memo) else [])
		elif centred:
			slot = stand.searched(spec, firm, rng, toward)
		else:
			if not _neighbours_spaced(kind, spec, until):
				FrameBudget.end(&"props.slot")
				return false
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
			var cleared: Dictionary = PropSlots.find_slot(room, sides, spec, firm, rng, side, toward)
			if cleared.is_empty() and PropAmounts.strewn_if_full(room, spec, item):
				if not PropAmounts.strewn_places(room, spec, item, key, spaced_memo, bool(spec.get("holds", false)) or PropSlots.hangs(spec)).run(until):
					FrameBudget.end(&"props.slot")
					return false
				cleared = PropAmounts.strewn_room(room, sides, spec, firm, item, key, spaced_memo)
			if not cleared.is_empty() and (slot.is_empty() or PropSlots.on_named_side(cleared, toward)):
				slot = cleared
				PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot), FletOpenings.spared_by(catalogue, room.id, kind))
	var flank: Dictionary = stand.awaited(items, item) if on_host.is_empty() and not floats and place_kind in PropAmounts.STREWN_PLACES and not measured else {}
	if not flank.is_empty():
		slot = stand.between(slot, spec, toward, flank, taken, firm)
	if on_host.is_empty() and not measured:
		slot = PropLand.off_water(room, catalogue, sides, spec, taken, item, slot, PropPlan.slot_seed(key, item), dry_places)
	if kind == "fence" and not slot.is_empty() and not bool(item.get("by_hand", false)) and item["origin"] != "hand" \
			and StreetDressing.replaces_fence(catalogue, room.id, slot["position"]):
		FrameBudget.end(&"props.slot")
		fates[str(item["id"])] = "the street boundary already draws this fence"
		return true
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
		return true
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
		slot["deck_level"] = MapProps.deck_level(catalogue, room.id)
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
			MapProps.lift_over_way(room, spec, slot, side if side >= 0 else Grid.SIDES.find(PropNames.side_of(name)))
	var holder: Node3D = MapProps.place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
	if kind in PropLooks.BRIDGE_KINDS:
		LandRock.clothe(holder, LandRock.skin_of(LandRock.at(catalogue, room)))
	if slot.has("fresco"):
		PropWallArt.lay_fresco(holder, float(slot["fresco"]))
	if place_kind == "wall" and not fixed and MapProps.floor_piece_in_air(room, holder, slot, float(spec.get("footprint", 0.5))):
		group.remove_child(holder)
		holder.free()
		fates[str(item["id"])] = "it stands on the floor by a wall, and a bridge has air there"
		return true
	if place_kind == "wall" and MapProps.mounted(holder) and not MapProps.walled_slot(room, slot, fixed):
		group.remove_child(holder)
		holder.free()
		var again := RandomNumberGenerator.new()
		again.seed = PropPlan.slot_seed(key, item)
		slot = PropSlots.find_slot(room, sides, spec, taken, again, side, toward, true)
		if slot.is_empty():
			var alone: Dictionary = MapProps.standing(PropNames.kind_row(kind), spec)
			if alone.is_empty():
				fates.erase(str(item["id"]))
				PropAmounts.unplaced(item, name, unplaced, fates, "mounted on a wall and the room has none")
				return true
			spec = alone
			place_kind = str(spec.get("place", "edge"))
			again.seed = PropPlan.slot_seed(key, item)
			slot = PropSlots.find_slot(room, sides, spec, taken, again, side, toward)
			if slot.is_empty():
				fates.erase(str(item["id"]))
				PropAmounts.unplaced(item, name, unplaced, fates, "mounted on a wall and the room has none; no place standing")
				return true
		if item.has("facing"):
			slot["yaw"] = Compass.yaw_of(float(item["facing"]))
		holder = MapProps.place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
		holder.set_meta("standing", place_kind != "wall")
	var from_roof: bool = bool(spec.get("from_roof", false)) and not fixed and on_host.is_empty()
	if from_roof:
		var extent: AABB = MapProps.extent_of(holder)
		MapProps.fit_exact(holder, extent)
		var ceiling: float = RoomCeiling.height_over(room, catalogue, overlay, holder.position)
		if extent.size.y > 0.0:
			size = minf(size, ceiling * 0.8 / extent.size.y)
		var anchor := Placement.spot(Callable())
		anchor.level = ceiling - extent.size.y * size
		Placement.place(holder, anchor, Placement.Footing.HANG)
		holder.set_meta("hung", true)
		holder.set_meta(MapProps.ANCHOR_META, "ceiling")
		holder.set_meta("standing", false)
		slot["position"] = holder.position
	elif place_kind != "span" and not bool(slot.get("portal", false)):
		size = MapProps.under_eaves(room, holder, size)
	holder.scale = Vector3.ONE * (1.0 if bool(spec.get("holds", false)) else size)
	if not fixed:
		holder = PropSlots.kept_clear(group, spec, appearance, slot, item, room, taken, holder, catalogue, records)
		if holder == null:
			fates.erase(str(item["id"]))
			PropAmounts.unplaced(item, name, unplaced, fates, "no free wall clear of a way")
			return true
	var fitted_column := false
	if not from_roof and ((spec.get("arranged") is bool and bool(spec["arranged"])) or bool(spec.get("to_ceiling", false))):
		fitted_column = MapProps.fit_standing(holder, room, catalogue, overlay, kind, item)
	if tree:
		stand.stood(holder, spec, slot)
		if RoomTrees.is_climbed(item, stand.read) and RoomTrees.under_a_deck(room, catalogue):
			holder.set_meta(RoomTrees.CLIMBED, true)
	if not fitted_column and not place_kind in ["span", "water"] and not bool(slot.get("portal", false)) and not holder.has_meta("hung") and on_host.is_empty():
		MapProps.seat(holder, room)
		MapProps.raise_flue(holder, room, catalogue, overlay, TypedRead.dict(TypedRead.dict(spec, "appearances"), appearance))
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
	return true

func _finish() -> void:
	group.set_meta(&"records", records)
	group.set_meta(&"unplaced", unplaced)
	group.set_meta(&"shared", shared)
	group.set_meta(&"carried", carried_names)
	group.set_meta(&"cleared_for_art", cleared_for_art)
	FletOpenings.fell(catalogue, room)
	group.name = "Props"
	group.visible = true
	var furniture := room.get_node_or_null("HouseFurniture") as Node3D
	if furniture != null:
		furniture.visible = true
