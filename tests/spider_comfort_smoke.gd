# tier: fast
extends "res://tests/test_support.gd"

# Settings > Comfort > Spiders as ladybirds (FEAT.10, SpiderComfort; the user's decisions of 2026-10-17).
#
#   ./run.sh --headless --script tests/spider_comfort_smoke.gd
#
# The mob database says who is a spider (race "spider", with its source), a weaver and a player called Spider are not.
# A forest spider in the room is drawn as the ladybird when the switch goes on, at the same height and place, with its
# plate, its id and its click untouched, and as its own body again when it goes off; one coming in meanwhile is the
# ladybird at once. A cobweb is vines and back, hanging cocoons vines and those on the floor mist, the dark woods' webs
# vines, a web across a way a plain mist veil. On the explorer (no map): the switch is in Settings > Comfort, off as
# shipped; a profile's preference turns it on, the check turns it off and keeps that in the profile's prefs, and a
# profile made from another takes it with its settings.

var failed: bool = false
var link: MumeLink
var chars: RoomChars
var occupants: RoomOccupants
var database: MobDatabase

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	SpiderComfort.ladybirds = false
	database_checks()
	await figure_checks()
	prop_checks()
	await explorer_checks()
	ProfilesController.switch_spiders(false, null, null)
	database.queue_free()
	await settle(2)
	print("spider comfort smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func database_checks() -> void:
	database = MobDatabase.new()
	root.add_child(database)
	check(database.load_file(), "the mob database loads")
	for name: String in ["forest spider", "A huge, poisonous spider", "Mormaeg the Spider", "black widow", "tarantula"]:
		check(SpiderComfort.is_spider(database, {"name": name, "type": "npc"}), "%s is a spider by the database" % name)
	for name: String in ["An ancient weaver", "a small centipede", "a magpie"]:
		check(not SpiderComfort.is_spider(database, {"name": name, "type": "npc"}), "%s is not a spider" % name)
	check(not SpiderComfort.is_spider(database, {"name": "forest spider", "type": "player"}), "a player is never swapped")
	check(not SpiderComfort.is_spider(null, {"name": "forest spider", "type": "npc"}), "no database, nobody is a spider")
	# Every spider's race says where it came from.
	var sourced: bool = true
	var count: int = 0
	for key: String in database.imported:
		var entry: Dictionary = database.imported[key]
		if str(entry.get("race", "")) == SpiderComfort.SPIDER_RACE:
			count += 1
			var sides: Variant = (entry.get("sources", {}) as Dictionary).get("sides", {})
			sourced = sourced and sides is Dictionary and not str((sides as Dictionary).get("race", "")).is_empty()
	check(count >= 16 and sourced, "the database's %d spiders each name the source of their race" % count)

## The model a figure's body was built from (RigPool keeps it with the body), or "" without a body.
static func body_path(view: EntityView) -> String:
	if view == null or view.model == null or not view.model.has_meta(RigPool.PRISTINE):
		return ""
	return (view.model.get_meta(RigPool.PRISTINE) as RigPool.Pristine).path

func bodied(most: float = 8.0) -> void:
	await await_until(func() -> bool:
		for id: int in occupants.views:
			if body_path(occupants.views[id]).is_empty():
				return false
		return true, most, "the bodies")
	await create_timer(0.3).timeout

func figure_checks() -> void:
	check(ResourceLoader.exists(SpiderComfort.LADYBIRD_MODEL), "the ladybird model is there")
	link = MumeLink.new()
	chars = RoomChars.new()
	chars.listen(link)
	occupants = RoomOccupants.new()
	occupants.database = database
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 6), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	link.receive('Room.Chars.Add {"id":4,"name":"a forest spider","type":"npc","position":"standing"}')
	link.receive('Room.Chars.Add {"id":5,"name":"a magpie","type":"npc","position":"standing"}')
	await bodied()
	var spider: EntityView = occupants.views.get(4)
	var magpie: EntityView = occupants.views.get(5)
	var own: String = body_path(spider)
	var bird: String = body_path(magpie)
	var height: float = spider._height
	var plate: String = spider.plate.label.text
	check(not own.is_empty() and own != SpiderComfort.LADYBIRD_MODEL, "off: the spider is its own body (%s)" % own.get_file())
	ProfilesController.switch_spiders(true, self, occupants)
	await bodied()
	check(occupants.views.get(4) == spider and body_path(spider) == SpiderComfort.LADYBIRD_MODEL,
		"on: the same figure, drawn as the ladybird (%s)" % body_path(spider).get_file())
	check(is_equal_approx(spider._height, height), "at the spider's height (%.2f, was %.2f)" % [spider._height, height])
	check(spider.plate.label.text == plate and plate.to_lower().contains("spider"), "its plate keeps MUME's words: %s" % spider.plate.label.text)
	check(body_path(magpie) == bird, "the magpie is left as it was")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(spider.global_position + Vector3(0, 3, 6), spider.global_position)
	await settle(2)
	var spot: Vector2 = camera.unproject_position(spider.global_position + Vector3.UP * spider._height * 0.5)
	check(occupants.figure_at(spot, camera) == 4, "still picked by a click where it stands")
	camera.queue_free()
	link.receive('Room.Chars.Add {"id":6,"name":"a tiny spider","type":"npc","position":"standing"}')
	await bodied()
	check(body_path(occupants.views.get(6)) == SpiderComfort.LADYBIRD_MODEL, "one coming in while on is the ladybird at once")
	ProfilesController.switch_spiders(false, self, occupants)
	await bodied()
	check(body_path(spider) == own and is_equal_approx(spider._height, height), "off again: its own body back")
	occupants.queue_free()
	chars.free()
	link.free()
	await settle(2)

