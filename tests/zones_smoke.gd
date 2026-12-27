# tier: fast
extends "res://tests/test_support.gd"

# The Zones on the zoomed-out map (FEAT.6 b-e; the decisions with the user, 2026-10-16, in FEAT.6.md), synthetic, no map:
#   - the Zone map (ZoneMap): each cell the Zone of its nearest room, none past the tint's reach; the vote the land
#     draws the borders by and the pointer is told its Zone by; rooms added later; the shader's wander to the bit;
#   - the Zone card (ZoneCard): the painting with its credit, the description; the text alone without a painting;
#   - Discovery: the rooms not entered lay no Zone (ZoneController.laid()), so an unfound Zone has no cell;
#   - the Zones found (ProfileKnowledge.record_zone(), ZoneController.room_entered(), count_found()): the notice once per
#     Zone and only in Discovery mode, the Zones of rooms found before counted silently;
#   - data/zones/zones.json: all 43 of the map's areas, each 120-200 words in three paragraphs, no spoiler words;
#   - world_terrain.gdshader declares the uniforms WorldTerrain hands it.
#
#   ./run.sh --headless --script tests/zones_smoke.gd

var failed: bool = false

## The map's 43 areas (adra.xml), as the map names them.
const AREAS: PackedStringArray = ["the Old East Road", "the Lorien Surroundings", "the Road to Tharbad",
	"the Ancient Broken Road", "the Northern Anduin Vale", "Eregion", "Moria", "Dunland", "Fangorn", "the Ettenmoors",
	"the Shire", "Southern Mirkwood", "the Misty Mountains", "the Old Forest Road", "the Lhun Valley",
	"the Road to Fornost", "the Trollshaws", "the Road to Grey Havens", "the Central Anduin Vale", "the Tower Hills",
	"Lorien", "Emyn-nu-Fuin", "the Gladden Fields", "the Redhorn Pass", "the Grey Havens", "Dol Guldur", "Goblin-town",
	"Rohan", "the Swanfleet", "Tharbad", "Fornost", "the Midgewaters", "Weathertop", "the Troll Warrens",
	"the Barrow-downs", "Bree", "Ost-in-Edhil", "the Old Forest", "Rivendell", "Isengard", "Angmar", "Valinor",
	"the Blue Mountains"]

func run() -> void:
	zone_map()
	hover_and_pick()
	card()
	discovery()
	prepared_guard()
	found()
	await notice_clearance()
	descriptions()
	shader()
	if not failed:
		print("PASS: the Zones: their map, hover and pick zoomed out, the card, Discovery and the found notices")
	end_test(1 if failed else 0)

