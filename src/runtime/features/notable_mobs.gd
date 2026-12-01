extends Node

# MUME's named NPCs, and the keepers of its shops, guilds and inns.
#
# A creature's name is usually enough to draw it: an orc is an orc. It is not enough for the ones
# players go looking for. Elrond's name says nothing about an elf, Tom Bombadil's nothing about a
# hat, and "a bearded man" towering over the beehives is Beorn only because of where he stands. The
# notable table (data/mobs/notables.json, curated by hand) says what each of them looks like: the
# body, how tall, the colours, what they carry, how they stand and a short name for the plate.
#
# This feature joins the explorer through its hooks and nothing else:
#
#   * an appearance hook, asked after a hand's choice in the mob database and before the creature
#     catalogue reads the name, answers with the notable's look;
#   * a flag source adds what a room offers to the room panel's flags line -- weapon shop, mage
#     guild, inn, stable, post -- from the mapper's flags;
#   * it tells RoomLayout which names keep a shop, a guild or an inn, and stands those keepers,
#     in a room whose layout sets no spot for them, at the counter or the altar when that is in
#     the player's view and otherwise at the far side of the room ahead of them;
#   * it shortens a notable's nameplate to the table's title: "Elrond", not "Elrond the…";
#   * it knows the keepers of the player's room and what each is offered for (offered_roles(), and
#     roles_seen_in_play() for Discovery mode), which the keeper's card and the right-click menu on
#     him show as his role's verbs (ThingCard, docs/current/hud-and-input.md, "Room card, thing card and examine dialog"); it opens a keeper's
#     window (open_keeper()), and gives the room menu its entries for the room's keepers (ids
#     400-499), shown where the click is beside them, and the Character menu its Shop, Guild and
#     Inn. What MUME answered to this character is remembered in the mob database, and a keeper
#     known to refuse the character is offered nothing. The room menu's entries are offered only
#     while the client drives. The word that stood over a picked keeper's head ("Trade",
#     "Practise", "Inn") went with the keeper's card, 2026-10-03.
#
# Only NPCs are matched. A player may be called Gandalf.

const TABLE_PATH: String = "res://data/mobs/notables.json"
## The roles a notable may have. Only the three RoomLayout knows keep a spot.
const ROLES: Array[String] = ["notable", "guildmaster", "shopkeeper", "innkeeper"]
## What an entry names to find its NPC; never inherited through `like`, with the entry's own name
## for the plate and its evidence.
const MATCH_FIELDS: Array[String] = ["names", "lines", "local_names", "rooms", "title", "evidence", "verified", "marks", "like"]
## The pieces of a room a keeper stands in front of, best first, by role.
const KEEPER_ANCHORS: Dictionary = {
	"shopkeeper": ["counter", "stall"],
	"innkeeper": ["counter"],
	"guildmaster": ["altar", "shelf", "weapon_rack", "table", "guild_banner", "banner_small", "target"],
}
## A room that sells but lets no rooms still has its bartender behind the counter, and an inn its
## shopkeeper: where a room's flags give one of these roles and not the other, the other shares its
## spot.
const SHARED_ROLES: Dictionary = {"shopkeeper": "innkeeper", "innkeeper": "shopkeeper"}
## How far to the side of straight ahead each keeper stands at the far side of a room that keeps
## more than one, so that no two stand on one point.
const KEEPER_LATERAL: Array[float] = [0.0, -1.8, 1.8]
## The mob database's imported flags that make a keeper.
const FLAG_ROLES: Dictionary = {"shop": "shopkeeper", "guild": "guildmaster", "rent": "innkeeper"}
## What a keeper offers, by role: the room menu's label, the first id of the role's range and how
## many it holds, and the trade windows' method that opens it.
const KEEPER_ACTIONS: Array = [
	["shopkeeper", "Trade with %s", 400, 50, "open_shop"],
	["guildmaster", "Practise with %s", 450, 30, "open_guild"],
	["innkeeper", "Inn: %s", 480, 20, "open_inn"],
]
const KEEPER_IDS: Vector2i = Vector2i(400, 499)
## A keeper's own line in the room, which says what it is wherever it stands.
const KEEPER_LINES: Dictionary = {
	"shopkeeper": ["waiting to buy or sell", "buy or sell some goods"],
	"guildmaster": ["willing to teach"],
}
## The roles the room card's header offers a verb for, as a place rather than a keeper (place_roles(), FIX.33), and
## how often the header's verbs are worked out again, in seconds.
const PLACE_ROLES: Array[String] = ["shopkeeper", "guildmaster"]
const PLACE_EVERY: float = 0.25
## The words TradeState may give a role in keeper_answered, as RoomLayout.ROLES.
const ANSWER_ROLES: Dictionary = {"shop": "shopkeeper", "shopkeeper": "shopkeeper", "trade": "shopkeeper",
	"guild": "guildmaster", "guildmaster": "guildmaster", "teacher": "guildmaster", "practise": "guildmaster",
	"practice": "guildmaster", "inn": "innkeeper", "innkeeper": "innkeeper", "rent": "innkeeper"}
## The room panel's word for a role MUME answered in a room the map does not flag for it.
const SERVICE_WORDS: Dictionary = {"shopkeeper": "shop", "guildmaster": "guild", "innkeeper": "inn"}
## How the mob database marks what MUME answered, and how many refusals it keeps of one keeper.
const ANSWERED: String = "observed live"
const REFUSALS_KEPT: int = 16

