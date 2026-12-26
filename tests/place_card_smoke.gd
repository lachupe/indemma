# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	book_checks()
	await ui_and_entrance_checks()
	if not failed:
		print("PASS: Place Card book, inside button, entrance/portal clicks, and single-room lookup passed")
	end_test(1 if failed else 0)

func book_checks() -> void:
	var book: PlaceBook = PlaceBook.load_from()
	check(book.has_place("east-temple") and book.has_place("dwarven-kings-hall") and book.has_place("white-tower"),
		"places.json seeds east-temple, dwarven-kings-hall, and white-tower")
	check(book.title_of("white-tower") == "The White Tower"
		and book.portal_room_of("white-tower") == "112849"
		and book.for_room("113019") == "white-tower"
		and book.for_room("999999", "", "space:stone-walled-corridor-2") == "white-tower"
		and book.for_entrance("112849", "113019", "space:stone-walled-corridor-2") == "white-tower"
		and book.for_entrance("112849", "", "space:unrelated-other").is_empty()
		and book.credit_of("white-tower") == "Indemma (generated art)",
		"white-tower resolves by room, space, and matching portal without mismatching other spaces")
	var art := PlaceArt.new()
	var hall_art: Dictionary = art.for_room("113019", "5857329")
	check(str(hall_art.get("slug", "")) == "white-tower-main-hall"
		and str(hall_art.get("credit", "")) == "Indemma (generated art)"
		and str(art.for_room("999999", "5857329").get("slug", "")) == "white-tower-main-hall",
		"room_art.json maps White Tower main hall by room 113019 and server 5857329")
	check(book.title_of("east-temple") == "The Temple of the East"
		and book.portal_room_of("east-temple") == "5616"
		and book.text_of("east-temple").size() >= 2
		and not book.image_path("east-temple").is_empty(),
		"east-temple has title, portal_room, image and description paragraphs")
	check(book.for_room("119746") == "east-temple"
		and book.for_room("24") == "dwarven-kings-hall"
		and book.for_room("999999").is_empty(),
		"for_room resolves place rooms and returns empty outside places")
	check(book.for_portal_room("5616") == "east-temple"
		and book.for_portal_room("999999").is_empty(),
		"for_portal_room resolves portal rooms")
	check(book.for_entrance("5616", "103161") == "east-temple"
		and book.for_entrance("5616", "900001").is_empty()
		and book.for_entrance("23", "24") == "dwarven-kings-hall"
		and book.for_entrance("5616", "").is_empty() == false,
		"for_entrance resolves instanced portals and single-room entrances without false positives")
	book.register({
		"slug": "test-space-place",
		"name": "Hall of Echoes",
		"space": "echo-space",
		"rooms": [],
		"text": ["Stone arches carry every whisper."],
	})
	check(book.for_room("900002", "", "echo-space") == "test-space-place",
		"for_room resolves places by space key")

