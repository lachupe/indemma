class_name DemoStudio
extends Node


const OVERLAY: String = "user://demo-studio/overlay.json"
const MENU: String = "Developer/Studio"
const MOBS: String = "user://demo-studio/mobs.json"

var app: MapExplorer
var stage: String = ""
var overlay: String = OVERLAY

static func ensure_overlay(path: String = OVERLAY) -> void:
	if FileAccess.file_exists(path):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	AtomicFile.write_text(path, JsonFile.text(OverlaySchema.empty(), JsonFile.Style.TAB, false))

static func load_result(path: String = OVERLAY) -> Dictionary:
	ensure_overlay(path)
	var map: MapCatalogue = DemoStage.catalogue()
	var overlay := MapOverlay.new()
	overlay.seeding = RoomSeeding.seeded_items
	if not OverlayEdits.read_layer(overlay, path, map):
		return {"error": "The studio's overlay could not be read: " + overlay.error}
	return {"catalogue": map, "overlay": overlay, "map_path": "", "overlay_path": path, "stale": {},
		"landmarks": LandmarkRegistry.read()}

const PROPOSALS: String = "res://data/demo/smob_proposals.json"
const SPECIALS: String = "res://data/demo/specials.json"
const RACES: String = "res://data/races.json"
const FIRST_ID: int = 100
const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")
const TELL_AFTER: float = 0.35

var panel: DemoPanel
var proposals: NotableMobsScript
var show_proposed: bool = true
var chosen: Dictionary[String, Dictionary] = {}
var next_id: int = FIRST_ID
var _socials: Array = []
var corpses: Array[Dictionary] = []
var corpse_room: String = ""

func _ready() -> void:
	var registry: MenuRegistry = app.hud.menu.registry
	registry.set_developer(true)
	registry.add_submenu(MenuRegistry.DEVELOPER, "Studio", 900)
	for kind: Dictionary in DemoStage.KINDS:
		var id: String = str(kind["id"])
		registry.add_radio(StringName("studio.stage." + id), MENU, str(kind["label"]), func() -> void: go_to(id),
			func() -> bool: return stage == id, 10)
	registry.add_separator(MENU, 20)
	app.mob_db.path = MOBS
	proposals = NotableMobsScript.new()
	if not proposals.load_table(PROPOSALS):
		push_warning("The studio has no proposed looks: " + proposals.error)
	app.occupants.appearance_hooks.insert(0, proposed_look)
	app.occupants.appearance_hooks.insert(0, chosen_look)
	panel = DemoPanel.new()
	panel.build(self)
	app.hud.add_left_panel(panel)
	registry.add_check(&"studio.panel", MENU, "Studio panel", func() -> void: panel.visible = not panel.visible,
		func() -> bool: return panel.visible, 30)
	app.room_chars.occupant_added.connect(func(_id: int, _mob: Dictionary) -> void: refresh_figures.call_deferred())
	app.room_chars.occupant_removed.connect(func(_id: int, _mob: Dictionary) -> void: refresh_figures.call_deferred())
	app.room_chars.occupants_reset.connect(func() -> void: refresh_figures.call_deferred())

func go_to(id: String) -> bool:
	var room: String = DemoStage.room_of(id)
	if app.catalogue == null or not app.catalogue.rooms.has(room):
		return false
	send([ProtocolFrames.room_chars_set([])], false)
	if not app.navigator.confirm_room(room, true):
		return false
	app.body_view.confirm_body(true)
	app.session_controller.update_body_look()
	forget_corpses()
	stage = id
	app.flash(str(DemoStage.kind_of(id).get("label", id)))
	return true

func _process(_delta: float) -> void:
	FrameBudget.begin(&"demo.demo_studio")
	process_frame_work(_delta)
	FrameBudget.end(&"demo.demo_studio")

func process_frame_work(_delta: float) -> void:
	if app.catalogue != null and not app.loading and str(app.overlay_path) == OverlaySchema.GAME_OVERLAY:
		app.flash("The studio keeps its props in its own file; back to " + overlay)
		app.document.load_overlay(overlay)
	if app.mob_db.path != MOBS:
		app.mob_db.path = MOBS
	var here: String = str(app.body_view.current)
	if not here.is_empty():
		stage = DemoStage.kind_at(here)
	if not corpses.is_empty() and here != corpse_room:
		forget_corpses()