## The typed contexts, bound by add_feature before this joins the tree (ARCH.17).
var ctx: Contexts = null
## Each notable by key, with `like` already laid in.
var notables: Dictionary = {}
var error: String = ""
## Every phrase that names a notable: {"words": PackedStringArray, "key": String, "local": bool}.
var _names: Array[Dictionary] = []
## Every phrase of a room line: {"words": PackedStringArray, "key": String}.
var _lines: Array[Dictionary] = []
## Name, room line and room -> key, since a figure's look is asked for again on every change.
var _matched: Dictionary = {}
## The role spots as last laid out here, which roles this added to them, and what they were laid
## out for, so that they are laid out again only when the room, the player or the hand's spots move.
var _spots: Dictionary = {}
var _added: Array[String] = []
var _laid_for: Array = []
## Until the room card's place verbs are worked out again (keep_place_verbs()), in seconds.
var _place_wait: float = 0.0

## The trade windows, when a test or a caller gives them; otherwise the explorer's `trade_windows`.
var windows: Object = null
## What MUME answered, as read from the mob database and learnt since: room key -> {mob key: roles}.
var _learnt: Dictionary = {}
## Mob key -> the refusals seen of it: {room, role, race, side, words, at}.
var _refusals: Dictionary = {}
## Where keeper_answered comes from once found (TradeState).
var _answers: Object = null
## The keepers the room menu was last opened with, by the index its ids count.
var _menu_keepers: Array[Dictionary] = []
## The lines logged for want of trade windows, for a test to read.
var missing_windows: int = 0

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	if notables.is_empty():
		load_table()
	if ctx == null:
		return
	ctx.session.occupants.appearance_hooks.append(appearance)
	ctx.ui.flag_sources.append(flag_words)
	# Connected after RoomOccupants, which built the figure by the time these run.
	ctx.session.room_chars.occupant_added.connect(func(id: int, _mob: Dictionary) -> void: retitle(id))
	ctx.session.room_chars.occupant_updated.connect(func(id: int, _mob: Dictionary, changed: PackedStringArray) -> void:
		if "name" in changed:
			retitle(id))
	ctx.session.room_chars.occupants_reset.connect(retitle_all)
	remember_keepers(ctx.session.mob_db)
	learn_keepers(ctx.session.mob_db)
	if ctx.ui.hud != null:
		register_menu(ctx.ui.hud.menu.registry)
		ctx.ui.hud.info.place_verb_pressed.connect(open_place)
	ctx.ui.context_providers.append(self)

## What was matched belongs to the session that saw it.
func forget() -> void:
	_matched.clear()
	_laid_for = []
	_menu_keepers.clear()

# -- The table ---------------------------------------------------------------------------------

## Reads the notable table. False, with `error` set, when the file is unusable; an entry with no
## way to be matched is reported and left out.
func load_table(path: String = TABLE_PATH) -> bool:
	notables.clear()
	_names.clear()
	_lines.clear()
	_matched.clear()
	var parsed: Variant = JsonFile.read_quiet(path) if FileAccess.file_exists(path) else null
	if not parsed is Dictionary:
		error = "Invalid notable table: " + path
		push_warning(error)
		return false
	var data: Dictionary = parsed
	if int(data.get("schema", 0)) != 1 or not data.get("notables") is Dictionary:
		error = "Expected notable table schema 1 in " + path
		push_warning(error)
		return false
	var raw: Dictionary = data["notables"]
	for key: String in raw:
		var entry: Dictionary = (raw[key] as Dictionary).duplicate(true)
		var base: String = str(entry.get("like", ""))
		if not base.is_empty():
			if not raw.has(base):
				push_warning("Notable %s is like %s, which is not in the table" % [key, base])
			else:
				var inherited: Dictionary = (raw[base] as Dictionary).duplicate(true)
				for field: String in MATCH_FIELDS:
					inherited.erase(field)
				inherited.merge(entry, true)
				entry = inherited
		var role: String = str(entry.get("role", ""))
		if not role.is_empty() and not role in ROLES:
			push_warning("Notable %s has an unknown role %s" % [key, role])
			entry.erase("role")
		notables[key] = entry
		var local: bool = not (entry.get("rooms", []) as Array).is_empty()
		for phrase: Variant in entry.get("names", []):
			add_phrase(_names, str(phrase), key, false)
		for phrase: Variant in entry.get("local_names", []):
			if local:
				add_phrase(_names, str(phrase), key, true)
		# A room line is the NPC's own sentence, specific enough to count anywhere.
		for phrase: Variant in entry.get("lines", []):
			add_phrase(_lines, str(phrase), key, false)
	error = ""
	return true

static func add_phrase(into: Array[Dictionary], phrase: String, key: String, local: bool) -> void:
	var words: PackedStringArray = RoomLayout.name_words(phrase)
	if not words.is_empty():
		into.append({"words": words, "key": key, "local": local})

## Tells RoomLayout who keeps a role: the table's named keepers, and the mob database's entries
## whose imported flags say shop, guild or rent.
func remember_keepers(database: MobDatabase) -> void:
	for key: String in notables:
		var role: String = str(notables[key].get("role", ""))
		if role in RoomLayout.ROLES:
			for phrase: Variant in notables[key].get("names", []):
				KeeperRoles.remember(str(phrase), role)
	if database == null:
		return
	# The imported sources are in `imported`: `mobs` holds only what this client wrote (seen,
	# examined, model), so reading the flags there found none.
	for key: Variant in database.imported:
		if str(key).begins_with("line:"):
			continue
		for role: String in flagged_roles(database, str(key)):
			KeeperRoles.remember(str(key), role)

## The roles the mob database's imported mobs.yml flags give the creature filed under `key`:
## shop, guild and rent as RoomLayout.ROLES.
static func flagged_roles(database: MobDatabase, key: String) -> Array[String]:
	var roles: Array[String] = []
	if database == null or not database.imported.has(key):
		return roles
	var sources: Variant = (database.imported[key] as Dictionary).get("sources", {})
	if not sources is Dictionary:
		return roles
	for record: Variant in (sources as Dictionary).get("mobs.yml", []):
		if not record is Dictionary:
			continue
		for flag: Variant in (record as Dictionary).get("flags", []):
			var role: String = str(FLAG_ROLES.get(str(flag), ""))
			if not role.is_empty() and not role in roles:
				roles.append(role)
	return roles

