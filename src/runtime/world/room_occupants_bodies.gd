class_name RoomOccupantsBodies
extends RefCounted

# The bodies of the room's people: building a figure, giving the bodies out a few a frame, and dressing them from
# what the room lists of them. Moved out of room_occupants.gd as a group; the state stays on the RoomOccupants it
# is handed.

## The most waiting figures whose model is looked up in one frame (give_bodies()).
const CarriedLight = preload("res://src/runtime/bodies/carried_light.gd")
const LOOKS_PER_FRAME: int = 4
## How long a figure that came in without a name waits for one before it is given a body anyway (FIX.185): a mount
## that comes in under its rider is announced by its id alone, and its name follows in an Update a few tenths later.
const NAMELESS_WAIT_SECONDS: float = 3.0
const UNNAMED: StringName = &"bodied_unnamed"

static func build_view(occ: RoomOccupants, mob: Dictionary) -> EntityView:
	var at_x: int = Time.get_ticks_usec()
	var got_x: EntityView = build_view_x(occ, mob)
	RoomOccupantsDrawn.spent("build_view", at_x)
	return got_x

static func build_view_x(occ: RoomOccupants, mob: Dictionary) -> EntityView:
	var view := EntityView.new()
	view.rigs = occ.rigs
	occ.add_child(view)
	# Nothing is read from a record without a name (FIX.185): MUME announces a mount that comes in under its rider by
	# its id alone, and the townsfolk a nameless record resolves to put "a man riding another man". Its body waits for
	# the Update that names it (give_bodies()).
	var nameless: bool = RoomChars.identity(mob).is_empty()
	var due: bool = not nameless and body_due(occ)
	var appearance: Dictionary = {}
	var model: String = ""
	if due:
		appearance = dressed(occ, mob)
		model = str(appearance.get("model", ""))
		if occ.rigs.first_use(model):
			# A model new to the room is made ready over some frames (RigPool.step()) rather than in this one:
			# its figure waits for its body as the third of a frame does.
			occ.rigs.want(model)
			occ._bodies_given -= 1
			due = false
	if not due:
		# Everything but the body, so that what the figure is doing is known when the body comes.
		view.plate.set_title(RoomChars.plate_title(mob))
		view.plate.set_colour(RoomOccupants.title_colour(mob))
		view.set_pose(str(mob.get("position", "standing")))
		view.set_engaged(RoomChars.in_combat(mob))
		view.set_water(occ.water)
		view.scale = Vector3.ONE * occ.figure_scale()
		# Kept until the body comes, and hung on it then (EntityView.rebody()).
		RoomOccupants.arm(view, mob, usual_gear(occ, mob))
		var waiting: Dictionary = {"view": view, "mob": mob, "since": Time.get_ticks_msec()}
		if not model.is_empty():
			waiting["model"] = model
		occ._unbodied.append(waiting)
		return view
	view.configure_creature(appearance, RoomChars.plate_title(mob))
	note_unnamed(occ, view, mob)
	occ.catalogue.dress(view, appearance)
	keep_looks(view, appearance)
	occ.zones.saw(mob, model)
	view.plate.set_colour(RoomOccupants.title_colour(mob))
	view.set_pose(str(mob.get("position", "standing")))
	view.set_engaged(RoomChars.in_combat(mob))
	view.set_water(occ.water)
	view.scale = Vector3.ONE * occ.figure_scale()
	RoomOccupants.arm(view, mob, usual_gear(occ, mob))
	return view

## What a figure brought with it stays when it goes (MaterialLibrary's header): its model's scene, with its meshes
## and materials, and one material of each kind its own tinted copies are (CreatureCatalogue.dress()). The last orc
## leaving took the orc's meshes and shaders with it, to be read and compiled again for the next one, and a shader
## freed while it still compiled held the game's frame.
static func keep_looks(view: Node3D, appearance: Dictionary) -> void:
	var at_x: int = Time.get_ticks_usec()
	keep_looks_x(view, appearance)
	RoomOccupantsDrawn.spent("keep_looks", at_x)

static func keep_looks_x(view: Node3D, appearance: Dictionary) -> void:
	MaterialLibrary.pin(str(appearance.get("model", "")))
	# Its meshes' own materials, their overrides and the tinted copies: one of each kind is kept.
	MaterialLibrary.keep_under(view)
	# And a body of its model is built ahead once nothing waits, for the next of its kind to come in (RigPool).
	var figure := view as EntityView
	if figure != null and figure.rigs != null:
		figure.rigs.spare(str(appearance.get("model", "")))

