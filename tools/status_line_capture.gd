extends SceneTree

# Pictures of the status line (docs/current/hud-and-input.md, "Lower right: effects, modes and figures"), the one line across the very bottom of the
# screen, for the user to judge before it lands: the game's HUD in a street of Bree with a character in the
# game through a link that only pretends to be attached, fed the Char.Vitals and MMapper.Char.Stat a session
# gives. Off screen only, in a virtual display, so nothing opens on the desktop:
#
#   env -u DISPLAY -u WAYLAND_DISPLAY XDG_DATA_HOME=<scratch> tools/xvfb.sh -s "-screen 0 1920x1080x24" \
#       ./run.sh --display-driver x11 --rendering-method forward_plus --log-file <scratch>/capture.log \
#       --script tools/status_line_capture.gd -- --map=$(tools/store_paths.py map) --out=<folder> \
#       [--room=117089] [--limit=600] [--before] [--skills] [--slots] [--words] [--effects]
#
# Each picture is saved whole, and as the bottom 120 pixels at full size (NAME-crop.png), where the line is:
#   r2-01-calm-1920x1080     nothing going on: every switch off, the figures fresh, mood, cast and alert normal
#   r2-02-fight-1920x1080    a fight: the fight row and the band over the bottom window, the line under it
#   r2-03-calm-1366x768      calm on a small 16:9 screen, where off against on has to read in small type
#   r2-04-states-1920x1080   Ride on, Sneak blocked, Hidden, Climb waiting, Mood berserk, the figures in doubt
#                            and long (OB 215, DB -24, PB 108)
#   r2-05-states-1366x768    the same on the small screen
#   r2-06-hungry-thirsty     hungry, thirsty and a wound: the troubles at the right end of the line's middle (they
#                            were bubbles in the band's right corner until 2026-10-02)
#   r2-07-hints-1920x1080    the hints as after Alt has been held
# --skills takes the skill and spell pills beside the fight line instead (the user, 2026-10-02: "Skills may be
# short, but expressive"), each whole and as the band over the bottom window at full size (NAME-band.png):
#   r3-01-calm-1920x1080, r3-02-fight-1920x1080, r3-03-calm-1366x768, r3-04-fight-1366x768,
#   r3-05-cast-1920x1080 (a cast under way: the line along Armour's bottom edge), r3-06-asleep-1920x1080 (the row
#   dimmed), r3-07-hints-1920x1080 (the slots' keys as hints)
# The pills are the character's own since 2026-10-02, so --skills feeds a `prac` table (MMapper.Char.Skills) first.
# --slots takes the slots themselves (tests/skill_slots_smoke.gd has their behaviour), each whole and as the band
# with the room over it for a menu or the hints (NAME-band.png):
#   s1-warrior-1920x1080 (a warrior's table: its default slots, in a fight), s2-mage-1920x1080 and s2-mage-1366x768
#   (a mage's), s3-none-1920x1080 (before any table: no buttons), s4-menu-1920x1080 (the menu a right click opens
#   on Kick), s5-missing-1920x1080 (a saved choice with Charge, which the table lacks: dim), s6-empty-1920x1080
#   (the skills emptied: the "+" alone), s7-hints-1920x1080 (the hints as after Alt: key, command, MUME's word)
# --words takes the pills' words and the menu (NAME-band.png as above): r2-warrior and r2-mage at 1920x1080 and
#   1366x768, r2-caster-1920x1080 (a caster of many spells: Fball, Blast, Heal, Sanct), r2-menu-1920x1080 (the menu
#   on Kick, with "Refresh skills"), r2-longmenu-1920x1080 and -1366x768 (the caster's menu: as high as the room
#   over the band, and scrolling)
# --effects takes the effects strip, the line's middle (docs/current/hud-and-input.md, "Lower right: effects, modes and figures"), each whole, as the bottom 160
#   pixels at full size (NAME-bottom.png) and as the middle of the line at twice its size (NAME-middle2x.png), its
#   states held by a clock moved by hand:
#   e1-moment (Armour on, Shield just renewed, Str off, Bless on, Sanct just faded, BoB on, Sense off; No quit and
#   Hungry), e2-calm (five spells on, no trouble), e3-fight (a fight: Wounds 2, Bleeding, Poisoned, Hungry, Thirsty
#   and Blind just coming up), each at 1920x1080 and 1366x768; e4-hidden (Hidden on: nothing moved), e5-unknown
#   (before anything is known: "—"), e6-waiting (Armour faded after a click), e7-narrow-1280x800 (fourteen spells
#   and four troubles: "+N"), e8-hints (as after Alt), e9-fightrow-1280x800 (the fullest fight row, the corner clear)
# --before takes one picture only, 09-before-calm-1920x1080, with whatever HUD the checkout has: run on the
# code before the line, it is the comparison. It prints `STATUS key=value` lines with the canvas sizes and the
# groups' rectangles. Nothing is written to the player's settings, and the run quits by itself after --limit.

