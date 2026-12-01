# tier: fast
extends "res://tests/test_support.gd"

# Socials raised as icons over the head (docs/current/session-and-protocol.md, "Socials"). Synthetic, no map:
#
#   ./run.sh --headless --script tests/socials_smoke.gd
#
# Checks data/socials/socials.json's entries, the table, the one way a social
# arrives (MMapper.Room.Social; the markup and the transcript say nothing), the director finding
# the figure and its race, the billboard's life on a figure (up, held, replaced, freed), and the
# placeholder drawn where no picture exists. Since TODO 7.13 also: data/socials/glyphs.json and its
# coverage, the built OpenMoji discs in assets/ui/socials/_default/ (tools/build_social_icons.py),
# where a stamp goes for the three line forms and the player's own, the arc's start, bow and landing
# under a camera, its size (a third of the figure), the fight's rules (shrink, no pop, the wait for a
# blow, the rate limit, the queue cut to its newest, quiet and off) and `socials on|quiet|off` with
# the value map_explorer.gd saves. Grep the output for FAIL, SCRIPT ERROR and ERROR:.

var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func run() -> void:
	table_checks()
	matcher_checks()
	feed_checks()
	await director_checks()
	await billboard_checks()
	placeholder_checks()
	glyph_checks()
	icon_checks()
	await direction_checks()
	await arc_checks()
	await combat_checks()
	await option_checks()
	if failures == 0:
		print("socials smoke OK")
	else:
		print("socials smoke FAIL: %d checks" % failures)
	end_test(1 if failures > 0 else 0)

## (a) Every entry has what the matcher, the billboard and the art manifest need.
func table_checks() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SocialMatcher.TABLE_PATH))
	check(parsed is Dictionary, "socials.json parses to an object")
	if not parsed is Dictionary:
		return
	var table: Dictionary = parsed
	var categories: Dictionary = table.get("categories", {})
	var entries: Array = table.get("socials", [])
	check(entries.size() == 148, "148 socials, as mume.org/help/socials lists: %d" % entries.size())
	var names: Dictionary = {}
	var lines: int = 0
	for entry: Variant in entries:
		check(entry is Dictionary, "an entry is an object")
		if not entry is Dictionary:
			continue
		var social: Dictionary = entry
		var name: String = str(social.get("name", ""))
		check(not name.is_empty() and name == name.to_lower() and not name.contains(" "), "a plain name: '%s'" % name)
		check(not names.has(name), "names are unique: " + name)
		names[name] = true
		check(categories.has(str(social.get("category", ""))), "%s has a known category" % name)
		check(str(social.get("visual", "")).length() > 3, "%s has a visual description" % name)
		var forms: Array = social.get("lines", [])
		check(not forms.is_empty(), "%s has at least one line" % name)
		for line: Variant in forms:
			var text: String = str((line as Dictionary).get("text", ""))
			var form: String = str((line as Dictionary).get("form", ""))
			lines += 1
			check(form in ["alone", "other", "you", "self"], "%s: a known form '%s'" % [name, form])
			check(text.begins_with("{actor} "), "%s: the line starts with the actor: %s" % [name, text])
			check(form != "other" or text.contains("{target}"), "%s: a line at someone names the target" % name)
			check(str((line as Dictionary).get("evidence", "")) in ["observed", "inferred"], "%s: evidence is said" % name)
	var matcher := SocialMatcher.new()
	check(matcher.error.is_empty() and matcher.socials.size() == entries.size(), "the matcher reads every social: %d of %d" % [matcher.socials.size(), entries.size()])
	print("socials: %d, lines: %d" % [entries.size(), lines])

## (b) The table answers what a social is.
func matcher_checks() -> void:
	var matcher := SocialMatcher.shared()
	check(matcher.category_of("bow") == "respect" and matcher.colour_of("respect") != matcher.colour_of("rude"),
		"categories and their colours are read")