## Whether another body may be built this frame, counting it if so. Outside the tree there are no
## frames to spread them over, and every body is built at once, as it always was.
static func body_due(occ: RoomOccupants) -> bool:
	if not occ.is_inside_tree():
		return true
	var frame: int = Engine.get_process_frames()
	if frame != occ._bodies_frame:
		occ._bodies_frame = frame
		occ._bodies_given = 0
	if occ._bodies_given >= occ.bodies_per_frame:
		return false
	occ._bodies_given += 1
	return true

## Gives the waiting figures their bodies, as many as this frame allows. The body goes on through
## EntityView.rebody(), which keeps the figure: where it stands or is walking to, what it is doing,
## down on the floor or in the saddle, and the title on its plate, which a notable's may have
## replaced meanwhile. A figure already taken away is skipped; one on its way out still gets its
## body, so that it is seen leaving.
##
## A figure whose model is new to the room waits on, and those behind it are served: the pool makes the model
## ready a step a frame (RigPool.step(), driven from here), and the figure takes the body it made.
static func give_bodies(occ: RoomOccupants) -> void:
	# The zone's models are made ready only in a quiet frame (ZonePreload.step() says whether this is one).
	occ.rigs.step(occ._unbodied.is_empty(), occ.zones.step())
	var at: int = 0
	var looked: int = 0
	while at < occ._unbodied.size():
		var entry: Dictionary = occ._unbodied[at]
		var held: Variant = entry["view"]
		if not is_instance_valid(held) or (held as EntityView).is_queued_for_deletion() \
				or (held as EntityView).plate.get_parent() != null:
			occ._unbodied.remove_at(at)
			continue
		var view: EntityView = held
		var id: int = occ.id_of(view)
		var mob: Dictionary = occ.mob_of(id) if id >= 0 else {}
		if mob.is_empty():
			mob = entry["mob"]
		var appearance: Dictionary = {}
		if not entry.has("model") and RoomChars.identity(mob).is_empty() \
				and Time.get_ticks_msec() - int(entry.get("since", 0)) < int(NAMELESS_WAIT_SECONDS * 1000.0):
			# Not named yet: its name is on its way (build_view()).
			at += 1
			continue
		if not entry.has("model"):
			# Which model it is to be, found once (reading a name is half a millisecond): a few a frame.
			if looked >= LOOKS_PER_FRAME and occ.is_inside_tree():
				return
			looked += 1
			appearance = look_for(occ, entry, mob)
			entry["model"] = str(appearance.get("model", ""))
		if occ.rigs.first_use(str(entry["model"])):
			occ.rigs.want(str(entry["model"]))
			at += 1
			continue
		if not body_due(occ):
			return
		occ._unbodied.remove_at(at)
		if appearance.is_empty():
			appearance = look_for(occ, entry, mob)
		view.rebody(appearance, view.plate.title)
		note_unnamed(occ, view, mob)
		occ.catalogue.dress(view, appearance)
		keep_looks(view, appearance)
		occ.zones.saw(mob, str(appearance.get("model", "")))
		RoomOccupants.arm(view, mob, usual_gear(occ, mob))
		occ.body_came(view)
		occ.bodies_new = true

static func look_for(occ: RoomOccupants, entry: Dictionary, mob: Dictionary) -> Dictionary:
	var kept: Dictionary = entry.get("look", {})
	return dressed(occ, mob) if kept.is_empty() else kept.duplicate()

static func note_unnamed(occ: RoomOccupants, view: EntityView, mob: Dictionary) -> void:
	var identity: String = RoomChars.identity(mob)
	if identity.is_empty() or occ.catalogue.is_unseen(identity):
		view.set_meta(UNNAMED, true)
	else:
		view.remove_meta(UNNAMED)

## What a character is drawn as, coloured for who it is: the catalogue's tint says what kind of
## creature this is, and who it is fighting, and whether it is a player, outranks that and is
## applied over the top.
static func dressed(occ: RoomOccupants, mob: Dictionary) -> Dictionary:
	var at_x: int = Time.get_ticks_usec()
	var got_x: Dictionary = dressed_x(occ, mob)
	RoomOccupantsDrawn.spent("dressed", at_x)
	return got_x

