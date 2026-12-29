# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const FORNOST: Array[String] = ["3887", "3888"]

var failed: bool = false
var map: MapCatalogue

func _initialize() -> void: call_deferred("run")

func run() -> void:
	told()
	stacks()
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	map = loaded["catalogue"]
	hearths()
	roofs()
	reseated()
	hills()
	models()
	built_in()
	shells()
	end_test(1 if failed else 0)

func told() -> void:
	var none := PackedStringArray()
	check(ChimneySmoke.smithy_told(PackedStringArray(["weapon shop"]), "The Mighty Hammer"), "a weaponsmith's shop is a smithy")
	check(ChimneySmoke.smithy_told(PackedStringArray(["armour shop"]), "The King's Armoury"), "and an armourer's")
	check(ChimneySmoke.smithy_told(none, "Theddin's Smithy"), "and a room named so")
	check(not ChimneySmoke.smithy_told(PackedStringArray(["armour shop"]), "The Rivendell Tailor Shop"), "a tailor has no forge")
	check(not ChimneySmoke.smithy_told(PackedStringArray(["inn"]), "The Prancing Pony"), "nor has an inn")

func stacks() -> void:
	var plan: Dictionary = {"placements": [
		{"part": "chimney", "origin": [2.0, 8.0, 0.0], "size": [1.2, 6.0, 1.2], "layer": "roof"},
		{"part": "chimney_cap", "origin": [2.0, 11.1, 0.0], "size": [1.5, 0.2, 1.5], "layer": "roof"},
		{"part": "chimney_pot", "origin": [2.0, 11.5, 0.0], "size": [0.4, 0.6, 0.4], "layer": "roof"},
		{"part": "home_chimney", "origin": [-5.0, 0.0, 1.0], "size": [0.0, 9.0, 0.0], "layer": "walls"}]}
	var tops := ChimneySmoke.mouths(plan)
	check(tops.size() == 2, "one mouth a stack, whatever its parts: %d" % tops.size())
	check(tops[0].is_equal_approx(Vector3(2.0, 11.8, 0.0)) and tops[1].is_equal_approx(Vector3(-5.0, 9.0, 1.0)), "each at its stack's top: %s" % str(tops))
	var holder := Node3D.new()
	check(ChimneySmoke.of_plan(holder, plan, Transform3D.IDENTITY, ChimneySmoke.Hearth.COLD, "a").is_empty(), "a cold hearth gives no smoke")
	var home := ChimneySmoke.of_plan(holder, plan, Transform3D(Basis.IDENTITY, Vector3.RIGHT), ChimneySmoke.Hearth.HOME, "a")
	check(home.size() == 2 and home[0].position.is_equal_approx(Vector3(3.0, 11.8, 0.0)), "a home smokes from each, moved with the house")
	check(home[0].mesh == home[1].mesh, "all plumes share one mesh")
	var bench := Node3D.new()
	var materials: Dictionary[Material, bool] = {}
	for at: int in 200:
		materials[ChimneySmoke.rise(bench, Vector3(at, 0.0, at * 3.0), ChimneySmoke.Hearth.HOME, "row").material_override] = true
	check(materials.size() > 1 and materials.size() <= ChimneySmoke.STEPS, "200 plumes keep to %d materials: %d" % [ChimneySmoke.STEPS, materials.size()])
	bench.free()
	var bare: Dictionary = {"placements": [{"part": "slope", "origin": [0.0, 7.0, 0.0], "size": [4.0, 2.0, 4.0], "layer": "roof"}]}
	check(ChimneySmoke.of_plan(holder, bare, Transform3D.IDENTITY, ChimneySmoke.Hearth.HOME, "a").is_empty(), "a home with no chimney does not smoke")
	var smithy := ChimneySmoke.of_plan(holder, bare, Transform3D.IDENTITY, ChimneySmoke.Hearth.SMITHY, "a")
	check(smithy.size() == 1 and is_equal_approx(smithy[0].position.y, 8.0), "a smithy with none smokes from its ridge")
	holder.free()

func hearths() -> void:
	for room: String in FORNOST:
		check(ChimneySmoke.hearth_of(map, [room]) == ChimneySmoke.Hearth.SMITHY, "%s is a smithy" % room)
	var cold := 0
	for id: String in map.room_table.ids():
		if RoomWords.name_of(map, id).to_lower().contains("abandoned") and ChimneySmoke.hearth_of(map, [id]) != ChimneySmoke.Hearth.COLD:
			cold += 1
	check(cold == 0, "no abandoned room smokes: %d" % cold)
	check(ChimneySmoke.hearth_of(map, ["113059"]) == ChimneySmoke.Hearth.SMITHY, "a workshop whose words say polished is no shed")
	check(ChimneySmoke.hearth_of(map, ["2227"]) == ChimneySmoke.Hearth.COLD, "A Ruined Cottage is cold")
	check(ChimneySmoke.hearth_of(map, ["2205"]) == ChimneySmoke.Hearth.HOME, "In a Hobbit Hole, dug under the hill, has a fire")
	check(ChimneySmoke.hearth_of(map, ["19452"]) == ChimneySmoke.Hearth.COLD, "A Deserted Smial is cold")
	check(ChimneySmoke.hearth_of(map, []) == ChimneySmoke.Hearth.COLD, "no room, no fire")