## MMapper.Room.Social is the only way in: the markup and the transcript say nothing, listed or not.
func feed_checks() -> void:
	for listed: bool in [false, true]:
		var link := MumeLink.new()
		var stream := XmlStream.new()
		stream.listen(link)
		var feed := SocialFeed.new()
		feed.listen(link)
		var seen: Array[Dictionary] = []
		feed.social_seen.connect(func(event: Dictionary) -> void: seen.append(event))
		if listed:
			link.receive('MMapper.Session.State {"upstream":"connected","packages":["Room.Social"]}')
		link.receive('MMapper.Terminal.Output {"text":"Sam nods solemnly.\\r\\n","source":"mud","goAhead":false}')
		link.receive('MMapper.Xml.Element {"tag":"social","category":"communication","text":"Bob bows before you.\\n"}')
		check(seen.is_empty(), "the plain text and <social> markup raise nothing (listed %s): %s" % [listed, seen])
		link.receive('MMapper.Room.Social {"actor":"Bob","social":"hug","target":"you"}')
		link.receive('MMapper.Room.Social {"actor":"you","social":"wave"}')
		check(seen.size() == 2 and seen[0]["source"] == "mmapper" and seen[0]["category"] == "affection"
			and seen[1]["actor"] == "you" and seen[1]["target"] == "",
			"MMapper.Room.Social is read (listed %s): %s" % [listed, seen])
		feed.free()
		stream.free()
		link.free()

## The director finds the figure by name, and its race by its name's words.
func director_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 3), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	var player := EntityView.new()
	root.add_child(player)
	player.configure_creature({"height": 1.25}, "")
	var vitals := CharVitals.new()
	vitals.status = {"race": "Dwarf"}
	var feed := SocialFeed.new()
	feed.listen(link)
	var director := SocialDirector.new()
	root.add_child(director)
	director.bind(feed, occupants, player, vitals)
	chars.apply_set([{"id": 1, "name": "a burly orc", "type": "npc", "position": "standing"},
		{"id": 2, "name": "*an Elf*", "type": "enemy", "position": "standing"},
		{"id": 3, "name": "Pike", "type": "neutral", "position": "standing"},
		{"id": 4, "name": "a hungry warg", "type": "npc", "position": "standing", "fighting": "you"}])
	await process_frame
	await process_frame
	link.receive('MMapper.Room.Social {"actor":"A burly orc","social":"spit","form":"alone"}')
	check(director.last.get("figure") == occupants.view_of(1) and director.last.get("race") == "orc"
		and director.last.get("social") == "spit", "the orc's spit goes over the orc, as an orc: %s" % director.last)
	link.receive('MMapper.Room.Social {"actor":"*an Elf*","social":"bow","form":"alone"}')
	check(director.last.get("figure") == occupants.view_of(2) and director.last.get("race") == "elf", "an enemy Elf is an elf")
	link.receive('MMapper.Room.Social {"actor":"Pike","social":"wave","form":"alone"}')
	check(director.last.get("figure") == occupants.view_of(3) and director.last.get("race") == "",
		"a player called Pike is no fish: the _default icons")
	director.last = {}
	link.receive('MMapper.Room.Social {"actor":"Gandalf","social":"smile","form":"alone"}')
	check(director.last.is_empty() and director.missed.get("smile", 0) == 1, "nobody in the room raises nothing, and is counted")
	link.receive('MMapper.Room.Social {"actor":"you","social":"bow"}')
	check(director.last.get("figure") == player and director.last.get("race") == "dwarf",
		"the player's own social goes over the player, as the race Char.StatusVars says")
	check(occupants.view_of(1).get_node_or_null(SocialBillboard.NODE_NAME) != null, "the orc's figure holds a billboard")
	director.free()
	feed.free()
	player.free()
	occupants.free()
	chars.free()
	link.free()
	vitals.free()