func zone_map() -> void:
	# A box of 40 x 20 cells, west -10, north 5; a room of Zone 1 at (0, 0), one of Zone 2 at (6, 0), 2 x 1 cells.
	var made := ZoneMap.new(-10, 5, 40, 20)
	var rects := PackedVector2Array([Vector2(-0.5, -0.5), Vector2(1, 1), Vector2(5.5, -0.5), Vector2(2, 1)])
	made.add(rects, PackedByteArray([1, 2]))
	check(made.at_cell(0, 0) == 1 and made.at_cell(6, 0) == 2 and made.at_cell(7, 0) == 2, "a room's own cells are its Zone")
	check(made.at_cell(2, 0) == 1 and made.at_cell(4, 0) == 2 and made.at_cell(1, 1) == 1, "a cell takes its nearest room's Zone")
	check(made.at_cell(0, 2) == 1 and made.at_cell(0, 3) == 0 and made.at_cell(-3, 0) == 0 and made.at_cell(10, 0) == 0,
		"none past the tint's reach (%.0f cells)" % ZoneMap.REACH)
	check(made.at_cell(100, 0) == 0 and made.at_cell(0, 6) == 0, "none outside the box")
	check(made.image().get_width() == 40 and made.image().get_height() == 20 and made.image().get_pixel(10, 5).r8 == 1,
		"the image has a byte a cell, north row first")
	# The vote: a point deep in a Zone is it; between the two rooms the border runs where the shares meet.
	check(made.zone_at(Vector2(0, 0)) == 1 and made.zone_at(Vector2(6.5, 0)) == 2, "the vote is the Zone at its rooms")
	# Two Zones side by side (cells 0..2 and 3..5): the border lies between their cells, where the shares meet; rooms
	# further apart than twice the reach leave a strip of no Zone between them, as the tint would.
	var near := ZoneMap.new(-10, 5, 40, 20)
	near.add(PackedVector2Array([Vector2(-0.5, -0.5), Vector2(1, 1), Vector2(3.5, -0.5), Vector2(2, 1)]), PackedByteArray([1, 2]))
	var closest: float = 1.0
	for step: int in range(21):
		var middle: Array = near.vote(Vector2(2.0 + step * 0.05, 0.0))
		closest = minf(closest, float(middle[1]) - float(middle[3]))
	check(near.zone_at(Vector2(1.5, 0.0)) == 1 and int(near.vote(Vector2(3.0, 0.0))[0]) == 2 and closest < 0.1,
		"the border lies between the two Zones' cells, the shares meeting there")
	check(made.at_cell(3, 0) == 0, "rooms far apart leave land of no Zone between them")
	var along: Array = []
	for step: int in range(5):
		along.append(float(made.vote(Vector2(2.0 + step * 0.25, 0.3))[1]))
	check(along.all(func(share: float) -> bool: return share > 0.2 and share <= 1.0), "the vote's shares run smooth")
	check(made.zone_at(Vector2(0, 8)) == 0, "no Zone far from the rooms")
	# A room added later takes what is nearer it.
	made.add(PackedVector2Array([Vector2(1.5, 1.5), Vector2(1, 1)]), PackedByteArray([3]))
	check(made.at_cell(2, 2) == 3 and made.at_cell(0, 0) == 1, "a room added takes the cells nearer it, no others")
	# The shader's wander to the bit (edge_wander.gdshaderinc).
	var w: Vector2 = ZoneMap.wander(Vector2(12.25, -7.5)) - Vector2(12.25, -7.5)
	check(absf(w.x) <= ZoneMap.WANDER * 0.5 and absf(w.y) <= ZoneMap.WANDER * 0.5 and w != Vector2.ZERO,
		"the point wanders as the shader moves it, a little")

func controller() -> ZoneController:
	var zones := ZoneController.new(null, ZoneBook.load_from())
	var made := ZoneMap.new(-10, 5, 40, 20)
	made.add(PackedVector2Array([Vector2(-0.5, -0.5), Vector2(1, 1)]), PackedByteArray([zones.book.number_of("shire")]))
	zones.adopt(made, "test", 0)
	return zones

func hover_and_pick() -> void:
	var zones: ZoneController = controller()
	check(zones.zone_for(Vector2(0, 0), 0.0).is_empty(), "at a play distance (amount 0) no Zone is under the pointer")
	check(zones.zone_for(Vector2(0, 0), 0.4) == "shire", "zoomed out the Zone is under the pointer")
	check(zones.zone_for(Vector2(0, 9), 0.4).is_empty() and zones.zone_for(Vector2.INF, 0.4).is_empty(),
		"nothing over land of no Zone, nor over a window (no land)")
	zones.hover("shire", Vector2(100, 100))
	check(zones.tip.visible and zones.tip.text == "The Shire" and zones.tip.position == Vector2(100, 100) + ZoneController.TIP_OFFSET,
		"a Zone hovered: its name by the pointer")
	zones.hover("", Vector2.ZERO)
	check(not zones.tip.visible and zones.hovered.is_empty(), "none hovered: no name")
	check(zones.zone_under(Vector2(100, 100)).is_empty(), "without the explorer no Zone is picked")
	zones.open_card("shire")
	check(zones.card.visible and zones.card.zone == "shire", "a Zone's card opens")
	zones.card.free()
	zones.notice.free()
	zones.tip.free()