func roofs() -> void:
	var crowns: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.FORNOST_PATH)), "crowns")
	for room: String in FORNOST:
		var roof := MapRoof.new()
		roof.map_catalogue = map
		roof.rooms.assign([room])
		var targets: Array[Dictionary] = [{"crown": TypedRead.dict(crowns, room), "shift": Vector3.ZERO}]
		HouseKitCrown.draw_plans(roof, room, targets)
		var plumes: Array[MeshInstance3D] = roof.glows.filter(ChimneySmoke.is_smoke)
		check(not plumes.is_empty(), "%s smokes" % room)
		check(plumes.all(func(plume: MeshInstance3D) -> bool: return plume.position.y > 4.0), "%s smokes over its roof" % room)
		roof.set_faded(true)
		check(plumes.all(func(plume: MeshInstance3D) -> bool: return not plume.visible), "%s: the smoke goes with the opened roof" % room)
		roof.free()

func reseated() -> void:
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.rooms.assign(["3887"])
	roof.fits_wall_top = true
	roof.covering = "town"
	var plan: Dictionary = {"placements": [{"part": "chimney", "origin": [2.0, 8.0, 0.0], "size": [1.2, 6.0, 1.2], "layer": "roof"},
		{"part": "chimney", "origin": [-4.0, 8.0, 0.0], "size": [1.2, 6.0, 1.2], "layer": "roof"}]}
	roof.glows.append_array(ChimneySmoke.of_plan(roof, plan, Transform3D.IDENTITY, ChimneySmoke.Hearth.HOME, "a"))
	check(roof.glows.size() == 2, "both stacks smoke: %d" % roof.glows.size())
	var before := roof.glows.map(func(glow: Node3D) -> float: return glow.position.y)
	roof.seat_on(roof.base + 1.5, roof.base)
	for i: int in roof.glows.size():
		check(is_equal_approx(roof.glows[i].position.y, float(before[i]) + 1.5), "smoke %d rises with a crown set on taller walls" % i)
	roof.free()

func hills() -> void:
	var specs: Array[Dictionary] = [{"rect": Rect2(-6.0, -4.0, 12.0, 10.0), "sides": ["bank", "front", "bank", "bank"], "banks": [3.0, 0.0, 3.0, 3.0]}]
	var key := ""
	var top := Vector3.INF
	for at: int in 20:
		key = "a hole %d" % at
		top = Smial.chimney_top(specs, key, 0.0)
		if top != Vector3.INF:
			break
	check(top != Vector3.INF, "a built hill has a stack")
	for part: Array in Smial.build(specs, Vector3(0.0, 0.0, -4.0 - Smial.FACE_OUT), Vector3.FORWARD, {}, key, 0.0):
		if str(part[2]) == "Stonework":
			var mesh: Mesh = part[0]
			check(absf(mesh.get_aabb().end.y - top.y) < 0.15, "its smoke starts at the pot: %.2f, %.2f" % [mesh.get_aabb().end.y, top.y])

func models() -> void:
	var all: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ChimneySmoke.MOUTHS_PATH)), "models")
	check(all.size() > 10, "the house models' chimneys are known: %d" % all.size())
	for path: String in all:
		check(ResourceLoader.exists(path), "%s is there" % path)
		var bounds := AABB()
		var scene: PackedScene = KitLoad.scene(path)
		var found: Array[Array] = []
		var holder: Node = scene.instantiate()
		PortalIcon.model_meshes(holder, Transform3D.IDENTITY, found)
		holder.free()
		for each: Array in found:
			var pose: Transform3D = each[1]
			var mesh: Mesh = each[0]
			bounds = pose * mesh.get_aabb() if bounds.size == Vector3.ZERO else bounds.merge(pose * mesh.get_aabb())
		for mouth: Vector3 in ChimneySmoke.model_mouths(path, Transform3D.IDENTITY):
			check(bounds.grow(0.05).has_point(mouth) and mouth.y > bounds.position.y + bounds.size.y * 0.8, "%s smokes from its top: %s in %s" % [path, mouth, bounds])

func built_in() -> void:
	for row: Array in [["great-house", 3], ["stone-cottage", 1], ["stone-hall", 1]]:
		var plan: Dictionary = JsonFile.fixed("res://data/house_kit/hobbit/%s.json" % row[0])
		var tops := ChimneySmoke.mouths(plan)
		var box := HouseKitCrown.plan_box(plan)
		check(tops.size() == int(row[1]), "%s smokes from each of its chimneys: %d" % [row[0], tops.size()])
		for top: Vector3 in tops:
			check(box.grow(0.05).has_point(top) and top.y > box.position.y + box.size.y * 0.8, "%s: %s is a chimney's top in %s" % [row[0], top, box])

func shells() -> void:
	for known: MapCatalogue in [map, null]:
		var holder := Holder.new()
		holder.catalogue = known
		root.add_child(holder)
		var icon := PortalIcon.new()
		holder.add_child(icon)
		check(icon.place_shell(HouseKitCrown.SHELL_FOLDER + "bree-east-gate-tower.json", null, "Shell"), "the gate tower's shell stands")
		check(icon.glows.size() == (0 if known == null else 1), "its one chimney smokes when its rooms are known: %d" % icon.glows.size())
		holder.free()

class Holder extends Node3D:
	var catalogue: MapCatalogue = null