## The colour of the first mesh under `node` that has a material, or a clear colour.
static func first_colour(node: Node) -> Color:
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_view := child as MeshInstance3D
		var surface: Material = mesh_view.material_override if mesh_view.material_override != null else mesh_view.get_surface_override_material(0)
		if surface is StandardMaterial3D:
			return (surface as StandardMaterial3D).albedo_color
	return Color(0, 0, 0, 0)

func prop_checks() -> void:
	var web := RoomObjectView.new()
	root.add_child(web)
	web.build("cobweb")
	var silk: Color = first_colour(web)
	check(web.is_in_group(SpiderComfort.GROUP) and silk.a < 0.9, "a cobweb is silk, and answers the switch")
	var hanging := RoomObjectView.new()
	root.add_child(hanging)
	hanging.build("cocoon")
	var floor := RoomObjectView.new()
	root.add_child(floor)
	floor.build("cocoon", "ground")
	var trunks := MultiMeshInstance3D.new()
	trunks.multimesh = MultiMesh.new()
	trunks.multimesh.mesh = TerrainDressing.webs_mesh()
	trunks.add_to_group(SpiderComfort.GROUP)
	root.add_child(trunks)
	check(trunks.multimesh.mesh == TerrainDressing.web_mesh(), "off: the woods' webs are webs")
	check(WayObject.web_material().albedo_color.is_equal_approx(Color(WayObject.WEB_COLOUR, WayObject.WEB_ALPHA)), "off: a web across a way is the web's grey")
	check(WayObject.web_material().albedo_texture == WayObject.web_material().get_meta(&"strands"), "off: a web across a way is drawn in strands")
	check(clear_share(WayLooks.web_strands_image()) > 0.6, "off: one sees between the web's strands, never a plain sheet")
	ProfilesController.switch_spiders(true, self, null)
	check(first_colour(web).is_equal_approx(SpiderComfort.VINE_COLOUR), "on: the cobweb is vines")
	check(first_colour(hanging).is_equal_approx(SpiderComfort.VINE_COLOUR), "on: hanging cocoons are vines")
	check(first_colour(floor).is_equal_approx(SpiderComfort.MIST_COLOUR), "on: cocoons on the floor are mist")
	check(trunks.multimesh.mesh == TerrainDressing.vine_mesh(), "on: the woods' webs are vines")
	check(WayObject.web_material().albedo_color.is_equal_approx(SpiderComfort.MIST_COLOUR), "on: a web across a way is mist")
	check(WayObject.web_material().albedo_texture == null, "on: the mist is a plain veil, no strands")
	var later := RoomObjectView.new()
	root.add_child(later)
	later.build("cobweb")
	check(first_colour(later).is_equal_approx(SpiderComfort.VINE_COLOUR), "on: a cobweb built now is vines")
	ProfilesController.switch_spiders(false, self, null)
	check(first_colour(web).is_equal_approx(silk), "off again: the cobweb is silk")
	check(trunks.multimesh.mesh == TerrainDressing.web_mesh(), "off again: the woods' webs are webs")
	for node: Node in [web, hanging, floor, trunks, later]:
		node.queue_free()

func clear_share(image: Image) -> float:
	var clear: int = 0
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			clear += 1 if image.get_pixel(x, y).a < 0.05 else 0
	return float(clear) / (image.get_width() * image.get_height())

func explorer_checks() -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle(4)
	var registry: MenuRegistry = app.hud.menu.registry
	var line: String = "Settings › " + SettingsWindow.GAMEPLAY + " › " + SpiderComfort.LABEL
	check(line in registry.tree() and registry.id_at(line) == &"game.spiders_as_ladybirds", "%s is there" % line)
	var entry: MenuRegistry.Entry = registry.find(&"game.spiders_as_ladybirds")
	check(entry != null and not bool(entry.state.call()), "off as shipped")
	if entry == null or app.profiles == null:
		app.queue_free()
		return
	var profile: Dictionary = app.profiles.create({"name": "Arachne", "race": "man", "class": "warrior"})
	check(not profile.is_empty(), "a profile is made: %s" % app.profiles.error)
	profile["prefs"][SpiderComfort.PREF] = true
	app.profiles_controller.apply_profile(profile)
	await settle(2)
	check(bool(entry.state.call()) and SpiderComfort.ladybirds, "the profile's preference turns it on")
	entry.action.call()
	check(not SpiderComfort.ladybirds and app.profile["prefs"].get(SpiderComfort.PREF, null) == false,
		"the check turns it off and keeps that in the profile")
	entry.action.call()
	var copy: Dictionary = app.profiles.create({"name": "Copied", "race": "man", "class": "warrior"})
	check(app.profiles.copy_groups(copy, str(app.profile.get("slug", "")), [ProfileStore.GROUP_SETTINGS]) == OK
		and bool(copy["prefs"].get(SpiderComfort.PREF, false)), "a profile made from it takes it with its settings")
	ProfilesController.switch_spiders(false, null, null)
	app.queue_free()
	await settle(2)
