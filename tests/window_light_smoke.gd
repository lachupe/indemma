# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const PONY: String = "117079"
const STREETS: int = 200
const OLD_CHANCE: float = 0.85

var failed: bool = false
var map: MapCatalogue

func _initialize() -> void: call_deferred("run")

func run() -> void:
	told_uses()
	steps_stay_calm()
	model_floors()
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	map = loaded["catalogue"]
	var crowns: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PATH)), "crowns")
	var pony: Dictionary = TypedRead.dict(crowns, PONY)
	check(use_in(pony) == WindowLight.Use.INN, "a house with an inn among its rooms is lit as an inn, whatever else is sold there")
	check(WindowLight.use_of(null, [PONY]) == WindowLight.Use.HOME, "a house nothing is known of is lit like a home")
	floors_differ(pony)
	homes_are_calmer(pony)
	for anchor: String in crowns:
		one_house(anchor, TypedRead.dict(crowns, anchor))
	far_town(HouseKitCrown.town_crowns(&"space:bree"))
	all_lit_stays(pony)
	end_test(1 if failed else 0)

func use_in(crown: Dictionary) -> WindowLight.Use:
	return WindowLight.use_of(map, TypedRead.arr(crown, "rooms"))

func glazed(crown: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for row: Dictionary in TypedRead.arr(crown, "placements"):
		if HouseKitParts.is_pane(row):
			rows.append(row)
	return rows

func laid(anchor: String, crown: Dictionary, shift: Vector3 = Vector3.ZERO) -> HouseKitCrown.Panes:
	var targets: Array[Dictionary] = [{"crown": crown, "shift": shift}]
	var draft := HouseDraft.new(anchor, HouseDraft.used_as(targets, use_in(crown)), true, true)
	draft.lay()
	return draft.panes

func told_uses() -> void:
	var none := PackedStringArray()
	check(WindowLight.use_told(PackedStringArray(["shop", "inn"]), "") == WindowLight.Use.INN, "an inn that also sells is an inn")
	check(WindowLight.use_told(none, "The Taphouse") == WindowLight.Use.INN, "a taphouse is an inn")
	check(WindowLight.use_told(none, "The Guards' Station") == WindowLight.Use.WATCH, "a guards' station is a watch")
	check(WindowLight.use_told(PackedStringArray(["food shop"]), "") == WindowLight.Use.SHOP, "a food shop is a shop")
	check(WindowLight.use_told(none, "Dinner in a Shining Hall") == WindowLight.Use.HOME, "a word inside another word tells nothing")

func steps_stay_calm() -> void:
	for use: WindowLight.Use in WindowLight.STEPS:
		var above := Vector2.ONE
		for storey: int in WindowLight.STEPS[use].size():
			var step := WindowLight.step_of(use, storey as WindowLight.Floor)
			check(step.x < above.x and step.y <= above.y, "use %d floor %d is no livelier than the floor below, and never above the full glow" % [use, storey])
			above = step
			check(step.x <= WindowLight.step_of(WindowLight.Use.INN, storey as WindowLight.Floor).x, "no house is livelier than an inn on floor %d" % storey)

func model_floors() -> void:
	for file: String in ModelWindows.SPECS:
		var lights := ModelWindows.lights_of(file, "one", WindowLight.Use.INN)
		check(lights == ModelWindows.lights_of(file, "one", WindowLight.Use.INN), file + " is lit the same each time")
		check(lights.all(func(light: Color) -> bool: return light.r <= 1.0), file + " is never above the full glow")

func shares(crown: Dictionary, use: WindowLight.Use) -> Dictionary:
	var seen: Dictionary = {}
	for row: Dictionary in glazed(crown):
		var storey := WindowLight.floor_of(TypedRead.text(row, "key"))
		var had: Vector2 = seen.get(storey, Vector2.ZERO)
		var most := 0.0
		for i: int in STREETS:
			var light := WindowLight.kit_pane("house %d" % i, use, row).r
			had += Vector2(1.0 if light > 0.0 else 0.0, 1.0)
			most = maxf(most, light)
		check(is_equal_approx(most, WindowLight.step_of(use, storey).y), "a lit window has the strength of its floor")
		seen[storey] = had
	return seen

func share(seen: Dictionary, storey: WindowLight.Floor) -> float:
	var counted: Vector2 = seen.get(storey, Vector2.ZERO)
	return counted.x / maxf(counted.y, 1.0)

func floors_differ(pony: Dictionary) -> void:
	var seen := shares(pony, WindowLight.Use.INN)
	for storey: WindowLight.Floor in seen:
		check(absf(share(seen, storey) - WindowLight.step_of(WindowLight.Use.INN, storey).x) < 0.1, "floor %d has its share of lit windows: %.2f" % [storey, share(seen, storey)])
	check(share(seen, WindowLight.Floor.UPPER) > share(seen, WindowLight.Floor.GABLE) + 0.15, "an inn's bedrooms are lit more often than its gables")
	var strengths: Dictionary[float, bool] = {}
	for storey: WindowLight.Floor in seen:
		strengths[WindowLight.step_of(WindowLight.Use.INN, storey).y] = true
	check(seen.size() == 2 and strengths.size() == 2, "the Pony's crown has bedrooms and gables of different strength")

func homes_are_calmer(pony: Dictionary) -> void:
	var inn := shares(pony, WindowLight.Use.INN)
	var home := shares(pony, WindowLight.Use.HOME)
	for storey: WindowLight.Floor in inn:
		check(share(home, storey) < share(inn, storey), "a home has fewer lit windows than an inn on floor %d" % storey)

func one_house(anchor: String, crown: Dictionary) -> void:
	var panes := laid(anchor, crown)
	var rows := glazed(crown)
	check(panes.data.size() == rows.size(), "%s: every pane is laid" % anchor)
	if panes.data.size() != rows.size():
		return
	check(laid(anchor, crown).data == panes.data, "%s: the same house has the same windows when it is laid again" % anchor)
	check(laid("another room", crown, Vector3(Grid.SIZE, 0.0, 0.0)).data == panes.data, "%s: the windows are the same from another room of the house" % anchor)
	var windows: Dictionary[String, float] = {}
	for i: int in rows.size():
		var window := TypedRead.text(rows[i], "key").get_base_dir()
		check(windows.get(window, panes.data[i].r) == panes.data[i].r, "%s: all glass of one window is lit alike: %s" % [anchor, window])
		windows[window] = panes.data[i].r
	print_house("near", anchor, crown, rows, panes.data, old_lit(old_draws(anchor), rows.size()))

func old_draws(title: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = (title + "|kitwin").hash()
	return rng

func old_lit(rng: RandomNumberGenerator, count: int) -> Array[bool]:
	var lit: Array[bool] = []
	for i: int in count:
		lit.append(rng.randf() <= OLD_CHANCE)
		rng.randf()
	return lit

func print_house(view: String, anchor: String, crown: Dictionary, rows: Array[Dictionary], data: Array[Color], before: Array[bool]) -> void:
	var parts := PackedStringArray()
	for storey: WindowLight.Floor in WindowLight.Floor.values():
		var tally := Vector3i.ZERO
		for i: int in rows.size():
			if WindowLight.floor_of(TypedRead.text(rows[i], "key")) == storey:
				tally += Vector3i(1, int(before[i]), int(data[i].r > 0.0))
		if tally.x > 0:
			parts.append("%s %d>%d of %d @%.2f" % [WindowLight.Floor.find_key(storey), tally.y, tally.z, tally.x, WindowLight.step_of(use_in(crown), storey).y])
	print("window_light|%s|%s|%s|%s|%s" % [view, anchor, RoomWords.name_of(map, anchor) if map.rooms.has(anchor) else "", WindowLight.Use.find_key(use_in(crown)), "; ".join(parts)])

func far_town(crowns: Dictionary) -> void:
	var draws := old_draws("space:bree")
	for anchor: String in crowns:
		var crown := TypedRead.dict(crowns, anchor)
		var use := use_in(crown)
		var near: Dictionary[String, float] = {}
		var panes := laid(anchor, crown)
		var glass := glazed(crown)
		for i: int in glass.size():
			near[TypedRead.text(glass[i], "key")] = panes.data[i].r
		var rows: Array[Dictionary] = []
		var data: Array[Color] = []
		for pane: Array in TypedRead.arr(TypedRead.dict(crown, "small"), "panes"):
			var row := SmallTown.pane_row(crown, SmallTown.pane_pose(pane))
			var light := WindowLight.kit_pane(WindowLight.house_name(crown, anchor), use, row)
			var key := TypedRead.text(row, "key")
			check(key.is_empty() or light.r == near[key], "%s: %s is lit alike from far and near" % [anchor, key])
			check(not key.is_empty() or HouseKitParts.point(row, "origin").y < Grid.LEVEL_HEIGHT, "%s: only a ground floor window is without its near twin" % anchor)
			rows.append(row)
			data.append(light)
		print_house("far", anchor, crown, rows, data, old_lit(draws, rows.size()))

func all_lit_stays(pony: Dictionary) -> void:
	var panes := HouseKitCrown.Panes.new("any", true)
	for row: Dictionary in glazed(pony):
		panes.add(Transform3D.IDENTITY, row)
	check(panes.data.size() > 0 and panes.data.all(func(light: Color) -> bool: return light.r == 1.0), "the model that stands for a place has every window lit")
