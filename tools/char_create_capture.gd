extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

const RACE_TEXT: String = "\nChoose Your Race\n" \
	+ "The races of the Men, Elves, Dwarves, and Hobbits unite to confront the forces of the Shadow.\n\n" \
	+ " (1) Man\n (2) Dwarf\n (3) Elf\n (4) Half-elf\n (5) Hobbit\n\nWhich race will you be?, \"back\", \"?\"> "
const CONFIRM_TEXT: String = "\nYour Character\n" \
	+ "--------------------------------------------------------------------------------\n" \
	+ "Name:           Grombald\nSex:            Male\nPhysique:       Stout\nHometown:       The Blue Mountains\n" \
	+ "Alignment:      Benevolent\nAllegiance:     Free Peoples\nRace:           Firebeard Dwarf\nDifficulty:     Normal\n" \
	+ "--------------------------------------------------------------------------------\n\n" \
	+ "Are you happy with your character? Once created, these choices are permanent.\n\n" \
	+ " (1) Create Grombald the Dwarf\n (2) Back\n\nCreate character, \"back\", \"?\"> "

var app: MapExplorer
var out: String = "user://char_create_capture"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not HeadlessWorld.require_drawing("tools/char_create_capture.gd"):
		quit(1)
		return
	var limit: float = float(HeadlessWorld.argument("limit", "60"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("Char create capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	app = HeadlessWorld.open_world(self, "char_create_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	for _frame: int in range(20):
		await process_frame
	app.profiles = ProfileStoreScript.new("user://char_create_capture_nowhere", false)
	app.start_controller.phase = "in"
	app.start_controller.set_in_game(false)
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "traveler", "chars": [
		{"name": "Beric", "race": "man", "sub": "eri", "lvl": "02", "level": 2, "logon": "11 hrs", "area": "Bree", "playing": false},
	]}]])
	var screen: Control = app.account_screen
	var wizard: CharCreateWizard = screen.get("create_wizard")
	screen.call("show_create")
	link.terminal_output.emit(RACE_TEXT, "mud", true)
	await _save("01-create-race")
	link.terminal_output.emit(CONFIRM_TEXT, "mud", true)
	await _save("02-create-confirm")
	wizard.parser.note_sent("1")
	link.terminal_output.emit("\nGrombald     dwa fir  00   new   nowhere unknown 23 hrs  host.example\nAccount> ", "mud", true)
	link.feed([[Protocol.MMAPPER_ACCOUNT_REPLY, {"kind": "prompt", "text": "Account>"}]])
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "traveler", "chars": [
		{"name": "Beric", "race": "man", "sub": "eri", "lvl": "02", "level": 2, "logon": "11 hrs", "area": "Bree", "playing": false},
		{"name": "Grombald", "race": "dwa", "sub": "fir", "lvl": "00", "level": 0, "logon": "new", "area": "nowhere", "playing": false},
	]}]])
	for _frame: int in range(600):
		if app.profile_screen != null and app.profile_screen.preview_body != null and not app.profile_screen.preview_body.find_children("*", "RetargetedBody", true, false).is_empty():
			break
		await process_frame
	for _frame: int in range(12):
		await process_frame
	await _save("03-profile-handoff")
	quit(0)

func _save(shot_name: String) -> void:
	for _frame: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
	print("Char create capture: %s" % out.path_join(shot_name + ".png"))