func typing() -> bool:
	return panel != null and panel.typing()


func chosen_look(mob: Dictionary, _identity: String) -> Dictionary:
	return chosen.get(str(mob.get("name", "")), {})

func proposed_look(mob: Dictionary, identity: String) -> Dictionary:
	if not show_proposed or proposals == null:
		return {}
	var look: Dictionary = proposals.appearance(mob, identity)
	var entry: Dictionary = proposals.notables.get(str(look.get("notable", "")), {})
	if entry.has("girth"):
		look["girth"] = TypedRead.num(entry, "girth")
	return look

func set_proposed(on: bool) -> void:
	show_proposed = on
	var keys: Array[String] = []
	for id: int in app.room_chars.occupants:
		var key: String = MobDatabase.key_of(str(app.room_chars.occupants[id].get("name", "")))
		if not key in keys:
			keys.append(key)
			RoomOccupantsBodies.refresh_appearance(app.occupants, key)
	app.console.write_notice("Studio: %s looks." % ("proposed" if on else "today's"), "#c9b458")
	panel.refresh_readout()


func candidates(group: int, text: String) -> Array[Array]:
	var found: Array[Array] = []
	match group:
		0, 1:
			var table: Dictionary = proposals.notables if group == 0 else notable_table()
			for key: String in table:
				var entry: Dictionary = table[key]
				var names: Array = entry.get("names", [key])
				var name: String = str(entry.get("title", names[0] if not names.is_empty() else key))
				found.append([name, name, ""])
		2:
			for key: String in app.occupants.catalogue.archetypes:
				found.append([key, "a studio " + key.replace("_", " "), key])
		3:
			var keys: Dictionary = {}
			for key: Variant in app.mob_db.imported:
				keys[str(key)] = true
			for key: String in app.mob_db.mobs:
				keys[key] = true
			for key: String in keys:
				if MobDatabase.is_line(key):
					continue
				var imported: Dictionary = TypedRead.dict_of(app.mob_db.imported.get(key, {}))
				var names: Array = TypedRead.arr(imported, "names")
				if names.is_empty():
					names = app.mob_db.seen_of(key).get("names", [])
				var name: String = str(names[0]) if not names.is_empty() else key
				found.append([name, name.substr(0, 1).to_lower() + name.substr(1) if name.begins_with("A ") or name.begins_with("An ") or name.begins_with("The ") else name, ""])
				if found.size() > 4000: break
		4:
			found = game_bodies()
		5:
			found = specials()
	if not text.is_empty():
		found = found.filter(func(entry: Array) -> bool: return text in str(entry[0]).to_lower())
	found.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]).naturalnocasecmp_to(str(b[0])) < 0)
	return found

