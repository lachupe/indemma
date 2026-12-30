# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const PONY: String = "117079"
const STREETS: int = 200
const DEEP_HOUSES: int = 200
const PLAN_DIR: String = "res://data/house_kit"
const PLANS_AT_LEAST: int = 500
const WINDOW_SPAN: float = 1.0
const LAYER_GAP: float = 0.4
const TWO_CELL_WINDOW: String = "117693"
const OLD_CHANCE: float = 0.85
const DAWN: float = 6.0
const DUSK: float = 18.0
const EVENING: float = 20.0
const NIGHT_HOURS: Array[float] = [20.0, 21.0, 21.5, 22.0, 22.5, 23.0, 23.5, 0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0, 13.0]

var failed: bool = false
var map: MapCatalogue

func _initialize() -> void: call_deferred("run")

func run() -> void:
	told_uses()
	steps_stay_calm()
	model_floors()
	streets_go_dark()
	nights_keep_their_hours()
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
	layers_are_one_window()
	windows_are_one_place()
	far_town(HouseKitCrown.town_crowns(&"space:bree"))
	all_lit_stays(pony)
	nights_agree(HouseKitCrown.town_crowns(&"space:bree"))
	follows_the_clock(pony)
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
			var light := WindowLight.kit_pane("house %d" % i, use, row, {}).r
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
		var window := WindowLight.window_of(rows[i])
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
	print("window_light|%s|%s|%s|%s|%s" % [view, anchor, RoomWords.name_of(map, anchor) if map.room_table.has(anchor) else "", WindowLight.Use.find_key(use_in(crown)), "; ".join(parts)])

func layers_are_one_window() -> void:
	var layers: Array[Dictionary] = []
	for depth: float in [-10.03, -9.72]:
		var part := "blind_glass" if layers.is_empty() else "window_pane"
		layers.append({"key": "s1/north/10-14/%s" % part, "part": part, "origin": [0.0, 6.7, depth], "yaw": 180.0})
	var panes := HouseKitCrown.Panes.new("", false)
	var apart := 0
	for i: int in DEEP_HOUSES:
		panes.lodge({"placements": layers}, "house %d" % i, WindowLight.Use.HOME)
		for layer: Dictionary in layers:
			panes.add(Transform3D.IDENTITY, layer)
		apart += int(panes.data[-1].r != panes.data[-2].r)
	check(apart == 0, "two layers of one window either side of a cell edge are lit alike: %d of %d differ" % [apart, DEEP_HOUSES])

func plans_in(value: Variant, title: String, found: Dictionary[String, Dictionary]) -> void:
	if value is Dictionary:
		var held: Dictionary = value
		if held.has("placements"):
			found[title] = held
		for key: Variant in held:
			if str(key) != "placements":
				plans_in(held[key], "%s/%s" % [title, str(key)], found)
	elif value is Array:
		var list: Array = value
		for i: int in list.size():
			plans_in(list[i], "%s/%d" % [title, i], found)

