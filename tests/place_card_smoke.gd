# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const POINT := Vector2(300, 300)

var failed: bool = false
var app: MapExplorer
var map := MapCatalogue.new()

func run() -> void:
	root.size = Vector2i(1400, 900)
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = OfflineLink.new()
	root.add_child(app)
	await settle(5)
	make_map()
	app.catalogue = map
	app.zones.places = make_book()
	check_registration()
	check_rooms()
	check_portals()
	check_displayed_entrance()
	check_discovery()
	check_profile_reset()
	app.zones.places.clear_cache()
	app.hud.info.place_art.clear_cache()
	app.hud.minimap.show_map(null, null)
	app.catalogue = null
	app.queue_free()
	await settle(3)
	if not failed:
		print("PASS: Place cards follow stable room keys, portals and discovered ways")
	end_test(1 if failed else 0)

func add_room(id: String, server: String, x: int, y: int) -> void:
	map.index_room({"room_id": id, "server_id": server, "name": "Room " + id,
		"map_position_enu": [x, y, 0], "fields": {"terrain": ["ROAD" if id == "100" else "INDOORS"]}, "exits": {}})

func add_way(id: String, dir: String, target: String, hidden: bool = false) -> void:
	map.room_table.set_exit(id, dir, {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"] if hidden else [], "door_name": "gate", "outgoing": [target]})

func make_map() -> void:
	add_room("100", "900", 0, 0)
	add_room("10", "110", 0, 8)
	add_room("11", "111", 0, 9)
	add_room("20", "120", 8, 0)
	add_room("30", "130", -8, 0)
	add_room("40", "100", 0, -1)
	add_way("100", "north", "10")
	add_way("10", "south", "100")
	add_way("10", "north", "11")
	add_way("11", "south", "10")
	add_way("100", "east", "20")
	add_way("20", "west", "100")
	add_way("100", "west", "30")
	add_way("30", "east", "100")
	add_way("100", "south", "40", true)
	add_way("40", "north", "100", true)
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"space:mill": {"rooms": ["10", "11"], "front": "100 north", "origin": "hand", "display": "instance"},
		"space:forge": {"rooms": ["20"], "front": "100 east", "origin": "hand", "display": "instance"},
		"space:barn": {"rooms": ["30"], "front": "100 west", "origin": "hand", "display": "instance"}}))
	bake_made_up(map)

func make_book() -> PlaceBook:
	var book := PlaceBook.new()
	book.loader = func(_path: String, ready: Callable) -> void:
		ready.call(ImageTexture.create_from_image(ZoneMap.new(0, 0, 4, 4).image()))
	check(book.register({"slug": "mill", "name": "Mill", "space": "space:mill", "rooms": ["mume:110"],
		"approaches": [{"room": "mume:900", "dir": "north", "to": "mume:110"}],
		"image": "res://mill.webp", "text": ["A waterwheel turns.", "The mill grinds rye."]}), "register the mill")
	check(book.register({"slug": "forge", "name": "Forge", "space": "space:forge", "rooms": ["mume:120"],
		"approaches": [{"room": "mume:900", "dir": "east", "to": "mume:120"}],
		"image": "res://forge.webp", "text": ["The hearth glows."]}), "register the forge")
	check(book.register({"slug": "hall", "name": "Hall", "rooms": ["mume:100"],
		"approaches": [{"room": "mume:900", "dir": "south", "to": "mume:100"}],
		"image": "res://hall.webp", "text": ["A feast awaits."]}), "register a single room")
	check(book.register({"slug": "hut", "name": "Hut", "rooms": ["mume:510", "mume:511"],
		"image": "res://hut.webp", "text": ["A small hearth."]}), "register a cluster without a mapped portal")
	return book