func game_bodies() -> Array[Array]:
	var uses: Dictionary[String, Array] = {}
	var heights: Dictionary[String, float] = {}
	var catalogue: CreatureCatalogue = app.occupants.catalogue
	for key: String in catalogue.archetypes:
		var entry: Dictionary = catalogue.archetypes[key]
		var pool: PackedStringArray = catalogue.pool_of(TypedRead.arr(entry, "models"), TypedRead.arr(entry, "exclude"))
		pool.append_array(catalogue.pool_of(TypedRead.arr(entry, "female_models"), TypedRead.arr(entry, "exclude")))
		for path: String in pool:
			note_use(uses, heights, path, "kind " + key, TypedRead.num(entry, "height"))
		var stand_in: Variant = entry.get("stand_in", {})
		if stand_in is Dictionary:
			var stand: Dictionary = stand_in
			for path: String in catalogue.pool_of(TypedRead.arr(stand, "models"), TypedRead.arr(stand, "exclude")):
				note_use(uses, heights, path, "kind " + key + " stand-in", TypedRead.num(stand, "height", TypedRead.num(entry, "height")))
	for path: String in catalogue.fallback_models:
		note_use(uses, heights, path, "townsfolk", TypedRead.num(catalogue.neutral, "height"))
	var notables: NotableMobsScript = notable_feature()
	if notables != null:
		for key: String in notables.notables:
			var look: Dictionary = notables.look_of(key)
			note_use(uses, heights, str(look.get("model", "")), "named " + key, TypedRead.num(look, "height"))
	for key: String in app.mob_db.made_for.by_mob:
		note_use(uses, heights, str(app.mob_db.made_for.by_mob[key]), "made for " + key, 0.0)
	var races: Variant = JsonFile.read(RACES)
	if races is Dictionary:
		var race_table: Dictionary = races
		for race: Variant in race_table.get("races", []):
			if not race is Dictionary:
				continue
			var player: Dictionary = race
			for field: String in ["bodies", "female_bodies"]:
				for path: Variant in player.get(field, []):
					note_use(uses, heights, str(path), "player " + str(player.get("id", "")),
						TypedRead.num(player, "height"))
	var found: Array[Array] = []
	for path: String in uses:
		var used: Array = uses[path]
		var stem: String = Silhouettes.shape_of(path) if Silhouettes.is_path(path) else path.get_file().get_basename()
		var shape: String = "silhouette " if Silhouettes.is_path(path) else ""
		var label: String = "%s%s  (%s%s)" % [shape, stem, ", ".join(used.slice(0, 3)), ", ..." if used.size() > 3 else ""]
		found.append([label, stem.replace("_", " "), "", {"model": path, "height": heights.get(path, 1.75)}])
	return found

static func note_use(uses: Dictionary[String, Array], heights: Dictionary[String, float], path: String, use: String,
		height: float) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if not uses.has(path):
		uses[path] = []
	if not use in uses[path]:
		uses[path].append(use)
	if height > 0.0 and not heights.has(path):
		heights[path] = height

func specials() -> Array[Array]:
	var found: Array[Array] = []
	var parsed: Variant = JsonFile.read(SPECIALS)
	if not parsed is Dictionary:
		push_warning("The studio's specials do not parse: " + SPECIALS)
		return found
	var listed: Dictionary = parsed
	for entry: Variant in listed.get("specials", []):
		if not entry is Dictionary:
			continue
		var special: Dictionary = entry
		if not BodyModel.exists(str(special.get("model", ""))):
			continue
		var look: Dictionary = {"model": str(special["model"]), "height": TypedRead.num(special, "height", 1.75)}
		if special.has("archetype"):
			look["archetype"] = str(special["archetype"])
		var title: String = str(special.get("title", str(special["model"]).get_file().get_basename()))
		found.append([title, title, "", look])
	return found

func notable_feature() -> NotableMobsScript:
	for feature: Node in app.features:
		if feature.get_script() == NotableMobsScript and feature != proposals:
			return feature
	return null

func notable_table() -> Dictionary:
	var feature: NotableMobsScript = notable_feature()
	return feature.notables if feature != null else {}

func social_table() -> Array:
	if _socials.is_empty():
		var parsed: Variant = JsonFile.read("res://data/socials/socials.json")
		_socials = TypedRead.arr(TypedRead.dict_of(parsed), "socials")
	return _socials


func send(frames: Array[Array], tell: bool = true) -> void:
	for entry: Array in frames:
		var text: String = DemoActions.line(entry)
		if tell:
			app.console.write_notice("→ " + text, "#7fa7c9")
		app.link.receive(text)

func spawn(entry: Array, walking: bool, side: String) -> int:
	var id: int = next_id
	next_id += 1
	var taken: Array[String] = []
	for other: int in app.room_chars.occupants:
		taken.append(name_of(other).to_lower())
	var name: String = distinct_name(str(entry[1]), taken)
	if name != str(entry[1]) and str(entry[2]).is_empty():
		chosen[name] = RoomOccupantsBodies.appearance_for(app.occupants, {"name": str(entry[1]), "type": "npc"})
	if not str(entry[2]).is_empty():
		chosen[name] = {"archetype": str(entry[2])}
	if entry.size() > 3 and entry[3] is Dictionary:
		chosen[name] = entry[3]
	var frames: Array[Array] = DemoActions.frames("walk_in", id, name, -1, "", side) if walking else DemoActions.spawn(id, name)
	app.console.write_notice("Studio: %s %s" % [name, "walks in from the " + side if walking else "stands here"], "#c9b458")
	send(frames)
	tell_later(id)
	return id