const LIGHT_WOUND: Dictionary = {"name": "wound", "source": "stat", "severity": "light", "location": "head", "state": "clean"}
const DEEP_WOUND: Dictionary = {"name": "wound", "source": "stat", "severity": "deep", "location": "leg", "state": "clean"}
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
## How much of the picture's bottom a crop keeps, in pixels.
const CROP: int = 120

var app: Node3D
var out: String = "user://status_line_capture"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("status line capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "status_line_capture")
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
	print("status line capture: loading %s" % map_path)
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
	print("status line capture: settled after %d more frames" % waited)
	(app.hud.frame as UnitFrame).set_profile("man", "Tester")
	var link: MumeLink = app.link
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10, "next-level-xp": 250}]])
	calm()
	link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you"}]]])
	if HeadlessWorld.flag("before"):
		await take("09-before-calm-1920x1080", false)
		print("status line capture: done, in %s" % out)
		quit(0)
		return
	var hud: Hud = app.hud
	if HeadlessWorld.flag("words"):
		await words_pictures()
		print("status line capture: done, in %s" % out)
		quit(0)
		return
	if HeadlessWorld.flag("slots"):
		await slots_pictures()
		print("status line capture: done, in %s" % out)
		quit(0)
		return
	if HeadlessWorld.flag("effects"):
		await effects_pictures()
		print("status line capture: done, in %s" % out)
		quit(0)
		return
	if HeadlessWorld.flag("skills"):
		link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 0, "complete": true, "paged": false, "rows": PILLS}]])
		await skills_pictures()
		print("status line capture: done, in %s" % out)
		quit(0)
		return
	await take("r2-01-calm-1920x1080")

	# A fight.
	link.feed([[Protocol.ROOM_CHARS_SET, [
		{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
	]]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "mood": "aggressive"}]])
	await take("r2-02-fight-1920x1080")
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "", "opponent-hits": "", "position": "standing", "mood": "normal"}]])
	calm()
	await resize(Vector2i(1366, 768))
	await take("r2-03-calm-1366x768")
	await resize(Vector2i(1920, 1080))

	# The states: riding a tired mount, sneak blocked, hidden, berserk, long figures in doubt (the mood changed
	# since the stat), Climb waiting for MUME's answer to a click.
	link.feed([[Protocol.MMAPPER_CHAR_STAT, {"ob": 215, "db": -24, "pb": 108, "armour": 66, "wimpy": 30, "affects": [], "wounds": []}]])
	link.feed([[Protocol.CHAR_VITALS, {"ride": true, "mount-moves": "tired", "sneak": "s", "hidden": true, "mood": "berserk"}]])
	(app.char_sheet as CharSheet).mark_stale("", PackedStringArray(["ob", "db", "pb"]))
	hud.modes.press("C")
	await take("r2-04-states-1920x1080")
	await resize(Vector2i(1366, 768))
	await take("r2-05-states-1366x768")
	await resize(Vector2i(1920, 1080))
	free_buttons(hud.modes.buttons.values())
	calm()

	# Hungry and thirsty: the troubles at the right end of the line's middle.
	link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you", "hungry": true}]]])
	link.feed([[Protocol.MMAPPER_CHAR_STAT, {"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "affects": [], "condition": ["thirsty"],
		"wounds": ["a light wound at the head (clean)"]}],
		[Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [LIGHT_WOUND]}]])
	await take("r2-06-hungry-thirsty-1920x1080")

	# The hints, as after Alt has been held.
	link.feed([[Protocol.CHAR_VITALS, {"ride": true, "mount-moves": "tired"}]])
	hud.hints.hold_seconds = 0.0
	await take("r2-07-hints-1920x1080")
	hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD
	print("status line capture: done, in %s" % out)
	quit(0)