func ui_and_entrance_checks() -> void:
	root.size = Vector2i(1400, 900)
	var app := load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)

	app.zones.places.register({
		"slug": "test-space-place",
		"name": "Hall of Echoes",
		"space": "echo-space",
		"rooms": [],
		"image": "res://assets/places/rooms/bm-kings-hall.webp",
		"text": ["Stone arches carry every whisper.", "Few remember who carved them."],
	})

	var map := MapCatalogue.new()
	map.index_room({"room_id": "900001", "server_id": "900001", "name": "Quiet Road",
		"map_position_enu": [-1, 0, 0], "fields": {"terrain": ["ROAD"]}, "exits": {}})
	map.index_room({"room_id": "5616", "server_id": "5616", "name": "Outside the East Temple",
		"map_position_enu": [0, 0, 0], "fields": {"terrain": ["FIELD"]}, "exits": {}})
	map.index_room({"room_id": "103161", "server_id": "103161", "name": "Entrance Hall",
		"map_position_enu": [1, 0, 0], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	map.index_room({"room_id": "23", "server_id": "23", "name": "Granite Corridor",
		"map_position_enu": [0, 2, 0], "fields": {"terrain": ["TUNNEL"]}, "exits": {}})
	map.index_room({"room_id": "24", "server_id": "24", "name": "Dwarven King's Hall",
		"map_position_enu": [0, 3, 0], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	map.index_room({"room_id": "900002", "server_id": "900002", "name": "Echo Chamber",
		"map_position_enu": [2, 0, 0], "fields": {"terrain": ["INDOORS"], "space": ["echo-space"]}, "exits": {}})
	map.room_table.set_exit("5616", "east", {"flags": ["EXIT", "DOOR"], "door_flags": ["CLOSED"], "door_name": "gate", "outgoing": ["103161"]})
	map.room_table.set_exit("5616", "west", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["900001"]})
	map.room_table.set_exit("103161", "west", {"flags": ["EXIT", "DOOR"], "door_flags": ["CLOSED"], "door_name": "gate", "outgoing": ["5616"]})
	map.room_table.set_exit("23", "north", {"flags": ["EXIT", "DOOR"], "door_flags": ["CLOSED"], "door_name": "doors", "outgoing": ["24"]})
	map.room_table.set_exit("24", "south", {"flags": ["EXIT", "DOOR"], "door_flags": ["CLOSED"], "door_name": "doors", "outgoing": ["23"]})
	bake_made_up(map)
	app.catalogue = map

	app.body_view.view("900001")
	app.body_view.stand("900001")
	app.update_room_details()
	await settle(2)
	check(not app.hud.place_button.visible, "outside any place, Place button is hidden")

	app.body_view.view("5616")
	app.body_view.stand("5616")
	app.update_room_details()
	await settle(2)
	check(not app.hud.place_button.visible, "in outer portal room, Place button stays hidden")

	app.body_view.view("103161")
	app.body_view.stand("103161")
	app.update_room_details()
	await settle(2)
	check(app.hud.place_button.visible and app.hud.place_slug == "east-temple",
		"inside East Temple, Place button is visible next to zone/art button")
	check(app.hud.place_button.get_parent() == app.hud.map_row
		and app.hud.place_button.get_index() < app.hud.art_corner.get_index(),
		"Place button sits in map_row beside art_corner")

	app.hud.place_button.pressed.emit()
	await settle(2)
	check(app.zones.place_card.visible
		and app.zones.place_card.title.text == "The Temple of the East"
		and app.zones.place_card.picture.texture != null
		and app.zones.place_card.paragraphs.get_child_count() >= 2,
		"clicking Place button opens PlaceCard with image, title and description")
	app.zones.place_card.dismiss()
	check(not app.zones.place_card.visible, "dismiss closes PlaceCard")

	app.body_view.view("900002")
	app.body_view.stand("900002")
	app.update_room_details()
	await settle(2)
	check(app.hud.place_button.visible and app.hud.place_slug == "test-space-place",
		"space-linked room reveals Place button")

	app.body_view.view("5616")
	app.body_view.stand("5616")
	app.update_room_details()
	app.commands.run_bound("#way menu east", {"dir": "east", "door": "gate", "point": Vector2(300.0, 300.0)})
	var dm: PopupMenu = app.commands.door_menu()
	var place_item: int = _find_menu_item(dm, "Place: The Temple of the East")
	check(place_item >= 0, "entrance door menu offers Place card for East Temple")
	if place_item >= 0:
		dm.id_pressed.emit(dm.get_item_id(place_item))
	await settle(2)
	check(app.zones.place_card.visible and app.zones.place_card.zone == "east-temple",
		"choosing Place from entrance door menu opens East Temple card")
	app.zones.place_card.dismiss()

	app.body_view.view("23")
	app.body_view.stand("23")
	app.update_room_details()
	app.commands.run_bound("#way menu north", {"dir": "north", "door": "doors", "point": Vector2(300.0, 300.0)})
	dm = app.commands.door_menu()
	var hall_item: int = _find_menu_item(dm, "Place: The Dwarven King's Hall")
	check(hall_item >= 0, "entrance door menu offers Place card for single-room Dwarven King's Hall")
	if hall_item >= 0:
		dm.id_pressed.emit(dm.get_item_id(hall_item))
	await settle(2)
	check(app.zones.place_card.visible and app.zones.place_card.zone == "dwarven-kings-hall",
		"choosing Place from single-room entrance opens Dwarven King's Hall card")
	app.zones.place_card.dismiss()

	app.room_menu.show_minimap_context("5616", Vector2(700, 120))
	var ctx_item: int = _find_menu_item(app.room_context, "Place: The Temple of the East")
	check(ctx_item >= 0, "portal room context menu offers Place card")
	if ctx_item >= 0:
		app.room_menu.on_context_item(RoomMenu.PLACE_CARD)
	await settle(2)
	check(app.zones.place_card.visible and app.zones.place_card.zone == "east-temple",
		"room context menu opens Place card for portal room")
	app.zones.place_card.dismiss()
	app.room_context.hide()

	app.zones.places.clear_cache()
	app.hud.info.place_art.clear_cache()
	app.hud.minimap.show_map(null, null)
	app.catalogue = null
	app.queue_free()
	await settle(3)

func _find_menu_item(menu: PopupMenu, label: String) -> int:
	if menu == null:
		return -1
	for i: int in range(menu.item_count):
		if menu.get_item_text(i) == label:
			return i
	return -1