## (c) Up, held, replaced by a newer one, faded and freed.
func billboard_checks() -> void:
	var figure := EntityView.new()
	root.add_child(figure)
	figure.configure_creature({"height": 1.7}, "Bob")
	var board: SocialBillboard = figure.show_social("smile", "hobbit", "joy")
	check(board != null and board.get_parent() == figure and board.visible, "the billboard is raised on the figure")
	check(board != null and board.position.y > figure.plate.position.y, "above the nameplate")
	await create_timer(0.4).timeout
	check(is_instance_valid(board) and board.modulate.a > 0.99, "held fully visible after 0.4 s")
	check(is_instance_valid(board) and board.scale.x > 0.0, "and grown from its pop")
	var again: SocialBillboard = figure.show_social("wave", "hobbit", "greeting")
	check(again == board and board.social == "wave" and board.age < 0.1, "a newer social replaces the one showing, restarted")
	var count: int = 0
	for child: Node in figure.get_children():
		if child is SocialBillboard:
			count += 1
	check(count == 1, "and nothing stacks: %d billboards" % count)
	await create_timer(SocialBillboard.POP_SECONDS + SocialBillboard.HOLD_SECONDS + 0.2).timeout
	check(is_instance_valid(board) and board.modulate.a < 0.99 and board.modulate.a > 0.0, "fading after its hold")
	await create_timer(SocialBillboard.FADE_SECONDS + 0.2).timeout
	check(not is_instance_valid(board), "freed after its life")
	figure.set_first_person(true)
	check(figure.show_social("bow", "", "respect") == null, "not raised over a figure being looked out of")
	figure.free()

## (d) No picture: a disc in the category's colour; and a picture straight from a file.
func placeholder_checks() -> void:
	SocialBillboard.clear_cache()
	var found: Array = SocialBillboard.texture_for("hobbit", "poke", "joy")
	check(found[1] == "placeholder", "no PNG for a hobbit's poke, nor a _default one: the placeholder")
	var texture: Texture2D = found[0]
	check(texture != null and texture.get_width() == SocialBillboard.PLACEHOLDER_SIZE, "the placeholder is a texture")
	if texture != null:
		var image: Image = texture.get_image()
		check(image.get_pixel(0, 0).a == 0.0, "its corner is clear")
		var colour: Color = SocialMatcher.shared().colour_of("joy")
		var inside: Color = image.get_pixel(20, 64)
		check(inside.a > 0.99 and absf(inside.r - colour.r) < 0.12 and absf(inside.g - colour.g) < 0.12,
			"its disc is the category's colour: %s against %s" % [inside, colour])
		var lettered: bool = false
		for x: int in range(30, 98):
			if image.get_pixel(x, 64).r > 0.9:
				lettered = true
		check(lettered, "and it carries letters")
	check(SocialBillboard.texture_for("hobbit", "poke", "joy")[0] == texture, "made once and kept")
	check(SocialBillboard.initials("smile") == "SM" and SocialBillboard.initials("hkiss") == "HK", "the first two letters")
	# A PNG dropped in, not imported, is read straight from the disk.
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.5, 0.4, 0.3, 1.0))
	var path: String = test_path("socials_smoke_icon.png")
	image.save_png(path)
	var loaded: Texture2D = SocialBillboard.load_art(path)
	check(loaded != null and loaded.get_width() == 8, "an unimported PNG loads")
	check(SocialBillboard.load_art("user://socials_smoke_no-such.png") == null, "a missing one does not")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