func card() -> void:
	var book := ZoneBook.load_from()
	check(OS.get_environment(ZoneBook.IMAGES_ENV) != "" or ZoneBook.load_from().images_folder == ZoneBook.PACK_FOLDER,
		"without MUME_AREA_IMAGES the paintings come from the store pack zones (FEAT.439)")
	book.images_folder = ""
	var shown := ZoneCard.new()
	shown.show_zone(book, "shire")
	check(shown.visible and shown.title.text == "The Shire" and not shown.painting_column.visible,
		"without the paintings: the text alone")
	check(shown.text().contains("hills") and shown.paragraphs.get_child_count() == 3, "the description's three paragraphs")
	# A folder of MMapper's assets with the painting in areas/.
	var folder: String = ProjectSettings.globalize_path(test_path("zones_paintings"))
	DirAccess.make_dir_recursive_absolute(folder.path_join("areas"))
	var image := Image.create_empty(8, 12, false, Image.FORMAT_RGB8)
	image.fill(Color(0.5, 0.6, 0.4))
	image.save_jpg(folder.path_join("areas").path_join("shire.jpg"))
	book.images_folder = folder
	shown.show_zone(book, "shire")
	check(shown.painting_column.visible and shown.picture.texture != null and shown.credit.text == book.credit and not book.credit.is_empty(),
		"with the painting: credited under it")
	check(shown.body.get_child(0) == shown.painting_column and shown.body.get_child(1) == shown.scroll
		and shown.painting_column.get_child(0) == shown.picture and shown.painting_column.get_child(1) == shown.credit,
		"the painting on the left, the text on the right (the user, 2026-10-16)")
	check(is_equal_approx(shown.scroll.custom_minimum_size.y, shown.picture.custom_minimum_size.y + shown.credit_height()),
		"the text column as tall as the painting with its credit: the two start and end level")
	check(shown.text().begins_with("The Shire\n%s\n" % book.credit), "the card reads title, credit, words")
	check(is_equal_approx(shown.picture.custom_minimum_size.x / shown.picture.custom_minimum_size.y, 8.0 / 12.0), "the painting keeps its shape")
	check(book.painting_path("bree").is_empty() and book.painting("bree") == null, "a Zone with no painting there has none")
	# Beside the room panel, never over it.
	var panel := Rect2(10, 40, 300, 500)
	shown.place_beside(panel, Vector2(1600, 900))
	check(not Rect2(shown.position, shown.extent()).intersects(panel) and shown.position.x >= panel.end.x
		and shown.position.x + shown.extent().x <= 1600.0 and shown.position.y + shown.extent().y <= 900.0,
		"beside the room panel, at its right, on the screen")
	# The user's screen (1916 x 1157) with the room panel 720 wide: the painting tall, the whole card beside the panel.
	shown.place_beside(Rect2(0, 160, 720, 900), Vector2(1916, 1157))
	check(shown.position.x >= 720.0 and shown.position.x + shown.extent().x <= 1916.0 and shown.position.y + shown.extent().y <= 1157.0
		and shown.picture.custom_minimum_size.y >= 500.0, "on a wide screen the painting stays tall beside the panel (%s)" % shown.extent())
	# A narrow screen: the painting gives way, the text keeps its width.
	shown.place_beside(Rect2(0, 40, 600, 600), Vector2(1280, 720))
	check(shown.position.x >= 600.0 and shown.position.x + shown.extent().x <= 1280.0 + 0.5, "on a narrow screen the painting shrinks to fit (%s)" % shown.extent())
	check(not shown.stacked, "with room for both, the painting stays at the left of the text")
	# FEAT.437 slice 8: too narrow beside the panel for both: the painting over the text, its credit with it, the name first.
	shown.place_beside(Rect2(0, 40, 400, 600), Vector2(900, 720))
	check(shown.stacked and shown.body.vertical and shown.body.get_child(0) == shown.painting_column
		and shown.painting_column.get_child(1) == shown.credit and shown.text().begins_with("The Shire\n%s" % book.credit),
		"narrow: the painting with its credit over the text, the name first")
	check(shown.position.x >= 400.0 and shown.position.x + shown.extent().x <= 900.5 and shown.position.y + shown.extent().y <= 720.5
		and shown.picture.custom_minimum_size.x <= ZoneCard.TEXT_WIDTH + 0.5, "narrow: the stacked card fits beside the panel (%s)" % shown.extent())
	shown.place_beside(Rect2(0, 40, 600, 600), Vector2(1280, 720))
	check(not shown.stacked and not shown.body.vertical, "with room again, side by side again")
	shown.place_beside(Rect2(1250, 40, 300, 500), Vector2(1600, 900))
	check(not Rect2(shown.position, shown.extent()).intersects(Rect2(1250, 40, 300, 500)), "at its left where the right has no room")
	check(shown.dismiss() and not shown.visible and not shown.dismiss(), "closes once")
	shown.free()
	DirAccess.remove_absolute(folder.path_join("areas").path_join("shire.jpg"))
	DirAccess.remove_absolute(folder.path_join("areas"))
	DirAccess.remove_absolute(folder)
	check(ZoneBook.key_of("the Old East Road") == "old-east-road" and ZoneBook.key_of("Emyn-nu-Fuin") == "emyn-nu-fuin"
		and ZoneBook.key_of("The Shire") == "shire", "the names normalised as the paintings are (A.11)")