func plans_under(folder: String, found: Dictionary[String, Dictionary]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			plans_in(JsonFile.fixed(folder.path_join(file)), folder.path_join(file), found)
	for inner: String in DirAccess.get_directories_at(folder):
		plans_under(folder.path_join(inner), found)

func windows_are_one_place() -> void:
	var plans: Dictionary[String, Dictionary] = {}
	plans_under(PLAN_DIR, plans)
	var far_apart := PackedStringArray()
	var split := PackedStringArray()
	var moved: Dictionary[String, bool] = {}
	for plan: String in plans:
		var rows := glazed(plans[plan])
		var rooms := WindowLight.rooms_of(plans[plan])
		for i: int in rows.size():
			var window := WindowLight.window_of(rows[i])
			if rooms[window] != WindowLight.room_behind(rows[i]):
				moved[plan.get_file()] = true
			for j: int in i:
				var gap := HouseKitParts.point(rows[i], "origin").distance_to(HouseKitParts.point(rows[j], "origin"))
				var turn := angle_difference(deg_to_rad(TypedRead.num(rows[i], "yaw")), deg_to_rad(TypedRead.num(rows[j], "yaw")))
				var told := "%s %s and %s, %.2f m" % [plan.get_file(), TypedRead.text(rows[j], "key"), TypedRead.text(rows[i], "key"), gap]
				if WindowLight.window_of(rows[j]) == window:
					if gap > WINDOW_SPAN:
						far_apart.append(told)
				elif gap < LAYER_GAP and is_zero_approx(turn):
					split.append(told)
	check(plans.size() > PLANS_AT_LEAST, "the crowns and plans are read: %d" % plans.size())
	check(far_apart.is_empty(), "no window has glass more than %.1f m apart: %d pairs, %s" % [WINDOW_SPAN, far_apart.size(), ", ".join(far_apart.slice(0, 6))])
	check(split.is_empty(), "glass standing together is one window: %d pairs, %s" % [split.size(), ", ".join(split.slice(0, 6))])
	check(moved.keys() == [TWO_CELL_WINDOW], "only the window at %s takes a room other than the one behind its own glass: %s" % [TWO_CELL_WINDOW, str(moved.keys())])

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
		var rooms := WindowLight.rooms_of(crown)
		for pane: Array in TypedRead.arr(TypedRead.dict(crown, "small"), "panes"):
			var row := SmallTown.pane_row(crown, SmallTown.pane_pose(pane))
			var light := WindowLight.kit_pane(WindowLight.house_name(crown, anchor), use, row, rooms)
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

func streets_go_dark() -> void:
	var gone: Dictionary[int, int] = {}
	var late := 0
	var kept := 0
	for i: int in STREETS:
		var rest := WindowLight.rest_of("house %d" % i, WindowLight.Use.HOME)
		check(rest == WindowLight.rest_of("house %d" % i, WindowLight.Use.HOME), "house %d goes dark at the same hour each evening" % i)
		var quarter := floori(absf(rest) * 4.0)
		gone[quarter] = gone.get(quarter, 0) + 1
		late += int(absf(rest) >= WindowLight.UP_LATE.x)
		kept += int(rest < 0.0)
	check(gone.values().all(func(count: int) -> bool: return count < STREETS / 6.0), "a street never goes dark within one quarter of an hour: %s" % str(gone))
	check(late > STREETS / 20.0 and late < STREETS / 4.0, "a few homes of %d are lit late: %d" % [STREETS, late])
	check(kept > STREETS / 20.0 and kept < STREETS / 3.0, "some homes of %d keep one window: %d" % [STREETS, kept])
	for use: WindowLight.Use in WindowLight.AWAKE:
		check(WindowLight.rest_of("house 1", use) == 0.0, "an inn and a watch are lit all night")

func nights_keep_their_hours() -> void:
	for rest: float in [0.1, 1.5, -1.5, 3.0, 5.0]:
		check(not WindowLight.asleep(rest, WindowLight.HOUR_UNKNOWN, DAWN, DUSK), "an unknown hour is the evening")
		for quarter: int in range(32, 84):
			check(not WindowLight.asleep(rest, quarter / 4.0, DAWN, DUSK), "no house sleeps at %.2f" % (quarter / 4.0))
		check(WindowLight.asleep(rest, 4.5, DAWN, DUSK), "every such house sleeps before dawn")
		check(not WindowLight.asleep(rest, 23.0, 4.0, 22.0), "a late dusk moves the night on")

func glass_of(anchor: String, crown: Dictionary) -> WindowLight.Glass:
	var view := laid(anchor, crown).node()
	root.add_child(view)
	for child: Node in view.get_children():
		if child is WindowLight.Glass:
			return child
	view.free()
	return null

func strengths(glass: WindowLight.Glass) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for at: int in range(WindowLight.LIT, BatchPoses.rows_of(glass.panes).size(), WindowLight.ROW):
		out.append(BatchPoses.rows_of(glass.panes)[at])
	return out

func far_glass(anchor: String, crown: Dictionary) -> WindowLight.Glass:
	var panes := HouseKitCrown.Panes.new(anchor, false)
	panes.lodge(crown, anchor, use_in(crown))
	for pane: Array in TypedRead.arr(TypedRead.dict(crown, "small"), "panes"):
		var pose := SmallTown.pane_pose(pane)
		panes.add(pose, SmallTown.pane_row(crown, pose))
	var view := panes.node()
	root.add_child(view)
	for child: Node in view.get_children():
		if child is WindowLight.Glass:
			return child
	view.free()
	return null

func nights_agree(crowns: Dictionary) -> void:
	var asleep := 0
	for anchor: String in crowns:
		var crown := TypedRead.dict(crowns, anchor)
		var near := glass_of(anchor, crown)
		var awake := use_in(crown) in WindowLight.AWAKE
		check(not awake or near == null, "%s: an inn or a watch never goes dark" % anchor)
		if near == null:
			print("window_night|%s|%s|%s" % [anchor, WindowLight.Use.find_key(use_in(crown)), "as in the evening all night" if awake else "no lit upper window"])
			continue
		var far := far_glass(anchor, crown)
		var keys: Dictionary[String, int] = {}
		var glass := glazed(crown)
		for i: int in glass.size():
			keys[TypedRead.text(glass[i], "key")] = i
		var evening := strengths(near)
		var told := PackedStringArray()
		for hour: float in NIGHT_HOURS:
			near.show_hour(hour, DAWN, DUSK)
			check(not near.show_hour(hour, DAWN, DUSK), "%s: nothing is drawn again while the hour asks for nothing" % anchor)
			var now := strengths(near)
			var lit := 0
			for i: int in now.size():
				check(now[i] <= evening[i], "%s: no window is brighter by night" % anchor)
				lit += int(now[i] > 0.0)
			told.append("%.1f=%d" % [hour, lit])
			check(hour != 13.0 and hour != EVENING or now == evening, "%s: %.1f is as laid" % [anchor, hour])
			if hour == 4.0:
				asleep += int(lit < now.size())
			if far == null:
				continue
			far.show_hour(hour, DAWN, DUSK)
			var seen := strengths(far)
			var at := 0
			for pane: Array in TypedRead.arr(TypedRead.dict(crown, "small"), "panes"):
				var key := TypedRead.text(SmallTown.pane_row(crown, SmallTown.pane_pose(pane)), "key")
				check(key.is_empty() or is_equal_approx(seen[at], now[keys[key]]), "%s: %s is alike from far and near at %.1f" % [anchor, key, hour])
				at += 1
		print("window_night|%s|%s|rest %.2f|%s" % [anchor, WindowLight.Use.find_key(use_in(crown)), WindowLight.rest_of(WindowLight.house_name(crown, anchor), use_in(crown)), " ".join(told)])
		near.get_parent().free()
		if far != null:
			far.get_parent().free()
	check(asleep > 0, "homes of the town sleep at four")

func follows_the_clock(pony: Dictionary) -> void:
	var portal := HouseKitCrown.Panes.new("any", true)
	var home := HouseKitCrown.Panes.new("house 2", false)
	for row: Dictionary in glazed(pony):
		portal.add(Transform3D.IDENTITY, row)
		home.add(Transform3D.IDENTITY, row)
	var whole := portal.node()
	check(whole.get_child_count() == 0, "the model that stands for a place knows no night")
	whole.free()
	var clock := WorldClock.new()
	var night := WindowLight.Night.new(clock)
	root.add_child(night)
	var view := home.node()
	root.add_child(view)
	var glass := view.get_child(0) as WindowLight.Glass
	check(BatchPoses.rows_of(glass.panes) == glass.evening, "with no hour known a home is as in the evening")
	clock.set_preview(4.5)
	check(BatchPoses.rows_of(glass.panes) != glass.evening, "a home sleeps before dawn")
	var later := home.node()
	root.add_child(later)
	check(BatchPoses.rows_of(later) == BatchPoses.rows_of(glass.panes), "a home drawn at night is drawn asleep")
	clock.set_preview(EVENING)
	check(BatchPoses.rows_of(glass.panes) == glass.evening, "in the evening it is lit again")
	for node: Node in [view, later, night, clock]:
		node.free()