func check_registration() -> void:
	var book := PlaceBook.new()
	var entry: Dictionary[String, Variant] = {"slug": "mill", "name": "Mill", "rooms": ["mume:110", "mume:111"],
		"image": "res://mill.webp", "text": ["A waterwheel turns."], "approaches": [
			{"room": "mume:900", "dir": "north", "to": "mume:110"},
			{"room": "mume:901", "dir": "east", "to": "mume:111"}]}
	check(book.register(entry), "one place can have two approaches")
	check(book.for_entrance("mume:900", "north", "mume:110") == "mill" and book.for_entrance("mume:901", "east", "mume:111") == "mill",
		"both approaches lead to the same place")
	check(not book.register(entry), "duplicate slug refused")
	check(not book.register({"slug": "second", "name": "Second", "rooms": ["mume:112", "mume:111"], "image": "res://second.webp", "text": ["Another."]}),
		"two places cannot claim a room")
	var other: Dictionary[String, Variant] = {"slug": "third", "name": "Third", "rooms": ["mume:112"], "image": "res://third.webp", "text": ["Another."],
		"approaches": [{"room": "mume:901", "dir": "east", "to": "mume:112"}]}
	check(not book.register(other), "two places cannot claim the same direction from a room")
	other["approaches"] = [{"room": "mume:902", "dir": "east", "to": "mume:112"}, {"room": "mume:902", "dir": "east", "to": "mume:112"}]
	check(not book.register(other), "a place cannot repeat its own approach")
	check(book.for_room("mume:112").is_empty() and book.for_approach("mume:902", "east").is_empty() and book.for_approach("mume:901", "east") == "mill",
		"failed registrations leave all indexes intact")

func stand(id: String) -> void:
	app.body_view.view(id)
	app.body_view.stand(id)
	app.update_room_details()

func check_rooms() -> void:
	stand("100")
	check(not app.hud.place_button.visible, "a map ID equal to the hall's server number never opens the hall")
	stand("11")
	check(app.hud.place_button.visible and app.hud.place_slug == "mill", "an unlisted room in the instance has its place")
	app.hud.place_button.pressed.emit()
	var card: ZoneCard = app.zones.place_card
	check(card.visible and card.title.text == "Mill" and card.picture.texture != null and card.paragraphs.get_child_count() == 2,
		"the Place button opens picture and lore")
	card.dismiss()
	stand("40")
	check(app.hud.place_button.visible and app.hud.place_slug == "hall", "a single mapped room has its place")
	app.room_menu.show_minimap_context("40", POINT)
	choose(app.room_context, "Place: Hall", "hall")
	for server: int in [510, 511]:
		app.show_mume_room({"id": server, "name": "A little room"})
		check(app.hud.place_button.visible and app.hud.place_slug == "hut", "live unmapped rooms resolve by their stable server key")
	app.show_mume_room({"id": 40, "name": "Another room"})
	check(not app.hud.place_button.visible, "live data never resolves via a map ID")

func check_portals() -> void:
	stand("100")
	var book: PlaceBook = app.zones.places
	check(book.for_entrance("mume:900", "north", "mume:111", "space:mill").is_empty(), "a different target in the same space is refused")
	check(book.for_entrance("mume:900", "north", "mume:110", "space:forge").is_empty(), "a mismatched space is refused")
	check(book.for_entrance("mume:900", "south", "mume:100", "space:forge").is_empty(), "a room-only place cannot label another portal")
	check(map.layout.portals_from("100").size() >= 3, "the crossroads has multiple portals")
	check(app.zones.place_for_context_room(map, "100").is_empty(), "there is no arbitrary default at a crossroads")
	choose(way_menu("north"), "Place: Mill", "mill")
	choose(way_menu("east"), "Place: Forge", "forge")
	no_place(way_menu("west"), "a portal without a card borrows none")
	app.room_menu.show_minimap_context("100", POINT)
	check(item_id(app.room_context, "Place: Mill (north)") >= 0, "the room menu distinguishes approaches by direction")
	choose(app.room_context, "Place: Forge (east)", "forge")
	check(app.body_view.body_room == "100" and app.body_view.current == "100", "reading leaves both the view and body in place")

