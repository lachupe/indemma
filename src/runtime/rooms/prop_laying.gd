class_name PropLaying
extends RefCounted
const LapSpy_prop_laying = preload("res://tools/lap_spy.gd")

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
	LapSpy_prop_laying.lap("prop_laying:52")
	room = view
	LapSpy_prop_laying.lap("prop_laying:53")
	catalogue = map
	LapSpy_prop_laying.lap("prop_laying:54")
	overlay = layers

static func advance(view: MapRoomView, map: MapCatalogue, layers: MapOverlay, until: int) -> bool:
	LapSpy_prop_laying.lap("prop_laying:57")
	var laying: PropLaying = view.laying
	LapSpy_prop_laying.lap("prop_laying:58")
	if laying == null:
		LapSpy_prop_laying.lap("prop_laying:59")
		laying = PropLaying.new(view, map, layers)
		LapSpy_prop_laying.lap("prop_laying:60")
		view.laying = laying
	LapSpy_prop_laying.lap("prop_laying:61")
	if laying.run(until):
		LapSpy_prop_laying.lap("prop_laying:62")
		return true
	LapSpy_prop_laying.lap("prop_laying:63")
	view.laying = null
	LapSpy_prop_laying.lap("prop_laying:64")
	return false

func run(until: int) -> bool:
	LapSpy_prop_laying.lap("prop_laying:67")
	while phase != Phase.DONE:
		LapSpy_prop_laying.lap("prop_laying:68")
		_step(until)
		LapSpy_prop_laying.lap("prop_laying:69")
		if phase != Phase.DONE and Time.get_ticks_usec() >= until:
			LapSpy_prop_laying.lap("prop_laying:70")
			return true
	LapSpy_prop_laying.lap("prop_laying:71")
	return false

func _step(until: int) -> void:
	LapSpy_prop_laying.lap("prop_laying:74")
	match phase:
		Phase.GATHER:
			LapSpy_prop_laying.lap("prop_laying:76")
			_gather()
			LapSpy_prop_laying.lap("prop_laying:77")
			phase = Phase.STAND
		Phase.STAND:
			LapSpy_prop_laying.lap("prop_laying:79")
			_stand()
		Phase.EXACT:
			LapSpy_prop_laying.lap("prop_laying:81")
			if reached < exact.size():
				LapSpy_prop_laying.lap("prop_laying:82")
				_lay_exact(exact[reached])
				LapSpy_prop_laying.lap("prop_laying:83")
				reached += 1
			else:
				LapSpy_prop_laying.lap("prop_laying:85")
				_next_phase(Phase.ORDER)
		Phase.ORDER:
			LapSpy_prop_laying.lap("prop_laying:87")
			_order()
			LapSpy_prop_laying.lap("prop_laying:88")
			_next_phase(Phase.ITEMS)
		Phase.ITEMS:
			LapSpy_prop_laying.lap("prop_laying:90")
			if reached >= order.size():
				LapSpy_prop_laying.lap("prop_laying:91")
				_next_phase(Phase.LAST_FURNITURE)
			elif not furnishing.is_empty() and not after_the_furniture.is_empty() and order[reached] == after_the_furniture[0]:
				LapSpy_prop_laying.lap("prop_laying:93")
				_furnish()
			elif _lay_item(order[reached], until):
				LapSpy_prop_laying.lap("prop_laying:95")
				reached += 1
		Phase.LAST_FURNITURE:
			LapSpy_prop_laying.lap("prop_laying:97")
			_furnish()
			LapSpy_prop_laying.lap("prop_laying:98")
			_finish_columns()
			LapSpy_prop_laying.lap("prop_laying:99")
			_next_phase(Phase.HANG)
		Phase.HANG:
			LapSpy_prop_laying.lap("prop_laying:101")
			if reached < group.get_child_count():
				LapSpy_prop_laying.lap("prop_laying:102")
				HungOnRock.hang(group.get_child(reached) as Node3D, room, catalogue)
				LapSpy_prop_laying.lap("prop_laying:103")
				reached += 1
			else:
				LapSpy_prop_laying.lap("prop_laying:105")
				_next_phase(Phase.FINISH)
		Phase.FINISH:
			LapSpy_prop_laying.lap("prop_laying:107")
			_finish()
			LapSpy_prop_laying.lap("prop_laying:108")
			phase = Phase.DONE

func _next_phase(to: Phase) -> void:
	LapSpy_prop_laying.lap("prop_laying:111")
	phase = to
	LapSpy_prop_laying.lap("prop_laying:112")
	reached = 0

func _neighbours_spaced(kind: String, spec: Dictionary, until: int) -> bool:
	LapSpy_prop_laying.lap("prop_laying:115")
	if float(spec.get("spacing", 0.0)) <= 0.0:
		LapSpy_prop_laying.lap("prop_laying:116")
		return true
	LapSpy_prop_laying.lap("prop_laying:117")
	if spaced_ahead == null or spaced_ahead.kind != kind:
		LapSpy_prop_laying.lap("prop_laying:118")
		spaced_ahead = SpacedProps.new(room.id, catalogue, overlay, kind, spaced_memo)
	LapSpy_prop_laying.lap("prop_laying:119")
	return spaced_ahead.run(until)