## A map of four rooms in two Zones: 1 and 2 in the Shire, 3 and 4 in Bree, a cell apart.
func little_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var areas: Array[String] = ["the Shire", "the Shire", "Bree", "Bree"]
	for index: int in range(4):
		map.index_room({"room_id": str(index + 1), "server_id": "", "name": "Room %d" % (index + 1), "attributes": {},
			"map_position_enu": [index * 3, 0, 0], "fields": {"terrain": ["FIELD"], "area": [areas[index]]}, "exits": {}})
	return map

func discovery() -> void:
	var map: MapCatalogue = little_map()
	var book := ZoneBook.load_from()
	var ids := PackedStringArray(["1", "2", "3", "4"])
	var rows: ZoneController.Rows = ZoneController.lay(map, ids, book)
	var visited: Dictionary[String, bool] = {"1": true}
	var numbers: PackedByteArray = ZoneController.laid(rows, visited, false)[1]
	check(numbers[0] == book.number_of("shire") and numbers[2] == book.number_of("bree"), "with the mode off every room lays its Zone")
	numbers = ZoneController.laid(rows, visited, true)[1]
	check(numbers[0] != 0 and numbers[1] == 0 and numbers[2] == 0 and numbers[3] == 0, "in Discovery mode only the rooms entered")
	var made: ZoneMap = ZoneController.build(Rect2i(-5, 5, 30, 10), ZoneController.laid(rows, visited, true))
	check(made.counts().has(book.number_of("shire")) and not made.counts().has(book.number_of("bree")),
		"an unfound Zone has no cell: no border, hover, name or card")

func prepared_guard() -> void:
	var map: MapCatalogue = little_map()
	map.room_table.set_field("2", "mobflag", ["SHOP"])
	var book := ZoneBook.load_from()
	var result: Dictionary = StartupWatch.prepared(StartupWatch.load_result(map, MapOverlay.new(), "", ""), book)
	check(StartupWatch.prepared_fits(result) and texts_of(result).has("Room 2"), "a result prepared for the layout it commits with fits")
	map.room_table.set_name_of("2", "The Shop")
	check(texts_of(StartupWatch.committed(result, book)).has("Room 2"), "while the layout is the one prepared for, its candidates are kept")
	map.layout.version += 1
	check(not StartupWatch.prepared_fits(result), "a layout moved after the preparing no longer fits")
	var again: Dictionary = StartupWatch.committed(result, book)
	check(texts_of(again).has("The Shop") and not texts_of(again).has("Room 2") and StartupWatch.prepared_fits(again),
		"the committed map's candidates are made again: %s" % [texts_of(again)])
	var rows: ZoneController.Rows = again["zone_rows"]
	check(rows != null and rows.fits(map), "and its Zone rows with them")
	var numbered: int = book.number_of("bree")
	check(book.number_of("no-such-zone") == 0 and book.number_of("bree") == numbered and numbered > 0,
		"the book's numbers are fixed when it is read: an area it does not hold reads 0 and gets none")

func texts_of(result: Dictionary) -> Array:
	var candidates: Array[Dictionary] = result["places"]
	return candidates.map(func(cand: Dictionary) -> String: return str(cand["text"]))