## (e) data/socials/glyphs.json: every social either has an OpenMoji hexcode or is listed uncovered.
func glyph_checks() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/socials/glyphs.json"))
	check(parsed is Dictionary, "glyphs.json parses to an object")
	if not parsed is Dictionary:
		return
	var table: Dictionary = parsed
	var glyphs: Dictionary = table.get("glyphs", {})
	var uncovered: Array = table.get("_uncovered", [])
	var matcher := SocialMatcher.shared()
	var hexcode := RegEx.create_from_string("^[0-9A-F]{4,5}(-[0-9A-F]{4,5})*$")
	for social: Variant in glyphs:
		check(matcher.socials.has(str(social)), "glyphs.json names a known social: %s" % social)
		check(hexcode.search(str(glyphs[social])) != null, "%s has an OpenMoji hexcode: %s" % [social, glyphs[social]])
		check(not uncovered.has(social), "%s is not both covered and uncovered" % social)
	for social: Variant in uncovered:
		check(matcher.socials.has(str(social)), "an uncovered social is a known one: %s" % social)
	check(glyphs.size() + uncovered.size() == matcher.socials.size(),
		"every social is covered or listed uncovered: %d + %d of %d" % [glyphs.size(), uncovered.size(), matcher.socials.size()])
	check(int(table.get("covered", -1)) == glyphs.size(), "the covered count is the table's")
	check(str((table.get("source", {}) as Dictionary).get("license", "")) == "CC-BY-SA-4.0", "the licence is said")
	for pair: Array in [["smile", "1F642"], ["laugh", "1F602"], ["cry", "1F622"], ["wave", "1F44B"], ["bow", "1F647"],
			["kiss", "1F618"], ["hug", "1FAC2"], ["shrug", "1F937"], ["thumbs", "1F44D"], ["snore", "1F634"]]:
		check(str(glyphs.get(pair[0], "")) == pair[1], "%s is OpenMoji %s" % pair)
	print("glyphs: %d of %d socials covered, %d keep the lettered disc" % [glyphs.size(), matcher.socials.size(), uncovered.size()])

## (f) The built discs: one per covered social, 128 px, the parchment disc with the glyph in the
## category's colour; an uncovered social still gets the lettered disc.
func icon_checks() -> void:
	SocialBillboard.clear_cache()
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/socials/glyphs.json"))
	var glyphs: Dictionary = table.get("glyphs", {})
	var matcher := SocialMatcher.shared()
	var loaded: int = 0
	for social: Variant in glyphs:
		var found: Array = SocialBillboard.texture_for("", str(social), matcher.category_of(str(social)))
		if found[1] == "default" and (found[0] as Texture2D).get_width() == 128 and (found[0] as Texture2D).get_height() == 128:
			loaded += 1
	check(loaded == glyphs.size(), "every covered social's disc loads at 128 px from _default: %d of %d" % [loaded, glyphs.size()])
	check(SocialBillboard.texture_for("dwarf", "smile", "joy")[1] == "default", "a race with no picture of its own takes the _default disc")
	check(SocialBillboard.texture_for("", "poke", "playful")[1] == "placeholder", "an uncovered social keeps the lettered disc")
	var image := Image.new()
	check(image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/ui/socials/_default/smile.png")) == OK, "smile.png reads as a PNG")
	image.convert(Image.FORMAT_RGBA8)
	var joy: Color = matcher.colour_of("joy")
	check(image.get_pixel(0, 0).a == 0.0, "the disc's corner is clear")
	var inside: Color = image.get_pixel(64, 22)
	check(inside.a > 0.99 and absf(inside.r - 0.93) < 0.05 and absf(inside.b - 0.78) < 0.06,
		"the disc is parchment, as the runtime disc's letters are: %s" % inside)
	var rim: Color = image.get_pixel(64, 7)
	check(absf(rim.r - joy.r * 0.55) < 0.05 and absf(rim.g - joy.g * 0.55) < 0.05, "the rim is the category's colour darkened: %s" % rim)
	var inked: int = 0
	for y: int in range(30, 98):
		for x: int in range(30, 98):
			var pixel: Color = image.get_pixel(x, y)
			if absf(pixel.r - joy.r * 0.7) < 0.06 and absf(pixel.g - joy.g * 0.7) < 0.06 and absf(pixel.b - joy.b * 0.7) < 0.06:
				inked += 1
	check(inked > 150, "the glyph is drawn in the category's colour: %d pixels" % inked)

## A small room for the director: an actor, a target, a look-alike pair, the player.
func room(fighting: bool = false) -> Dictionary:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 3), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	var player := EntityView.new()
	root.add_child(player)
	player.configure_creature({"height": 1.25}, "")
	player.position = Vector3(0, 0, 2.5)
	var vitals := CharVitals.new()
	vitals.status = {"race": "Dwarf"}
	var feed := SocialFeed.new()
	feed.listen(link)
	var director := SocialDirector.new()
	root.add_child(director)
	director.set_process(false)
	director.bind(feed, occupants, player, vitals)
	chars.apply_set([{"id": 1, "name": "the cityguard", "type": "npc", "position": "standing",
			"fighting": "Frodo" if fighting else null},
		{"id": 2, "name": "*Frodo*", "type": "neutral", "position": "standing"},
		{"id": 3, "name": "*an Elf*", "type": "enemy", "position": "standing"},
		{"id": 4, "name": "the cityguard", "type": "npc", "position": "standing"}])
	return {"link": link, "chars": chars, "occupants": occupants, "player": player, "vitals": vitals,
		"feed": feed, "director": director}