# -- Matching ----------------------------------------------------------------------------------

## The notable a character is, or "". Its Room.Chars name first: the phrase that starts earliest
## in the name wins, then the longest, so "Elladan, son of Elrond" is Elladan. A name the table
## gives only for certain rooms counts only there. Failing the name, its room line, for NPCs MUME
## names only generically. `room` is the room's overlay key, mume:<server id> or the map-file id.
func match_key(mob: Dictionary, room: String = "") -> String:
	if mob.is_empty() or RoomChars.is_player(mob):
		return ""
	var name: String = RoomChars.bare_name(mob)
	var desc: String = str(mob.get("desc", "")) if mob.get("desc") is String else ""
	var cache: String = "%s|%s|%s" % [name, desc, room]
	if _matched.has(cache):
		return _matched[cache]
	var words: PackedStringArray = RoomLayout.name_words(name)
	var best: String = ""
	var best_start: int = 1 << 30
	var best_length: int = 0
	for phrase: Dictionary in _names:
		if phrase["local"] and not in_rooms(phrase["key"], room):
			continue
		var wanted: PackedStringArray = phrase["words"]
		var start: int = RoomLayout.phrase_at(words, wanted)
		if start < 0:
			continue
		if start < best_start or (start == best_start and wanted.size() > best_length):
			best = phrase["key"]
			best_start = start
			best_length = wanted.size()
	if best.is_empty() and not desc.is_empty():
		var line: PackedStringArray = RoomLayout.name_words(desc)
		for phrase: Dictionary in _lines:
			if phrase["local"] and not in_rooms(phrase["key"], room):
				continue
			var wanted: PackedStringArray = phrase["words"]
			if wanted.size() > best_length and RoomLayout.phrase_at(line, wanted) >= 0:
				best = phrase["key"]
				best_length = wanted.size()
	_matched[cache] = best
	return best

func in_rooms(key: String, room: String) -> bool:
	return not room.is_empty() and room in (notables.get(key, {}) as Dictionary).get("rooms", [])

## What a notable looks like, as appearance fields for RoomOccupants to lay over the catalogue's:
## archetype, the first of its models that is installed, height, girth, title, role, clips, body_tint,
## emission, mesh_tints, hide_meshes and accessories, with its colours as Color, and `notable` and
## `evidence` saying where the look came from.
func look_of(key: String) -> Dictionary:
	var entry: Dictionary = notables.get(key, {})
	if entry.is_empty():
		return {}
	var look: Dictionary = {"notable": key, "evidence": str(entry.get("evidence", ""))}
	if not str(entry.get("archetype", "")).is_empty():
		look["archetype"] = str(entry["archetype"])
	for path: Variant in entry.get("models", []):
		if ResourceLoader.exists(str(path)):
			look["model"] = str(path)
			break
	for field: String in ["title", "role"]:
		if not str(entry.get(field, "")).is_empty():
			look[field] = str(entry[field])
	if entry.has("height"):
		look["height"] = float(entry["height"])
	if entry.has("girth"):
		look["girth"] = float(entry["girth"])
	for field: String in ["body_tint", "emission"]:
		if entry.get(field) is String:
			look[field] = Color(str(entry[field]))
	if entry.get("mesh_tints") is Dictionary:
		var tints: Dictionary = {}
		for mesh: Variant in entry["mesh_tints"]:
			tints[str(mesh)] = Color(str(entry["mesh_tints"][mesh]))
		look["mesh_tints"] = tints
	if entry.get("hide_meshes") is Array:
		look["hide_meshes"] = (entry["hide_meshes"] as Array).duplicate()
	if entry.get("clips") is Dictionary:
		look["clips"] = (entry["clips"] as Dictionary).duplicate()
	if entry.get("accessories") is Array:
		look["accessories"] = CreatureCatalogue.worn_of(entry["accessories"])
	return look

## Hook: RoomOccupants.appearance_hooks. The notable's look, or nothing for anyone else.
func appearance(mob: Dictionary, _identity: String) -> Dictionary:
	var key: String = match_key(mob, room_here())
	return look_of(key) if not key.is_empty() else {}

## The overlay's key for the room the body stands in, or "" before there is one.
func room_here() -> String:
	if ctx == null or ctx.map.catalogue() == null or str(ctx.body.room()).is_empty() or not ctx.map.catalogue().rooms.has(ctx.body.room()):
		return ""
	return ctx.map.room_key(ctx.body.room())

## The rooms whose MOB infomarks name the notable: where it is usually found. For the editor and
## for checking a match; never drawn in play.
func usual_rooms(catalogue: MapCatalogue, key: String) -> Array[String]:
	var rooms: Array[String] = []
	var marks: Array = (notables.get(key, {}) as Dictionary).get("marks", [])
	if catalogue == null or marks.is_empty():
		return rooms
	for room: String in catalogue.mob_marks:
		for text: String in catalogue.mob_marks[room]:
			if text in marks and not room in rooms:
				rooms.append(room)
	return rooms

# -- The plate ---------------------------------------------------------------------------------

## Puts the notable's short title on its plate. Everyone else keeps RoomChars.title.
func retitle(id: int) -> void:
	var view: EntityView = ctx.session.occupants.view_of(id)
	if view == null:
		return
	var key: String = match_key(ctx.session.room_chars.occupants.get(id, {}), room_here())
	var title: String = str((notables.get(key, {}) as Dictionary).get("title", "")) if not key.is_empty() else ""
	if not title.is_empty():
		view.plate.set_title(title)

func retitle_all() -> void:
	for id: int in ctx.session.occupants.views:
		retitle(id)

# -- The room panel ----------------------------------------------------------------------------

