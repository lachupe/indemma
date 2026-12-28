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
	check(home[0].mesh == home[1].mesh and home[0].material_override == home[1].material_override, "all plumes share one mesh and one material")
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