func leave(scene: Dictionary) -> void:
	for key: String in ["director", "feed", "player", "occupants", "chars", "link", "vitals"]:
		var node: Object = scene[key]
		if is_instance_valid(node):
			node.free()

## (g) Who a stamp flies to, for each line form and for the player's own social.
func direction_checks() -> void:
	var scene: Dictionary = room()
	await process_frame
	await process_frame
	var link: MumeLink = scene["link"]
	var director: SocialDirector = scene["director"]
	var occupants: RoomOccupants = scene["occupants"]
	var player: EntityView = scene["player"]
	link.receive('MMapper.Room.Social {"actor":"The cityguard","social":"bow","form":"other","target":"Frodo"}')
	check(director.last.get("figure") == occupants.view_of(1) and director.last.get("target") == occupants.view_of(2)
		and int(director.last.get("aim", -1)) == SocialBillboard.AIM_FIGURE,
		"at someone else: from the actor's figure to the target's, found among the room's figures: %s" % director.last)
	link.receive('MMapper.Room.Social {"actor":"Frodo","social":"smile","form":"you","target":"you"}')
	check(director.last.get("figure") == occupants.view_of(2) and int(director.last.get("aim", -1)) == SocialBillboard.AIM_YOU,
		"at you: aimed at the player's edge: %s" % director.last)
	var board: SocialBillboard = director.last.get("board")
	check(board != null and board._glow != null and board._glow.visible, "at you: a faint ring at the actor's feet")
	link.receive('MMapper.Room.Social {"actor":"*an Elf*","social":"smile","form":"alone"}')
	check(director.last.get("figure") == occupants.view_of(3) and int(director.last.get("aim", -1)) == SocialBillboard.AIM_NONE,
		"untargeted: over the actor only")
	link.receive('MMapper.Room.Social {"actor":"*an Elf*","social":"pat","form":"self","target":"*an Elf*"}')
	check(int(director.last.get("aim", -1)) == SocialBillboard.AIM_NONE, "at oneself: over the actor only")
	link.receive('MMapper.Room.Social {"actor":"The cityguard","social":"poke","form":"other","target":"the cityguard"}')
	check(director.last.get("figure") == occupants.view_of(1) and director.last.get("target") == occupants.view_of(4),
		"two look-alikes: the target is the other one: %s" % director.last)
	link.receive('MMapper.Room.Social {"actor":"Frodo","social":"poke","form":"other","target":"Gimli"}')
	check(director.last.get("figure") == occupants.view_of(2) and int(director.last.get("aim", -1)) == SocialBillboard.AIM_NONE
		and int(director.missed.get("target:poke", 0)) == 1, "a target nobody here: over the actor, and counted")
	# The player's own, which only MMapper.Room.Social can say.
	link.receive('MMapper.Room.Social {"actor":"you","social":"wave","target":"Frodo"}')
	check(director.last.get("figure") == player and director.last.get("target") == occupants.view_of(2)
		and int(director.last.get("aim", -1)) == SocialBillboard.AIM_FIGURE, "by you: from the player's figure to the target")
	player.set_first_person(true)
	link.receive('MMapper.Room.Social {"actor":"you","social":"bow","target":"*an Elf*"}')
	board = director.last.get("board")
	check(board != null and board.get_parent() == director.stage and board.actor_view == null
		and board.target_view == occupants.view_of(3), "by you in first person: from the bottom of the view, held on the stage")
	director.last = {}
	link.receive('MMapper.Room.Social {"actor":"you","social":"nod"}')
	check(director.last.is_empty(), "by you in first person, at nobody: nothing over the eyes looked out of")
	leave(scene)