## Hook: map_explorer.flag_sources. What the room offers, from the mapper's flags.
## And what MUME answered there where the map flags nothing of it: a bar that answered a `list` is a
## shop.
func flag_words(room_id: String) -> PackedStringArray:
	if ctx == null or ctx.map.catalogue() == null or not ctx.map.catalogue().rooms.has(room_id):
		return PackedStringArray()
	var words: PackedStringArray = MapPresentation.services(ctx.map.catalogue(), room_id)
	for role: String in learnt_roles(ctx.map.room_key(room_id)):
		var word: String = str(SERVICE_WORDS[role])
		var named: bool = false
		for given: String in words:
			named = named or given == word or given.ends_with(" " + word)
		if not named:
			words.append(word)
	return words

# -- Keepers' spots ----------------------------------------------------------------------------

## Each frame: listens for MUME's answers once something gives them, and keeps the keepers' spots.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"notables")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	if ctx == null:
		return
	connect_answers()
	keep_spots()
	_place_wait -= delta
	if _place_wait <= 0.0:
		_place_wait = PLACE_EVERY
		keep_place_verbs()

## Puts the place's verbs on the room card's header: what place_roles() offers, while this client drives.
func keep_place_verbs() -> void:
	if ctx.ui.hud == null:
		return
	ctx.ui.hud.info.show_place_verbs(place_roles() if driving() else ([] as Array[String]))

## Keeps the keepers' default spots in step with the room, the player and the hand's spots. The
## explorer lays out the role spots an overlay sets on every move; this adds the ones it does not
## set, for the roles the room's flags give or MUME answered there, once that has happened.
func keep_spots() -> void:
	if ctx.map.catalogue() == null or str(ctx.body.room()).is_empty() or not ctx.map.catalogue().rooms.has(ctx.body.room()):
		return
	var occupants: RoomOccupants = ctx.session.occupants
	var laid_for: Array = [ctx.body.room(), occupants.viewer, occupants.look, occupants.eyes, occupants.room_rect, ctx.ui.objects_view.taken()]
	if occupants.role_spots == _spots and laid_for == _laid_for:
		return
	_laid_for = laid_for
	var base: Dictionary = occupants.role_spots.duplicate()
	if occupants.role_spots == _spots:
		# Only the player moved: what this added before is laid out again.
		for role: String in _added:
			base.erase(role)
	var spots: Dictionary = default_spots(ctx.body.room(), base)
	_added.clear()
	for role: Variant in spots:
		if not base.has(role):
			_added.append(str(role))
	_spots = spots
	if spots != occupants.role_spots:
		occupants.set_spots(spots, occupants.group_anchor)

## The room's role spots: `hand`, what its overlay sets, and for each role its flags give that the
## overlay does not, RoomLayout.keeper_spot in front of the room's own pieces for that role.
func default_spots(room: String, hand: Dictionary) -> Dictionary:
	var spots: Dictionary = hand.duplicate()
	var roles: Array[String] = MapPresentation.keeper_roles(ctx.map.catalogue(), room)
	# A room MUME has answered as a shop, a guild or an inn though the map flags none.
	for role: String in learnt_roles(ctx.map.room_key(room)):
		if not role in roles:
			roles.append(role)
	var occupants: RoomOccupants = ctx.session.occupants
	for index: int in range(roles.size()):
		var role: String = roles[index]
		if spots.has(role):
			continue
		var lateral: float = KEEPER_LATERAL[index % KEEPER_LATERAL.size()] if roles.size() > 1 else 0.0
		spots[role] = RoomLayout.keeper_spot(occupants.viewer, occupants.look, occupants.room_rect, anchors_for(room, role),
			lateral, taken_in(room) + ctx.ui.objects_view.taken(), RoomOccupantsFloor.keeper_seer(occupants))
	for role: String in roles:
		var shared: String = str(SHARED_ROLES.get(role, ""))
		if not shared.is_empty() and not shared in roles and not spots.has(shared):
			spots[shared] = spots[role]
	return spots

## The room's built pieces a role belongs at, best first, as RoomLayout.keeper_spot takes them:
## where each stands, the way it faces, and how far in front of it a person stands.
func anchors_for(room: String, role: String) -> Array:
	var anchors: Array = []
	var view: Node = ctx.map.window().views.get(room)
	var props: Node = view.get_node_or_null("Props") if view != null else null
	if props == null:
		return anchors
	for kind: String in KEEPER_ANCHORS.get(role, []):
		for holder: Node in props.get_children():
			if not holder is Node3D or str(holder.get_meta("kind", "")) != kind:
				continue
			var placed := holder as Node3D
			var extent: AABB = placed.get_meta("extent", AABB())
			var front: Vector3 = placed.global_transform.basis.z
			anchors.append({"at": placed.global_position, "front": front,
				"reach": maxf(extent.end.z, 0.3) * placed.scale.z + 0.8})
	return anchors

## What stands on the room's floor, in the world, as RoomLayout.keeper_spot takes it: the scatter
## and the town's pieces MapProps keeps props out of, and the props themselves.
func taken_in(room: String) -> Array[Vector3]:
	var taken: Array[Vector3] = []
	var view: MapRoomView = ctx.map.window().views.get(room)
	if view == null:
		return taken
	# Through the room's whole transform, and as much smaller as it is drawn: the view's position alone put a miniature's
	# pieces -- the Prancing Pony's tables -- where they would stand at full size, and the crowd stood in them
	# (tools/figures_ground_probe.gd, docs/current/props-and-figures.md, "The room's people").
	for spot: Vector3 in PropSlots.occupied(view):
		taken.append(placed_circle(view, spot))
	taken.append_array(band_pieces(view))
	var props := view.get_node_or_null("Props") as Node3D
	if props == null:
		return taken
	for holder: Node in props.get_children():
		var placed := holder as Node3D
		if placed == null:
			continue
		var spec: Dictionary = RoomProps.kinds().get(str(placed.get_meta("kind", "")), {})
		if spec.is_empty() or str(spec.get("place", "")) == "span":
			continue
		for spot: Vector3 in PropSlots.footprints(spec, {"position": placed.position, "yaw": placed.rotation.y}):
			taken.append(placed_circle(props, spot))
	return taken

