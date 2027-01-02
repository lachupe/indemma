class_name SessionReaders
extends RefCounted

# The session's readers in one place (ARCH.5): a typed field for each reader of the session layer the explorer owns, the
# one forget(reason) every one of them answers to, and the one clock they share. build() makes the whole set (the
# composition root: MapExplorer's members are these objects), a bare SessionReaders.new() holds only the two item
# readers a window needs and takes the rest as a test gives them. The contexts hand it out (`Contexts.session.readers`),
# and SessionController asks it to forget instead of keeping a hand list. A reader that lives in a higher layer (the HUD's, the features') keeps its own `forget()` hook.

## Why the readers forget: MMapper's link is down, or the character has left the game with the session up (rented,
## quit, back at the menu, or MUME gone).
const LINK_DOWN: String = "link-down"
const LEFT_GAME: String = "left-game"
## Pulled into the void (FEAT.195): out of its room, still in the game. Only the room's people and things go; the
## vitals, the sheet, the modes, the group and what is carried stay true.
const IN_VOID: String = "void"

const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")

var room_chars: RoomChars = null
var room_objects: GroundItems = null
var vitals: CharVitals = null
## The game's data as `$gmcp.` reads it (FEAT.369): every package's last payload, the merged ones from their readers.
var gmcp: GmcpValues = GmcpValues.new()
var char_sheet: CharSheet = null
var char_modes: CharModes = null
var skills: KnownSkills = null
var group: GroupState = null
var pk_switch: PkSwitch = null
var avatar_state: AvatarState = null
var char_moments: CharMoments = null
var world_clock: WorldClock = null
var weather: WeatherState = null
## The client's own reads and the Log, and what the character can do now: their timing is the registry's too.
var quiet: QuietRead = null
var important_log: ImportantLog = null
var transcript: TranscriptFilter = null
## MUME's viewer: every viewed text, whole (MMapper.View.Text, FIX.847); the session writes each into the Transcript.
var viewed: ViewedTexts = ViewedTexts.new()
var _terminal_tail: String = ""
var text_reader: TextReaderState = null
var comms_feed: CommsFeed = null
var skill_intel: SkillIntelState = null
var dialog_queries: DialogQueries = null
var track: TrackState = null
var stat_request: CharStatRequest = null
var teleport_look: TeleportLook = null
var actions: ActionModel = null
## What is known of MUME's creatures (data/mobs/mobs.json), and the fight as MMapper's combat events tell it.
var mob_db: MobDatabase = null
var combat_feed: CombatFeed = null
var room_event_feed: RoomEventFeed = null
## What the character wears and carries (MMapper.Char), and what lies and stands in the room (MMapper.Room.Contents):
## Nodes, made here once; the explorer lists them as features and puts them in the tree where their windows need them
## (a bare registry frees the ones nobody adopted).
var char_items: CharItemsScript = CharItemsScript.new()
var room_contents: RoomContentsScript = RoomContentsScript.new()
## The shared gear stats (data/items/item_stats.json), read the first time a window asks (stats()).
var item_stats: ItemStats = null
## The one item table (classifier()).
var item_classifier: ItemClassifier = null
## The doors (a world-layer Node, so only held as an Object here) and the trade: registered only for their timing; their
## own forget hooks stay theirs.
var doors: Object = null
var trade: TradeState = null
var coin_loot: CoinLoot = CoinLoot.new()
## The session controller's, made when it asks: a Node it adds to the UI.
var changed_rooms: ChangedRooms = null
## The room a position's MUME id names in the loaded map (MapMatch, ADR 0169).
var map_match: MapMatch = MapMatch.new()
## The clock they share (use_clock()).
var clock: SessionClock = SessionClock.new()