static func dressed_x(occ: RoomOccupants, mob: Dictionary) -> Dictionary:
	var appearance: Dictionary = appearance_for(occ, mob)
	appearance["tint"] = RoomOccupants.tint(mob, appearance.get("tint", Color(0.55, 0.53, 0.48)))
	return appearance

## What a creature is drawn as: the body a hand chose for it in the mob database, or else the
## creature catalogue's reading of its name. Players always go to the catalogue, which reads only
## the race words in a player's name. A body a hand or a hook chooses drops what the catalogue
## said about its own model (CreatureCatalogue.with_model): a stand-in's tint and clips are not
## the chosen body's.
##
## A spider is drawn as the ladybird while Settings > Comfort > Spiders as ladybirds is on (SpiderComfort.swapped()).
static func appearance_for(occ: RoomOccupants, mob: Dictionary) -> Dictionary:
	return SpiderComfort.swapped(occ.database, mob, own_appearance(occ, mob))

static func own_appearance(occ: RoomOccupants, mob: Dictionary) -> Dictionary:
	var identity: String = RoomChars.identity(mob)
	var choice: Dictionary = {} if occ.database == null or RoomChars.is_player(mob) \
		else occ.database.assignment(MobDatabase.key_of(str(mob.get("name", ""))), str(mob.get("desc", "")))
	if choice.is_empty():
		for hook: Callable in occ.appearance_hooks:
			var answer: Variant = hook.call(mob, identity)
			if answer is Dictionary and not (answer as Dictionary).is_empty():
				var named: String = str((answer as Dictionary).get("archetype", ""))
				var looks: Dictionary = occ.catalogue.appearance_of(named, identity) if not named.is_empty() \
					else occ.catalogue.resolve(identity)
				looks = CreatureCatalogue.with_model(looks, str((answer as Dictionary).get("model", "")))
				looks.merge(answer as Dictionary, true)
				if RoomChars.is_player(mob):
					looks.erase("side")
				return looks
		if RoomChars.is_player(mob):
			var player: String = str(mob.get("name", ""))
			var race: String = occ.races.race_of(mob)
			return CreatureCatalogue.with_model(occ.catalogue.resolve_player(player, race), occ.looks.body_of(player, race))
		return occ.catalogue.resolve(identity, race_of(occ, mob))
	var archetype: String = str(choice.get("archetype", ""))
	var appearance: Dictionary = occ.catalogue.appearance_of(archetype, identity) if not archetype.is_empty() \
		else occ.catalogue.resolve(identity, race_of(occ, mob))
	appearance = CreatureCatalogue.with_choice(appearance, choice)
	appearance["by_hand"] = MobDatabase.chosen_by_hand(choice)
	if choice.has("made_for"):
		appearance["made_for"] = str(choice["made_for"])
	return appearance

static func race_of(occ: RoomOccupants, mob: Dictionary) -> String:
	if occ.database == null or RoomChars.is_player(mob):
		return ""
	return occ.database.race_of(MobDatabase.key_of(str(mob.get("name", ""))))

static func refresh_appearance(occ: RoomOccupants, key: String) -> void:
	redraw_all(occ, func(mob: Dictionary) -> bool:
		var filed: String = MobDatabase.key_of(str(mob.get("name", "")))
		return filed == key or (occ.database != null and occ.database.primary(filed) == key))

static func refresh_player(occ: RoomOccupants, key: String) -> void:
	redraw_all(occ, func(mob: Dictionary) -> bool:
		return RoomChars.is_player(mob) and PlayerRaces.key_of(str(mob.get("name", ""))) == key)

static func refresh_looks(occ: RoomOccupants, names: Dictionary) -> void:
	redraw_all(occ, func(mob: Dictionary) -> bool:
		return RoomChars.is_player(mob) and names.has(PlayerLooks.scrambled(str(mob.get("name", "")))))

static func refresh_spiders(occ: RoomOccupants) -> void:
	redraw_all(occ, func(mob: Dictionary) -> bool: return SpiderComfort.is_spider(occ.database, mob))