## --skills: the pills calm and in a fight on two screens, a cast under way, the row dimmed, the hints.
func skills_pictures() -> void:
	var hud: Hud = app.hud
	var link: MumeLink = app.link
	await take("r3-01-calm-1920x1080", false, true)
	await resize(Vector2i(1366, 768))
	await take("r3-03-calm-1366x768", false, true)
	await resize(Vector2i(1920, 1080))
	link.feed([[Protocol.ROOM_CHARS_SET, [
		{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
	]]])
	link.feed([[Protocol.GROUP_SET, [{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you"}]]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "buffer": "Gandalf",
		"buffer-hits": "wounded"}]])
	await take("r3-02-fight-1920x1080", false, true)
	await resize(Vector2i(1366, 768))
	await take("r3-04-fight-1366x768", false, true)
	await resize(Vector2i(1920, 1080))
	# The hints, as after Alt has been held: the slots' keys.
	hud.hints.hold_seconds = 0.0
	await take("r3-07-hints-1920x1080", false, true)
	hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you"}]]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "", "opponent-hits": "", "position": "standing", "buffer": "", "buffer-hits": ""}]])
	# A cast under way, as FightKeys shows it when the player's own cast begins from a slot: the line on its pill.
	for i: int in range(12):
		await process_frame
	hud.spell_buttons.start_ring(hud.spell_buttons.place_named("armour"))
	for i: int in range(5):
		hud.spell_buttons.step_ring()
	hud.spell_buttons.casting_slot = true
	hud.skill_buttons.casting_slot = true
	await take("r3-05-cast-1920x1080", false, true, 4)
	hud.spell_buttons.end_ring("done")
	hud.spell_buttons.casting_slot = false
	hud.skill_buttons.casting_slot = false
	# Asleep: the model blocks what a sleeper cannot do, and those pills are dimmed.
	link.feed([[Protocol.CHAR_VITALS, {"position": "sleeping"}]])
	await take("r3-06-asleep-1920x1080", false, true)
	link.feed([[Protocol.CHAR_VITALS, {"position": "standing"}]])

## The table --skills feeds: the names the placeholder list had, with MUME's words.
const PILLS: Array = [
	{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"},
	{"name": "Rescue", "knowledge": "Average", "class": "Warrior"}, {"name": "Escape", "knowledge": "Poor", "class": "Thief"},
	{"name": "Magic missile", "knowledge": "Superb", "class": "Magic User", "mana": 3, "casting": "Very short"},
	{"name": "Chill touch", "knowledge": "Good", "class": "Magic User", "mana": 5, "casting": "Very short"},
	{"name": "Cure light", "knowledge": "Average", "class": "Cleric", "mana": 10, "casting": "Very short"},
	{"name": "Armour", "knowledge": "Good", "class": "Magic User", "mana": 30, "casting": "Very short"}]
## A warrior's `prac` table and a mage's, as MMapper publishes them (the names and words of the user's own table of
## 2006 and of the tables in MMapper's tests).
const WARRIOR: Array = [
	{"name": "Climb", "knowledge": "Fair", "class": "None"}, {"name": "Ride", "knowledge": "Good", "class": "None"},
	{"name": "Swim", "knowledge": "Good", "class": "None"}, {"name": "Track", "knowledge": "Superb", "class": "None"},
	{"name": "Wilderness", "knowledge": "Superb", "class": "None"}, {"name": "Dodge", "knowledge": "Bad", "class": "Thief"},
	{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}, {"name": "Slashing weapons", "knowledge": "Good", "class": "Warrior"},
	{"name": "Endurance", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"},
	{"name": "Parry", "knowledge": "Fair", "class": "Warrior"}, {"name": "Rescue", "knowledge": "Average", "class": "Warrior"}]
const MAGE: Array = [
	{"name": "Climb", "knowledge": "Fair", "class": "None"}, {"name": "Ride", "knowledge": "Good", "class": "None"},
	{"name": "Armour", "knowledge": "Good", "class": "Magic User", "mana": 30, "casting": "Very short"},
	{"name": "Burning hands", "knowledge": "Very good", "class": "Magic User", "mana": 7, "casting": "Very short"},
	{"name": "Lightning bolt", "knowledge": "Good", "class": "Magic User", "mana": 11, "casting": "Very short"},
	{"name": "Magic missile", "knowledge": "Superb", "class": "Magic User", "mana": 3, "casting": "Very short"},
	{"name": "Shield", "knowledge": "Good", "class": "Magic User", "mana": 31, "casting": "Very short"},
	{"name": "Breath of briskness", "knowledge": "Good", "class": "Cleric", "mana": 25, "casting": "Short"},
	{"name": "Cure light", "knowledge": "Average", "class": "Cleric", "mana": 10, "casting": "Very short"}]

## --slots: no table, a warrior's, the hints, the menu, a choice the table lacks, the group emptied, a mage's.
func slots_pictures() -> void:
	var hud: Hud = app.hud
	var link: MumeLink = app.link
	var fight: Callable = func() -> void:
		link.feed([[Protocol.ROOM_CHARS_SET, [
			{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
			{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
		]]])
		link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"}]])
	fight.call()
	await take("s3-none-1920x1080", false, true)
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 2, "complete": true, "paged": false, "rows": WARRIOR}]])
	await take("s1-warrior-1920x1080", false, true)
	hud.hints.hold_seconds = 0.0
	await take("s7-hints-1920x1080", false, true, 24, 150.0)
	hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD
	for i: int in range(12):
		await process_frame
	# A menu is a window of its own, embedded in the root's picture. Off screen the game's window has no focus, and
	# a popup would close at once: for the picture it is kept from closing by itself.
	hud.skill_buttons.menu.set_flag(Window.FLAG_POPUP, false)
	hud.skill_buttons.open_menu(1)
	await take("s4-menu-1920x1080", false, true, 12, 150.0)
	hud.skill_buttons.menu.hide()
	hud.skill_buttons.menu.set_flag(Window.FLAG_POPUP, true)
	hud.skill_buttons.set_choice(["bash", "kick", "charge"])
	await take("s5-missing-1920x1080", false, true)
	hud.skill_buttons.set_choice([])
	await take("s6-empty-1920x1080", false, true)
	# Another character: a mage, with no choice of his own.
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Mage", "level": 10, "next-level-xp": 250}]])
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 2, "complete": true, "paged": false, "rows": MAGE}]])
	fight.call()
	await take("s2-mage-1920x1080", false, true)
	await resize(Vector2i(1366, 768))
	await take("s2-mage-1366x768", false, true)
	hud.hints.hold_seconds = 0.0
	await take("s7-hints-mage-1366x768", false, true, 24, 150.0)
	hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD
	await resize(Vector2i(1920, 1080))