func feed_terminal(text: String, go_ahead: bool) -> void:
	var batch: String = _terminal_tail + text
	var cut: int = batch.length() if go_ahead else batch.rfind("\n") + 1
	_terminal_tail = batch.substr(cut)
	if cut == 0 and not go_ahead:
		return
	var lines: String = batch.left(cut)
	if text_reader != null:
		text_reader.feed_terminal(lines, go_ahead)
	if skill_intel != null:
		skill_intel.feed_terminal(lines, go_ahead)

func _init() -> void:
	HeldNodes.own(self)

func surroundings_told() -> bool:
	return not vitals.vitals.is_empty() and room_chars.listed()

func make_changed_rooms() -> ChangedRooms:
	if changed_rooms == null:
		changed_rooms = ChangedRooms.new()
	return changed_rooms

## The whole set, each made here once: the session's composition root.
static func build(reactions: Reactions) -> SessionReaders:
	var readers := SessionReaders.new()
	readers.make_changed_rooms()
	readers.room_chars = RoomChars.new()
	readers.room_objects = GroundItems.new()
	readers.room_objects.fixed = FixedObjects.new()
	readers.vitals = CharVitals.new()
	var vitals: CharVitals = readers.vitals
	readers.room_chars.name_source = func() -> String: return vitals.character
	readers.char_sheet = CharSheet.new()
	vitals.sheet = readers.char_sheet
	readers.gmcp.holders[Protocol.CHAR_VITALS] = func() -> Dictionary: return vitals.vitals
	readers.gmcp.holders[Protocol.CHAR_STATUS_VARS] = func() -> Dictionary: return vitals.status
	readers.char_modes = CharModes.new()
	vitals.character_switched.connect(readers.char_sheet.clear)
	vitals.character_switched.connect(readers.room_chars.await_list)
	vitals.character_switched.connect(readers.char_modes.clear)
	vitals.character_switched.connect(readers.coin_loot.reset)
	readers.skills = KnownSkills.new()
	readers.group = GroupState.new()
	readers.pk_switch = PkSwitch.new()
	readers.pk_switch.watch(vitals, readers.room_chars)
	readers.avatar_state = AvatarState.new()
	readers.avatar_state.watch(vitals, readers.group, readers.room_chars)
	readers.world_clock = WorldClock.new()
	readers.weather = WeatherState.new()
	readers.quiet = QuietRead.new()
	readers.important_log = ImportantLog.new()
	readers.transcript = TranscriptFilter.new()
	readers.text_reader = TextReaderState.new()
	readers.comms_feed = CommsFeed.new(reactions)
	readers.skill_intel = SkillIntelState.new()
	readers.dialog_queries = DialogQueries.new()
	readers.dialog_queries.watch_character(vitals)
	readers.track = TrackState.new()
	readers.stat_request = CharStatRequest.new()
	readers.teleport_look = TeleportLook.new()
	readers.actions = ActionModel.new()
	readers.mob_db = MobDatabase.new()
	readers.combat_feed = CombatFeed.new()
	readers.room_chars.watch(readers.combat_feed)
	readers.char_sheet.timers.watch(readers.combat_feed, readers.group, readers.room_chars)
	readers.char_moments = CharMoments.new()
	readers.char_moments.watch(vitals, readers.combat_feed)
	readers.room_event_feed = RoomEventFeed.new()
	readers.trade = TradeState.new()
	readers.room_contents.classifier = readers.classifier()
	readers.char_items.classifier = readers.classifier()
	HeldNodes.own(readers)
	return readers

## The readers that are Nodes the explorer also lists as features: their own `forget()` hook is not called twice.
func members() -> Array[Object]:
	return [room_chars, room_objects, vitals, char_sheet, char_modes, skills, group, avatar_state, world_clock, weather, mob_db, combat_feed, room_event_feed, quiet, important_log, transcript, text_reader, comms_feed, skill_intel, dialog_queries, track, stat_request, teleport_look, actions, char_items, room_contents]

## Whether `reader` is one of these.
func owns(reader: Object) -> bool:
	return reader != null and members().has(reader)