## (h) Under a camera: where the arc starts, how it bows, where it lands, and how big the stamp is.
func arc_checks() -> void:
	root.size = Vector2i(1024, 640)
	var camera := Camera3D.new()
	camera.fov = 30.0
	root.add_child(camera)
	camera.position = Vector3(0.0, 3.0, 9.0)
	camera.look_at(Vector3(0.0, 1.0, 0.0))
	camera.make_current()
	var bob := EntityView.new()
	root.add_child(bob)
	bob.configure_creature({"height": 1.7}, "Bob")
	bob.position = Vector3(-1.6, 0.0, 0.0)
	var sam := EntityView.new()
	root.add_child(sam)
	sam.configure_creature({"height": 1.25}, "Sam")
	sam.position = Vector3(1.6, 0.0, 0.0)
	await process_frame
	var board: SocialBillboard = bob.show_social("smile", "", "joy", {"target": sam, "target_height": 1.25})
	board.set_process(false)
	var start: Vector3 = board.point_at(0.0)
	var land: Vector3 = board.point_at(board.landing_time())
	check(absf(start.x - bob.position.x) < 0.05 and start.y > bob.plate.position.y, "the flight starts over the actor's name: %s" % start)
	check(absf(land.x - sam.position.x) < 0.05 and land.y > sam.plate.position.y, "and lands over the target's name: %s" % land)
	check(board.point_at(board.lifetime() - 0.1).distance_to(land) < 0.001, "and stays there until it has faded")
	var middle: Vector3 = board.point_at(board.launch_time() + board.flight_seconds() * 0.5)
	var bow: float = camera.unproject_position((start + land) * 0.5).y - camera.unproject_position(middle).y
	check(bow > 20.0, "the arc bows upward on screen, never a straight bolt: %.0f px" % bow)
	var quarter: Vector3 = board.point_at(board.launch_time() + 0.25)
	check(quarter.x > start.x + 0.3 and quarter.x < land.x - 0.3, "at 0.25 s it is on its way: %s" % quarter)
	check(is_equal_approx(board.flight_seconds(), 0.5), "a flight of half a second")
	# A third of the figure, on screen, once held.
	var held: float = board.landing_time() + board.pulse_seconds() + 0.1
	board.age = held
	board._apply(held)
	var figure_px: float = camera.unproject_position(sam.global_position).distance_to(
		camera.unproject_position(sam.global_position + Vector3.UP * 1.25))
	var board_px: float = board.scale.y * SocialBillboard.WORLD_SIZE / SocialBillboard.world_per_pixel(camera, board.global_position)
	check(absf(board_px - figure_px / 3.0) < figure_px * 0.05, "a third of the figure's height: %.0f px of %.0f" % [board_px, figure_px])
	# The pulse on landing and the pop at the start.
	check(board.pulse_factor(board.landing_time() + board.pulse_seconds() * 0.5) > 1.2, "it pulses once on landing")
	check(board.pop_factor(0.05) < 0.9, "and pops at the start")
	# The fight's way: smaller, no pop, faster, thinner.
	var fight: SocialBillboard = sam.show_social("growl", "", "anger", {"target": bob, "target_height": 1.7, "combat": true})
	fight.set_process(false)
	fight.age = 0.02
	fight._apply(0.02)
	var calm_px: float = SocialBillboard.FIGURE_SHARE * figure_px
	var fight_px: float = fight.scale.y * SocialBillboard.WORLD_SIZE / SocialBillboard.world_per_pixel(camera, fight.global_position)
	check(absf(fight_px - calm_px * SocialBillboard.COMBAT_SHRINK) < calm_px * 0.06, "in a fight, shrunk: %.0f px against %.0f" % [fight_px, calm_px])
	check(fight.pop_factor(0.02) == 1.0 and fight.flight_seconds() < board.flight_seconds(), "with no pop, and a faster flight")
	board.age = board.launch_time() + 0.2
	board._apply(board.age)
	fight.age = fight.launch_time() + 0.1
	fight._apply(fight.age)
	var calm_dot: float = board.trail_width / SocialBillboard.world_per_pixel(camera, board.global_position)
	var fight_dot: float = fight.trail_width / SocialBillboard.world_per_pixel(camera, fight.global_position)
	check(board._trail.visible and fight_dot < calm_dot * 0.7, "on a thinner trail: %.1f px against %.1f" % [fight_dot, calm_dot])
	# At you: to the screen point the director gives, held a beat longer.
	var edge := Vector2(512.0, 576.0)
	var at_you: SocialBillboard = bob.show_social("wave", "", "greeting", {"you": func() -> Vector2: return edge})
	at_you.set_process(false)
	var landed: Vector2 = camera.unproject_position(at_you.point_at(at_you.landing_time()))
	check(landed.distance_to(edge) < 2.0, "at you: it lands on the screen point given: %s" % landed)
	check(is_equal_approx(at_you.lifetime() - at_you.landing_time() - at_you.pulse_seconds(),
		SocialBillboard.HOLD_SECONDS + SocialBillboard.YOU_HOLD_EXTRA + SocialBillboard.FADE_SECONDS), "and is held a beat longer")
	check(SocialBillboard.nearest_edge(Rect2(0, 0, 1000, 600), Vector2(500, 550), 64.0) == Vector2(500, 536), "the nearest edge: the bottom")
	check(SocialBillboard.nearest_edge(Rect2(0, 0, 1000, 600), Vector2(30, 300), 64.0) == Vector2(64, 300), "the nearest edge: the left")
	check(SocialBillboard.nearest_edge(Rect2(0, 0, 1000, 600), Vector2(500, 300), 64.0) == Vector2(500, 536), "a tie goes to the bottom")
	check(SocialBillboard.nearest_edge(Rect2(0, 0, 1000, 600), Vector2(980, 20), 64.0) == Vector2(936, 64), "a corner: clamped inside")
	bob.free()
	sam.free()
	camera.free()