static func redraw_all(occ: RoomOccupants, wanted: Callable) -> void:
	for id: int in occ.views.keys():
		var mob: Dictionary = occ.mob_of(id)
		if wanted.call(mob):
			redraw(occ, occ.views[id], mob)
	occ.corpses.redress(wanted)

static func redraw(occ: RoomOccupants, view: EntityView, mob: Dictionary) -> void:
	var appearance: Dictionary = dressed(occ, mob)
	view.rebody(appearance, view.plate.title)
	occ.catalogue.dress(view, appearance)
	keep_looks(view, appearance)
	occ.bodies_new = true

static func update_occupant(occ: RoomOccupants, id: int, mob: Dictionary, changed: PackedStringArray) -> void:
	var view: EntityView = occ.views.get(id)
	if view == null or occ.is_dead(id):
		return
	if "name" in changed or "type" in changed or "labels" in changed:
		occ.line.names_changed()
	if "name" in changed:
		# The body is left alone on a rename. MUME relabels the same creature as its state
		# changes -- a magpie becomes an angry magpie -- and swapping the model for that
		# would read as one creature replacing another.
		view.plate.set_title(RoomChars.plate_title(mob))
		if view.has_meta(UNNAMED) and not RoomChars.identity(mob).is_empty():
			note_unnamed(occ, view, mob)
			var appearance: Dictionary = dressed(occ, mob)
			view.rebody(appearance, RoomChars.plate_title(mob))
			occ.catalogue.dress(view, appearance)
			keep_looks(view, appearance)
			occ.bodies_new = true
			RoomOccupants.arm(view, mob, usual_gear(occ, mob))
	if "name" in changed or "fighting" in changed or "type" in changed:
		view.plate.set_colour(RoomOccupants.title_colour(mob))
	if "fighting" in changed:
		view.set_engaged(RoomChars.in_combat(mob))
		occ._hint_foe.erase(id)
		occ.relayout(true)
		# The fighters turn to each other at once, not only at the first blow (face_foe()).
		occ.face_foe(id)
	if "weapon" in changed:
		RoomOccupants.arm(view, mob, usual_gear(occ, mob))
	if RoomChars.mount_changed(changed):
		# Someone mounted, dismounted, or changed who they ride (RoomChars.mount_pairs()): the rows close up or open for it.
		var riders_before: int = occ.riders()
		var own_before: EntityView = occ.own_mount_view()
		occ.sync_pairs()
		if occ.riders() != riders_before or occ.own_mount_view() != own_before:
			occ.relayout(true)
	# Room.Chars says how everyone else stands. A pose the text gave in between -- a bash puts a
	# figure on the floor at once -- is put right by the next word MUME sends about that figure,
	# whichever field it is about, so that a bash nothing in Room.Chars confirmed does not leave a
	# figure sitting for the rest of the visit. The same goes for every look-alike: a bash that
	# opens a fight is pinned on the first creature of that name, since none of them is fighting
	# yet, and when it was another, the bystander wrongly seated may never be spoken of again. The
	# dead stay down, whatever Room.Chars still says of them until their Remove arrives.
	# A figure the text knocked down a moment ago is held down against a word that still calls it
	# standing, unless that word is its position changing (BASH_HOLD_SECONDS). Its look-alikes are
	# put right at once where this word confirms that this one is the one on the floor.
	var said: String = str(mob.get("position", "")).to_lower()
	occ.repose(id, "position" in changed)
	var confirmed: bool = "position" in changed and not said in RoomOccupants.STANDING_WORDS
	var bare: String = RoomOccupants.who(mob)
	for other: int in occ.views:
		if other != id and RoomOccupants.who(occ.mob_of(other)) == bare:
			occ.repose(other, confirmed)

## Dresses the player's own figure, and `also` (the ghost), from MMapper.Char.Equipment
## (CharItems.equipment_changed): what is wielded, in both hands where MUME says so; what is worn or
## used as a shield; a bow, crossbow or sling held with nothing wielded, as the weapon; anything else
## held but a light (the light is CarriedLight's, EntityView.set_carried_light()), in the other hand. Nothing wielded is
## bare-handed. The player's figure reaches briefly when the weapon changes after the first listing.
## The gear players saw a creature with (MobDatabase.gear_of(): MumeDB's records), as RoomOccupants.arm() hangs it:
## {"weapon", "two_handed", "shield", "offhand"}, each only where it was seen. A weapon is what it wielded ("wielded
## two-handed" in both hands, "wielded" in one, as MUME said); a bow it held is its weapon where it wielded none; a
## shield is what it wore as one; the offhand is another weapon it held (a light, a key, anything not a weapon,
## stays off). Empty for a player, without a database, and for a creature nobody saw armed.
static func usual_gear(occ: RoomOccupants, mob: Dictionary) -> Dictionary:
	var at_x: int = Time.get_ticks_usec()
	var got_x: Dictionary = usual_gear_x(occ, mob)
	RoomOccupantsDrawn.spent("usual_gear", at_x)
	return got_x

