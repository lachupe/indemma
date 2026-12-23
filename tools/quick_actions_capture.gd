extends SceneTree

# Pictures of the quick actions under the minimap (QuickStrip; the user's answer 7, docs/current/hud-and-input.md "Smart panel and quick actions",
# and of the two mocks he chose the row of three cells). The game's HUD in a street of Bree, with a character in
# the game through a link that only pretends to be attached, as tools/status_line_capture.gd does it. Off screen
# only, in a virtual display:
#
#   env -u DISPLAY -u WAYLAND_DISPLAY XDG_DATA_HOME=<scratch> tools/xvfb.sh -s "-screen 0 1920x1080x24" \
#       ./run.sh --display-driver x11 --rendering-method forward_plus --log-file <scratch>/capture.log \
#       --script tools/quick_actions_capture.gd -- --map=$(tools/store_paths.py map) --out=<folder> \
#       [--room=117089] [--limit=600] [--prefix=r2-] [--default]
#
# The strip is the game's own, on as shipped and switched as View › Quick actions switches it
# (Hud.set_quick_actions_shown()); nothing here draws it. --default takes three pictures only, with no switch
# touched: default-calm-rested, default-worn-rest, default-fight. (The first round's mock of it, drawn by this tool, is in the history: 94da396d.) Each
# picture is saved whole and as its top right corner at full size (NAME-crop.png):
#   01-off-fight           the strip switched off, in a fight
#   02-calm-rested         switched on, standing with the pools full: nothing to do, no strip
#   03-stand               resting with the pools full: Stand
#   04-worn-rest           the pools not full: the lone alternative, Rest, in the second cell's place
#   05-fight-wimpy         a fight at the wimpy beside a group member: Flee, Bash, Rescue (not yet, dim)
#   06-assist              a group member fighting: Assist, Flee
#   07-armed-flee          a fight, Flee armed by a right click on its cell: outlined
#   08-lit-flee            the armed Flee at the wimpy: the first cell, lit
#   09-mob-panel           the fight of 05 with the mob panel open under the strip
#   10-hints-...           05 and 06 with the hints as after Alt has been held: whom each cell is at
#   11-fight-1366x768      05 on a small screen, and 12-assist-1366x768
# It prints `QUICK name key=value` lines with the cells' words and hints and the rectangles. Nothing is written
# to the player's settings, nothing is sent anywhere, and the run quits by itself after --limit.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
## The side of the top right corner a crop keeps, in pixels.
const CROP: int = 420

var app: Node3D
var out: String = "user://quick_actions_capture"
var prefix: String = ""

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("quick actions capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	prefix = HeadlessWorld.argument("prefix", "")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "quick_actions_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = OfflineLink.new()
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	print("quick actions capture: loading %s" % map_path)
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	app.navigator.confirm_room(HeadlessWorld.argument("room", "117089"), true)
	for i: int in range(90):
		await process_frame
	# Until the world has settled and the loading panel has gone: a fresh user:// compiles its shaders first.
	var panel: LoadingPanel = app.loading_panel
	var waited: int = 0
	while panel != null and not panel.gone() and waited < 6000:
		await process_frame
		waited += 1
	print("quick actions capture: settled after %d more frames" % waited)
	(app.hud.frame as UnitFrame).set_profile("man", "Tester")
	var link: MumeLink = app.link
	var hud: Hud = app.hud
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10, "next-level-xp": 250}]])
	calm()
	# The virtual display's pointer rests in the middle, over the figures: at the left edge no hover card comes up.
	root.warp_mouse(Vector2(3.0, root.size.y * 0.45))

	if HeadlessWorld.flag("default"):
		for situation: String in ["calm", "worn", "flee"]:
			await stage(situation)
			await take("default-%s-1920x1080" % {"calm": "calm-rested", "worn": "worn-rest", "flee": "fight"}[situation])
		print("quick actions capture: done, in %s" % out)
		quit(0)
		return

	# Switched off.
	hud.set_quick_actions_shown(false)
	await stage("flee")
	await take("01-off-fight-1920x1080")
	hud.set_quick_actions_shown(true)
	await stage("calm")
	await take("02-calm-rested-1920x1080")
	await stage("stand")
	await take("03-stand-1920x1080")
	await stage("worn")
	await take("04-worn-rest-1920x1080")
	await stage("flee")
	await take("05-fight-wimpy-1920x1080")
	await stage("assist")
	await take("06-assist-1920x1080")

	# Armed: a right click on Flee's cell in a fight that is not at the wimpy; then the wimpy.
	await stage("fight")
	var at: int = words().find("Flee")
	if at < 0:
		push_warning("quick actions capture: no Flee cell to arm: %s" % [words()])
	else:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = true
		hud.strip.cells[at].gui_input.emit(click)
	await take("07-armed-flee-1920x1080")
	link.feed([[Protocol.CHAR_VITALS, {"hp": 22}]])
	await take("08-lit-flee-1920x1080")
	for entry: Dictionary in hud.smart.model.armed().duplicate():
		hud.smart.cancel(str(entry["key"]))

	# The mob panel open under it.
	await stage("flee")
	app.mob_panel.toggle()
	await take("09-mob-panel-1920x1080")
	print("QUICK 09-mob-panel mob_panel=%s strip=%s" % [app.mob_panel.get_global_rect(), hud.strip.get_global_rect()])
	app.mob_panel.toggle()

	# The hints, as after Alt has been held.
	hud.hints.hold_seconds = 0.0
	await take("10-hints-fight-1920x1080")
	await stage("assist")
	await take("10-hints-assist-1920x1080")
	hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD

	# A small screen.
	root.size = Vector2i(1366, 768)
	for i: int in range(12):
		await process_frame
	await stage("flee")
	await take("11-fight-1366x768")
	await stage("assist")
	await take("12-assist-1366x768")
	print("quick actions capture: done, in %s" % out)
	quit(0)