## (i) The fight's rules: drawn the fight's way, one stamp per actor every two seconds, a wait for a
## blow to end, the queue cut to its newest, quiet and off.
func combat_checks() -> void:
	var scene: Dictionary = room(true)
	await process_frame
	await process_frame
	var director: SocialDirector = scene["director"]
	var occupants: RoomOccupants = scene["occupants"]
	var guard: EntityView = occupants.view_of(1)
	var frodo: EntityView = occupants.view_of(2)
	var say := func(actor: String, social: String, target: String = "") -> void:
		director.on_social({"actor": actor, "social": social, "target": target, "form": "other" if target != "" else "alone",
			"category": SocialMatcher.shared().category_of(social), "source": "mmapper"})
	check(director.room_fighting(), "somebody in the room fights")
	say.call("the cityguard", "bow", "Frodo")
	check(director.last.get("figure") == guard and bool(director.last.get("combat")) and director.pending.is_empty(),
		"in a fight a stamp is raised at once, the fight's way")
	check((director.last.get("board") as SocialBillboard).combat, "and its billboard knows it")
	say.call("the cityguard", "wave")
	check(director.pending.size() == 1, "a second by the same actor within two seconds waits")
	director.advance(1.0)
	check(director.pending.size() == 1, "still waiting after one second")
	director.advance(1.1)
	check(director.pending.is_empty() and director.last.get("social") == "wave", "raised once two seconds have passed")
	# A blow under way: the stamp waits for it, and goes up once it is over.
	frodo.actions.acting = "attack"
	say.call("Frodo", "smile")
	check(director.pending.size() == 1 and director.last.get("social") == "wave", "not over a figure in the middle of a blow")
	director.advance(0.5)
	check(director.pending.size() == 1, "waiting for the blow to end")
	frodo.actions.acting = ""
	director.advance(0.01)
	check(director.pending.is_empty() and director.last.get("figure") == frodo, "raised once the blow is over")
	# A blow that does not end within a second: dropped.
	director.advance(2.1)
	frodo.actions.acting = "parry"
	var dropped: int = int(director.counts.get("dropped", 0))
	say.call("Frodo", "nod")
	director.advance(0.6)
	check(director.pending.size() == 1, "still waiting at 0.6 s")
	director.advance(0.5)
	check(director.pending.is_empty() and int(director.counts.get("dropped", 0)) == dropped + 1 and director.last.get("social") != "nod",
		"dropped after a second of a blow that does not end")
	frodo.actions.acting = ""
	# A queue over three is cut to its newest.
	say.call("the cityguard", "grin")
	for social: String in ["smile", "nod", "wink", "shrug"]:
		say.call("the cityguard", social)
	check(director.pending.size() <= SocialDirector.QUEUE_LIMIT, "the queue never holds more than three: %d" % director.pending.size())
	check(not director.pending.is_empty() and str((director.pending.back()["spec"] as Dictionary)["social"]) == "shrug",
		"and keeps the newest")
	# Quiet: nothing in a fight.
	var raised: int = int(director.counts.get("raised", 0))
	director.set_mode("quiet")
	check(director.pending.is_empty(), "socials quiet drops what waits")
	director.advance(3.0)
	say.call("*an Elf*", "cackle")
	check(int(director.counts.get("raised", 0)) == raised and int(director.counts.get("quiet", 0)) >= 1, "socials quiet: nothing in a fight")
	# The fight over: shown again, the calm way, in quiet too.
	var chars: RoomChars = scene["chars"]
	chars.apply_update({"id": 1, "fighting": ""})
	check(not director.room_fighting(), "nobody fights now")
	say.call("*an Elf*", "cackle")
	check(int(director.counts.get("raised", 0)) == raised + 1 and not bool(director.last.get("combat")), "out of the fight, quiet shows it")
	director.set_mode("off")
	say.call("*an Elf*", "wave")
	check(int(director.counts.get("raised", 0)) == raised + 1 and int(director.counts.get("off", 0)) == 1, "socials off: nothing at all")
	director.set_mode("on")
	leave(scene)