func found() -> void:
	var map: MapCatalogue = little_map()
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	var zones := ZoneController.new(null, ZoneBook.load_from())
	# Rooms found before: their Zones count silently.
	DiscoveryPolicy.of(map).visited["1"] = true
	DiscoveryPolicy.of(map).visited["2"] = true
	check(zones.count_found(map, knowledge) == 1 and knowledge.zone_found("shire") and not zones.notice.visible
		and int(knowledge.data["zones"]["shire"]["told"]) == 0, "the Zones of rooms found before count silently")
	check(zones.count_found(map, knowledge) == 0, "and once")
	# With the mode off a new Zone is found silently too.
	check(not zones.room_entered(map, knowledge, "3", false) and knowledge.zone_found("bree") and not zones.notice.visible,
		"with the mode off a Zone is found without a notice")
	knowledge.data["zones"].erase("bree")
	check(zones.room_entered(map, knowledge, "3", true) and zones.notice.visible and zones.notice.label.text == "New zone found: Bree"
		and int(knowledge.data["zones"]["bree"]["told"]) > 0, "in Discovery mode the first room of a Zone says it")
	check(not zones.room_entered(map, knowledge, "4", true) and zones.notice.waiting.is_empty(), "once per Zone")
	check(not zones.room_entered(map, knowledge, "1", true), "not for a Zone found before")
	# It stays STAY seconds, fades, and is gone; a click on it opens the card.
	zones.notice.advance(ZoneNotice.STAY - 0.1)
	check(zones.notice.visible and zones.notice.modulate.a > 0.99, "it stays")
	zones.notice.advance(ZoneNotice.FADE + 0.2)
	check(not zones.notice.visible, "then fades away")
	check(knowledge.save_copy().has("zones") and ProfileKnowledge.empty().has("zones"), "kept with the profile's knowledge")
	knowledge.free()
	zones.card.free()
	zones.notice.free()
	zones.tip.free()

func notice_clearance() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	var zones := ZoneController.new()
	zones.setup(hud)
	var notice: ZoneNotice = zones.notice
	var registry := MenuRegistry.new()
	var clicks: Array[StringName] = []
	var record: Callable = func(key: StringName) -> void: clicks.append(key)
	for group: Array in SideColumn.GROUPS:
		for pair: Array in group:
			var id: StringName = pair[1]
			registry.add(id, "HUD", str(pair[0]), record.bind(id))
	hud.toolbox.bind(registry)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor = 1.0
	for screen: Vector2 in [Vector2(1280, 720), Vector2(1920, 1080)]:
		root.size = Vector2i(screen)
		await settle()
		hud.layout(screen)
		await settle(2)
		var buttons: Rect2 = hud.toolbox.get_global_rect()
		notice.announce("bree", "Bree")
		notice.announce("shire", "The Shire")
		check(notice.clip_contents and notice.size.x > 0.0 and notice.get_global_rect().end.x <= buttons.position.x,
			"the first visible slice and its hit area stop before the toolbox at %s" % screen)
		notice.advance(ZoneNotice.SLIDE * 0.5)
		var partial: Rect2 = notice.get_global_rect()
		check(partial.end.x <= buttons.position.x, "the sliding notice leaves every button clickable at %s" % screen)
		hud.set_toolbox_shown(false)
		check(is_equal_approx(notice.get_global_rect().end.x, screen.x), "the slide reaches the screen edge with the toolbox hidden")
		hud.set_toolbox_shown(true)
		check(notice.get_global_rect().is_equal_approx(partial), "showing the toolbox immediately reclaims the button strip")
		notice.advance(ZoneNotice.SLIDE * 0.5)
		var settled: Rect2 = notice.get_global_rect()
		check(settled.size.x > partial.size.x and settled.end.x <= buttons.position.x, "the whole card fits beside the toolbox")
		hud.set_toolbox_shown(false)
		check(is_equal_approx(notice.get_global_rect().end.x, screen.x - ZoneNotice.RIGHT), "the hidden toolbox reserves no space")
		hud.set_toolbox_shown(true)
		notice.advance(ZoneNotice.STAY - ZoneNotice.SLIDE + ZoneNotice.FADE * 0.5)
		check(notice.modulate.a < 1.0 and notice.get_global_rect().is_equal_approx(settled), "the fading card stays clear")
		notice.advance(ZoneNotice.FADE)
		check(notice.zone == "shire" and notice.get_global_rect().end.x <= buttons.position.x, "the queued card also slides clear")
		notice.finish()
		for age: float in [ZoneNotice.SLIDE * 0.5, ZoneNotice.SLIDE, ZoneNotice.STAY + ZoneNotice.FADE * 0.5]:
			notice.announce("bree", "Bree")
			notice.set_process(false)
			notice.advance(age)
			await settle(2)
			var area: Rect2 = notice.get_global_rect()
			for group: Array in SideColumn.GROUPS:
				for pair: Array in group:
					var id: StringName = pair[1]
					clicks.clear()
					click_at(hud.toolbox.button_of(id).get_global_rect().get_center())
					check(clicks == [id] and notice.visible and not zones.card.visible,
						"%s at %.2f s: %s receives its own click" % [screen, age, id])
			clicks.clear()
			click_at(area.get_center())
			check(clicks.is_empty() and not notice.visible and zones.card.visible and zones.card.zone == "bree",
				"%s at %.2f s: clicking the visible notice opens its Zone card" % [screen, age])
			zones.card.dismiss()
	hud.queue_free()
	await process_frame