## A caster who knows most of MUME's spells: the long menu.
const CASTER_SPELLS: PackedStringArray = ["Armour", "Block door", "Burning hands", "Call familiar", "Call lightning", "Charm",
	"Chill touch", "Colour spray", "Control weather", "Create light", "Detect invisibility", "Detect magic", "Dispel magic",
	"Earthquake", "Enchant", "Find the path", "Fireball", "Identify", "Lightning bolt", "Locate", "Locate life", "Locate magic",
	"Magic blast", "Magic missile", "Portal", "Scry", "Shield", "Shocking grasp", "Shroud", "Silence", "Sleep", "Store",
	"Teleport", "Watch room", "Bless", "Breath of briskness", "Create food", "Create water", "Cure blindness", "Cure critic",
	"Cure light", "Cure serious", "Detect evil", "Detect poison", "Heal", "Night vision", "Protection from evil",
	"Remove poison", "Sanctuary", "Sense life", "Strength", "Word of recall"]

## --words: the pills' words for a warrior, a mage and a caster of many spells, the menu, and the caster's long menu.
func words_pictures() -> void:
	var hud: Hud = app.hud
	var link: MumeLink = app.link
	var fight: Callable = func() -> void:
		link.feed([[Protocol.ROOM_CHARS_SET, [
			{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
			{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
		]]])
		link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "mana": 60}]])
	var menu_of: Callable = func(row: ActionButtons, place: int, name: String, above: float) -> void:
		# Off screen the game's window has no focus, and a popup would close at once: kept open for the picture.
		row.menu.set_flag(Window.FLAG_POPUP, false)
		row.open_menu(place)
		await take(name, false, true, 12, above)
		print("STATUS %s menu at=%s size=%s lines=%d" % [name, row.menu.position, row.menu.size, row.menu.item_count])
		row.menu.hide()
		row.menu.set_flag(Window.FLAG_POPUP, true)
	fight.call()
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 2, "complete": true, "paged": false, "rows": WARRIOR}]])
	await take("r2-warrior-1920x1080", false, true)
	await menu_of.call(hud.skill_buttons, 1, "r2-menu-1920x1080", 150.0)
	await resize(Vector2i(1366, 768))
	await take("r2-warrior-1366x768", false, true)
	await resize(Vector2i(1920, 1080))
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Mage", "level": 10, "next-level-xp": 250}]])
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 2, "complete": true, "paged": false, "rows": MAGE}]])
	fight.call()
	await take("r2-mage-1920x1080", false, true)
	await resize(Vector2i(1366, 768))
	await take("r2-mage-1366x768", false, true)
	await resize(Vector2i(1920, 1080))
	var rows: Array = [{"name": "Climb", "knowledge": "Fair", "class": "None"}]
	for index: int in range(CASTER_SPELLS.size()):
		rows.append({"name": CASTER_SPELLS[index], "knowledge": ["Fair", "Good", "Very good", "Superb"][index % 4],
			"class": "Magic User" if index < 34 else "Cleric", "mana": 5 + index % 9 * 3, "casting": "Very short"})
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Caster", "level": 10, "next-level-xp": 250}]])
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 2, "complete": true, "paged": false, "rows": rows}]])
	fight.call()
	await take("r2-caster-1920x1080", false, true)
	await menu_of.call(hud.spell_buttons, 1, "r2-longmenu-1920x1080", 600.0)
	await resize(Vector2i(1366, 768))
	await menu_of.call(hud.spell_buttons, 1, "r2-longmenu-1366x768", 600.0)
	await resize(Vector2i(1920, 1080))