## The cells' words, "" for an empty place.
func words() -> Array[String]:
	var found: Array[String] = []
	for cell: Button in app.hud.strip.cells:
		found.append(cell.text if cell.visible and app.hud.strip.visible else "")
	return found

## Nothing going on: alone, on foot, standing, the pools as a walk leaves them, every switch off.
func calm() -> void:
	var link: MumeLink = app.link
	link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you"}]]])
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44,
		"mood": "normal", "spell-effort": "normal", "alertness": "normal", "ride": false, "mount-moves": null, "climb": null, "swim": false,
		"sneak": null, "hidden": false, "position": "standing", "opponent": "", "opponent-hits": ""}]])
	link.feed([[Protocol.MMAPPER_CHAR_STAT, {"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "normal", "affects": [], "wounds": []}]])

## One of the situations, as MUME's packages would say it. In the fights Gandalf is first in the group: the leader,
## whom the fight line names, so that his Rescue is listed as not yet possible.
func stage(situation: String) -> void:
	var link: MumeLink = app.link
	var here: int = int(app.catalogue.rooms[app.body_view.body_room].get("server_id", 0))
	var with_gandalf: Array = [{"id": 2, "name": "Gandalf", "type": "ally", "mapid": here, "hp": 80, "maxhp": 100},
		{"id": 1, "name": "Tester", "type": "you", "mapid": here}]
	calm()
	match situation:
		"stand":
			link.feed([[Protocol.CHAR_VITALS, {"hp": 120, "mana": 60, "mp": 44, "position": "resting"}]])
		"calm":
			link.feed([[Protocol.CHAR_VITALS, {"hp": 120, "mana": 60, "mp": 44}]])
		"worn":
			pass
		"fight", "flee":
			link.feed([[Protocol.GROUP_SET, with_gandalf]])
			link.feed([[Protocol.ROOM_CHARS_SET, [
				{"id": 21, "name": "*Gandalf*", "type": "ally"},
				{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
				{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
			]]])
			link.feed([[Protocol.CHAR_VITALS, {"hp": 22 if situation == "flee" else 94, "opponent": "a big orc", "opponent-hits": "hurt",
				"position": "fighting", "mood": "aggressive"}]])
		"assist":
			link.feed([[Protocol.GROUP_SET, with_gandalf]])
			link.feed([[Protocol.ROOM_CHARS_SET, [
				{"id": 21, "name": "*Gandalf*", "type": "ally", "fighting": 8},
				{"id": 8, "name": "a big orc", "type": "npc", "fighting": 21},
			]]])
	for i: int in range(40):
		await process_frame

## Lets the HUD settle, then saves the whole window and its top right CROP pixels at full size.
func take(name: String) -> void:
	for i: int in range(24):
		await process_frame
	for bar: Node in app.hud.find_children("*", "VitalBar", true, false):
		(bar as VitalBar).settle()
	for i: int in range(6):
		await process_frame
	app.hud.hints.settle()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(prefix + name + ".png"))
	var side: int = mini(CROP, mini(image.get_width(), image.get_height()))
	image.get_region(Rect2i(image.get_width() - side, 0, side, side)).save_png(out.path_join(prefix + name + "-crop.png"))
	var hud: Hud = app.hud
	var hints: Array[String] = []
	for cell: Button in hud.strip.cells:
		hints.append(KeyHints.hint_of(cell) if cell.visible and hud.strip.visible else "")
	print("QUICK %s picture=%s canvas=%s on=%s strip=%s cells=%s hints=%s rect=%s minimap=%s cell_width=%.0f" % [name, image.get_size(), hud.screen,
		hud.quick_actions_shown(), hud.strip.visible, words(), hints, hud.strip.get_global_rect(), hud.map_corner, hud.strip.cell_width()])
