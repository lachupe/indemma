extends Node

# The skills and spells in any room (the user, 2026-10-16: "Cannot open 'prac' or guild in just some room, to see all
# my skills with percentages and manacost"): the window of the character's own `prac` table (skills_window.gd), opened
# from Character > Skills and spells, or by a Binding of the player's to `#window skills`; no
# letter is taken from play. Close, or Close dialog (Escape), closes it.
#
# Opening sends nothing: the table came after the first room (KnownSkills), or with any `prac` the player typed, and
# MMapper replays the last one. The window's prac button asks again, quietly.
#
# It keeps the last table between sessions, one file per character (store_dir/<profile slug>.json): the rows, the
# teacher's percentages and the sessions left, written (IoQueue) whenever MUME's table changed what is known. Before
# MUME's comes the window shows the kept one, said so in its summary; the kept percentages join KnownSkills' own,
# which trusts them only while they fit the word of the new table (KnownSkills.exact_pct()). What is known for the
# door row and the place actions is never taken from the file: that stays KnownSkills', from MUME's table alone.

const WindowScript = preload("res://src/runtime/hud/skills_window.gd")
const SlotMenu = preload("res://src/runtime/hud/slot_menu.gd")

const STORE_DIR: String = "user://skills"

var ctx: Contexts = null
var bindings: InputBindings = InputBindings.as_shipped()
var window := WindowScript.new()
var skills: KnownSkills = null
## Where the kept tables are; the tests give their own.
var store_dir: String = STORE_DIR
## The character whose kept table was read, "" before any.
var loaded_for: String = ""

func _init() -> void:
	HeldNodes.own(self)
	name = "SkillsList"
	window.closed.connect(close)

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	if ctx == null:
		return
	var hud: Hud = ctx.ui.hud
	if hud != null:
		bindings = hud.bindings
		hud.add_popup(window, false)
		window.slot_of = hud.slot_of
		var menu := SlotMenu.new()
		window.add_child(menu)
		window.slot_requested.connect(func(entry_name: String, at: Vector2) -> void:
			menu.open_for(entry_name, at, hud.slot_of, hud.name_in_slot, func(command: String) -> void:
				ctx.commands.run(command)
				window.rebuild.call_deferred()))
		hud.menu.registry.add_check(&"character.skills", "Character", "Skills and spells", toggle, is_open, 11, "#window skills")
	DialogStack.join(window, close)
	if ctx.session.skills != null:
		bind(ctx.session.skills)

func bind(source: KnownSkills) -> void:
	skills = source
	window.bind_skills(skills)
	skills.changed.connect(on_changed)

func is_open() -> bool:
	return window.visible

func toggle() -> void:
	if is_open():
		close()
	else:
		open()

func open() -> void:
	load_kept()
	window.open()

func close() -> void:
	window.visible = false

## A table came, or what is known changed: kept for the character, once MUME's own table is there.
func on_changed() -> void:
	load_kept()
	if skills == null or not skills.known or character().is_empty():
		return
	var kept: Dictionary = skills.snapshot()
	kept["saved"] = Time.get_date_string_from_system()
	IoQueue.replace(path_for(character()), JsonFile.text(kept, JsonFile.Style.TAB, false))

## The profile's slug, the kept file's name; "" where there is no profile.
func character() -> String:
	var profile: Dictionary = ctx.session.profile() if ctx != null else {}
	return str(profile.get("slug", "")).validate_filename()

func path_for(slug: String) -> String:
	return store_dir.path_join(slug + ".json")

## Reads the character's kept table once (again when the character changes): the window shows it until MUME's comes,
## and its percentages join KnownSkills' where it has none of its own.
func load_kept() -> void:
	var slug: String = character()
	if slug.is_empty():
		return
	if slug != loaded_for:
		loaded_for = slug
		var parsed: Variant = JsonFile.read(path_for(slug))
		window.remembered = parsed if parsed is Dictionary else {}
	# Every time, for KnownSkills forgets its own when the character leaves the game.
	var kept: Variant = window.remembered.get("pct")
	if skills != null and kept is Dictionary:
		for key: Variant in kept:
			if not skills.pct.has(str(key)) and (kept[key] is int or kept[key] is float):
				skills.pct[str(key)] = int(kept[key])

## A Binding of the player's on `skills` opens and closes the window; it has no key as shipped.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or ctx == null:
		return
	if ctx.ui.pickers_open() or ctx.ui.profile_open():
		return
	if bindings.is_bound_to(key, "#window skills"):
		toggle()
		get_viewport().set_input_as_handled()
