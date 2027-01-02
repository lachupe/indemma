# tier: map
# world: readonly
extends "res://tests/test_support.gd"

# The ways into buildings drawn as a model stand on their room's side line (FEAT.224 tower entrances, 2026-11-12; the user at End of the
# Worn Trail 87: "the tower is exactly this room's east exit, so its entrance must stand at the room's east side line, facing this
# room"): tools/building_fronts_census.gd measures every front (a tower, a dark tower, a house, a hut, a chapel, a gate)
# as the window builds it, and the counts may only fall (tests/building_fronts_ratchet.json): a front off its side line,
# a front turned away from its room, a model on a spike of rock or a pedestal raised just for it. A fall prints "lower it".
#
#   ./run.sh --headless --script tests/building_fronts_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const Census = preload("res://tools/building_fronts_census.gd")
## The least height of the model over the deck it is entered from that holds a way in (bake/planes/aloft_fronts.py WAY_TALL).
const WAY_TALL: float = 3.5
const RATCHET: String = "res://tests/building_fronts_ratchet.json"
const SMALL_ROOM_HOME: StringName = &"space:inside-the-hut"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var seats: Variant = JsonFile.read(BakeFolder.folder().path_join(BuildingFront.SEATS))
	if not seats is Dictionary or not (seats as Dictionary).has("buildings"):
		skip("the bake has no building fronts yet (baked before the rule)")
		return
	var map_path: String = MapSource.require()
	var loaded: Dictionary = open_baked_parts(map_path)
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	var census: Dictionary = Census.measure(self, loaded["catalogue"], loaded["overlay"])
	var counts: Dictionary = census["counts"]
	check(int(counts["fronts"]) > 0, "the map has building fronts to measure")
	var held: Dictionary = JsonFile.read(RATCHET)
	for key: String in ["off_line", "inside", "turned", "spikes"]:
		var most: int = int(held.get(key, 0))
		if int(counts[key]) > most: print("building fronts %s: %d, held %d (report only, the user 2026-11-15)" % [key, int(counts[key]), most])
		if int(counts[key]) < most:
			print("building_fronts_smoke: %s fell to %d (held at %d): lower it" % [key, int(counts[key]), most])
	for row: Dictionary in census["rows"]:
		if bool(row.get("off_line", false)) or bool(row.get("turned", false)) or bool(row.get("spike", false)):
			print("  %-8s %-6s %-12s %-40s off %s aside %s turned %s foot %s base %s" % [row["room"], row["dir"], row["piece"], row["space"],
				row.get("off", "-"), row.get("aside", "-"), row.get("facing_error", "-"), row.get("foot", "-"), row.get("base_over_floor", "-")])
	# a rule, not a count: a model the bake MOVED (no seat laid, ADR 0216) is drawn on its floor, never inside the land (FIX.797, 7816 E)
	for row: Dictionary in census["rows"]:
		if bool(row.get("aloft", false)) and bool(row.get("drawn", true)):
			off_a_deck(row)
			continue
		if bool(row.get("moved", false)):
			check(not bool(row.get("buried", false)), "%s %s (%s, moved): land %s over its base, inside the land" % [row["room"], row["dir"], row["space"], row.get("land_over_base", "-")])
		if not is_zero_approx(float(row.get("rise", 0.0))):
			check(absf(float(row["base_over_floor"])) <= 0.3 and float(row["land_over_base"]) <= 0.5, "%s %s (%s): its base stands on the ground the bake laid at its row's rise %s: %s over it, land %s over the base" % [
				row["room"], row["dir"], row["space"], row["rise"], row["base_over_floor"], row["land_over_base"]])
	towns_alone(loaded["catalogue"], loaded["overlay"])
	kit_homes(loaded["catalogue"], loaded["overlay"], census["rows"])
	laid_later(loaded["catalogue"], loaded["overlay"])
	print("building_fronts_smoke: %s" % JSON.stringify(counts, "", true))
	end_test(1 if failed else 0)

## A model entered off a deck up a tree stands on the land under the deck, its way in at the deck (bake/planes/aloft_fronts.py): the way in it
## has of its own up there, else enough of the model over the deck to hold one (not where the bake says `moved`: no size of it fits).
func off_a_deck(row: Dictionary) -> void:
	var what: String = "%s %s (%s), off a deck up a tree" % [row["room"], row["dir"], row["space"]]
	check(float(row["base_over_land"]) <= 0.3, "%s: its base hangs %s over the land" % [what, row["base_over_land"]])
	check(absf(float(row["base_over_floor"])) <= 0.3, "%s: its base stands %s off its row's rise %s" % [what, row["base_over_floor"], row["rise"]])
	if bool(row.get("moved", false)):
		return
	if row.has("way_over_deck"):
		check(absf(float(row["way_over_deck"])) <= 0.3, "%s: its own way in stands %s over the deck" % [what, row["way_over_deck"]])
	else:
		check(float(row["top_over_floor"]) >= WAY_TALL - 0.1, "%s: it rises %s over the deck, too low for a way in" % [what, row["top_over_floor"]])

func towns_alone(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var towns: int = 0
	for id: StringName in SpaceRead.space_ids(catalogue.layout):
		var way: Dictionary = catalogue.layout.front_way(id)
		if way.is_empty() or str(BuildingFront.of(catalogue, way).get("piece", "")) != BuildingFront.CITY:
			continue
		towns += 1
		var made := LocalSpaceRoot.new()
		root.add_child(made)
		made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, MapLayout.WORLD)
		var icons: int = made.get_children().filter(func(child: Node) -> bool: return child is PortalIcon).size()
		check(icons == 1, "%s %s (%s): a town drawn as its model stands alone, no arch before it: %d models" % [way["room"], way["dir"], id, icons])
		made.free()
	check(towns > 0, "the map has towns drawn as their model to measure")