const ORDINALS: Array[String] = ["second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]

static func distinct_name(name: String, taken: Array[String]) -> String:
	if not name.to_lower() in taken:
		return name
	var article: String = ""
	for word: String in ["a ", "an ", "the "]:
		if name.to_lower().begins_with(word):
			article = word
	for index: int in range(2, 100):
		var candidate: String
		if not article.is_empty() and index - 2 < ORDINALS.size():
			candidate = "%s %s %s" % ["the" if article == "the " else "a", ORDINALS[index - 2], name.substr(article.length())]
		else:
			candidate = "%s %d" % [name, index]
		if not candidate.to_lower() in taken:
			return candidate
	return name

func clear_room() -> void:
	send([ProtocolFrames.room_chars_set([])])
	forget_corpses()

func perform(action: String) -> void:
	if action == "bring_back":
		bring_back()
		return
	var id: int = panel.selected_id()
	var other: int = panel.other_id()
	if id < 0:
		app.flash("Choose who acts in the panel's list")
		return
	if DemoActions.needs_other(action) and (other < 0 or other == id):
		app.flash("Choose another figure to act against")
		return
	act_on(action, id, other)

func act_on(action: String, id: int, other: int = -1) -> void:
	if action == "bring_back":
		bring_back()
		return
	var turned: Array = DemoActions.oriented(action, id, other)
	action = str(turned[0])
	id = TypedRead.int_val(turned[1])
	other = TypedRead.int_val(turned[2])
	var name: String = name_of(id)
	var other_name: String = name_of(other) if other >= 0 else ""
	var striker: EntityView = app.occupants.views.get(id)
	var verb: String = DemoActions.verb_of(striker.weapons.weapon_class()) if striker != null else "hit"
	var dead: int = DemoActions.dying(action, id, other)
	var dead_mob: Dictionary = TypedRead.dict_of(app.room_chars.occupants.get(dead, {})).duplicate()
	var frames: Array[Array] = DemoActions.frames(action, id, name, other, other_name, panel.side_chosen(), verb)
	if action == "walk_in" and app.room_chars.occupants.has(id):
		send(DemoActions.frames("walk_out", id, name, -1, "", panel.side_chosen()))
	var blow: String = DemoActions.blow_line(action, name, other_name)
	app.console.write_notice("Studio: " + (blow if not blow.is_empty() else "%s, %s" % [name, action.replace("_", " ")]),
		"#c9b458")
	send(frames)
	if not dead_mob.is_empty():
		lay_corpse(dead_mob)
	tell_later(id)
	if other >= 0:
		tell_later(other)

func lay_corpse(mob: Dictionary) -> void:
	if corpse_room != str(app.body_view.current):
		corpses.clear()
	corpse_room = str(app.body_view.current)
	corpses.push_front({"name": str(mob.get("name", "")), "weapon": RoomChars.weapon(mob)})
	send_contents()

func send_contents() -> void:
	var names: Array[String] = []
	for corpse: Dictionary in corpses:
		names.append(str(corpse["name"]))
	send([DemoActions.contents(names)])

func bring_back() -> void:
	if corpses.is_empty() or corpse_room != str(app.body_view.current):
		app.flash("Nobody has died here")
		return
	var corpse: Dictionary = corpses.pop_front()
	var taken: Array[String] = []
	for other: int in app.room_chars.occupants:
		taken.append(name_of(other).to_lower())
	var name: String = distinct_name(str(corpse["name"]), taken)
	var id: int = next_id
	next_id += 1
	app.console.write_notice("Studio: %s is brought back" % name, "#c9b458")
	send(DemoActions.spawn(id, name, str(corpse["weapon"])))
	send_contents()
	tell_later(id)

func forget_corpses() -> void:
	if corpses.is_empty():
		return
	corpses.clear()
	send_contents()
	corpse_room = ""

func perform_social(social: String, to_other: bool) -> void:
	var id: int = panel.selected_id()
	if id < 0:
		app.flash("Choose who acts in the panel's list")
		return
	var entry: Dictionary = {}
	for candidate: Dictionary in social_table():
		if str(candidate.get("name", "")) == social:
			entry = candidate
	var other: int = panel.other_id() if to_other else -1
	var frames: Array[Array] = DemoActions.social(entry, name_of(id), name_of(other) if other >= 0 and other != id else "")
	if frames.is_empty():
		app.flash("MUME has no such line for %s" % social)
		return
	app.console.write_notice("Studio: %s, %s" % [name_of(id), social], "#c9b458")
	send(frames)

func perform_wield(weapon: String) -> void:
	var id: int = panel.selected_id()
	if id < 0:
		app.flash("Choose who acts in the panel's list")
		return
	app.console.write_notice("Studio: %s wields %s" % [name_of(id), weapon], "#c9b458")
	send(DemoActions.wield(id, weapon))
	tell_later(id)

func play_clip(action: String) -> void:
	var view: EntityView = app.occupants.views.get(panel.selected_id())
	if view == null:
		return
	var played: bool = view.actions.act(action)
	app.console.write_notice("Studio (direct): act(\"%s\") → %s" % [action, "played" if played else "refused (no clip, or down)"],
		"#c9b458")
	tell_later(panel.selected_id())

func own_clips(id: int) -> Array[Array]:
	var found: Array[Array] = []
	var view: EntityView = app.occupants.views.get(id)
	if view == null or view.animator == null:
		return found
	var used: Dictionary = {}
	for clip: String in view.clips.values():
		used[clip] = true
	for clip: String in view.action_clips.values():
		used[clip] = true
	for variants: Array in view.variants.values():
		for clip: Variant in variants:
			used[str(clip)] = true
	var listed: Dictionary = {}
	for name: String in view.own_clips:
		var clip: String = view.own_clips[name]
		used[clip] = true
		found.append(["%s (%s)" % [clip.get_file().split("|")[-1], name.replace("_", " ")], OWN_ACTION + name])
		listed[clip] = true
	var loose: Array[Array] = []
	for clip: String in view.animator.get_animation_list():
		if not used.has(clip) and clip != "RESET" and not clip.begins_with("Pose_"):
			loose.append([clip.get_file().split("|")[-1], OWN_CLIP + clip])
	if loose.size() <= OWN_LOOSE_MOST:
		found.append_array(loose)
	return found

const OWN_ACTION: String = "own action:"
const OWN_CLIP: String = "own clip:"
const OWN_LOOSE_MOST: int = 24

func play_own(what: String) -> void:
	var view: EntityView = app.occupants.views.get(panel.selected_id())
	if view == null or view.animator == null:
		return
	var said: String = ""
	if what.begins_with(OWN_ACTION) and view.action_clips.has(what.trim_prefix(OWN_ACTION)):
		var action: String = what.trim_prefix(OWN_ACTION)
		said = "act(\"%s\") → %s" % [action, "played" if view.actions.act(action) else "refused (down, or held still)"]
	else:
		var clip: String = view.own_clips.get(what.trim_prefix(OWN_ACTION), "") if what.begins_with(OWN_ACTION) else what.trim_prefix(OWN_CLIP)
		if clip.is_empty() or not view.animator.has_animation(clip):
			return
		view.animator.play(clip)
		said = "the clip \"%s\" on the body's player" % clip.get_file().split("|")[-1]
	app.console.write_notice("Studio (direct): %s" % said, "#c9b458")
	tell_later(panel.selected_id())

func show_pose(pose: String) -> void:
	var view: EntityView = app.occupants.views.get(panel.selected_id())
	if view == null:
		return
	view.set_pose(pose)
	app.console.write_notice("Studio (direct): set_pose(\"%s\")" % pose, "#c9b458")
	tell_later(panel.selected_id())

func name_of(id: int) -> String:
	var mob: Dictionary = app.room_chars.occupants.get(id, {})
	return str(mob.get("name", ""))


func tell_later(id: int) -> void:
	await get_tree().create_timer(TELL_AFTER).timeout
	var view: EntityView = app.occupants.views.get(id)
	if view == null or not is_instance_valid(view):
		app.console.write_notice("  %d: no figure (gone)" % id, "#8a9bb0")
	else:
		app.console.write_notice("  %s: %s" % [name_of(id) if not name_of(id).is_empty() else str(id), state_of(view)], "#8a9bb0")
	if panel != null:
		panel.refresh_readout()

static func state_of(view: EntityView) -> String:
	var clip: String = view.animator.current_animation if view.animator != null else ""
	var parts: PackedStringArray = ["pose " + view.target(), "clip " + (clip if not clip.is_empty() else "none")]
	if view.engaged: parts.append("fighting")
	if view.casting: parts.append("casting")
	if view.moving(): parts.append("moving")
	if view.saddle.mount != null: parts.append("riding")
	if view.is_down(): parts.append("down")
	return ", ".join(parts)

func refresh_figures() -> void:
	if panel == null:
		return
	var entries: Array[Array] = []
	var ids: Array = app.room_chars.occupants.keys()
	ids.sort()
	for id: int in ids:
		entries.append([id, "%s  #%d" % [name_of(id), id]])
	panel.refresh_figures(entries)

func describe(id: int) -> String:
	var mob: Dictionary = app.room_chars.occupants.get(id, {})
	if mob.is_empty():
		return "[color=#8a9bb0]Nobody chosen.[/color]"
	var look: Dictionary = RoomOccupantsBodies.appearance_for(app.occupants, mob)
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % str(mob.get("name", "")))
	var source: String = "a hand's choice (mobs.json)" if look.get("by_hand", false) \
		else "the notables' table" if look.has("notable") and not proposals.notables.has(str(look["notable"])) \
		else "the proposed look" if look.has("notable") \
		else "the studio's choice of kind" if chosen.has(str(mob.get("name", ""))) \
		else "the catalogue, by the name"
	lines.append("From: " + source)
	lines.append("Model: " + str(look.get("model", "")).get_file())
	lines.append("Kind: %s   height %.2f" % [str(look.get("archetype", "?")), TypedRead.num(look, "height", 1.7)])
	for field: String in ["tint", "body_tint", "emission"]:
		if look.get(field) is Color:
			var colour: Color = look[field]
			lines.append("%s: #%s" % [field.replace("_", " "), colour.to_html(false)])
	var marks: PackedStringArray = []
	for mark: String in ["stand_in", "silhouette", "by_hand"]:
		if look.get(mark, false): marks.append(mark.replace("_", "-"))
	if not marks.is_empty(): lines.append("Marks: " + ", ".join(marks))
	if look.get("accessories") is Array and not TypedRead.arr(look, "accessories").is_empty():
		var worn: PackedStringArray = []
		for piece: Variant in look["accessories"]:
			worn.append(TypedRead.text(TypedRead.dict_of(piece), "kind") if piece is Dictionary else str(piece))
		lines.append("Wears: " + ", ".join(worn))
	var view: EntityView = app.occupants.views.get(id)
	if view != null:
		lines.append("Now: " + state_of(view))
		var held: String = str(mob["weapon"]) if mob.get("weapon") is String else "nothing"
		lines.append("Holds: %s (kind %s, class %s, stance %s)" % [held, view.weapons.weapon_kind, view.weapons.weapon_class(), view.weapons.stance()])
		var missing: PackedStringArray = []
		for entry: Array in EntityView.ACTION_CLIPS:
			if not view.has_action(str(entry[0])): missing.append(str(entry[0]))
		if not missing.is_empty(): lines.append("[color=#e0a060]No clip for: %s[/color]" % ", ".join(missing))
	if not str(look.get("evidence", "")).is_empty():
		lines.append("[color=#8a9bb0]%s[/color]" % str(look["evidence"]))
	return "\n".join(lines)

func _exit_tree() -> void:
	if is_instance_valid(proposals):
		proposals.free()