## How high over its foot a band's piece must stand to keep the crowd off, and how wide: lower or narrower pieces --
## a cobble, a tuft -- are stepped among.
const BAND_PIECE_HEIGHT: float = 0.35
const BAND_PIECE_RADIUS: float = 0.2
## The widest a band's piece keeps the crowd off: a tree's crown spreads far wider than its trunk.
const BAND_PIECE_WIDEST: float = 1.5

## The pieces RoomBands lays along a room's sides -- rocks, boulders, hedges, trees, cobbles -- as circles in the world
## (x, z, radius), each its own mesh's footprint as it is placed. PropSlots.occupied() reads the room's own scatter
## only, and 15 of 160 places of a crowd in steep and field rooms stood in a band's piece
## (tools/figures_ground_probe.gd, docs/current/props-and-figures.md, "The room's people"); the first block of the walkable record proposed there.
static func band_pieces(view: MapRoomView) -> Array[Vector3]:
	var result: Array[Vector3] = []
	# Its own sides' and the edges' it laid or claimed in the window's layer (EdgeLayer.held_by(), FEAT.132).
	var found_all: Array[Node] = []
	for root: Node in EdgeLayer.held_by(view):
		found_all.append_array(root.find_children("Band*", "MultiMeshInstance3D", true, false))
	for found: Node in found_all:
		var batch := found as MultiMeshInstance3D
		if not batch.has_meta("band") or batch.multimesh == null or batch.multimesh.mesh == null:
			continue
		var box: AABB = batch.multimesh.mesh.get_aabb()
		for pose: Transform3D in BatchPoses.of(batch):
			var placed: AABB = (batch.global_transform * pose) * box
			var foot: Vector3 = batch.global_transform * pose.origin
			var radius: float = minf(maxf(placed.size.x, placed.size.z) * 0.5, BAND_PIECE_WIDEST)
			if placed.end.y - foot.y < BAND_PIECE_HEIGHT or radius < BAND_PIECE_RADIUS:
				continue
			var middle: Vector3 = placed.get_center()
			result.append(Vector3(middle.x, middle.z, radius))
	return result

## A circle on the floor of `frame` (x, z, radius, MapProps' form) in the world, in the same form.
static func placed_circle(frame: Node3D, spot: Vector3) -> Vector3:
	var at: Vector3 = frame.global_transform * Vector3(spot.x, 0.0, spot.y)
	var across: Vector3 = frame.global_transform.basis * Vector3(spot.z, 0.0, 0.0)
	return Vector3(at.x, at.z, Vector2(across.x, across.z).length())

# -- Keepers: who keeps what ----------------------------------------------------------------------
#
# A keeper is known, strongest first, by what MUME answered this character in this room (a `list`,
# a `prac`, a refusal: TradeState.keeper_answered), the notable table's role, the mob database's
# imported shop, guild and rent flags, the room's mapper flags, and the keeper's own line in the
# room. What MUME answered is kept in the mob database under the keeper's seen part, as
# `keeper: {provenance, roles: {room: [roles]}, refused: [...]}`, so that a bar the map never
# flagged is a shop from its first `list` on; a refusal is kept with the character's race and side,
# and a keeper known to refuse this character is offered nothing.

## Whether this client drives the session: nothing is offered while it only observes.
func driving() -> bool:
	return ctx != null and ctx.sink().driving()

## The trade windows (src/runtime/hud/trade_windows.gd, another package's), or null while there are none.
func trade_windows() -> Object:
	if windows != null:
		return windows
	return ctx.ui.trade_windows() if ctx != null else null

## The keepers of the player's room that may be offered, in MUME's order: {id, name, roles}.
func keepers_here() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if ctx == null or ctx.map.catalogue() == null or not ctx.map.catalogue().rooms.has(ctx.body.room()):
		return found
	var chars: RoomChars = ctx.session.room_chars
	for id: int in chars.order:
		if not chars.occupants.has(id) or chars.is_own_mount(id):
			continue
		var mob: Dictionary = chars.occupants[id]
		var roles: Array[String] = offered_roles(id, mob)
		if not roles.is_empty():
			found.append({"id": id, "name": keeper_name(mob), "roles": roles})
	return found

## The roles a character of the player's room is offered for: the ones it is known to keep, less
## those it is known to refuse this character, and none in a town the character is not welcome in.
func offered_roles(id: int, mob: Dictionary) -> Array[String]:
	var offered: Array[String] = []
	if RoomChars.is_player(mob) or not welcomed_here(ctx.body.room()):
		return offered
	var key: String = mob_key(mob)
	var room: String = room_here()
	var standing: Dictionary = character_standing()
	for role: String in keeper_sources(id, mob, ctx.body.room()):
		if not refuses(key, room, role, standing):
			offered.append(role)
	return offered