func click_at(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		root.push_input(event, true)

func descriptions() -> void:
	var book := ZoneBook.load_from()
	check(book.zones.size() == 43, "zones.json holds 43 Zones (%d)" % book.zones.size())
	var missing: Array[String] = []
	for area: String in AREAS:
		var key: String = ZoneBook.key_of(area)
		if not book.zones.has(key) or book.name_of(key) != area or str(book.zones[key].get("painting", "")) != key + ".jpg":
			missing.append(area)
	check(missing.is_empty(), "every area of the map has its Zone, named as the map names it, with its painting's name %s" % [missing])
	var spoilers := RegEx.create_from_string("(?i)\\b(level|levels|loot|xp|exp|hit points|damage|kill|quest)\\b|—")
	# MUME is set before The Hobbit (T.A. 2941): no event of 2941 or later may appear in a description.
	var later := RegEx.create_from_string("(?i)\\b(Bilbo|Gollum|Frodo|Gandalf's|Battle of Five Armies|Five Armies|Smaug is dead|death of Smaug|slain Smaug|Smaug was slain|Lake-town (?:burned|fell|rose|was rebuilt)|Dale (?:rebuilt|was rebuilt|restored)|King Bard|Bard the Bowman|Erebor (?:re-founded|was restored|restored)|Thorin Oakenshield|driven (?:out )?(?:from|out of) Dol Guldur|Necromancer (?:fled|was driven)|White Council (?:moved|drove|drove out)|War of the Ring|Hobbit's tale|Fellowship|Aragorn|Elessar|Treebeard's march|the Ring(?! of Orthanc))\\b")
	var off: Array[String] = []
	for key: String in book.zones:
		var text: PackedStringArray = book.text_of(key)
		var words: int = " ".join(text).split(" ", false).size()
		if text.size() != 3 or words < 120 or words > 200 or spoilers.search(" ".join(text)) != null or later.search(" ".join(text)) != null \
				or (book.zones[key].get("sources", []) as Array).is_empty():
			off.append("%s (%d words, %d paragraphs)" % [key, words, text.size()])
	check(off.is_empty(), "each 120-200 words in three paragraphs, with sources, no spoiler words, nothing from 2941 or later %s" % [off])

func shader() -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://src/runtime/world/shaders/land.gdshader")
	var names: Array = material.shader.get_shader_uniform_list().map(func(u: Dictionary) -> String: return str(u["name"]))
	check("zone_map" in names and "zones_on" in names and "zone_hover" in names, "the shader has the Zones' uniforms")
	var terrain: Node3D = preload("res://src/runtime/world/world_terrain.gd").new()
	terrain.materials.append(material)
	var texture := ImageTexture.create_from_image(ZoneMap.new(0, 0, 4, 4).image())
	terrain.set_zones(texture)
	terrain.set_zone_hover(5)
	check(material.get_shader_parameter("zone_map") == texture and bool(material.get_shader_parameter("zones_on"))
		and int(material.get_shader_parameter("zone_hover")) == 5, "the land is handed the map and the hovered Zone")
	terrain.free()