func kit_homes(catalogue: MapCatalogue, overlay: MapOverlay, rows: Array) -> void:
	var held: Array[String] = HouseKitCrown.way_ids()
	for row: Dictionary in rows:
		if row["space"] in held:
			home_stands(row, str(row["space"]))
	var layout: MapLayout = catalogue.layout
	var way: Dictionary = layout.front_way(SMALL_ROOM_HOME)
	var row: Dictionary = WayRecords.side_row(catalogue, str(way.get("room", "")), str(way.get("dir", "")))
	var inside: Dictionary = {}
	var window: Dictionary = {}
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		if str(face["room"]) != str(way.get("room", "")):
			inside = face
			window = face["window"]
	check(not inside.is_empty() and layout.scale_of(str(way.get("room", ""))) < 0.999, "%s is entered from a room drawn smaller than its cell" % SMALL_ROOM_HOME)
	var like: Array[String] = held.filter(func(id: String) -> bool:
		return id != str(SMALL_ROOM_HOME) and HouseKitCrown.portal_plan(id).get("door_side") == inside.get("dir") and HouseKitCrown.portal_plan(id).has("way_opening"))
	check(not like.is_empty(), "a kit home opens to the %s" % str(inside.get("dir", "")))
	if inside.is_empty() or like.is_empty():
		return
	var plans: Dictionary = (JsonFile.fixed(HouseKitCrown.OUTER_PATH) as Dictionary)["spaces"]
	var plan: Dictionary = HouseKitCrown.portal_plan(like[0]).duplicate(true)
	plan.merge({"rooms": [inside["room"]], "way": row["key"], "way_opening": [window["width"], window["height"]], "leaf_kind": row["leaf"]["kind"]}, true)
	var own: Variant = plans.get(str(SMALL_ROOM_HOME))
	plans[str(SMALL_ROOM_HOME)] = plan
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var made := LocalSpaceRoot.new()
	root.add_child(made)
	made.configure(catalogue, overlay, SMALL_ROOM_HOME, buildings, Vector3i.ZERO, MapLayout.WORLD)
	made.follow("")
	check(made.icon != null and made.icon.has_meta(HouseKitCrown.DOOR_FOOT_META), "%s stands as the lent kit home" % SMALL_ROOM_HOME)
	if made.icon != null and made.icon.has_meta(HouseKitCrown.DOOR_FOOT_META):
		home_stands(Census.front_of(made, made.icon, layout, str(way["room"]), str(way["dir"])), "%s with a lent plan" % SMALL_ROOM_HOME)
	made.free()
	if own == null:
		plans.erase(str(SMALL_ROOM_HOME))
	else:
		plans[str(SMALL_ROOM_HOME)] = own

func stood(made: LocalSpaceRoot, catalogue: MapCatalogue, overlay: MapOverlay, id: StringName, buildings: BuildingIndex) -> LocalSpaceRoot:
	made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, MapLayout.WORLD)
	return made

func marks(made: LocalSpaceRoot) -> Array:
	return [made.has_meta(ModelFooting.DRAWN_OPENING), made.icon.has_meta(BuildingFront.STRUCTURE_META),
		made.icon.find_children("*", "", true, false).size()]

func in_tree() -> LocalSpaceRoot:
	var made := LocalSpaceRoot.new()
	root.add_child(made)
	return made

func laid_later(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	for id: StringName in SpaceRead.space_ids(catalogue.layout):
		var record: Dictionary = catalogue.layout.space(id)
		if not str(record.get("icon", "")) in ModelFooting.SETTLED or str(record.get("display", "portal")) != "portal":
			continue
		var at_once: LocalSpaceRoot = stood(in_tree(), catalogue, overlay, id, buildings)
		if at_once.icon == null or not at_once.has_meta(ModelFooting.DRAWN_OPENING):
			at_once.free()
			continue
		var expected: Array = marks(at_once)
		at_once.free()
		var made: LocalSpaceRoot = in_tree()
		made.icon = PortalIcon.new()
		made.add_child(made.icon)
		var placeholder: PortalIcon = made.icon
		made.lay_later(DrapeJob.new(placeholder, placeholder.pieces, func(_at: Vector3) -> float: return 0.0, 0.0))
		stood(made, catalogue, overlay, id, buildings)
		placeholder.free()
		var waiting: Array[Callable] = made.after_lay.duplicate()
		made.lay_later(DrapeJob.new(made.icon, made.icon.pieces, func(_at: Vector3) -> float: return 0.0, 0.0))
		for then: Callable in waiting:
			made.once_laid(then)
		check(not made.icon.visible and not marks(made)[0] and not marks(made)[1], "%s is hidden and unmarked until its land is applied: %s" % [id, marks(made)])
		var frames: int = 0
		while made.lay != null and frames < 2000:
			made.lay_on()
			frames += 1
			OS.delay_msec(1)
		check(made.lay == null and made.icon.visible and marks(made) == expected,
			"%s laid later is shown with its door, opening and structure mark as laid at once: %s, %s" % [id, marks(made), expected])
		made.free()
		return
	check(false, "the map has a village or town drawn with an opening")

func home_stands(row: Dictionary, label: String) -> void:
	print("  kit home %s: off %s aside %s turned %s" % [label, row.get("off", "-"), row.get("aside", "-"), row.get("facing_error", "-")])
	check(absf(float(row.get("off", INF))) <= 0.1 and absf(float(row.get("aside", INF))) <= float(row.get("half", 0.0)) and float(row.get("facing_error", INF)) <= 1.0,
		"%s: its door stands on the side line and faces its room" % label)