## (j) `socials on|quiet|off` on the command line, and the value kept with the settings.
func option_checks() -> void:
	var asked := SocialDirector.new()
	check(asked.command("socials quiet").begins_with("Socials: shown, but not") and asked.mode == "quiet"
		and asked.command("  Socials OFF ").begins_with("Socials: not shown") and asked.mode == "off"
		and asked.command("socials on").begins_with("Socials: shown over") and asked.mode == "on",
		"command() sets on, quiet and off")
	check(asked.command("socials").begins_with("#socials") and asked.command("socials loud").begins_with("#socials") and asked.mode == "on",
		"and a missing or unknown mode only says the usage")
	asked.free()
	var director := SocialDirector.new()
	director.set_mode("loud")
	check(director.mode == "on", "an unknown mode is taken as on")
	director.free()
	var app: Node = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await process_frame
	await process_frame
	app.commands.run_typed("#socials quiet")
	check(app.socials.mode == "quiet" and str(app.saved_settings().get("socials", "")) == "quiet",
		"the command line sets quiet, and the settings keep it: %s" % app.saved_settings().get("socials"))
	app.commands.run_typed("#socials off")
	check(str(app.saved_settings().get("socials", "")) == "off", "and off")
	app.commands.run_typed("#socials on")
	check(str(app.saved_settings().get("socials", "")) == "on", "and on")
	# With a link open, the `#` commands stay the client's: not one reaches MUME. "socials" typed bare goes to MUME.
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	for line: String in ["#socials on", "#socials quiet", "#socials off"]:
		link.sent.clear()
		app.commands.run_typed(line)
		check(link.sent.is_empty(), "'%s' is not sent to MUME: %s" % [line, link.sent])
	link.sent.clear()
	app.session_controller.run_line("socials")
	check(link.sent == ["socials"], "'socials' alone goes to MUME: %s" % [link.sent])
	app.queue_free()
	await process_frame