func _gather() -> void:
	LapSpy_prop_laying.lap("prop_laying:122")
	FrameBudget.begin(&"props.items", room.id)
	LapSpy_prop_laying.lap("prop_laying:123")
	room.set_meta(MapProps.CATALOGUE_META, weakref(catalogue))
	LapSpy_prop_laying.lap("prop_laying:124")
	had_columns = not room.loose_hall_columns.is_empty()
	LapSpy_prop_laying.lap("prop_laying:125")
	room.loose_hall_columns.clear()
	LapSpy_prop_laying.lap("prop_laying:126")
	room.set_meta(PropFates.META, fates)
	LapSpy_prop_laying.lap("prop_laying:127")
	room.remove_meta(DialRanks.THINNED)
	LapSpy_prop_laying.lap("prop_laying:128")
	room.banned_styles = PropLooks.banned_styles(catalogue.layout.space_of(room.id))
	LapSpy_prop_laying.lap("prop_laying:129")
	var said: Dictionary = RoomWords.room_texts(catalogue, room.id)
	LapSpy_prop_laying.lap("prop_laying:130")
	room.water_runs = WordLists.rx("fountain.RUNS").search("%s. %s" % [said["description"], ". ".join(PackedStringArray(said["contents"]))]) != null
	LapSpy_prop_laying.lap("prop_laying:131")
	items = overlay.room_items(catalogue, room.id)
	LapSpy_prop_laying.lap("prop_laying:132")
	var loose: Array[Dictionary] = []
	LapSpy_prop_laying.lap("prop_laying:133")
	for item: Dictionary in items:
		LapSpy_prop_laying.lap("prop_laying:134")
		(exact if PropAnchor.exact(item) else loose).append(item)
	LapSpy_prop_laying.lap("prop_laying:135")
	items = loose
	LapSpy_prop_laying.lap("prop_laying:136")
	var front: Dictionary = MapProps.waterfront_item(room, items)
	LapSpy_prop_laying.lap("prop_laying:137")
	if not front.is_empty():
		LapSpy_prop_laying.lap("prop_laying:138")
		items.append(front)
	LapSpy_prop_laying.lap("prop_laying:139")
	key = OverlayKeys.stable_key(catalogue, room.id)
	LapSpy_prop_laying.lap("prop_laying:140")
	if not room.ground_facts.road_lines.is_empty():
		LapSpy_prop_laying.lap("prop_laying:141")
		StreetDressing.embankment(room, PropLooks.bridge_room(key))
	LapSpy_prop_laying.lap("prop_laying:142")
	var art: Dictionary = PropWallArt.mural_item(key, items)
	LapSpy_prop_laying.lap("prop_laying:143")
	if not art.is_empty():
		LapSpy_prop_laying.lap("prop_laying:144")
		items.append(art)
	LapSpy_prop_laying.lap("prop_laying:145")
	var listed: Array[Dictionary] = items.duplicate()
	LapSpy_prop_laying.lap("prop_laying:146")
	items = PropWallArt.settle_wall_art(room, catalogue, overlay, key, items)
	LapSpy_prop_laying.lap("prop_laying:147")
	var art_dropped: Array[Dictionary] = []
	LapSpy_prop_laying.lap("prop_laying:148")
	for gone: Dictionary in listed:
		LapSpy_prop_laying.lap("prop_laying:149")
		if not items.has(gone):
			LapSpy_prop_laying.lap("prop_laying:150")
			fates[str(gone["id"])] = "the room's wall art replaces it (settle_wall_art)"
			LapSpy_prop_laying.lap("prop_laying:151")
			art_dropped.append(gone)
	LapSpy_prop_laying.lap("prop_laying:152")
	stand = TreeStand.new(room, catalogue, overlay)
	LapSpy_prop_laying.lap("prop_laying:153")
	room.set_meta(PropFates.MOVED, moved)
	LapSpy_prop_laying.lap("prop_laying:154")
	items = PropFates.lose(items, fates, "its words name no tree", NamedTrees.names_none.bind(stand.read))
	LapSpy_prop_laying.lap("prop_laying:155")
	if not RoomTrees.trunk_taken(room).is_empty():
		LapSpy_prop_laying.lap("prop_laying:156")
		items = PropFates.lose(items, fates, "the tree the room is up in is drawn whole", RoomTrees.is_the_tree.bind(stand.read))
	LapSpy_prop_laying.lap("prop_laying:157")
	items = PropAmounts.expand(NamedTrees.told(items, stand.read, stand.wooded), key, PropAmounts.cells_of(room, catalogue))
	LapSpy_prop_laying.lap("prop_laying:158")
	room.set_meta(PropFates.ASKED, PropFates.asked_of(exact, items, art_dropped))
	LapSpy_prop_laying.lap("prop_laying:159")
	items = ZoneDressing.kept(catalogue, room.id, items, fates)
	LapSpy_prop_laying.lap("prop_laying:160")
	if MallornFrames.laid(room.id):
		LapSpy_prop_laying.lap("prop_laying:161")
		items = PropFates.lose(items, fates, "the parts of the city draw this room", func(_item: Dictionary) -> bool: return true)
	LapSpy_prop_laying.lap("prop_laying:162")
	items = MallornFlet.undrawn(items, fates, key)
	LapSpy_prop_laying.lap("prop_laying:163")
	if TerrainPlacing.words_rock_is_a_top(catalogue, room.id):
		LapSpy_prop_laying.lap("prop_laying:164")
		items = PropFates.lose(items, fates, "the top of a single boulder or rock carries no stone", func(item: Dictionary) -> bool: return item["origin"] != "hand" and MapProps.rock_item(item))
	LapSpy_prop_laying.lap("prop_laying:165")
	items = DeckShape.one_deck(PropFates.lose(items, fates, "a settlement's ring prop, or the room's gem draws it (GemSchema.replaces_props)",
		func(item: Dictionary) -> bool: return item["origin"] != "hand" and ((str(item["prop"]).get_slice("@", 0) == "palisade" and catalogue.layout.ground.faces_ring(room.id, Grid.SIDES.find(str(item["prop"]).get_slice("@", 1)))) or GemSchema.replaces_props(catalogue.layout, room.id))), fates)
	LapSpy_prop_laying.lap("prop_laying:167")
	FrameBudget.end(&"props.items")

func _stand() -> void:
	LapSpy_prop_laying.lap("prop_laying:170")
	furnishing = HouseFurniture.purpose(room, catalogue)
	LapSpy_prop_laying.lap("prop_laying:171")
	stable = furnishing == "stable"
	LapSpy_prop_laying.lap("prop_laying:172")
	if items.is_empty() and exact.is_empty() and furnishing not in ["dining", "stable"]:
		LapSpy_prop_laying.lap("prop_laying:173")
		if had_columns:
			LapSpy_prop_laying.lap("prop_laying:174")
			RoomCeiling.refresh_columns(room, catalogue, overlay)
		LapSpy_prop_laying.lap("prop_laying:175")
		phase = Phase.DONE
		LapSpy_prop_laying.lap("prop_laying:176")
		return
	LapSpy_prop_laying.lap("prop_laying:177")
	taken = PropSlots.placement_taken(room, firm)
	LapSpy_prop_laying.lap("prop_laying:178")
	for side: int in range(4):
		LapSpy_prop_laying.lap("prop_laying:179")
		sides.append(BakedEdges.closure_on(catalogue, room.id, side))
	LapSpy_prop_laying.lap("prop_laying:180")
	stand.sides = sides
	LapSpy_prop_laying.lap("prop_laying:181")
	PropSlots.hold_faces(room, catalogue, sides)
	LapSpy_prop_laying.lap("prop_laying:182")
	group = Node3D.new()
	LapSpy_prop_laying.lap("prop_laying:183")
	group.name = "PropsLaying"
	LapSpy_prop_laying.lap("prop_laying:184")
	group.visible = false
	LapSpy_prop_laying.lap("prop_laying:185")
	room.add_child(group)
	LapSpy_prop_laying.lap("prop_laying:186")
	phase = Phase.EXACT