## The strip's clock, moved by hand (--effects): a state lasts for as long as its picture takes.
var clock: float = 1000.0
const UNIX: float = 1790000000.0
const SEVEN: PackedStringArray = ["armour", "shield", "strength", "bless", "sanctuary", "breath of briskness", "sense life"]
const FOURTEEN: PackedStringArray = ["armour", "shield", "strength", "bless", "sanctuary", "breath of briskness", "sense life", "shroud",
	"detect magic", "night vision", "detect invisibility", "protection from evil", "battle glory", "watch room"]

## MMapper's own list of the effects (MMapper.Char.Affects): `names` on since 14 minutes before the clock's start,
## `renewed` renewed now, `told` known from stat only.
func give(names: PackedStringArray, renewed: PackedStringArray = [], told: PackedStringArray = [], wounds: Array[Dictionary] = []) -> void:
	var list: Array = wounds.duplicate()
	for effect: String in names:
		var entry: Dictionary = {"name": effect, "since": UNIX + 1000.0 - 840.0, "source": "line"}
		if effect in renewed:
			entry["refreshed"] = UNIX + clock
		list.append(entry)
	for effect: String in told:
		list.append({"name": effect, "source": "stat"})
	(app.link as OfflineLink).feed([[Protocol.MMAPPER_CHAR_AFFECTS, {"affects": list}]])
	(app.hud as Hud).effects.refresh()

## Everything the strip has seen forgotten, as when a character comes into the game; the clock back at its start.
func forget_effects() -> void:
	clock = 1000.0
	(app.char_sheet as CharSheet).affects.clear()
	free_buttons((app.hud as Hud).effects.cells.values())

## The mock's moment (effects-1-switches): Armour on, Shield just renewed, Str off, Bless on, Sanct just faded, BoB
## on, Sense off; No quit and Hungry.
func moment() -> void:
	var link: MumeLink = app.link
	forget_effects()
	link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you", "hungry": true}]]])
	give(SEVEN, [], ["noquit"])
	clock += 60.0
	give(["armour", "shield", "bless", "sanctuary", "breath of briskness"], [], ["noquit"])
	clock += EffectsStrip.FADED_SECONDS + 5.0
	give(["armour", "shield", "bless", "breath of briskness"], ["shield"], ["noquit"])