## Every reader reports empty, for `reason`. Nothing observed outlives the link or the character; the game's clock
## and the weather go with the link only for the clock (while MMapper is attached it keeps the game's time whether
## or not a character is in the game).
func forget(reason: String) -> void:
	if room_chars != null:
		room_chars.forget()
	if room_objects != null:
		room_objects.clear(true)
	if avatar_state != null:
		avatar_state.forget()
	if reason == IN_VOID:
		if track != null:
			track.forget(reason)
		if dialog_queries != null:
			dialog_queries.invalidate_room()
		room_contents.forget()
		coin_loot.change_room("")
		return
	coin_loot.reset()
	_terminal_tail = ""
	if actions != null:
		actions.forget()
	if combat_feed != null:
		combat_feed.thrown = false
	gmcp.forget()
	viewed.forget()
	if dialog_queries != null:
		dialog_queries.reset_session()
	if text_reader != null:
		text_reader.forget()
	if comms_feed != null:
		comms_feed.forget()
	if skill_intel != null:
		skill_intel.forget()
	if track != null:
		track.forget(reason)
	if vitals != null:
		vitals.clear()
	if char_sheet != null:
		char_sheet.clear()
	if char_modes != null:
		char_modes.clear()
	if skills != null:
		skills.forget(reason)
	if group != null:
		group.clear()
	if pk_switch != null:
		pk_switch.forget()
	if world_clock != null and reason == LINK_DOWN:
		world_clock.clear()
	if weather != null:
		weather.clear()
	char_items.forget()
	room_contents.forget()
	coin_loot.reset()

## Puts `items` where the registry's own stood (a host that built its own, a test's).
func use_char_items(items: CharItemsScript) -> void:
	if items != char_items and is_instance_valid(char_items) and char_items.get_parent() == null:
		char_items.free()
	char_items = items
	if char_items.classifier == null:
		char_items.classifier = classifier()
	HeldNodes.own(self)

## The one ItemClassifier of the session: made the first time, then handed to everyone through the contexts.
func classifier() -> ItemClassifier:
	if item_classifier == null:
		item_classifier = ItemClassifier.new()
	return item_classifier

## A table for a window built without a session (a test's, a probe's): the only other place one is made. A window in the
## game gets `classifier()` of the registry when it mounts.
static func bare_classifier() -> ItemClassifier:
	return ItemClassifier.new()

## The one ItemStats of the session: read from its file the first time, then handed to everyone.
func stats() -> ItemStats:
	if item_stats == null:
		item_stats = ItemStats.loaded()
	return item_stats

## Hands `shared` (this one's, where none is given) to every reader with a timing.
func use_clock(shared: SessionClock = null) -> void:
	if shared != null:
		clock = shared
	coin_loot.clock = clock
	if room_chars != null:
		room_chars.clock = clock.seconds
	if vitals != null:
		vitals.clock = clock.seconds
	if group != null:
		group.following.clock = clock.seconds
	if avatar_state != null:
		avatar_state.clock = clock
	if char_moments != null:
		char_moments.clock = clock.wall
	if char_sheet != null:
		char_sheet.clock = clock.seconds
		char_sheet.timers.clock = clock
		char_sheet.affects.clock = clock.wall
	if char_modes != null:
		char_modes.clock = clock.seconds
	if skills != null:
		skills.clock = clock.seconds
	if doors != null:
		doors.set("clock", clock.msec)
	if trade != null:
		trade.clock = clock.seconds
	coin_loot.clock = clock
	if char_sheet != null:
		char_sheet.needs.clock = clock.seconds
	if quiet != null:
		quiet.clock = clock.seconds
	if important_log != null:
		important_log.clock = clock.wall
	if text_reader != null:
		text_reader.clock = clock.wall
	if comms_feed != null:
		comms_feed.clock = clock.wall
	if skill_intel != null:
		skill_intel.clock = clock.wall
	if dialog_queries != null:
		dialog_queries.clock = clock.seconds
	if track != null:
		track.clock = clock.seconds
	if actions != null:
		actions.clock = clock.seconds