## The roles a character of the player's room is offered for that were seen in play, which is all
## Discovery mode shows of a keeper (docs/current/hud-and-input.md, "Room card, thing card and examine dialog", the user's answer 10): the
## ones MUME answered him as to this character in this room (`_learnt`: a `list`, a `prac`, an
## `offer`), and the ones his own line in the room says ("waiting to buy or sell", KEEPER_LINES). Not
## the ones known only from the notables' table, the mob database or the map's flags. The one reader
## for the room card's role word and the keeper's card's verbs.
func roles_seen_in_play(id: int, mob: Dictionary) -> Array[String]:
	var seen: Array[String] = []
	var offered: Array[String] = offered_roles(id, mob)
	if offered.is_empty():
		return seen
	var answered: Array = (_learnt.get(room_here(), {}) as Dictionary).get(mob_key(mob), [])
	var line: String = str(mob.get("desc", "")).to_lower() if mob.get("desc") is String else ""
	var sources: Dictionary = keeper_sources(id, mob, ctx.body.room())
	for role: String in offered:
		# A room's own Inn flag counts as seen for its standing innkeeper: the room a player stands in says it is an
		# inn, so his Price and Rent are offered at once, even in Discovery mode (the user, 2026-10-12).
		var said: bool = role in answered or (role == "innkeeper" and str(sources.get(role, "")) == "room flags")
		for phrase: String in KEEPER_LINES.get(role, []):
			said = said or phrase in line
		if said:
			seen.append(role)
	return seen

## What makes a character of the player's room a keeper: role -> the strongest source that says so,
## in the order of strength ("answered", "notable", "mob database", "room flags", "room line").
func keeper_sources(id: int, mob: Dictionary, room_id: String) -> Dictionary:
	var sources: Dictionary = {}
	if RoomChars.is_player(mob):
		return sources
	# No map loaded (a test without --map, or before the load): no room to read roles from.
	if ctx.map.catalogue() == null or ctx.map.catalogue().rooms == null or not ctx.map.catalogue().rooms.has(room_id):
		return sources
	var room: String = ctx.map.room_key(room_id)
	var key: String = mob_key(mob)
	for role: String in (_learnt.get(room, {}) as Dictionary).get(key, []):
		sources[role] = "answered"
	var notable: String = str((notables.get(match_key(mob, room), {}) as Dictionary).get("role", ""))
	if notable in RoomLayout.ROLES and not sources.has(notable):
		sources[notable] = "notable"
	for role: String in flagged_roles(ctx.session.mob_db, key):
		if not sources.has(role):
			sources[role] = "mob database"
	for role: String in MapPresentation.keeper_roles(ctx.map.catalogue(), room_id):
		if not sources.has(role) and keeps_flagged(id, mob, role):
			sources[role] = "room flags"
	var line: String = str(mob.get("desc", "")).to_lower() if mob.get("desc") is String else ""
	for role: String in KEEPER_LINES:
		for phrase: String in KEEPER_LINES[role]:
			if not sources.has(role) and phrase in line:
				sources[role] = "room line"
	return sources

## Whether, in a room whose flags give `role`, this is the one keeping it: its name says so
## (KeeperRoles.role_of), or no one's does and it is the only one of MUME's people there.
func keeps_flagged(id: int, mob: Dictionary, role: String) -> bool:
	if KeeperRoles.role_of(RoomChars.bare_name(mob)) == role:
		return true
	var chars: RoomChars = ctx.session.room_chars
	for other: int in chars.order:
		if other == id or not chars.occupants.has(other) or chars.is_own_mount(other):
			continue
		var them: Dictionary = chars.occupants[other]
		if not RoomChars.is_player(them):
			return false
	return true

## The name a keeper is offered under: the notable's title, or MUME's name without its article.
func keeper_name(mob: Dictionary) -> String:
	var title: String = str((notables.get(match_key(mob, room_here()), {}) as Dictionary).get("title", ""))
	if not title.is_empty():
		return title
	var bare: String = RoomChars.bare_name(mob)
	return bare.substr(0, 1).to_upper() + bare.substr(1)

## The mob database's key for a character: the entry its name is filed under.
func mob_key(mob: Dictionary) -> String:
	var key: String = MobDatabase.key_of(RoomChars.bare_name(mob))
	return ctx.session.mob_db.filed_under(key) if ctx != null and ctx.session.mob_db != null else key

## The character's race and side, as the race table has them: MUME's word for the race first
## (Char.StatusVars), then the profile's.
func character_standing() -> Dictionary:
	var race: String = ""
	var side: String = ""
	var table: Object = ctx.session.race_table()
	var status: Dictionary = ctx.session.vitals.status if ctx.session.vitals != null else {}
	for word: String in [str(status.get("race", "")), str(status.get("subrace", ""))]:
		if race.is_empty() and not word.is_empty():
			race = table.race_for_mume(word) if table != null else word.strip_edges().to_lower()
	var profile: Dictionary = ctx.session.profile()
	if race.is_empty():
		race = str(profile.get("race", ""))
	if table != null and not race.is_empty():
		side = str(table.race(race).get("side", ""))
	if side.is_empty():
		side = str(profile.get("side", ""))
	return {"race": race, "side": side}

## Stub: whether the character is welcome in the town of `room_id`, by `info`'s "You are welcome in
## <towns>" line. MMapper reads that line (CharLines' g_sheetInfoOnly) but does not publish it yet,
## and where a room's town comes from is an open question (docs/current/session-and-protocol.md, "Shops and guilds"), so this is
## true until both exist: the entry is offered and a refusal, once seen, is remembered.
func welcomed_here(_room_id: String) -> bool:
	var sheet: CharSheet = ctx.session.char_sheet
	var towns: Variant = sheet.value("welcome") if sheet != null else null
	if towns is Array:
		pass # To be matched against the room's town once something says which town a room is in.
	return true

## Whether `key` is known to refuse a character of `standing` the role in `room`: a refusal seen
## there for that role (or for any), of the same race and side wherever both are known.
func refuses(key: String, room: String, role: String, standing: Dictionary) -> bool:
	for refusal: Dictionary in _refusals.get(key, []):
		if str(refusal.get("room", "")) != room:
			continue
		var said: String = str(refusal.get("role", ""))
		if not said.is_empty() and said != role:
			continue
		if same_standing(refusal, standing):
			return true
	return false