func check_displayed_entrance() -> void:
	stand("10")
	app.body_view.view("100")
	app.update_room_details()
	app.hud.info.exit_clicked.emit("north", "gate", true, false, MOUSE_BUTTON_RIGHT)
	choose(app.commands.door_menu(), "Place: Mill", "mill")
	stand("100")
	app.body_view.view("10")
	app.update_room_details()
	app.hud.info.exit_clicked.emit("north", "gate", true, false, MOUSE_BUTTON_RIGHT)
	no_place(app.commands.door_menu(), "an exit in a viewed room never borrows the body's entrance")
	var ways: Array[Dictionary] = [{"direction": "down", "flags": PackedStringArray(["deathtrap"])}]
	app.hud.info.show_exits(ways)
	app.hud.info.exit_clicked.emit("down", "", false, true, MOUSE_BUTTON_LEFT)
	check(app.hud.info.notice.visible and app.hud.info.notice.text.contains("death trap"), "a left click on a death trap exit asks first")
	app.show_mume_room({"name": "Unmapped hall"})
	app.hud.info.exit_clicked.emit("north", "gate", true, false, MOUSE_BUTTON_RIGHT)
	no_place(app.commands.door_menu(), "an unmapped live panel cannot show the previous mapped entrance")
	stand("100")

func check_discovery() -> void:
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("100")
	policy.visit("40")
	no_place(way_menu("north"), "a visible way cannot name an unvisited interior")
	no_place(way_menu("south"), "a typed direction cannot reveal an unfound secret")
	app.room_menu.show_minimap_context("100", POINT)
	no_place(app.room_context, "even a visited destination cannot reveal a hidden way")
	policy.learn("100", "south")
	choose(way_menu("south"), "Place: Hall", "hall")
	app.room_menu.show_minimap_context("100", POINT)
	choose(app.room_context, "Place: Hall", "hall")
	var menu: PopupMenu = way_menu("south")
	var action: int = item_id(menu, "Place: Hall")
	policy.configure(map, {}, true)
	if action >= 0:
		menu.id_pressed.emit(action)
	check(not app.zones.place_card.visible, "choosing a stale way rechecks the active character's knowledge")
	menu.hide()

func check_profile_reset() -> void:
	DiscoveryPolicy.of(map).configure(map, {}, false)
	stand("100")
	app.zones.open_place_card("mill")
	var menu: PopupMenu = way_menu("north")
	var action: int = item_id(menu, "Place: Mill")
	check(action >= 0 and app.zones.place_card.visible, "the current profile knows the mill")
	app.profile["mode"] = "explorer"
	app.discovery.refresh_discovery(true)
	check(not app.zones.place_card.visible and app.zones.place_card.zone.is_empty(), "a profile reset dismisses old lore and invalidates the image request")
	check(not menu.visible and menu.item_count == 0, "a profile reset removes the old door choices")
	if action >= 0:
		menu.id_pressed.emit(action)
	check(not app.zones.place_card.visible, "a queued menu click cannot reopen the previous character's card")

func way_menu(dir: String) -> PopupMenu:
	app.commands.run_bound("#way menu " + dir, {"point": POINT})
	return app.commands.door_menu()

func item_id(menu: PopupMenu, label: String) -> int:
	for i: int in range(menu.item_count):
		if menu.get_item_text(i) == label:
			return menu.get_item_id(i)
	return -1

func no_place(menu: PopupMenu, message: String) -> void:
	for i: int in range(menu.item_count):
		check(not menu.get_item_text(i).begins_with("Place: "), message)
	menu.hide()

func choose(menu: PopupMenu, label: String, slug: String) -> void:
	var action: int = item_id(menu, label)
	check(action >= 0, "menu offers " + label)
	if action >= 0:
		menu.id_pressed.emit(action)
	check(app.zones.place_card.visible and app.zones.place_card.zone == slug, "the chosen menu entry opens " + slug)
	app.zones.place_card.dismiss()
	menu.hide()