## --effects: the strip's states, each held by the clock.
func effects_pictures() -> void:
	var hud: Hud = app.hud
	var link: MumeLink = app.link
	var strip: EffectsStrip = hud.effects
	strip.clock = func() -> float: return clock
	(app.char_sheet as CharSheet).affects.clock = func() -> float: return UNIX + clock
	var rows: Array = WARRIOR.duplicate()
	rows.append({"name": "Escape", "knowledge": "Poor", "class": "Thief"})
	for index: int in range(CASTER_SPELLS.size()):
		rows.append({"name": CASTER_SPELLS[index], "knowledge": ["Fair", "Good", "Very good", "Superb"][index % 4],
			"class": "Magic User" if index < 34 else "Cleric", "mana": 5 + index % 9 * 3, "casting": "Very short"})
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 2, "complete": true, "paged": false, "rows": rows}]])
	var fight: Callable = func() -> void:
		link.feed([[Protocol.ROOM_CHARS_SET, [
			{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
			{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
		]]])
		link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "mood": "aggressive"}]])
	var peace: Callable = func() -> void:
		link.feed([[Protocol.ROOM_CHARS_SET, []]])
		link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you"}]]])
		link.feed([[Protocol.CHAR_VITALS, {"opponent": "", "opponent-hits": "", "position": "standing", "mood": "normal", "buffer": "", "buffer-hits": ""}]])
		link.feed([[Protocol.MMAPPER_CHAR_STAT, {"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "normal", "wounds": []}]])

	# Before anything is known of the effects: no list, no stat's.
	forget_effects()
	await take_effects("e5-unknown-1920x1080")

	# Calm: five spells on, no trouble.
	var calm_spells: Callable = func() -> void:
		forget_effects()
		give(["armour", "shield", "bless", "sanctuary", "breath of briskness"])
	calm_spells.call()
	await take_effects("e2-calm-1920x1080")
	await resize(Vector2i(1366, 768))
	calm_spells.call()
	await take_effects("e2-calm-1366x768")
	await resize(Vector2i(1920, 1080))

	# The mock's moment.
	moment()
	await take_effects("e1-moment-1920x1080")
	await resize(Vector2i(1366, 768))
	moment()
	await take_effects("e1-moment-1366x768")
	await resize(Vector2i(1920, 1080))

	# Hidden on: nothing moved.
	moment()
	link.feed([[Protocol.CHAR_VITALS, {"ride": true, "mount-moves": "rested", "sneak": true, "hidden": true}]])
	await take_effects("e4-hidden-1920x1080")
	link.feed([[Protocol.CHAR_VITALS, {"ride": false, "mount-moves": null, "sneak": null, "hidden": false}]])

	# A cast waiting: Armour faded after a click.
	moment()
	strip.press("armour")
	await take_effects("e6-waiting-1920x1080")
	free_buttons(strip.cells.values())

	# The hints, as after Alt has been held.
	moment()
	hud.hints.hold_seconds = 0.0
	await take_effects("e8-hints-1920x1080")
	hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD

	# A bad fight: every trouble at once, Blind just coming up.
	var bad_fight: Callable = func() -> void:
		forget_effects()
		fight.call()
		link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you", "hungry": true, "thirsty": true, "wound": true, "poison": true}]]])
		link.feed([[Protocol.MMAPPER_CHAR_STAT, {"ob": 74, "db": 12, "pb": 55, "armour": 66, "wimpy": 30, "mood": "aggressive",
			"wounds": ["a light wound at the head (clean)", "a deep wound at the leg (clean)"]}]])
		give(["armour", "shield", "bless", "strength"], [], ["poison"], [LIGHT_WOUND, DEEP_WOUND])
		clock += 10.0
		link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you", "hungry": true, "thirsty": true, "wound": true, "poison": true, "blind": true}]]])
		strip.refresh()
	bad_fight.call()
	await take_effects("e3-fight-1920x1080")
	await resize(Vector2i(1366, 768))
	bad_fight.call()
	await take_effects("e3-fight-1366x768")
	peace.call()

	# Narrow: fourteen spells and four troubles.
	await resize(Vector2i(1280, 800))
	forget_effects()
	link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you", "hungry": true, "thirsty": true}]]])
	give(FOURTEEN, [], ["noquit", "poison"])
	clock += 10.0
	strip.refresh()
	await take_effects("e7-narrow-1280x800")

	# The fullest fight row at 1280: four skills, the line with its buffer, four spells; the corner is clear.
	moment()
	fight.call()
	link.feed([[Protocol.GROUP_SET, [{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you", "hungry": true}]]])
	link.feed([[Protocol.CHAR_VITALS, {"buffer": "Gandalf", "buffer-hits": "wounded"}]])
	await take_effects("e9-fightrow-1280x800")
	await take("e9-fightrow-1280x800", false, true)
	peace.call()
	await resize(Vector2i(1920, 1080))

## A picture of the effects strip: whole, the bottom 160 pixels at full size, and the middle of the line (from Sneak to
## OB) at twice its size.
func take_effects(name: String) -> void:
	await take(name, false)
	var hud: Hud = app.hud
	var image: Image = Image.load_from_file(out.path_join(name + ".png"))
	var scale: float = root.get_final_transform().get_scale().x
	var height: int = mini(160, image.get_height())
	image.get_region(Rect2i(0, image.get_height() - height, image.get_width(), height)).save_png(out.path_join(name + "-bottom.png"))
	var from: float = ((hud.modes.buttons["S"] as Button).get_global_rect().position.x - 6.0) * scale
	var to: float = ((hud.stats.figure_cells["ob"] as Button).get_global_rect().end.x + 6.0) * scale
	var tall: int = mini(int(30.0 * scale), image.get_height())
	var middle: Image = image.get_region(Rect2i(int(from), image.get_height() - tall, int(to - from), tall))
	middle.resize(middle.get_width() * 2, middle.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	middle.save_png(out.path_join(name + "-middle2x.png"))
	print("STATUS %s strip=%s words=%s troubles=%s fight_row=%s band=%s corner_shown=%s" % [name, hud.effects.get_global_rect(), hud.effects.good_words(),
		hud.effects.trouble_words(), hud.fight_row.get_global_rect(), hud.bars.get_rect(), hud.status_corner.words_rect().has_area()])

## Nothing going on: on foot with no mount, every switch off, mood, cast and alert normal, the figures fresh.
func calm() -> void:
	var link: MumeLink = app.link
	link.feed([[Protocol.CHAR_VITALS, {"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44,
		"mood": "normal", "spell-effort": "normal", "alertness": "normal", "ride": false, "mount-moves": null, "climb": null, "swim": false,
		"sneak": null, "hidden": false, "position": "standing"}]])
	link.feed([[Protocol.MMAPPER_CHAR_STAT, {"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "normal", "affects": [], "wounds": []}]])

func free_buttons(controls: Array) -> void:
	for control: Control in controls:
		if not CommandButton.awaits(control):
			continue
		var press: CommandPress = CommandButton.joined(control).press
		for line: CommandLine in press.lines:
			line.end(CommandLine.UNLISTED, "")
		press.changed.emit()

## Another window size, as the screen it stands for.
func resize(size: Vector2i) -> void:
	root.size = size
	for i: int in range(12):
		await process_frame

## Lets the HUD settle for `frames` frames, then saves the whole window and, with `crop`, its bottom CROP pixels at
## full size, and with `band` the band over the bottom window (the fight row and what stands over it), with `above`
## more of the room over it (a menu, the hints).
func take(name: String, crop: bool = true, band: bool = false, frames: int = 24, above: float = 24.0) -> void:
	for i: int in range(frames):
		await process_frame
	for bar: Node in app.hud.find_children("*", "VitalBar", true, false):
		(bar as VitalBar).settle()
	for i: int in range(6):
		await process_frame
	app.hud.hints.settle()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	if crop:
		var height: int = mini(CROP, image.get_height())
		image.get_region(Rect2i(0, image.get_height() - height, image.get_width(), height)).save_png(out.path_join(name + "-crop.png"))
	var hud: Hud = app.hud
	if band:
		var scale: float = root.get_final_transform().get_scale().y
		var top: int = maxi(int((hud.bars.position.y - above) * scale), 0)
		var bottom: int = int((hud.bars.get_rect().end.y + 30.0) * scale)
		image.get_region(Rect2i(0, top, image.get_width(), bottom - top)).save_png(out.path_join(name + "-band.png"))
		print("STATUS %s fight_row=%s skills=%s spells=%s band=%s corner=%s" % [name, hud.fight_row.get_global_rect(), hud.skill_buttons.get_global_rect(),
			hud.spell_buttons.get_global_rect(), hud.bars.get_rect(), hud.status_corner.words_rect()])
	print("STATUS %s picture=%s canvas=%s scale=%.3f left=%s right=%s room=%s transcript=%s" % [name, image.get_size(), hud.screen,
		root.get_final_transform().get_scale().x, hud.modes.get_global_rect(), hud.stats.get_global_rect(), hud.info.get_rect(),
		app.console.get_rect()])