static func same_standing(refusal: Dictionary, standing: Dictionary) -> bool:
	var compared: int = 0
	for field: String in ["race", "side"]:
		var theirs: String = str(refusal.get(field, ""))
		var ours: String = str(standing.get(field, ""))
		if theirs.is_empty() or ours.is_empty():
			continue
		if theirs != ours:
			return false
		compared += 1
	return compared > 0

## The roles MUME has answered in a room, by its overlay key, whoever answered.
func learnt_roles(room: String) -> Array[String]:
	var roles: Array[String] = []
	var keepers: Dictionary = _learnt.get(room, {})
	for key: String in keepers:
		for role: String in keepers[key]:
			if not role in roles:
				roles.append(role)
	return roles

## Reads what MUME answered from the mob database, as keeper_answered() kept it there.
func learn_keepers(database: MobDatabase) -> void:
	_learnt.clear()
	_refusals.clear()
	if database == null:
		return
	for key: String in database.mobs:
		var kept: Variant = database.seen_of(key).get("keeper")
		if not kept is Dictionary:
			continue
		var rooms: Variant = (kept as Dictionary).get("roles", {})
		if rooms is Dictionary:
			for room: Variant in rooms:
				for role: Variant in rooms[room]:
					learn_role(key, str(room), str(role))
		var refused: Array[Dictionary] = []
		for refusal: Variant in (kept as Dictionary).get("refused", []):
			if refusal is Dictionary:
				refused.append(refusal)
		if not refused.is_empty():
			_refusals[key] = refused

func learn_role(key: String, room: String, role: String) -> bool:
	if not role in RoomLayout.ROLES:
		return false
	var keepers: Dictionary = _learnt.get(room, {})
	var roles: Array = keepers.get(key, [])
	if role in roles:
		return false
	roles.append(role)
	keepers[key] = roles
	_learnt[room] = keepers
	KeeperRoles.remember(key, role)
	return true

## Listens to TradeState.keeper_answered once there is one: the trade windows' own.
## Follows the windows given: when they change, the answers are taken from the new ones only.
func connect_answers() -> void:
	var found: Object = null
	var shown: Object = trade_windows()
	for field: String in ["trade_state", "state"]:
		if found == null and shown != null and field in shown:
			found = shown.get(field) as Object
	if found != null and not found.has_signal("keeper_answered"):
		found = null
	if found == _answers and (found == null or is_instance_valid(found)):
		return
	if _answers != null and is_instance_valid(_answers) and _answers.is_connected("keeper_answered", keeper_answered):
		_answers.disconnect("keeper_answered", keeper_answered)
	_answers = found
	if found != null and not found.is_connected("keeper_answered", keeper_answered):
		found.connect("keeper_answered", keeper_answered)

## Hook: TradeState.keeper_answered. MUME answered `keeper` in the player's room -- served it as
## `role` (a `list`, a `prac`, an `offer`), or refused it, in `words` -- and that is remembered in the
## mob database, marked observed live: a role for the room, or a refusal with the character's race
## and side. A later answer that serves the character takes back a refusal of its race and side.
func keeper_answered(keeper: String, role: String, refused: bool, words: String) -> void:
	var room: String = room_here()
	if room.is_empty() or ctx.session.mob_db == null:
		return
	var key: String = answering(keeper)
	if key.is_empty():
		return
	var given: String = str(ANSWER_ROLES.get(role.strip_edges().to_lower(), ""))
	var standing: Dictionary = character_standing()
	var database: MobDatabase = ctx.session.mob_db
	var seen: Dictionary = database.seen_of(key).duplicate(true)
	var before: String = JSON.stringify(seen)
	var kept: Dictionary = seen.get("keeper", {}) if seen.get("keeper") is Dictionary else {}
	kept["provenance"] = ANSWERED
	var refusals: Array = kept.get("refused", [])
	if refused:
		var record: Dictionary = {"room": room, "role": given, "race": str(standing["race"]),
			"side": str(standing["side"]), "words": words.strip_edges().left(200), "at": JsonStore.today()}
		var known: bool = false
		for other: Variant in refusals:
			known = known or (other is Dictionary and str(other.get("room", "")) == room and str(other.get("role", "")) == given
				and str(other.get("race", "")) == record["race"] and str(other.get("side", "")) == record["side"])
		if not known:
			refusals.append(record)
			if refusals.size() > REFUSALS_KEPT:
				refusals = refusals.slice(refusals.size() - REFUSALS_KEPT)
	else:
		refusals = refusals.filter(func(other: Variant) -> bool:
			return not (other is Dictionary and str(other.get("room", "")) == room
				and (str(other.get("role", "")).is_empty() or str(other.get("role", "")) == given)
				and same_standing(other, standing)))
		if not given.is_empty():
			var rooms: Dictionary = kept.get("roles", {}) if kept.get("roles") is Dictionary else {}
			var roles: Array = rooms.get(room, [])
			if not given in roles:
				roles.append(given)
			rooms[room] = roles
			kept["roles"] = rooms
			learn_role(key, room, given)
	if refusals.is_empty():
		kept.erase("refused")
	else:
		kept["refused"] = refusals
	seen["keeper"] = kept
	database.store_seen(key, seen, before)
	var typed: Array[Dictionary] = []
	for other: Variant in refusals:
		if other is Dictionary:
			typed.append(other)
	if typed.is_empty():
		_refusals.erase(key)
	else:
		_refusals[key] = typed

## The mob database's key for the keeper MUME named: the character of the player's room its words
## name ("Angdil" for Angdil the elven smith), or the name itself.
func answering(keeper: String) -> String:
	var wanted: PackedStringArray = RoomLayout.name_words(keeper)
	if wanted.is_empty():
		return ""
	var chars: RoomChars = ctx.session.room_chars
	for id: int in chars.order:
		var mob: Dictionary = chars.occupants.get(id, {})
		if not mob.is_empty() and not RoomChars.is_player(mob) and RoomLayout.phrase_at(RoomLayout.name_words(RoomChars.bare_name(mob)), wanted) >= 0:
			return mob_key(mob)
	return ctx.session.mob_db.filed_under(MobDatabase.key_of(keeper))