func _lay_exact(item: Dictionary) -> void:
	LapSpy_prop_laying.lap("prop_laying:189")
	var laid: Node3D = MapProps.lay_exact(group, room, catalogue, overlay, item, fates, taken, webbed, unplaced, moved)
	LapSpy_prop_laying.lap("prop_laying:190")
	if laid == null:
		LapSpy_prop_laying.lap("prop_laying:191")
		return
	LapSpy_prop_laying.lap("prop_laying:192")
	if not hosts.has(str(item["prop"])):
		LapSpy_prop_laying.lap("prop_laying:193")
		hosts[str(item["prop"])] = laid
	LapSpy_prop_laying.lap("prop_laying:194")
	var laid_kind: String = PropNames.kind_of(str(item["prop"]))
	LapSpy_prop_laying.lap("prop_laying:195")
	if laid_kind == PropWallArt.MURAL:
		LapSpy_prop_laying.lap("prop_laying:196")
		PropWallArt.record_hand_mural(murals, room, laid, item)
	LapSpy_prop_laying.lap("prop_laying:197")
	var footprint: Array[Vector3] = PropSlots.footprints(PropNames.kind_row(laid_kind), {"position": laid.position, "yaw": laid.rotation.y})
	LapSpy_prop_laying.lap("prop_laying:198")
	taken.append_array(footprint)
	LapSpy_prop_laying.lap("prop_laying:199")
	firm.append_array(footprint)
	LapSpy_prop_laying.lap("prop_laying:200")
	if laid.has_meta(MapProps.STRUNG):
		LapSpy_prop_laying.lap("prop_laying:201")
		webbed.append_array(footprint)
	LapSpy_prop_laying.lap("prop_laying:202")
	records.append({"name": item["prop"], "kind": laid_kind, "position": laid.position, "yaw": laid.rotation.y,
		"place": item["anchor"], "index": -1, "item": item["id"], "origin": item["origin"], "pinned": true, "exact": true})
	LapSpy_prop_laying.lap("prop_laying:204")
	stood.append(PropAmounts.stood(laid, item))

func _order() -> void:
	LapSpy_prop_laying.lap("prop_laying:207")
	dry_places = PropLand.DryPlaces.new(room, catalogue)
	LapSpy_prop_laying.lap("prop_laying:208")
	for item: Dictionary in items:
		LapSpy_prop_laying.lap("prop_laying:209")
		if item["origin"] == "seeded":
			LapSpy_prop_laying.lap("prop_laying:210")
			ground = PropLooks.accent_ground(overlay.resolve(catalogue, room.id), room)
			LapSpy_prop_laying.lap("prop_laying:211")
			break
	LapSpy_prop_laying.lap("prop_laying:212")
	order = MapProps.placement_order(items)
	LapSpy_prop_laying.lap("prop_laying:213")
	var pinned: Array[int] = []
	LapSpy_prop_laying.lap("prop_laying:214")
	var leaders: Array[int] = []
	LapSpy_prop_laying.lap("prop_laying:215")
	var hosts_first: Array[int] = []
	LapSpy_prop_laying.lap("prop_laying:216")
	var guests: Array[int] = []
	LapSpy_prop_laying.lap("prop_laying:217")
	var flanks: Array[int] = []
	LapSpy_prop_laying.lap("prop_laying:218")
	var spares: Array[int] = []
	LapSpy_prop_laying.lap("prop_laying:219")
	var furthers: Array[int] = []
	LapSpy_prop_laying.lap("prop_laying:220")
	for index: int in order:
		LapSpy_prop_laying.lap("prop_laying:221")
		if PropAmounts.further(items[index]):
			LapSpy_prop_laying.lap("prop_laying:222")
			furthers.append(index)
		elif PropAmounts.spare(items[index]):
			LapSpy_prop_laying.lap("prop_laying:224")
			spares.append(index)
		elif items[index].has("at"):
			LapSpy_prop_laying.lap("prop_laying:226")
			pinned.append(index)
		elif items[index].has("flank"):
			LapSpy_prop_laying.lap("prop_laying:228")
			flanks.append(index)
		elif NamedTrees.leads(items[index], stand.read):
			LapSpy_prop_laying.lap("prop_laying:230")
			leaders.append(index)
		elif items[index].has("on"):
			LapSpy_prop_laying.lap("prop_laying:232")
			guests.append(index)
		else:
			LapSpy_prop_laying.lap("prop_laying:234")
			hosts_first.append(index)
	LapSpy_prop_laying.lap("prop_laying:235")
	order = pinned
	LapSpy_prop_laying.lap("prop_laying:236")
	for next: Array[int] in [leaders, hosts_first, guests, flanks, spares]:
		LapSpy_prop_laying.lap("prop_laying:237")
		order.append_array(next)
	LapSpy_prop_laying.lap("prop_laying:238")
	MapProps.each_hold_first(items, order)
	LapSpy_prop_laying.lap("prop_laying:239")
	after_the_furniture = spares + furthers
	LapSpy_prop_laying.lap("prop_laying:240")
	order.append_array(furthers)
	LapSpy_prop_laying.lap("prop_laying:241")
	var before_art := taken.size()
	LapSpy_prop_laying.lap("prop_laying:242")
	covered = PropWallArt.place_wall_art(group, room, sides, items, taken, records, murals, unplaced, catalogue, overlay)
	LapSpy_prop_laying.lap("prop_laying:243")
	if taken.size() > before_art and DwarvenHall.fitted(room, catalogue):
		LapSpy_prop_laying.lap("prop_laying:244")
		firm.append_array(taken.slice(before_art))
	LapSpy_prop_laying.lap("prop_laying:245")
	carrying = MapProps.carried(items)

func _furnish() -> void:
	LapSpy_prop_laying.lap("prop_laying:248")
	var before: int = taken.size()
	LapSpy_prop_laying.lap("prop_laying:249")
	HouseFurniture.build(room, group, furnishing, taken, catalogue, overlay)
	LapSpy_prop_laying.lap("prop_laying:250")
	firm.append_array(taken.slice(before))
	LapSpy_prop_laying.lap("prop_laying:251")
	furnishing = ""
	LapSpy_prop_laying.lap("prop_laying:252")
	var furniture := room.get_node_or_null("HouseFurniture") as Node3D
	LapSpy_prop_laying.lap("prop_laying:253")
	if furniture != null:
		LapSpy_prop_laying.lap("prop_laying:254")
		furniture.visible = false

func _finish_columns() -> void:
	LapSpy_prop_laying.lap("prop_laying:257")
	if had_columns or not room.loose_hall_columns.is_empty():
		LapSpy_prop_laying.lap("prop_laying:258")
		RoomCeiling.refresh_columns(room, catalogue, overlay)
	LapSpy_prop_laying.lap("prop_laying:259")
	DialRanks.mark_landmark(room, DialRanks.landmark_of(DistanceDial.numbers(catalogue), stood) if DialRanks.on_dial(room, catalogue) else null)