static func usual_gear_x(occ: RoomOccupants, mob: Dictionary) -> Dictionary:
	if occ.database == null or RoomChars.is_player(mob):
		return {}
	var found: Dictionary = {}
	var held: Array[String] = []
	for piece: Dictionary in occ.database.gear_of(MobDatabase.key_of(str(mob.get("name", "")))):
		var item: String = str(piece.get("item", ""))
		match str(piece.get("slot", "")):
			"wielded", "wielded two-handed":
				if not found.has("weapon"):
					found["weapon"] = item
					found["two_handed"] = str(piece["slot"]) == "wielded two-handed"
			"worn as shield":
				if not found.has("shield"):
					found["shield"] = item
			"held":
				held.append(item)
	for item: String in held:
		var kind: String = RoomOccupants.WeaponKinds.kind_of(item)
		if kind.is_empty() or kind in ["light", "odd", "shield"]:
			continue
		if not found.has("weapon") and kind in ["bow", "crossbow", "sling"]:
			found["weapon"] = item
			found["two_handed"] = RoomOccupants.WeaponKinds.two_handed_default(item, kind)
		elif not found.has("offhand"):
			found["offhand"] = item
	return found

## What the player's figure shows of `items` (Char.Equipment): {weapon, two_handed, shield, offhand}, each "" or false
## where there is none, read as set_player_equipment() above says. Shared with the Equipment doll's figure (FEAT.25), so
## that the doll wears what the world body wears.
static func player_gear(items: Array) -> Dictionary:
	var wielded: Dictionary = {}
	var shield: String = ""
	var held: Array[String] = []
	for entry: Variant in items:
		if not entry is Dictionary:
			continue
		var item: Dictionary = entry
		var name: String = str(item.get("name", ""))
		match str(item.get("slot", "")):
			"wielded":
				if wielded.is_empty():
					wielded = item
			"shield":
				shield = name
			"held":
				held.append(name)
	var weapon: String = str(wielded.get("name", ""))
	var both: bool = bool(wielded.get("twoHanded", false)) or "two-handed" in str(wielded.get("label", ""))
	var offhand: String = ""
	for name: String in held:
		var kind: String = RoomOccupants.WeaponKinds.kind_of(name)
		if kind == "light":
			continue
		if weapon.is_empty() and kind in ["bow", "crossbow", "sling"]:
			weapon = name
			both = RoomOccupants.WeaponKinds.two_handed_default(name, kind)
		elif offhand.is_empty():
			offhand = name
	return {"weapon": weapon, "two_handed": both, "shield": shield, "offhand": offhand}

static func set_player_equipment(occ: RoomOccupants, items: Array, also: Array = [], classifier: ItemClassifier = null) -> Dictionary:
	var gear: Dictionary = player_gear(items)
	var light: Dictionary = CarriedLight.of(items, classifier)
	var weapon: String = str(gear["weapon"])
	var both: bool = bool(gear["two_handed"])
	var shield: String = str(gear["shield"])
	var offhand: String = str(gear["offhand"])
	var figures: Array = [occ.player] + also
	for index: int in range(figures.size()):
		var view: EntityView = figures[index] as EntityView
		if view == null or not is_instance_valid(view):
			continue
		var before: String = view.weapons.weapon_name
		var first: bool = not view.has_meta(&"equipped")
		view.set_meta(&"equipped", true)
		view.weapons.set_weapon(weapon, both, weapon.is_empty())
		view.weapons.set_shield(shield)
		view.weapons.set_offhand(offhand)
		view.set_carried_light(light)
		if index == 0 and not first and before != weapon:
			view.weapons.act_armed("sheathe" if weapon.is_empty() else "draw")
	return light