# -- The room menu --

## Hook: map_explorer.context_providers. For each keeper of the player's room, while this client
## drives the session and the room clicked is that room: Trade with, Practise with, Inn. The room
## menu leaves them out where the click is on a keeper, whose own verbs it then lists under his name
## (RoomMenu.show_room_context()).
func context_items(_point: Vector2, room_id: String) -> Array:
	_menu_keepers.clear()
	if ctx == null or not driving() or room_id != ctx.body.room():
		return []
	var entries: Array = []
	var keepers: Array[Dictionary] = keepers_here()
	for action: Array in KEEPER_ACTIONS:
		for index: int in range(mini(keepers.size(), int(action[3]))):
			if action[0] in keepers[index]["roles"]:
				entries.append([str(action[1]) % keepers[index]["name"], int(action[2]) + index])
	if not entries.is_empty():
		_menu_keepers = keepers
	return entries

## Takes only the ids it offered when the menu opened, so that another provider in the range keeps its own.
func context_action(id: int) -> bool:
	if id < KEEPER_IDS.x or id > KEEPER_IDS.y:
		return false
	for action: Array in KEEPER_ACTIONS:
		var index: int = id - int(action[2])
		if index < 0 or index >= int(action[3]) or index >= _menu_keepers.size():
			continue
		if not action[0] in _menu_keepers[index]["roles"]:
			continue
		if driving():
			open_keeper(str(action[0]), _menu_keepers[index])
		return true
	return false

## Opens the window for a keeper's role through the trade windows, or says in one line that there
## are none yet. What Trade and Practise on a keeper's card do, the room menu's entries and the
## Character menu's.
func open_keeper(role: String, keeper: Dictionary) -> bool:
	var method: String = ""
	for action: Array in KEEPER_ACTIONS:
		if action[0] == role:
			method = str(action[4])
	var shown: Object = trade_windows()
	if shown == null or method.is_empty() or not shown.has_method(method):
		missing_windows += 1
		var line: String = "No trade windows in this build: %s is not opened." % str(keeper.get("name", "the keeper"))
		if ctx.ui.console != null:
			ctx.ui.console.write_notice(line)
		else:
			print(line)
		return false
	shown.call(method, str(keeper.get("name", "")))
	return true

# -- The Character menu --

## Character › Shop, Guild and Inn: the first keeper of the player's room with that role, or for a Shop and a Guild
## the place itself where the room is one with no keeper to click (place_roles(), FIX.33: a stable), greyed while
## there is neither or this client does not drive. A keeper's card, the room menu and the room card's header open
## the same windows; the menu is where a player looks for them first (TODO 9.12).
func register_menu(registry: MenuRegistry) -> void:
	registry.add_separator("Character", 40)
	var order: int = 50
	for entry: Array in [["shopkeeper", "Shop"], ["guildmaster", "Guild"], ["innkeeper", "Inn"]]:
		var role: String = entry[0]
		registry.add(StringName("character." + str(entry[1]).to_lower()), "Character", str(entry[1]), func() -> void:
			var keeper: Dictionary = keeper_of(role)
			if not keeper.is_empty():
				open_keeper(role, keeper)
			else:
				open_place(role),
			order).when(func() -> bool: return driving() and (not keeper_of(role).is_empty() or role in place_roles()))
		order += 10

## The first keeper of the player's room offered for a role, or {}.
func keeper_of(role: String) -> Dictionary:
	for keeper: Dictionary in keepers_here():
		if role in keeper["roles"]:
			return keeper
	return {}

## What the player's room offers to trade or to learn as a place, whether or not a keeper stands in it to click
## (FIX.33, the user, 2026-10-03: a stable has no keeper, a Black Númenórean guildmaster walks about, and which shop
## serves a character depends on its race): "shopkeeper" where the map's flags say shop (SHOP and the trades) or the
## room has a stable (the STABLE load flag), "guildmaster" where they say guild; and either where a keeper of it
## stands here (keepers_here()) or MUME answered a `list` or a `prac` in this room (learnt_roles()). In
## PLACE_ROLES' order. Who is refused is not guessed here: the window asks, and shows MUME's refusal.
func place_roles() -> Array[String]:
	var roles: Array[String] = []
	if ctx == null or ctx.map.catalogue() == null or str(ctx.body.room()).is_empty() or not ctx.map.catalogue().rooms.has(ctx.body.room()):
		return roles
	var found: Array[String] = MapPresentation.keeper_roles(ctx.map.catalogue(), ctx.body.room())
	var loadflags: Array = ctx.map.catalogue().rooms[ctx.body.room()]["fields"].get("loadflag", [])
	if loadflags.has("STABLE"):
		found.append("shopkeeper")
	found.append_array(learnt_roles(room_here()))
	# A keeper's own roles as the room card names them: in Discovery mode only those seen in play.
	var seen_only: bool = bool(ctx.ui.discovery_enabled())
	for keeper: Dictionary in keepers_here():
		var id: int = int(keeper["id"])
		found.append_array(roles_seen_in_play(id, ctx.session.room_chars.occupants[id]) if seen_only else keeper["roles"])
	for role: String in PLACE_ROLES:
		if role in found:
			roles.append(role)
	return roles

## A place's verb pressed on the room card's header: the window of `role` opens as a keeper's Trade or Practise
## opens it -- for the room's keeper of that role where one stands here, else for none, MUME's own `list` or `prac`
## answering for the place. Nothing while this client only observes.
func open_place(role: String) -> bool:
	if not driving() or role not in place_roles():
		return false
	var keeper: Dictionary = keeper_of(role)
	return open_keeper(role, keeper if not keeper.is_empty() else {"name": ""})