func _lay_item(index: int, until: int) -> bool:
	LapSpy_prop_laying.lap("prop_laying:262")
	var item: Dictionary = items[index]
	LapSpy_prop_laying.lap("prop_laying:263")
	var name: String = item["prop"]
	LapSpy_prop_laying.lap("prop_laying:264")
	var seeded: bool = item["origin"] == "seeded"
	LapSpy_prop_laying.lap("prop_laying:265")
	var kind: String = name if seeded else PropNames.kind_of(name)
	LapSpy_prop_laying.lap("prop_laying:266")
	if stable and kind == "hay" and HouseFurniture.excess_hay(item, hay_piles):
		LapSpy_prop_laying.lap("prop_laying:267")
		fates[str(item["id"])] = "the stable already has enough loose hay"
		LapSpy_prop_laying.lap("prop_laying:268")
		return true
	LapSpy_prop_laying.lap("prop_laying:269")
	if kind == "stall" and stable and item["origin"] != "hand" and not bool(item.get("by_hand", false)):
		LapSpy_prop_laying.lap("prop_laying:270")
		fates[str(item["id"])] = "animal stalls are built from the stable wall bays"
		LapSpy_prop_laying.lap("prop_laying:271")
		return true
	LapSpy_prop_laying.lap("prop_laying:272")
	if not seeded and PropNames.side_owned(name):
		LapSpy_prop_laying.lap("prop_laying:273")
		fates[str(item["id"])] = "a side's own arch or portcullis, not a prop"
		LapSpy_prop_laying.lap("prop_laying:274")
		return true
	LapSpy_prop_laying.lap("prop_laying:275")
	if (carrying["carried"] as Dictionary).has(index):
		LapSpy_prop_laying.lap("prop_laying:276")
		carried_names.append(name)
		LapSpy_prop_laying.lap("prop_laying:277")
		fates[str(item["id"])] = "drawn as a part of what carries it"
		LapSpy_prop_laying.lap("prop_laying:278")
		return true
	LapSpy_prop_laying.lap("prop_laying:279")
	var size: float = float(item.get("scale", 1.0))
	LapSpy_prop_laying.lap("prop_laying:280")
	var spec: Dictionary = PropLooks.piece_spec(name, float(item.get("height", 1.0)), ground) if seeded else PropNames.kind_row(kind)
	LapSpy_prop_laying.lap("prop_laying:281")
	if spec.is_empty():
		LapSpy_prop_laying.lap("prop_laying:282")
		fates[str(item["id"])] = "no kind spec for %s" % name
		LapSpy_prop_laying.lap("prop_laying:283")
		return true
	LapSpy_prop_laying.lap("prop_laying:284")
	if not seeded and spec.has("at_a_quay") and PropSlots.quay(catalogue, room.id):
		LapSpy_prop_laying.lap("prop_laying:285")
		spec = PropNames.kind_row(str(spec["at_a_quay"]))
	LapSpy_prop_laying.lap("prop_laying:286")
	if not seeded and PropLooks.bare(str(item.get("state", ""))):
		LapSpy_prop_laying.lap("prop_laying:287")
		spec = PropLooks.bare_spec()
	LapSpy_prop_laying.lap("prop_laying:288")
	if not seeded:
		LapSpy_prop_laying.lap("prop_laying:289")
		spec = PropSlots.under_roof(spec, room.sky, PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture))
		LapSpy_prop_laying.lap("prop_laying:290")
		spec = stand.spec_of(NatureKit.trial_spec(kind, spec, room.id), item)
	LapSpy_prop_laying.lap("prop_laying:291")
	if not is_equal_approx(size, 1.0):
		LapSpy_prop_laying.lap("prop_laying:292")
		spec = spec.duplicate()
		LapSpy_prop_laying.lap("prop_laying:293")
		spec["footprint"] = float(spec.get("footprint", 0.5)) * size
	LapSpy_prop_laying.lap("prop_laying:294")
	var carries: Array = (carrying["carriers"] as Dictionary).get(index, [])
	LapSpy_prop_laying.lap("prop_laying:295")
	if not carries.is_empty():
		LapSpy_prop_laying.lap("prop_laying:296")
		spec = spec.duplicate()
		LapSpy_prop_laying.lap("prop_laying:297")
		var with: Array = (spec.get("pieces", []) as Array).duplicate()
		LapSpy_prop_laying.lap("prop_laying:298")
		for carried_kind: Variant in carries:
			LapSpy_prop_laying.lap("prop_laying:299")
			with.append_array((PropNames.kind_row(kind)["carries"] as Dictionary)[carried_kind].get("pieces", []))
		LapSpy_prop_laying.lap("prop_laying:300")
		spec["pieces"] = with
	LapSpy_prop_laying.lap("prop_laying:301")
	var on_host: Dictionary = {}
	LapSpy_prop_laying.lap("prop_laying:302")
	if not seeded and item.has("on") and not item.has("at") and spec.get("on_top") is Dictionary:
		LapSpy_prop_laying.lap("prop_laying:303")
		on_host = MapProps.top_slot(hosts.get(str(item["on"])), spec["on_top"])
		LapSpy_prop_laying.lap("prop_laying:304")
		if not on_host.is_empty():
			LapSpy_prop_laying.lap("prop_laying:305")
			spec = MapProps.on_top_spec(spec)
	LapSpy_prop_laying.lap("prop_laying:306")
	if PropAmounts.further(item):
		LapSpy_prop_laying.lap("prop_laying:307")
		spec = spec.merged({PropAmounts.KEEPS_WAYS: true})
	LapSpy_prop_laying.lap("prop_laying:308")
	spec = MallornFlet.placed_spec(spec, kind, key)
	LapSpy_prop_laying.lap("prop_laying:309")
	var place_kind: String = str(spec.get("place", "edge"))
	LapSpy_prop_laying.lap("prop_laying:310")
	var way: bool = place_kind == "span" or bool(spec.get("sided", false))
	LapSpy_prop_laying.lap("prop_laying:311")
	var side: int = BakedRooms.SIDES.find(PropNames.side_of(name)) if way else -1
	LapSpy_prop_laying.lap("prop_laying:312")
	var toward: String = "" if way or seeded else PropNames.side_of(name)
	LapSpy_prop_laying.lap("prop_laying:313")
	if not seeded and PropAmounts.arranged(spec) and not item.has("at") and on_host.is_empty():
		LapSpy_prop_laying.lap("prop_laying:314")
		if not grouped.has(kind):
			LapSpy_prop_laying.lap("prop_laying:315")
			var before: int = group.get_child_count()
			LapSpy_prop_laying.lap("prop_laying:316")
			grouped[kind] = MapProps.arrange(group, room, catalogue, overlay, items, kind, spec, name, item, index, taken, firm, records)
			LapSpy_prop_laying.lap("prop_laying:317")
			if int(grouped[kind]) > 0:
				LapSpy_prop_laying.lap("prop_laying:318")
				if group.get_child_count() > before and not hosts.has(name):
					LapSpy_prop_laying.lap("prop_laying:319")
					hosts[name] = group.get_child(before)
				LapSpy_prop_laying.lap("prop_laying:320")
				return true
		elif int(grouped[kind]) > 0:
			LapSpy_prop_laying.lap("prop_laying:322")
			fates[str(item["id"])] = "part of the arranged set of %s" % kind
			LapSpy_prop_laying.lap("prop_laying:323")
			return true
	LapSpy_prop_laying.lap("prop_laying:324")
	if (side >= 0 and place_kind != "span" and PropSlots.built_across(room, catalogue, overlay, kind, side)) \
			or MapProps.edge_shared(catalogue, overlay, room.id, kind, spec, toward) or MapProps.walled_across(catalogue, room.id, kind, PropNames.side_of(name)):
		LapSpy_prop_laying.lap("prop_laying:326")
		shared.append(name)
		LapSpy_prop_laying.lap("prop_laying:327")
		fates[str(item["id"])] = "shared: built by the neighbouring room"
		LapSpy_prop_laying.lap("prop_laying:328")
		return true
	LapSpy_prop_laying.lap("prop_laying:329")
	var fixed: bool = item.has("at") and place_kind != "span"
	LapSpy_prop_laying.lap("prop_laying:330")
	var floats: bool = bool(spec.get("floats", false))
	LapSpy_prop_laying.lap("prop_laying:331")
	var slot: Dictionary = on_host.duplicate()
	LapSpy_prop_laying.lap("prop_laying:332")
	var measured: bool = bool(spec.get("holds", false)) and room.has_meta(CaveRoomField.SHELL) and not bool(item.get("by_hand", false))
	LapSpy_prop_laying.lap("prop_laying:333")
	if not on_host.is_empty() or floats:
		LapSpy_prop_laying.lap("prop_laying:334")
		pass
	elif measured:
		LapSpy_prop_laying.lap("prop_laying:336")
		slot = MapProps.web_seat(room, spec, taken, webbed, not hung.has(name), side, toward)
		LapSpy_prop_laying.lap("prop_laying:337")
		if slot.is_empty():
			LapSpy_prop_laying.lap("prop_laying:338")
			PropAmounts.unplaced(item, name, unplaced, fates, CaveWebSeats.why_none(room, spec, side, toward))
			LapSpy_prop_laying.lap("prop_laying:339")
			return true
	elif fixed and seeded and not bool(item.get("by_hand", false)):
		LapSpy_prop_laying.lap("prop_laying:341")
		slot = PropSlots.tucked_slot(room, sides, item["at"], float(spec.get("footprint", 0.5)), taken)
		LapSpy_prop_laying.lap("prop_laying:342")
		if not slot.is_empty() and PropWallArt.art_clears(covered, slot["position"]):
			LapSpy_prop_laying.lap("prop_laying:343")
			cleared_for_art.append(name)
			LapSpy_prop_laying.lap("prop_laying:344")
			fates[str(item["id"])] = "an accent covered by the wall art"
			LapSpy_prop_laying.lap("prop_laying:345")
			return true
	elif fixed:
		LapSpy_prop_laying.lap("prop_laying:347")
		slot = PropPlan.pinned(room.prop_plan, item)
	elif kind == PropWallArt.MURAL:
		LapSpy_prop_laying.lap("prop_laying:349")
		slot = PropWallArt.fresco_slot(room, sides, taken, toward)
	LapSpy_prop_laying.lap("prop_laying:350")
	FrameBudget.begin(&"props.slot", room.id)
	LapSpy_prop_laying.lap("prop_laying:351")
	var tree: bool = spec.has(NamedTrees.STATE)
	LapSpy_prop_laying.lap("prop_laying:352")
	var asked_at: Dictionary = spec
	LapSpy_prop_laying.lap("prop_laying:353")
	var centred: bool = tree and place_kind == NamedTrees.MIDDLE
	LapSpy_prop_laying.lap("prop_laying:354")
	if slot.is_empty() and item.has("flank") and spec.has(TreeStand.TRUNK):
		LapSpy_prop_laying.lap("prop_laying:355")
		slot = stand.beside(int(item["flank"]))
		LapSpy_prop_laying.lap("prop_laying:356")
		if not slot.is_empty():
			LapSpy_prop_laying.lap("prop_laying:357")
			spec = NamedTrees.standing_at(spec, TreeStand.PAIR)
			LapSpy_prop_laying.lap("prop_laying:358")
			PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
	LapSpy_prop_laying.lap("prop_laying:359")
	if slot.is_empty():
		LapSpy_prop_laying.lap("prop_laying:360")
		var rng := RandomNumberGenerator.new()
		LapSpy_prop_laying.lap("prop_laying:361")
		rng.seed = PropPlan.slot_seed(key, item)
		LapSpy_prop_laying.lap("prop_laying:362")
		if floats:
			LapSpy_prop_laying.lap("prop_laying:363")
			if floating_grid == null:
				LapSpy_prop_laying.lap("prop_laying:364")
				floating_grid = FloatingGrid.new(room, catalogue)
			LapSpy_prop_laying.lap("prop_laying:365")
			if (item.get("at", []) as Array).is_empty() and floating_grid.remembers() and not floating_grid.sample(spec, until):
				LapSpy_prop_laying.lap("prop_laying:366")
				FrameBudget.end(&"props.slot")
				LapSpy_prop_laying.lap("prop_laying:367")
				return false
			LapSpy_prop_laying.lap("prop_laying:368")
			slot = PropSlots.floating_slot(floating_grid, sides, spec, taken, rng, toward, item.get("at", []))
		elif place_kind == "water":
			LapSpy_prop_laying.lap("prop_laying:370")
			slot = PropSlots.water_slot(room, catalogue, spec, taken, rng)
		elif item.has("strewn"):
			LapSpy_prop_laying.lap("prop_laying:372")
			slot = PropAmounts.strewn_on_holds(room, sides, spec, taken, item, key, spaced_memo, [catalogue, overlay] if MapProps.ceiling_named(catalogue, room, items, spec, item, spaced_memo) else [])
		elif centred:
			LapSpy_prop_laying.lap("prop_laying:374")
			slot = stand.searched(spec, firm, rng, toward)
		else:
			LapSpy_prop_laying.lap("prop_laying:376")
			if not _neighbours_spaced(kind, spec, until):
				LapSpy_prop_laying.lap("prop_laying:377")
				FrameBudget.end(&"props.slot")
				LapSpy_prop_laying.lap("prop_laying:378")
				return false
			LapSpy_prop_laying.lap("prop_laying:379")
			slot = PropSlots.spaced_slot(room.id, catalogue, overlay, room, sides, kind, spec, stand.around(taken, spec), rng, PropPlan.slot_seed(key, item), side, toward, spaced_memo)
		LapSpy_prop_laying.lap("prop_laying:380")
		if centred and not slot.is_empty():
			LapSpy_prop_laying.lap("prop_laying:381")
			PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
		LapSpy_prop_laying.lap("prop_laying:382")
		if tree and slot.is_empty():
			LapSpy_prop_laying.lap("prop_laying:383")
			var other: Dictionary = stand.otherwise(spec, firm, PropPlan.slot_seed(key, item), toward)
			LapSpy_prop_laying.lap("prop_laying:384")
			if not other.is_empty():
				LapSpy_prop_laying.lap("prop_laying:385")
				slot = other["slot"]
				LapSpy_prop_laying.lap("prop_laying:386")
				spec = other["spec"]
				LapSpy_prop_laying.lap("prop_laying:387")
				PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
		LapSpy_prop_laying.lap("prop_laying:388")
		var crowded_out: bool = slot.is_empty() and not seeded and place_kind != "water" and not floats and not PropAmounts.spare(item)
		LapSpy_prop_laying.lap("prop_laying:389")
		if (bool(spec.get("clears", false)) and (slot.is_empty() or not PropSlots.on_named_side(slot, toward))) or crowded_out:
			LapSpy_prop_laying.lap("prop_laying:390")
			var cleared: Dictionary = PropAmounts.room_for(room, sides, spec, firm, rng, side, toward, item, key, spaced_memo)
			LapSpy_prop_laying.lap("prop_laying:391")
			if not cleared.is_empty() and (slot.is_empty() or PropSlots.on_named_side(cleared, toward)):
				LapSpy_prop_laying.lap("prop_laying:392")
				slot = cleared
				LapSpy_prop_laying.lap("prop_laying:393")
				PropSlots.clear_scatter(room, PropSlots.footprints(spec, slot))
	LapSpy_prop_laying.lap("prop_laying:394")
	var flank: Dictionary = stand.awaited(items, item) if on_host.is_empty() and not floats and place_kind in PropAmounts.STREWN_PLACES and not measured else {}
	LapSpy_prop_laying.lap("prop_laying:395")
	if not flank.is_empty():
		LapSpy_prop_laying.lap("prop_laying:396")
		slot = stand.between(slot, spec, toward, flank, taken, firm)
	LapSpy_prop_laying.lap("prop_laying:397")
	if on_host.is_empty() and not measured:
		LapSpy_prop_laying.lap("prop_laying:398")
		slot = PropLand.off_water(room, catalogue, sides, spec, taken, item, slot, PropPlan.slot_seed(key, item), dry_places)
	LapSpy_prop_laying.lap("prop_laying:399")
	if kind == "fence" and not slot.is_empty() and not bool(item.get("by_hand", false)) and item["origin"] != "hand" \
			and StreetDressing.replaces_fence(catalogue, room.id, slot["position"]):
		LapSpy_prop_laying.lap("prop_laying:401")
		FrameBudget.end(&"props.slot")
		LapSpy_prop_laying.lap("prop_laying:402")
		fates[str(item["id"])] = "the street boundary already draws this fence"
		LapSpy_prop_laying.lap("prop_laying:403")
		return true
	LapSpy_prop_laying.lap("prop_laying:404")
	if kind in ["lamp", "signpost"] and place_kind == "approach" and on_host.is_empty() and not bool(item.get("by_hand", false)) \
			and StreetDressing.is_street(catalogue, room.id):
		LapSpy_prop_laying.lap("prop_laying:406")
		if kind == "lamp":
			LapSpy_prop_laying.lap("prop_laying:407")
			slot = PropSlots.street_lamp_slot(room.id, catalogue, overlay, room, spec, taken, slot, spaced_memo)
		else:
			LapSpy_prop_laying.lap("prop_laying:409")
			slot = StreetDressing.post_slot(room.id, room, catalogue, spec, taken, slot)
	LapSpy_prop_laying.lap("prop_laying:410")
	if not slot.is_empty() and ((room.bridge and room.deck_front.is_empty() and place_kind != "span" and not bool(item.get("by_hand", false)) \
			and PropSlots.over_air(room, PropSlots.span_slot(room), slot, float(spec.get("footprint", 0.5)), place_kind)) or (bool(spec.get("closed_only", false)) \
			and (SidePieces.in_interface(catalogue, room.id, int(slot.get("side", -1))) or SidePieces.drawn_in(catalogue, room.id, int(slot.get("side", -1)))))):
		LapSpy_prop_laying.lap("prop_laying:413")
		slot = {}
		LapSpy_prop_laying.lap("prop_laying:414")
		fates[str(item["id"])] = "left out on a bridge's air or a closed side a city or the bake draws"
	LapSpy_prop_laying.lap("prop_laying:415")
	FrameBudget.end(&"props.slot")
	LapSpy_prop_laying.lap("prop_laying:416")
	if slot.is_empty():
		LapSpy_prop_laying.lap("prop_laying:417")
		if floats:
			LapSpy_prop_laying.lap("prop_laying:418")
			fates[str(item["id"])] = "no open water in the room"
		LapSpy_prop_laying.lap("prop_laying:419")
		PropAmounts.unplaced(item, name, unplaced, fates, "no free place in the room")
		LapSpy_prop_laying.lap("prop_laying:420")
		return true
	LapSpy_prop_laying.lap("prop_laying:421")
	if item.has("facing") and place_kind != "span" and not measured:
		LapSpy_prop_laying.lap("prop_laying:422")
		slot["yaw"] = Compass.yaw_of(float(item["facing"]))
	LapSpy_prop_laying.lap("prop_laying:423")
	var appearance: String = "" if seeded else PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture)
	LapSpy_prop_laying.lap("prop_laying:424")
	if not seeded and PropNames.appearance_of(name).is_empty() and spec.get("facets") is Dictionary:
		LapSpy_prop_laying.lap("prop_laying:425")
		appearance = PropLooks.facet_appearance(spec, room, catalogue, overlay, key)
	LapSpy_prop_laying.lap("prop_laying:426")
	if not seeded:
		LapSpy_prop_laying.lap("prop_laying:427")
		appearance = PropLooks.material_look(spec, appearance, str(item.get("material", "")))
	LapSpy_prop_laying.lap("prop_laying:428")
	if not seeded and kind in PropLooks.BRIDGE_KINDS:
		LapSpy_prop_laying.lap("prop_laying:429")
		appearance = PropLooks.bridge_look(catalogue, room.id, key, kind, appearance, slot)
	LapSpy_prop_laying.lap("prop_laying:430")
	if bool(spec.get("square", false)) and not item.has("facing") and not fixed and not measured:
		LapSpy_prop_laying.lap("prop_laying:431")
		slot["yaw"] = snappedf(float(slot["yaw"]), PI / 2.0)
	LapSpy_prop_laying.lap("prop_laying:432")
	if place_kind == "span" and not room.deck_front.is_empty():
		LapSpy_prop_laying.lap("prop_laying:433")
		slot["deck_level"] = MapProps.deck_level(catalogue, room.id)
	LapSpy_prop_laying.lap("prop_laying:434")
	if tree:
		LapSpy_prop_laying.lap("prop_laying:435")
		place_kind = str(spec["place"])
		LapSpy_prop_laying.lap("prop_laying:436")
		var why: String = stand.moved_from(asked_at, spec, slot, toward, item.has("flank")) if not fixed else ""
		LapSpy_prop_laying.lap("prop_laying:437")
		if not why.is_empty():
			LapSpy_prop_laying.lap("prop_laying:438")
			moved[str(item["id"])] = why
		LapSpy_prop_laying.lap("prop_laying:439")
		spec = stand.fitted(spec, slot, size, not item.has("facing") and not fixed, taken)
	LapSpy_prop_laying.lap("prop_laying:440")
	if bool(spec.get("holds", false)) and not measured:
		LapSpy_prop_laying.lap("prop_laying:441")
		slot["hang_top"] = PropSlots.held_top(room, catalogue, overlay, slot)
		LapSpy_prop_laying.lap("prop_laying:442")
		var web_width: float = RoomObjectView.cobweb_height(float(slot["hang_top"]), float(slot.get("hang_clear", 0.0))) * RoomObjectView.COBWEB_ASPECT
		LapSpy_prop_laying.lap("prop_laying:443")
		if bool(spec.get("spans", false)):
			LapSpy_prop_laying.lap("prop_laying:444")
			slot = PropSlots.corner_touched(room, slot, web_width)
		LapSpy_prop_laying.lap("prop_laying:445")
		slot = PropSlots.on_face(room, slot)
		LapSpy_prop_laying.lap("prop_laying:446")
		if not fixed:
			LapSpy_prop_laying.lap("prop_laying:447")
			MapProps.lift_over_way(room, spec, slot, side if side >= 0 else Grid.SIDES.find(PropNames.side_of(name)))
	LapSpy_prop_laying.lap("prop_laying:448")
	var holder: Node3D = MapProps.place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
	LapSpy_prop_laying.lap("prop_laying:449")
	if kind in PropLooks.BRIDGE_KINDS:
		LapSpy_prop_laying.lap("prop_laying:450")
		LandRock.clothe(holder, LandRock.skin_of(LandRock.at(catalogue, room)))
	LapSpy_prop_laying.lap("prop_laying:451")
	if slot.has("fresco"):
		LapSpy_prop_laying.lap("prop_laying:452")
		PropWallArt.lay_fresco(holder, float(slot["fresco"]))
	LapSpy_prop_laying.lap("prop_laying:453")
	if place_kind == "wall" and not fixed and MapProps.floor_piece_in_air(room, holder, slot, float(spec.get("footprint", 0.5))):
		LapSpy_prop_laying.lap("prop_laying:454")
		group.remove_child(holder)
		LapSpy_prop_laying.lap("prop_laying:455")
		holder.free()
		LapSpy_prop_laying.lap("prop_laying:456")
		fates[str(item["id"])] = "it stands on the floor by a wall, and a bridge has air there"
		LapSpy_prop_laying.lap("prop_laying:457")
		return true
	LapSpy_prop_laying.lap("prop_laying:458")
	if place_kind == "wall" and MapProps.mounted(holder) and not MapProps.walled_slot(room, slot, fixed):
		LapSpy_prop_laying.lap("prop_laying:459")
		group.remove_child(holder)
		LapSpy_prop_laying.lap("prop_laying:460")
		holder.free()
		LapSpy_prop_laying.lap("prop_laying:461")
		var again := RandomNumberGenerator.new()
		LapSpy_prop_laying.lap("prop_laying:462")
		again.seed = PropPlan.slot_seed(key, item)
		LapSpy_prop_laying.lap("prop_laying:463")
		slot = PropSlots.find_slot(room, sides, spec, taken, again, side, toward, true)
		LapSpy_prop_laying.lap("prop_laying:464")
		if slot.is_empty():
			LapSpy_prop_laying.lap("prop_laying:465")
			var alone: Dictionary = MapProps.standing(PropNames.kind_row(kind), spec)
			LapSpy_prop_laying.lap("prop_laying:466")
			if alone.is_empty():
				LapSpy_prop_laying.lap("prop_laying:467")
				fates.erase(str(item["id"]))
				LapSpy_prop_laying.lap("prop_laying:468")
				PropAmounts.unplaced(item, name, unplaced, fates, "mounted on a wall and the room has none")
				LapSpy_prop_laying.lap("prop_laying:469")
				return true
			LapSpy_prop_laying.lap("prop_laying:470")
			spec = alone
			LapSpy_prop_laying.lap("prop_laying:471")
			place_kind = str(spec.get("place", "edge"))
			LapSpy_prop_laying.lap("prop_laying:472")
			again.seed = PropPlan.slot_seed(key, item)
			LapSpy_prop_laying.lap("prop_laying:473")
			slot = PropSlots.find_slot(room, sides, spec, taken, again, side, toward)
			LapSpy_prop_laying.lap("prop_laying:474")
			if slot.is_empty():
				LapSpy_prop_laying.lap("prop_laying:475")
				fates.erase(str(item["id"]))
				LapSpy_prop_laying.lap("prop_laying:476")
				PropAmounts.unplaced(item, name, unplaced, fates, "mounted on a wall and the room has none; no place standing")
				LapSpy_prop_laying.lap("prop_laying:477")
				return true
		LapSpy_prop_laying.lap("prop_laying:478")
		if item.has("facing"):
			LapSpy_prop_laying.lap("prop_laying:479")
			slot["yaw"] = Compass.yaw_of(float(item["facing"]))
		LapSpy_prop_laying.lap("prop_laying:480")
		holder = MapProps.place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
		LapSpy_prop_laying.lap("prop_laying:481")
		holder.set_meta("standing", place_kind != "wall")
	LapSpy_prop_laying.lap("prop_laying:482")
	var from_roof: bool = bool(spec.get("from_roof", false)) and not fixed and on_host.is_empty()
	LapSpy_prop_laying.lap("prop_laying:483")
	if from_roof:
		LapSpy_prop_laying.lap("prop_laying:484")
		var extent: AABB = MapProps.extent_of(holder)
		LapSpy_prop_laying.lap("prop_laying:485")
		MapProps.fit_exact(holder, extent)
		LapSpy_prop_laying.lap("prop_laying:486")
		var ceiling: float = RoomCeiling.height_over(room, catalogue, overlay, holder.position)
		LapSpy_prop_laying.lap("prop_laying:487")
		if extent.size.y > 0.0:
			LapSpy_prop_laying.lap("prop_laying:488")
			size = minf(size, ceiling * 0.8 / extent.size.y)
		LapSpy_prop_laying.lap("prop_laying:489")
		var anchor := Placement.spot(Callable())
		LapSpy_prop_laying.lap("prop_laying:490")
		anchor.level = ceiling - extent.size.y * size
		LapSpy_prop_laying.lap("prop_laying:491")
		Placement.place(holder, anchor, Placement.Footing.HANG)
		LapSpy_prop_laying.lap("prop_laying:492")
		holder.set_meta("hung", true)
		LapSpy_prop_laying.lap("prop_laying:493")
		holder.set_meta(MapProps.ANCHOR_META, "ceiling")
		LapSpy_prop_laying.lap("prop_laying:494")
		holder.set_meta("standing", false)
		LapSpy_prop_laying.lap("prop_laying:495")
		slot["position"] = holder.position
	elif place_kind != "span" and not bool(slot.get("portal", false)):
		LapSpy_prop_laying.lap("prop_laying:497")
		size = MapProps.under_eaves(room, holder, size)
	LapSpy_prop_laying.lap("prop_laying:498")
	holder.scale = Vector3.ONE * (1.0 if bool(spec.get("holds", false)) else size)
	LapSpy_prop_laying.lap("prop_laying:499")
	if not fixed:
		LapSpy_prop_laying.lap("prop_laying:500")
		holder = PropSlots.kept_clear(group, spec, appearance, slot, item, room, taken, holder, catalogue, records)
		LapSpy_prop_laying.lap("prop_laying:501")
		if holder == null:
			LapSpy_prop_laying.lap("prop_laying:502")
			fates.erase(str(item["id"]))
			LapSpy_prop_laying.lap("prop_laying:503")
			PropAmounts.unplaced(item, name, unplaced, fates, "no free wall clear of a way")
			LapSpy_prop_laying.lap("prop_laying:504")
			return true
	LapSpy_prop_laying.lap("prop_laying:505")
	var fitted_column := false
	LapSpy_prop_laying.lap("prop_laying:506")
	if not from_roof and ((spec.get("arranged") is bool and bool(spec["arranged"])) or bool(spec.get("to_ceiling", false))):
		LapSpy_prop_laying.lap("prop_laying:507")
		fitted_column = MapProps.fit_standing(holder, room, catalogue, overlay, kind, item)
	LapSpy_prop_laying.lap("prop_laying:508")
	if tree:
		LapSpy_prop_laying.lap("prop_laying:509")
		stand.stood(holder, spec, slot)
		LapSpy_prop_laying.lap("prop_laying:510")
		if RoomTrees.is_climbed(item, stand.read) and RoomTrees.under_a_deck(room, catalogue):
			LapSpy_prop_laying.lap("prop_laying:511")
			holder.set_meta(RoomTrees.CLIMBED, true)
	LapSpy_prop_laying.lap("prop_laying:512")
	if not fitted_column and not place_kind in ["span", "water"] and not bool(slot.get("portal", false)) and not holder.has_meta("hung") and on_host.is_empty():
		LapSpy_prop_laying.lap("prop_laying:513")
		MapProps.seat(holder, room)
	LapSpy_prop_laying.lap("prop_laying:514")
	if stable and kind == "hay":
		LapSpy_prop_laying.lap("prop_laying:515")
		hay_piles += 1
	LapSpy_prop_laying.lap("prop_laying:516")
	holder.name = kind
	LapSpy_prop_laying.lap("prop_laying:517")
	holder.set_meta("name", name)
	LapSpy_prop_laying.lap("prop_laying:518")
	if on_host.is_empty() and not hosts.has(name):
		LapSpy_prop_laying.lap("prop_laying:519")
		hosts[name] = holder
	LapSpy_prop_laying.lap("prop_laying:520")
	holder.set_meta("kind", kind)
	LapSpy_prop_laying.lap("prop_laying:521")
	holder.set_meta("appearance", appearance)
	LapSpy_prop_laying.lap("prop_laying:522")
	holder.set_meta("index", index)
	LapSpy_prop_laying.lap("prop_laying:523")
	holder.set_meta("item", item["id"])
	LapSpy_prop_laying.lap("prop_laying:524")
	holder.set_meta("origin", item["origin"])
	LapSpy_prop_laying.lap("prop_laying:525")
	holder.set_meta("evidence", str(item.get("evidence", "")))
	LapSpy_prop_laying.lap("prop_laying:526")
	holder.set_meta("authored", bool(item["authored"]))
	LapSpy_prop_laying.lap("prop_laying:527")
	holder.set_meta("pinned", bool(item.get("by_hand", false)))
	LapSpy_prop_laying.lap("prop_laying:528")
	holder.set_meta("footprint", float(spec.get("footprint", 0.5)))
	LapSpy_prop_laying.lap("prop_laying:529")
	holder.set_meta("carries", carries)
	LapSpy_prop_laying.lap("prop_laying:530")
	if not on_host.is_empty():
		LapSpy_prop_laying.lap("prop_laying:531")
		holder.set_meta("on", str(item["on"]))
		LapSpy_prop_laying.lap("prop_laying:532")
		HungOnRock.set_on(holder, hosts[str(item["on"])])
	LapSpy_prop_laying.lap("prop_laying:533")
	holder.set_meta("scenery", seeded)
	LapSpy_prop_laying.lap("prop_laying:534")
	holder.set_meta("movable", not fitted_column and place_kind != "span" and not bool(slot.get("portal", false)))
	LapSpy_prop_laying.lap("prop_laying:535")
	taken.append_array(PropSlots.footprints(spec, slot))
	LapSpy_prop_laying.lap("prop_laying:536")
	if measured:
		LapSpy_prop_laying.lap("prop_laying:537")
		webbed.append_array(PropSlots.footprints(spec, slot))
		LapSpy_prop_laying.lap("prop_laying:538")
		hung[name] = true
	LapSpy_prop_laying.lap("prop_laying:539")
	firm.append_array(PropSlots.footprints(spec, slot))
	LapSpy_prop_laying.lap("prop_laying:540")
	records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"],
		"place": place_kind, "index": index, "item": item["id"], "origin": item["origin"],
		"pinned": bool(item.get("by_hand", false))})
	LapSpy_prop_laying.lap("prop_laying:543")
	HungSeat.keep(holder, records[-1], spec, slot, sides, taken)
	LapSpy_prop_laying.lap("prop_laying:544")
	if item.has(PropAmounts.DIAL_END) and DialRanks.on_dial(room, catalogue):
		LapSpy_prop_laying.lap("prop_laying:545")
		DialRanks.thin(room, holder, float(item[PropAmounts.DIAL_END]))
	LapSpy_prop_laying.lap("prop_laying:546")
	stood.append(PropAmounts.stood(holder, item))
	LapSpy_prop_laying.lap("prop_laying:547")
	return true

func _finish() -> void:
	LapSpy_prop_laying.lap("prop_laying:550")
	group.set_meta(&"records", records)
	LapSpy_prop_laying.lap("prop_laying:551")
	group.set_meta(&"unplaced", unplaced)
	LapSpy_prop_laying.lap("prop_laying:552")
	group.set_meta(&"shared", shared)
	LapSpy_prop_laying.lap("prop_laying:553")
	group.set_meta(&"carried", carried_names)
	LapSpy_prop_laying.lap("prop_laying:554")
	group.set_meta(&"cleared_for_art", cleared_for_art)
	LapSpy_prop_laying.lap("prop_laying:555")
	group.name = "Props"
	LapSpy_prop_laying.lap("prop_laying:556")
	group.visible = true
	LapSpy_prop_laying.lap("prop_laying:557")
	var furniture := room.get_node_or_null("HouseFurniture") as Node3D
	LapSpy_prop_laying.lap("prop_laying:558")
	if furniture != null:
		LapSpy_prop_laying.lap("prop_laying:559")
		furniture.visible = true
