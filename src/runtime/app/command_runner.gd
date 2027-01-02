class_name CommandRunner
extends RefCounted

const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")

signal config_imported(files: PackedStringArray)

# Where a Command meets the game (TODO 9.7, FEAT.365; CONTEXT.md: Command, Alias, Binding, Client command, Prompted
# binding, Core/Character profile). The language itself is CommandEngine's; this gives it the game's sinks and the one
# registry of its built-in Client commands (add(): name, help, handler, group, label), keeps the profiles in Godot's
# user folder, lays every Binding into the one resolver (InputBindings, hud.bindings) and runs what a key, a click or a
# menu entry is bound to (run_bound(), with the action guard on the outgoing line: spec rule 7).
#
#   a typed line          SessionController.submit_typed() -> run_typed(): `#` Client commands, Aliases, `;`; each
#                         resulting line goes on as a typed one went (SessionController.run_line(): offline steps
#                         and doors, then MUME).
#   a key                 InputController asks the resolver for the key's command and hands it to run_bound()
#   a click               mouse() from InputController._input(), ahead of the view: "Left on mob" first, then "Left"
#
# The built-ins, by group (spec, "Built-in commands"): Things #target #assist #rescue #select #card #take #examine; Moving #walk #ghost #goto; Camera #view #turn
# Windows #window #dismiss #leave #back #roommenu; Text
# #print #notice #banner #status #prompt #send; Rules #alias #action #gag #bind #var #button #import #export #reload #rules #help (and their #un...);
# Slots #slot #unslot; Project #createticket; Developer #dev #collect #scouting #socials.

## The explorer's ports (Contexts, ARCH.17): the HUD, the console, the figures, the body's eyes and the viewport.
var ports: Contexts
## The peers the Client commands and the dialogs call, set once by ExplorerRoot.wire_controllers().
var session_controller: SessionController
var input_controller: InputController
var main_menu: MainMenu
var room_menu: RoomMenu
var start_controller: StartController
var thing_card: ThingCard
var own_card: OwnCard
var ground_loot: GroundLoot
var examine_popup: ExaminePopup
var camera_pointer := CameraPointer.new()
var engine := CommandEngine.new()
var prompt := PromptField.new()
var prompt_openers: Dictionary[String, Callable] = {}
var tell_candidates := LastTeller.Candidates.new()
var holding: HeldKeys.Hold = null
var bindings_page: BindingsPage = null
var slots_page: SlotsPage = null
var aliases_page: AliasesPage = null
var actions_page: ActionsPage = null
var line_rules_page: LineRulesPage = null
var variables_page: VariablesPage = null
var files_page: RulesFilesPage = null
var slot_popover: SlotPopover = null
var copy_reset: CharCopyResetDialog = null
var docs_dialog: ClientDocsDialog = null
var setup_dialog: SetupDialog = null
var paths := PathTeller.new()
var open_keys: Callable
var open_settings_tab: Callable
var open_keymap_view: Callable
## The rules' folder: Godot's user folder, a test's, or a script run's scratch one (ScriptRun, FIX.697).
var root: String = ScriptRun.players(InputProfile.ROOT)
## The character whose profile is laid ("" for none) and what loading said, once.
var character_name: String = ""
var character_display_name: String = ""
## What the last load of the profiles found wrong, shown in the window.
var problems: PackedStringArray = []
## The figure picked when $target was last set by the player: a pick since makes $target the game's again.
var _target_pick: int = -1
var _target_at: float = -INF
var _target_synced: bool = false
## The label of the alias button being edited in the Prompted field, "" when one is added.
var _editing_button: String = ""
var _stamps: Dictionary[String, String] = {}
var _released: bool = false
var _reload_waits: bool = false
var _reload_says: bool = false
var _mirrored: bool = false
var _poll := Timer.new()
const POLL_S: float = 1.0
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
## slot_ask()'s "the cell's own label".
const ASK_OWN: String = "-ask"
## What #unslot hands put_slot(): the cell emptied (a bare `#slot N` presses it).
const EMPTY_SLOT: String = "-empty"
var _bound_run: bool = false
var _bound_about: Dictionary = {}
var _way_menu: PopupMenu = null
var _way_commands: Array[String] = []
var _way_place: Dictionary[String, String] = {}
var _way_target_door: Dictionary[String, String] = {}

func _init(explorer_ports: Contexts) -> void:
	HeldNodes.own(self)
	ports = explorer_ports
	audio = AudioCommand.new(explorer_ports)
	engine.send = send_line
	places.engine = engine
	engine.game_var = game_var
	engine.var_set = on_var_set
	engine.rule_starts = _begin
	engine.said.connect(func(text: String, bad: bool) -> void:
		ports.ui.console.write_reply(text, HudStyle.markup_colour(&"danger") if bad else ""))
	engine.changed.connect(on_changed)
	engine.tree.saved.connect(rules_saved)
	prompt.answered.connect(answer)
	add("dismiss", "#dismiss: Close dialog, the top-most one open", func(_a: String, _c: Dictionary) -> void: close_dialog(), "Windows", "Close dialog")
	add("leave", "#leave: Leave field, the text field typed into (the command line keeps its text)", func(_a: String, _c: Dictionary) -> void: leave_field(), "Windows", "Leave field")
	add("back", "#back: Play escape: the large map, then the first-person look, then the camera", func(_a: String, _c: Dictionary) -> void: input_controller.escape(), "Windows", "Play escape")
	add("window", "#window NAME [on|off]: opens or closes a window", window, "Windows", "Window")
	add("whois", "#whois [NAME]: open People to look up a player, or look up NAME at once", func(args: String, _c: Dictionary) -> void:
		whois_command(args), "Windows", "Whois")
	add("comms", "#comms [CHANNEL|all|only CHANNEL|pin|transparent|border|title|ornament|times WHEN|settings]: bare, open or close Communications; CHANNEL (tell, group, room, tales, songs,"
		+ " yells, prayers, watched, system) shows or hides its lines, all shows every channel, only CHANNEL that one alone;"
		+ " pin [on|off] keeps it on screen; transparent, border, title or ornament [on|off] is how it looks pinned;"
		+ " times always|ctrl|never is when the lines show their time (ctrl: while Ctrl is held); settings opens its settings bar",
		func(args: String, _c: Dictionary) -> void:
			var why: String = comms(args)
			if not why.is_empty():
				engine.said.emit("#comms: " + why, true), "Windows", "Communications")
	add("walk", "#walk forward|back|left|right|up|down: a step the way the camera faces in first and third person (north, west ... by the compass)", func(args: String, _c: Dictionary) -> void:
		var why: String = input_controller.walk(args, false)
		if not why.is_empty():
			engine.said.emit("#walk: " + why, true), "Moving", "Walk")
	add("ghost", "#ghost DIR|home: a ghost looks ahead one room (forward, left ... by the camera; north, west ... by the compass);"
		+ " home: back into the body (shipped on Alt's release)", func(args: String, _c: Dictionary) -> void:
		if args.strip_edges().to_lower() == "home":
			input_controller.navigator.end_peek()
			return
		var why: String = input_controller.walk(args, true)
		if not why.is_empty():
			engine.said.emit("#ghost: " + why, true), "Moving", "Ghost")
	add("aim", "#aim COMMAND: a held key's (hold:Space): while it is down a left click escapes towards the room clicked;"
		+ " let go, COMMAND runs unless a click came", func(args: String, context: Dictionary) -> void:
		var why: String = input_controller.aim(args, holding, kept_values(context))
		if not why.is_empty():
			engine.said.emit("#aim: " + why, true), "Moving", "Aim")
	add("peek", "#peek NAME: a held key's: what NAME shows while the key is held (reveal: what Alt shows, the lines' times at once"
		+ " and the key hints after the time set in Settings › Interface & HUD › Key hints; times: the times alone; keys: the hints alone; stat: MUME's `stat` in"
		+ " the lower right, at least 3 s)", func(args: String, _c: Dictionary) -> void:
		if ports.ui.hud == null:
			return
		var why: String = ports.ui.hud.peeks.watch(args.strip_edges().to_lower(), holding)
		if not why.is_empty():
			engine.said.emit("#peek: " + why, true), "Windows", "Peek")
	add("camera", "#camera zoom-in|zoom-out, or on a mouse button: orbit (target on click), pan (recentre on click), primary (map drag)",
		func(args: String, _c: Dictionary) -> void:
			if args in ["zoom-in", "zoom-out"]:
				ports.body.rig.wheel(args == "zoom-out")
				ports.body.rig.update_camera()
			else:
				engine.said.emit("#camera: bind orbit, pan or primary directly to a mouse button.", true), "Camera", "Camera")
	add("pointer", "#pointer: a held key's (hold:Ctrl): the pointer is free while it is down, and the view does not turn", func(_a: String, _c: Dictionary) -> void:
		if holding == null:
			engine.said.emit("#pointer: bind it to a held key (hold:Ctrl=#pointer)", true)
		else:
			input_controller.camera_controller.hold_pointer_free(holding), "Camera", "Free pointer")
	add("edit", "#edit earlier|later|search|clear|word|backspace|copy|paste|page-up|page-down: edit the command line, search the lines sent"
		+ " or scroll the transcript",
		func(args: String, _c: Dictionary) -> void:
			if args.strip_edges() not in EDITS:
				engine.said.emit("#edit: %s." % ", ".join(EDITS), true)
				return
			if args.strip_edges() == "search":
				ReverseSearch.press(ports.ui.viewport().gui_get_focus_owner())
			else:
				ports.ui.console.edit_command(args.strip_edges()), "Text", "Edit line")
	add("complete", "#complete: complete the word being typed in the command line; in a prompt's name box, take the highlighted name", func(_a: String, _c: Dictionary) -> void:
		if prompt.visible and prompt.pick.has_focus():
			prompt.confirm_pick()
		elif not ReverseSearch.accept(ports.ui.viewport().gui_get_focus_owner()) and ports.ui.console.is_typing():
			ports.ui.console.complete(), "Text", "Complete")
	add("cycle", "#cycle LIST: a #list's options on a key (Ctrl+L=#cycle view): a tap toggles the last two; with the"
		+ " modifier held each tap steps, its release commits; typed, it toggles", cycle, "Things", "Cycle")
	add("mode", "#mode log|transcript: the view, the Log over the world or the transcript (Ctrl+L switches: #cycle view)",
		func(args: String, _c: Dictionary) -> void:
		var why: String = ports.ui.hud.set_view_mode(args.strip_edges().to_lower()) if ports.ui.hud != null else "no HUD"
		if not why.is_empty():
			engine.said.emit("#mode: " + why, true), "Windows", "View mode")
	add("view", "#view next|prev|first|third|high|oblique|reset: the camera's view",func(args: String, _c: Dictionary) -> void:
		var why: String = input_controller.view(args)
		if not why.is_empty():
			engine.said.emit("#view: " + why, true), "Camera", "View")
	add("turn", "#turn left|right: a quarter turn of the view (high view and third person)", func(args: String, _c: Dictionary) -> void:
		var why: String = input_controller.turn(args)
		if not why.is_empty():
			engine.said.emit("#turn: " + why, true), "Camera", "Turn")
	add("select", "#select [WORD]: what cards and dialogs show: the figure WORD names (the clicked one), examined, its details up; the target stays", select, "Things", "Select")
	add("target", "#target WORD|next|prev|ally|kind|label|a|b|c|clear: whom fight commands hit, and $target (Tab: next); a, b, c: the figure with that label", target, "Things", "Target")
	add("assist", "#assist: assist the ally picked", func(_a: String, _c: Dictionary) -> void: input_controller.assist(), "Things", "Assist")
	add("change", "#change mood|cast|alert|wimpy VALUE|next|prev|swap: a mode through the HUD (its word waits, faded, for MUME;"
		+ " the fight's rules are asked as for a click); next and prev step along MUME's order; swap (mood and cast) goes"
		+ " between aggressive and wimpy, quick and normal", change, "Things", "Change")
	add("stat", "#stat: send `stat` to read OB, DB, PB and the moods again, as a click on the figures does (FEAT.409)", func(_a: String, _c: Dictionary) -> void:
		if ports.ui.hud != null:
			ports.ui.hud.stats.press_stat(), "Things", "Stat")
	add("rescue", "#rescue [worst|WORD]: rescue the ally picked (worst: the member worst off; WORD: the one MUME knows by it)", func(args: String, _c: Dictionary) -> void:
		input_controller.rescue(args), "Things", "Rescue")
	add("pk", "#pk [on|off|status]: toggle PK mode (turns off client-computed actions while on)",
		func(args: String, _c: Dictionary) -> void:
			var readers: SessionReaders = session_controller.readers if session_controller != null else null
			if readers == null or readers.pk_switch == null:
				return
			var reply: PkSwitch.Reply = readers.pk_switch.run_command(args)
			engine.said.emit(reply.text, reply.bad), "Things", "PK mode")
	add("dev", "#dev mobs|collector: a developer window (with %s ticked)" % MenuRegistry.DEVELOPER_PLACE, func(args: String, _c: Dictionary) -> void:
		var why: String = input_controller.developer_window(args)
		if not why.is_empty():
			engine.said.emit("#dev: " + why, true), "Developer", "Developer")
	add("prompt", "#prompt [-value=WORD] [-pick=VAR] LABEL: COMMAND: a field labelled LABEL; Enter runs COMMAND with what was"
		+ " typed as $0, $1 ... -value: what the field holds as it opens ($target, $tell); -pick: a box first, its options"
		+ " the variable's list (tellers: who to tell, those you traded tells with first), its word leading $0", ask, "Text", "Prompt")
	add("send", "#send TEXT: to MUME as it is, no alias or variable", func(args: String, _c: Dictionary) -> void: session_controller.sink.send(args), "Text", "Send")
	add("label", "#label [WORD]: gives the figure WORD names (the clicked one) a new random label", label_figure, "Things", "Label")
	add("card", "#card [WORD]: the card of the clicked thing, or of the figure WORD names", card, "Things", "Card")
	add("coinloot", "#coinloot on|off|status: collect coins from confirmed mob kills this session", func(args: String, _context: Dictionary) -> void:
		ports.ui.console.write_notice(session_controller.readers.coin_loot.configure(args)), "Things", "Coin looting")
	add("take", "#take [WORD]: get the clicked loot picture's thing from the ground (`get 2.sword`), or WORD's; with no sure word, `get` on the command line", func(args: String, context: Dictionary) -> void:
		ground_loot.take(args, context), "Things", "Take")
	add("examine", "#examine [WORD]: a figure (the clicked one or WORD's) opens its details dialog; a thing of the room is examined as typed", examine, "Things", "Examine")
	add("place", "#place: open the current place picture and lore", show_place, "Windows", "Place")
	add("way", "#way toggle|menu [DIR]: open or close a door, or open its actions menu", way, "Things", "Door")
	add("roommenu", "#roommenu: the room menu at the pointer", func(_a: String, context: Dictionary) -> void:
		var point: Vector2 = context.get("point", ports.ui.viewport().get_mouse_position())
		room_menu.show_room_context(point), "Windows", "Room menu")
	add("reload", "#reload: read the rules files again", func(_a: String, _c: Dictionary) -> void: reload(true), "Rules", "Reload the rules")
	add("import", "#import [-char] [FILE]: merge rules from a file (default import.txt in the config folder)", func(args: String, _c: Dictionary) -> void: import_file(args), "Rules", "Import")
	add("export", "#export [FILE]: write every rule to one file (export.txt in the config folder)", func(args: String, _c: Dictionary) -> void: export_file(args), "Rules", "Export")
	add("goto", "#goto ID: the view to a room by its MMapper id (mume:N and fp: keys too); in a game, the view only", func(args: String, _c: Dictionary) -> void:
		ports.ui.console.write_notice(session_controller.navigator.goto_command(args)), "Moving", "Go to")
	add("travel", "#travel ROOM: walk there room by room, the shortest way the character knows (a double click on a room)", func(args: String, _c: Dictionary) -> void:
		var said: String = session_controller.navigator.travel_command(args)
		if not said.is_empty():
			ports.ui.flash(said), "Moving", "Travel")
	add("createticket", "#createticket TEXT: file a bug or a request for the room viewed, sent to the Indemma project", func(args: String, _c: Dictionary) -> void:
		session_controller.create_ticket(args), "Project", "Create a ticket")
	add("socials", "#socials on|quiet|off: how socials show (quiet: not while anyone in the room fights)", func(args: String, _c: Dictionary) -> void:
		session_controller.run_socials(args), "Text", "Socials")
	add("collect", "#collect [on|off|status]: the collector", func(args: String, _c: Dictionary) -> void:
		session_controller.run_collect(args), "Developer", "Collect")
	add("scouting", "#scouting [here|ZONE|status|missing|stop]: the zone scouting", func(args: String, _c: Dictionary) -> void:
		session_controller.scouting(args), "Developer", "Scouting")
	add("rules", "#rules: show the rules folder's path and copy it", func(_a: String, _c: Dictionary) -> void: tell_folder(), "Rules", "Rules folder")
	add("loadmap", "#loadmap [FOLDER]: play on another map folder (no FOLDER: pick one); at launch, --map=FOLDER", func(args: String, _c: Dictionary) -> void:
		load_map(args), "Developer", "Load a map folder")
	add("savemobs", "#savemobs: write the mob database now (it saves itself a minute after a change and at the session's end)",
		func(_a: String, _c: Dictionary) -> void: session_controller.save_mobs(), "Developer", "Save the mob database")
	add("slot", "#slot N: press cell N of the action bar (bind a key to it: #bind 1=#slot 1) · #slot N SKILL · #slot N [-ask [LABEL:]] [NAME]=COMMAND: a skill or spell, or a command line, put on cell N (1-12 its skills and spells, 13-24 its commands row; Settings › Client Settings › Slots & Quick does the same); -ask: a click asks for input under LABEL (the cell's name where none) and runs COMMAND with it as $0, $1 ... · #slot N NAME=#action !LABEL: a switch, the cell shows on or off (#gag, #level, #mark, #event too) · put by an action it is never saved: it lasts until the game closes or you put something on that cell", func(args: String, context: Dictionary) -> void: put_slot(args, context), "Slots", "Cell")
	add("unslot", "#unslot N: empty cell N of the action bar (by an action: until the game closes)", func(args: String, context: Dictionary) -> void: put_slot(args.strip_edges() + " " + EMPTY_SLOT, context), "Slots", "Empty a cell")
	add("quick", QuickButtons.QUICK_HELP, quick, "Slots", "Quick button")
	add("unquick", QuickButtons.UNQUICK_HELP, unquick, "Slots", "Remove a quick button")
	add("calls", "#calls: the group's six calls (flee, rescue, disengage, wait, ride, go) in a list over the fight bar; again closes it",
		func(_a: String, _c: Dictionary) -> void: toggle_calls(), "Group", "Calls")
	engine.handlers["print"] = print_line
	add("notice", "#notice [-for SECONDS] [-clear] [COLOUR] [bold] [TEXT]: show TEXT beside the player frame (default 4s; -for 0 stays until #notice -clear)", notice_line, "Text", "Notice")
	add("banner", "#banner [-for SECONDS] [-clear] [COLOUR] [bold] [TEXT]: show TEXT over the fight band (default 4s; -for 0 stays until #banner -clear)", banner_line, "Text", "Banner")
	add("status", "#status [-clear] [COLOUR] [bold] [TEXT]: show TEXT on the status line (-clear empties it)", status_line, "Text", "Status")
	add("tells", "#tells [-for SECONDS] [-clear] [COLOUR] [bold] [TEXT]: show TEXT in the floating tells area (default 12s; -for 0 stays until #tells -clear or pushed out by 5 newer lines)", tells_line, "Text", "Tells")
	add("fight", "#fight [-for SECONDS] [-clear] [COLOUR] [bold] [TEXT]: show TEXT on the smaller line over the fight band (default 4s; -for 0 stays until #fight -clear)", fight_line, "Text", "Fight")
	add("gauge", "#gauge [-for SECONDS] [-clear] [COLOUR] [bold] [NAME=VALUE]: set a lasting gauge in the lower right (NAME= removes it; -clear empties all; bare #gauge lists them)", gauge_line, "Text", "Gauge")
	add("audio", AudioCommand.help_lines(), func(args: String, _c: Dictionary) -> void:
		var reply: AudioCommand.Reply = audio.run(args)
		engine.said.emit(reply.text, reply.bad), "Sound", "Audio")
	scripts.engine = engine
	scripts.config_folder = func() -> String: return ConfigTree.folder(root)
	scripts.send_raw = func(text: String) -> void: session_controller.sink.send(text)
	scripts.package_of = func(package: String) -> Variant: return session_controller.readers.gmcp.held(package) if session_controller.readers != null else null
	scripts.remember = func() -> void: ports.ui.remember_settings()
	scripts.said.connect(engine.said.emit)
	engine.line_heard.connect(scripts.hear_line)
	timers.engine = engine
	timers.said.connect(engine.said.emit)
	add(RuleTimers.IN, RuleTimers.ABOUT_IN, timers.run_in, "Rules", "Timer")
	add(RuleTimers.AT, RuleTimers.ABOUT_AT, timers.run_at, "Rules", "Timer at a time")
	add("script", ClientScripts.ABOUT, func(args: String, _c: Dictionary) -> void: scripts.run_command(args), "Scripts", "Script")
	add("gd", ClientScripts.ABOUT_EXPRESSION, func(args: String, _c: Dictionary) -> void: scripts.run_expression(args), "Scripts", "Run GDScript")
	add("inspect", InspectCommand.ABOUT, func(args: String, _c: Dictionary) -> void: inspect(args), "Developer", "Inspect")
	add("drive", GameHands.ABOUT, func(args: String, _c: Dictionary) -> void: hands.run_command(args), "Developer", "Drive")

const EDITS: PackedStringArray = ["earlier", "later", "search", "clear", "word", "backspace", "copy", "paste", "page-up", "page-down"]
var audio: AudioCommand
var scripts := ClientScripts.new()
var places := QuickPlaces.new()
var timers := RuleTimers.new()
var land_zones: ZoneController
var inspector: Inspector = null
var hands: GameHands = null

func use_inspector(reader: Inspector) -> void:
	inspector = reader
	scripts.ask_inspector = reader.ask
	scripts.record_flow = reader.start_recording.bind(&"scripts")
	scripts.unheard = reader.unheard
	reader.flowed.connect(scripts.hear_flow)

func inspect(args: String) -> void:
	var words: PackedStringArray = args.strip_edges().split(" ", false, 1)
	if words.is_empty():
		engine.said.emit(InspectCommand.ABOUT, false)
		return
	var told: Dictionary = await inspector.ask(words[0].to_lower(), words[1].strip_edges() if words.size() > 1 else "")
	if inspector != null:
		inspector.unheard(func() -> void: engine.said.emit(InspectCommand.text_of(told), told.has("error")))

func toggle_calls() -> void:
	var hud: Hud = ports.ui.hud
	var over: Control = hud.target if hud.target.visible else hud.fight_row
	hud.group_calls().toggle(over)

static func kept_values(context: Dictionary) -> Dictionary:
	var held: Variant = context.get(CommandEngine.KEPT)
	if held is Dictionary:
		var values: Dictionary = held
		return values
	return {}

func quick(args: String, context: Dictionary) -> void:
	var place: String = QuickLine.head_of(args).place
	if place.is_empty():
		quick_reply(ports.ui.hud.quick.quick_command(args, kept_values(context)))
	else:
		quick_reply(places.save(args) if engine.rule.is_empty() else QuickPlaces.refused_rule("#quick", place))
	if args.strip_edges().is_empty():
		engine.said.emit(places.listing(), false)

func unquick(args: String, _context: Dictionary) -> void:
	var place: String = QuickLine.head_of(args).place
	if place.is_empty():
		quick_reply(ports.ui.hud.quick.unquick_command(args))
	else:
		quick_reply(places.take(args) if engine.rule.is_empty() else QuickPlaces.refused_rule("#unquick", place))

func start_places() -> void:
	places.playing = func() -> bool: return ports.session.gate.playing()
	places.names_of = room_names
	places.chars = func() -> RoomChars: return ports.session.room_chars
	places.objects = func() -> GroundItems: return ports.session.room_objects
	places.start(ports.ui.hud.quick, func() -> Array: return [ports.body_view.body_room, ports.body_view.body_placed(),
		ports.map.loading(), ports.map.catalogue().get_instance_id() if ports.map.catalogue() != null else 0])

func room_names(word: String) -> PackedStringArray:
	var map: MapCatalogue = ports.map.catalogue()
	if map == null or ports.map.loading() or session_controller == null:
		return PackedStringArray()
	if word != QuickLine.HERE:
		return RoomKey.every_key(map, session_controller.navigator.room_of_reference(word))
	var known: bool = ports.body_view.body_placed() or not ports.session.gate.playing()
	return RoomKey.every_key(map, ports.body_view.body_room if known else "")

func quick_reply(reply: QuickButtons.Reply) -> void:
	if not reply.text.is_empty():
		engine.said.emit(reply.text, reply.bad)

var zones := OutputZones.new()

func bind_zones() -> void:
	zones.console = ports.ui.console
	if ports.ui.hud != null:
		zones.notice = func(text: String, colour: String, duration: float, bold: bool) -> void:
			ports.ui.hud.highlight_notice.add(text, colour, duration, bold)
		zones.notice_clear = func() -> void: ports.ui.hud.highlight_notice.clear()
		zones.banner = func(text: String, colour: String, duration: float, bold: bool) -> void:
			ports.ui.hud.group_calls().show_banner(text, colour, duration, bold)
		zones.banner_clear = func() -> void: ports.ui.hud.group_calls().clear_banner()
		zones.tells = func(text: String, colour: String, duration: float, bold: bool) -> void:
			var tint: Color = HudStyle.told(colour, HudStyle.CLEAR) if not colour.is_empty() else HudStyle.CLEAR
			ports.ui.hud.messages.add(text, tint, duration, bold)
		zones.tells_clear = func() -> void: ports.ui.hud.messages.clear()
		zones.fight = func(text: String, colour: String, duration: float, bold: bool) -> void:
			ports.ui.hud.group_calls().show_line(text, colour, duration, bold)
		zones.fight_clear = func() -> void: ports.ui.hud.group_calls().clear_line()
		zones.gauge_set = func(label: String, value: String, colour: String, duration: float, bold: bool) -> String:
			return ports.ui.hud.gauges.set_gauge(label, value, colour, duration, bold)
		zones.gauge_remove = func(label: String) -> void: ports.ui.hud.gauges.remove(label)
		zones.gauge_clear = func() -> void: ports.ui.hud.gauges.clear()
		zones.gauge_list = func() -> String: return ports.ui.hud.gauges.listing()
	zones.status = func(text: String, colour: String, bold: bool) -> void:
		ports.ui.status.say(text, colour, bold)
	zones.status_clear = func() -> void: ports.ui.status.clear()

func print_line(args: String, context: Dictionary) -> void:
	bind_zones()
	var why: String = zones.run_print(args, context)
	if not why.is_empty():
		engine.said.emit("#print: " + why + ".", true)

func notice_line(args: String, context: Dictionary) -> void:
	bind_zones()
	var why: String = zones.run_notice(args, context)
	if not why.is_empty():
		engine.said.emit("#notice: " + why + ".", true)

func banner_line(args: String, context: Dictionary) -> void:
	bind_zones()
	var why: String = zones.run_banner(args, context)
	if not why.is_empty():
		engine.said.emit("#banner: " + why + ".", true)

func status_line(args: String, context: Dictionary) -> void:
	bind_zones()
	var why: String = zones.run_status(args, context)
	if not why.is_empty():
		engine.said.emit("#status: " + why + ".", true)

func tells_line(args: String, context: Dictionary) -> void:
	bind_zones()
	var why: String = zones.run_tells(args, context)
	if not why.is_empty():
		engine.said.emit("#tells: " + why + ".", true)

func fight_line(args: String, context: Dictionary) -> void:
	bind_zones()
	var why: String = zones.run_fight(args, context)
	if not why.is_empty():
		engine.said.emit("#fight: " + why + ".", true)

func gauge_line(args: String, context: Dictionary) -> void:
	bind_zones()
	var why: String = zones.run_gauge(args, context, func(text: String) -> void: engine.said.emit(text, false))
	if not why.is_empty():
		engine.said.emit("#gauge: " + why + ".", true)

## A Prompted field's Enter: its Command with the text as $0, $1 ... A definition (a Client command that keeps its
## arguments as written, `#prompt alias: #alias $0`, the alias row's `#button $0`) takes the text as it was typed:
## not split at `;`, its `$` kept for later.
func answer(text: String, command: String) -> void:
	var client: Array[String] = CommandEngine.split_client(command)
	if client.is_empty() or client[0] not in CommandEngine.RAW or not client[1].ends_with("$0"):
		run(command, args_of(text))
		return
	engine.run_client(client[0], client[1].trim_suffix("$0") + text.strip_edges())
	# An edited button given another label: the old one goes.
	var label: String = CommandEngine.split_assignment(text)[0]
	if client[0] == "button" and not _editing_button.is_empty() and label != _editing_button and not engine.stopped():
		for layer: InputProfile in [engine.core, engine.character]:
			if layer.buttons.has(label) and layer.button_icons.has(_editing_button) and not layer.button_icons.has(label):
				layer.button_icons[label] = layer.button_icons[_editing_button]
			if layer.buttons.has(label) and layer.button_slots.has(_editing_button) and not layer.button_slots.has(label):
				layer.button_slots[label] = layer.button_slots[_editing_button]
		engine.run_client("unbutton", client[1].trim_suffix("$0") + _editing_button)
	_editing_button = ""

## The alias row's Add and Edit (FEAT.46): `label=command` asked in the Prompted field, or a section's name;
## `option` "-char" keeps it in the Character profile.
func ask_button(initial: String, option: String, section: bool = false) -> void:
	_editing_button = CommandEngine.split_assignment(initial)[0] if not initial.is_empty() else ""
	var layer: String = option + " " if not option.is_empty() else ""
	if section:
		prompt.ask("section:", "#button %s|$0" % layer, initial)
	else:
		prompt.ask("button (label=command):", "#button %s$0" % layer, initial)

func put_slot(args: String, context: Dictionary) -> void:
	var text: String = args.strip_edges()
	var digits: int = 0
	while digits < text.length() and text[digits] >= "0" and text[digits] <= "9":
		digits += 1
	var number: int = text.left(digits).to_int()
	var rest: String = text.substr(digits).strip_edges()
	if digits > 0 and rest.is_empty():
		var fight: FightKeys = ports.ui.hud.fight_keys()
		if fight != null and fight.playing() and not fight.press_slot(number):
			engine.said.emit("#slot %d: the cells are 1 to %d." % [number, FightKeys.last_slot(cell_rows())], true)
		return
	if rest == EMPTY_SLOT:
		rest = ""
	var asks: Array = slot_ask(rest)
	var ask_label: String = asks[0]
	rest = asks[1]
	for row: ActionButtons in cell_rows():
		if digits > 0 and row.cells and number >= row.first_slot and number < row.first_slot + row.places:
			var place: int = number - row.first_slot
			if not engine.rule.is_empty():
				exchange_slot(row, place, rest, ask_label, context)
				return
			var equals: int = rest.find("=")
			if equals >= 0:
				var parts: Array[String] = CommandEngine.split_assignment(rest)
				var line: String = parts[1] if parts.size() > 1 else ""
				if ask_label == ASK_OWN:
					ask_label = (parts[0] if not parts[0].is_empty() else ActionButtons.command_label(line)).to_lower() + ":"
				if line.is_empty() or not row.put_command(place, parts[0], line, "", ask_label):
					engine.said.emit("#slot %d: %s." % [number, "a command is wanted after '='" if line.is_empty() else "the cells are full"], true)
					return
				engine.said.emit("Slot %d: %s = %s%s." % [number, parts[0] if not parts[0].is_empty() else ActionButtons.command_label(line), line,
					", asks " + ask_label if not ask_label.is_empty() else ""], false)
				return
			if not ask_label.is_empty():
				engine.said.emit("#slot %d: -ask is for a command cell (NAME=COMMAND)." % number, true)
				return
			var skill: String = rest.to_lower()
			ports.ui.hud.action_bar.put_skill_unique(number, skill)
			engine.said.emit("Slot %d: %s." % [number, skill if not skill.is_empty() else "empty"], false)
			return
	engine.said.emit("#slot wants a slot number, 1 to %d, while the skill cells stand." % FightKeys.last_slot(cell_rows()), true)

func exchange_slot(row: ActionButtons, place: int, rest: String, ask_label: String, context: Dictionary) -> void:
	var number: int = row.first_slot + place
	if not "=" in rest:
		if not ask_label.is_empty() or "$" in rest:
			engine.said.emit("#slot %d: %s." % [number, "-ask is for a command cell (NAME=COMMAND)" if not ask_label.is_empty() \
				else "a skill or a spell is named as it is, without a variable"], true)
			return
		row.exchange(place, rest.to_lower())
		return
	var parts: Array[String] = CommandEngine.split_assignment(rest)
	var line: String = parts[1] if parts.size() > 1 else ""
	if line.is_empty():
		engine.said.emit("#slot %d: a command is wanted after '='." % number, true)
		return
	var label: String = engine.substitute(parts[0], context, true).strip_edges()
	if engine.stopped():
		return
	if label.is_empty():
		label = ActionButtons.command_label(line)
	var asks: bool = not ask_label.is_empty()
	var ask: String = label.to_lower() + ":" if ask_label == ASK_OWN else engine.substitute(ask_label, context, true)
	if engine.stopped():
		return
	row.exchange(place, {"label": label, "command": line, "ask": ask, "values": held_values(line, context, asks)})

func held_values(line: String, context: Dictionary, asks: bool) -> Dictionary:
	var values: Dictionary = {}
	var at: int = line.find("$")
	while at >= 0:
		var found: Array = CommandEngine.variable_at(line, at)
		var named: String = found[0]
		var next: int = found[1]
		if line.substr(at + 1, 1) == "$":
			next = at + 2
		elif "$" in named:
			values.merge(held_values(named, context, asks))
			named = engine.substitute(named, context, false)
		if context.has(named) and not (asks and named.length() == 1 and named.is_valid_int()):
			values[named] = str(context[named])
		at = line.find("$", next)
	return values

## `-ask` of #slot, taken off the front of `rest`: [the input label ("" for none, ASK_OWN for the cell's own), the rest].
## The label is the next word where it ends in ":" and holds no "="; "tell:" in `-ask tell: Tell=tell $0`.
func slot_ask(rest: String) -> Array:
	if not (rest == "-ask" or rest.begins_with("-ask ")):
		return ["", rest]
	var after: String = rest.trim_prefix("-ask").strip_edges()
	var space: int = after.find(" ")
	var word: String = after if space < 0 else after.substr(0, space)
	if word.ends_with(":") and not "=" in word:
		return [word, "" if space < 0 else after.substr(space + 1).strip_edges()]
	return [ASK_OWN, after]

## The action bar's rows, in slot order: the skills' six, the spells' six, the commands row.
func cell_rows() -> Array[ActionButtons]:
	var hud: Hud = ports.ui.hud
	return [hud.skill_buttons, hud.spell_buttons, hud.extra_buttons]

## A Client command of the game's, in one of CommandEngine.GROUPS, with the label a menu or the keys window shows.
func add(name: String, about: String, handler: Callable, group: String = "Rules", label: String = "") -> void:
	engine.handlers[name] = handler
	engine.help[name] = about
	engine.groups[name] = group
	engine.labels[name] = label if not label.is_empty() else name.capitalize()

## Once the HUD is up: the prompt over the command line, the dialogs Close dialog knows. The prompt stands on the popup
## layer with the windows (FIX.828: as a plain child of the HUD it stood under every window, whenever it opened) and comes
## to the front each time it asks (PromptField.ask(), ask_search()).
func setup() -> void:
	ports.ui.hud.mount(prompt, Hud.Mount.OVERLAY, prompt.cancel)
	ports.ui.hud.menu.windows.changed.connect(refresh_window_help)
	refresh_window_help()
	ports.ui.hud.bindings.group_of = engine.group_of
	camera_pointer.camera_button = bindings().camera_button
	ports.body.rig.pointer = camera_pointer
	ports.ui.hud.minimap.pointer.camera_button = bindings().camera_button
	join_known()
	for cells: ActionButtons in cell_rows():
		cells.run = func(command: String) -> void: run(command)
		cells.run_cell = run_cell
		cells.engine = engine
		cells.bindings = bindings()
		cells.edit_slot = open_slot
	ports.ui.hud.action_bar.engine = engine
	ports.ui.hud.quick.run = func(command: String, values: Dictionary) -> void: run(command, values)
	start_places()
	ports.ui.console.posture.run = func(command: String) -> void: run(command)
	ports.ui.console.dismiss_foreground = escape_contexts
	_poll.name = "RulesPoll"
	_poll.wait_time = POLL_S
	_poll.timeout.connect(poll_rules)
	ports.ui.hud.mount(_poll, Hud.Mount.ROOT)
	_poll.start()
	ports.ui.hud.mount(scripts, Hud.Mount.ROOT)
	ports.ui.hud.mount(timers, Hud.Mount.ROOT)

## Lets go of everything that holds this runner, as the game is freed (MapExplorer, NOTIFICATION_PREDELETE). The
## engine keeps the runner's lambdas and methods (its Client commands, sinks and signal connections), and a lambda
## holds the runner it was made in, so runner -> engine -> lambda -> runner is a cycle that reference counting never
## frees: the runner, its engine and profiles were alive at exit (console_lines_smoke's leak count).
func release() -> void:
	_released = true
	if engine.tree.settled.is_connected(reload_settled):
		engine.tree.settled.disconnect(reload_settled)
	engine.handlers.clear()
	places.release()
	engine.help.clear()
	engine.send = Callable()
	engine.game_var = Callable()
	engine.var_set = Callable()
	engine.rule_starts = Callable()
	# The resolver and the engine hold each other's callables (lay_bindings()): a cycle reference counting never frees.
	engine.check_bind = Callable()
	engine.developer = Callable()
	engine.listening = func() -> bool: return false
	engine.line_heard.disconnect(scripts.hear_line)
	if ports.ui.hud != null and ports.ui.hud.bindings != null:
		ports.ui.hud.bindings.group_of = Callable()
	for connection: Dictionary in engine.said.get_connections():
		var said_callable: Callable = connection["callable"]
		engine.said.disconnect(said_callable)
	for connection: Dictionary in engine.changed.get_connections():
		var changed_callable: Callable = connection["callable"]
		engine.changed.disconnect(changed_callable)
	if engine.tree.saved.is_connected(rules_saved):
		engine.tree.saved.disconnect(rules_saved)
	holding = null
	# A key still held keeps its end handlers (lambdas of the input controller's): let go of them.
	if input_controller != null:
		input_controller.presses = KeyPresses.new()
	# The peers hold this runner in turn (the room menu's `commands`): let go of them, or runner <-> peer is a cycle.
	session_controller = null
	input_controller = null
	main_menu = null
	room_menu = null
	start_controller = null
	thing_card = null
	ground_loot = null
	land_zones = null
	zones = null
	examine_popup = null
	inspector = null
	# A cell's question still open holds a lambda of this runner (run_cell()).
	if slot_popover != null and is_instance_valid(slot_popover):
		if slot_popover.is_inside_tree():
			slot_popover.close()
		else:
			slot_popover.end_capture()
		if slot_popover.manage_requested.is_connected(open_slot_workbench):
			slot_popover.manage_requested.disconnect(open_slot_workbench)
		slot_popover.bind(null, [], null, null)
	slot_popover = null
	prompt.handler = Callable()
	if _poll.timeout.is_connected(poll_rules):
		_poll.timeout.disconnect(poll_rules)
	if not _poll.is_inside_tree():
		_poll.free()
	scripts.release()
	scripts.engine = null
	scripts.config_folder = Callable()
	scripts.send_raw = Callable()
	scripts.package_of = Callable()
	scripts.remember = Callable()
	scripts.ask_inspector = Callable()
	scripts.record_flow = Callable()
	scripts.unheard = Callable()
	if not scripts.is_inside_tree():
		scripts.free()
	timers.release()
	if not timers.is_inside_tree():
		timers.free()

## Escape in the dialog and text contexts, as the command line asks for it (ConsolePanel.dismiss_foreground). FIX.240
## (the user, 2026-10-17, over FEAT.57's decision 8: "escape does not stop scroll back, it first closes the dialogs. Even
## if the dialogs were opened before scrollback started"): newest first across both -- the split scrollback counts as
## opened when it opened (ConsolePanel.split_opened), so Escape closes whichever of it and the open dialogs came last
## (the split: back to the newest line), then the next; with neither, Escape does what it did (Leave field, then play
## escape).
func escape_contexts() -> bool:
	join_known()
	var top: Control = DialogStack.top(ports.ui.viewport().get_tree())
	if ports.ui.console.split and (top == null or DialogStack.opened_at(top) < ports.ui.console.split_opened) \
			and ports.ui.console.close_split():
		return true
	return context_key(InputBindings.parse_chord("Escape").event())

## The windows Close dialog closes, with how each closes (the ones made later join when they exist; joining again
## changes nothing). The character sheet and the trade windows read the key bound to #back themselves, in play.
func join_known() -> void:
	var hud: Hud = ports.ui.hud
	if hud == null:
		return
	DialogStack.join(hud.info.details, hud.info.details.dismiss)
	DialogStack.join(thing_card, thing_card.close, thing_card.up)
	# The examine card, over the thing card it was examined from: closed first (FIX.233).
	if examine_popup != null:
		DialogStack.join(examine_popup, examine_popup.close, examine_popup.up)
	DialogStack.join(session_controller.fate_dialog, session_controller.fate_dialog.close)
	if main_menu.settings != null:
		DialogStack.join(main_menu.settings, main_menu.settings.close)
	var login: LoginDialog = ports.ui.login_dialog()
	if login != null:
		DialogStack.join(login, login.dismiss)
	var account: Contexts.AccountScreenScript = ports.ui.account_screen()
	if account != null:
		DialogStack.join(account, func() -> void:
			if account.creating:
				account.create_wizard.request_cancel()
			else:
				account.dismiss())
	var screen := ports.ui.profile_screen()
	if screen != null:
		DialogStack.join(screen, screen.escape)
	if start_controller.offline_screen != null:
		var offline: OfflineScreen = start_controller.offline_screen
		DialogStack.join(offline, func() -> void: offline.back_pressed.emit())
	if start_controller.log_off != null and start_controller.log_off.dialog != null:
		DialogStack.join(start_controller.log_off.dialog, start_controller.log_off.dialog.cancel)

# -- Running -------------------------------------------------------------------------------------------------------

## A line typed on the command line (never a pass phrase: SessionController.submit_typed()).
func run_typed(text: String) -> void:
	_begin()
	engine.run_typed(text)

## The report flag and its menu entry (FEAT.463; the user, 2026-12-02: "leads to the same alias executes that i used at
## the moment"): the prompt field asks what is wrong, and the answer runs as the typed line `#createticket TEXT`, so the
## button and the command make one request by one path (SessionController.create_ticket(), MapeditRequest, FindsShare).
const TICKET_LABEL: String = "map request (what is wrong here?)"

func ask_ticket() -> void:
	prompt.ask(TICKET_LABEL, "#createticket $0", "", func(text: String) -> void: run_typed("#createticket " + text))

## Wires an alias row (FEAT.46's AliasButtons, which the HUD no longer stands up; tests/alias_buttons_smoke.gd) to this
## engine as the HUD once did.
func wire_alias_row(row: AliasButtons) -> void:
	row.engine = engine
	row.run = func(command: String) -> void: run(command)
	row.ask = ask_button
	row.moved = func(layer: InputProfile) -> void: engine.tree.save(layer)

## A button's, a cell's or a prompt's Command (they guard themselves, or are the player's typing).
func run(command: String, context: Dictionary = {}) -> void:
	_begin()
	engine.run(command, context)

## What a key, a click or a menu entry is bound to (spec rule 1): run as a Command, with the action guard on its
## outgoing lines (spec rule 7: a bound flee, escape, kill or bash asks the action model as its cell does) and a bare
## direction taken as a step. A line naming $target sends nothing while there is no target or the room has just
## changed under it (TargetState.aim_held()). A door line is never refused here (FEAT.400): it goes to MUME, `exit` where
## no door is known, since a key may be pressed before the step it follows is processed.
func run_bound(command: String, context: Dictionary = {}) -> void:
	if command.strip_edges().is_empty():
		return
	var targets: TargetState = ports.ui.combat.targets if ports.ui.combat != null else null
	# A `#` line (a Prompted binding, a definition) names $target for later: it asks nobody about it now.
	var client: bool = command.strip_edges().begins_with("#")
	_begin()
	if "$target" in command and not client and not context.has("target") and (_target_synced or not engine.vars.has("target")) and targets != null:
		if targets.target_word().is_empty():
			ports.ui.flash("No target.")
			return
		if targets.aim_held():
			return
	_bound_about = ports.ui.hud.target.hit_about() if "$target" in command and not context.has("target") and ports.ui.hud != null and ports.ui.hud.target != null else {}
	_bound_run = true
	run(command, context)
	_bound_run = false
	_bound_about = {}

## The verbs whose bound lines ask the action model first, each with the rule id it is asked by
## (data/ui/action_rules.json; its aliases take `hit` to `kill`). `order` as the order bar's buttons ask it.
const GUARDED: Dictionary[String, String] = {"flee": "flee", "escape": "escape", "kill": "kill", "hit": "kill", "bash": "bash",
	"order": "order"}
## The directions a bound line steps by.
const STEPS: Array[String] = ["north", "west", "south", "east", "up", "down"]

func run_cell(command: String, ask_label: String, filled: Dictionary = {}) -> void:
	_begin()
	var context: Dictionary = filled.duplicate()
	var targets: TargetState = ports.ui.combat.targets if ports.ui.combat != null else null
	var client: bool = command.strip_edges().begins_with("#")
	var uses_target: bool = "$target" in command and not client and not context.has("target") \
		and (_target_synced or not engine.vars.has("target")) and targets != null
	if uses_target:
		if targets.target_word().is_empty():
			ports.ui.flash("No target.")
			return
		if targets.aim_held():
			return
	for name: String in engine.variables_of(command):
		if context.has(name) or (name == "target" and uses_target):
			continue
		var value: Variant = engine.value_of(name, context)
		if value == null or str(value).strip_edges().is_empty():
			prompt.ask(name + ":", command, "", func(text: String) -> void:
				if text.strip_edges().is_empty():
					engine.said.emit("$%s is not set: nothing sent." % name, true)
					return
				var given: Dictionary = context.duplicate()
				given[name] = text.strip_edges()
				run_cell(command, ask_label, given))
			return
		context[name] = str(value)
	if ask_label.is_empty():
		run_bound(command, context)
		return
	prompt.ask(ask_label, command, "", func(text: String) -> void:
		var client_parts: Array[String] = CommandEngine.split_client(command)
		if not client_parts.is_empty() and client_parts[0] in CommandEngine.RAW and client_parts[1].ends_with("$0"):
			answer(text, command)
			return
		var given: Dictionary = args_of(text)
		given.merge(context)
		run_bound(command, given))

## $target follows the fight's target (TargetState: Tab, #target, a frame, the opponent taken) whenever it changed since
## the variable was last set, as the player's own variable `#target` sets; a `#var target=...` of the player's own
## stands until the target changes.
func _begin() -> void:
	var targets: TargetState = ports.ui.combat.targets if ports.ui.combat != null else null
	if targets == null:
		return
	var pick: int = targets.selected
	var at: float = targets.target_at
	if pick == _target_pick and at == _target_at and not _target_synced and engine.vars.has("target"):
		return
	_target_pick = pick
	_target_at = at
	var word: String = targets.target_word()
	if word.is_empty():
		engine.vars.erase("target")
		_target_synced = false
	else:
		engine.vars["target"] = word
		_target_synced = true

func withheld() -> String:
	return engine.withheld

## One line of a Command on its way: run as a typed line is. From a Binding, a bare direction is a step (free travel,
## a ghost, offline: Navigator.move_key(), as the keypad always was) and a guarded verb asks the action model.
func send_line(text: String) -> void:
	if _bound_run and engine.rule.is_empty():
		var word: String = text.strip_edges().to_lower()
		if word in STEPS:
			session_controller.navigator.move_key(word, false)
			return
		var verb: String = InputBindings.first_word(word)
		if GUARDED.has(verb):
			var about: Dictionary = _bound_about if word != verb else ({"kind": "none"} if verb == "bash" else {})
			if not session_controller.actions.press(StringName(GUARDED[verb]), about):
				return
	session_controller.run_line(text)

static func args_of(text: String) -> Dictionary:
	var args: Dictionary = {"0": text.strip_edges()}
	var words: PackedStringArray = CommandEngine.words_of(text)
	for n: int in range(1, 10):
		args[str(n)] = words[n - 1] if n <= words.size() else ""
	return args

func game_var(name: String) -> Variant:
	if CommandEngine.read_only(name):
		return read_only_value(name)
	match name:
		"selected":
			return ports.ui.combat.targets.selection_word() if ports.ui.combat != null and ports.ui.combat.targets != null else ""
		"selected_kind":
			return str(ports.ui.combat.targets.selection_kind()) if ports.ui.combat != null and ports.ui.combat.targets != null else ""
		"effort", "cast_effort":
			return ports.ui.hud.stats.effort_now() if ports.ui.hud != null and ports.ui.hud.stats != null else ""
		"follower":
			return ports.ui.hud.orders.address() if ports.ui.hud != null and ports.ui.hud.orders != null else "followers"
		"me":
			return ports.ui.hud.orders.own_word() if ports.ui.hud != null and ports.ui.hud.orders != null else ""
		CommandEngine.TELLER:
			return ""
		CommandEngine.TELLERS:
			return ", ".join(tell_candidates.ranked(own_player_name()))
	return null

func read_only_value(name: String) -> Variant:
	if session_controller == null:
		return null
	if GmcpValues.is_ours(name):
		return session_controller.readers.gmcp.value(name) if session_controller.readers != null else null
	var parts: PackedStringArray = name.split(".")
	if parts[0] != "map":
		return null
	if parts.size() >= 2 and parts[1] == "door" and (parts.size() == 2 or (parts.size() == 3 and parts[2].is_empty())):
		return session_controller.secret_door_word()
	if parts.size() == 3 and parts[1] == "door":
		var way: String = DoorStateScript.direction_of(parts[2])
		var word: String = session_controller.door_word(way) if not way.is_empty() else ""
		return word if not word.is_empty() else null
	return null

func current_pick() -> int:
	return ports.ui.combat.targets.selected if ports.ui.combat != null else -1

## `#var target=...` typed or bound: it stands until the target changes (_begin()).
func on_var_set(name: String, value: String, context: Dictionary) -> void:
	if name == "target":
		_target_pick = current_pick()
		_target_at = ports.ui.combat.targets.target_at if ports.ui.combat != null and ports.ui.combat.targets != null else -INF
		_target_synced = false
	elif name == "door" and ports.ui.combat != null and ports.ui.combat.targets != null:
		var clean_door: String = value.strip_edges()
		if clean_door.is_empty() or clean_door.to_lower() == "exit":
			if ports.ui.combat.targets.selection_is_door():
				ports.ui.combat.targets.clear_selection()
			return
		var dir: String = TypedRead.text(context, "dir")
		if dir.is_empty():
			var parts: PackedStringArray = clean_door.split(" ", false)
			if not parts.is_empty():
				dir = DoorStateScript.direction_of(parts[parts.size() - 1])
		ports.ui.combat.targets.select_thing(TargetState.KIND_DOOR, {
			"word": clean_door,
			"raw_word": clean_door,
			"title": clean_door,
			"dir": dir,
		})

func ask(args: String, context: Dictionary) -> void:
	var colon: int = args.find(":")
	if colon <= 0:
		engine.said.emit("#prompt wants [-value=WORD] [-pick=VAR] LABEL: COMMAND", true)
		return
	var head: PackedStringArray = args.substr(0, colon + 1).strip_edges().split(" ", false)
	var initial: String = ""
	var pick_var: String = ""
	var picking: bool = false
	while head.size() > 1 and head[0].begins_with("-"):
		var option: String = head[0]
		head.remove_at(0)
		if option.begins_with("-value="):
			initial = opened_value(option.trim_prefix("-value="), context)
		elif option.begins_with("-pick="):
			pick_var = option.trim_prefix("-pick=").trim_prefix("$").trim_prefix("{").trim_suffix("}")
			picking = true
		else:
			engine.said.emit("#prompt: %s is no option (-value=WORD, -pick=VAR)" % option, true)
			return
	var template: String = CommandEngine.unbrace(args.substr(colon + 1).strip_edges())
	if initial.is_empty() and picking and pick_var == CommandEngine.TELLERS and prompt_openers.has(template):
		var opener: Callable = prompt_openers[template]
		if opener.is_valid():
			opener.call()
			return
	var options: PackedStringArray = list_of(engine.value_of(pick_var, context)) if picking else PackedStringArray()
	prompt.ask(engine.substitute(" ".join(head), context, false), template,
		initial, Callable(), options, picking)

func pick_name(label: String, command: String, taker: Callable) -> void:
	prompt.ask(label, command, "", taker, list_of(engine.value_of(CommandEngine.TELLERS, {})), true, true)

func opened_value(written: String, context: Dictionary) -> String:
	var known: Dictionary = context.duplicate()
	for name: String in CommandEngine.variables_in(written):
		if engine.value_of(name, known) == null:
			known[name] = ""
	return engine.substitute(written, known, false)

static func list_of(value: Variant) -> PackedStringArray:
	var out: PackedStringArray = []
	if value == null:
		return out
	for part: String in str(value).split(","):
		if not part.strip_edges().is_empty():
			out.append(part.strip_edges())
	return out

func own_player_name() -> String:
	if ports != null and ports.session != null and ports.session.room_chars != null and not ports.session.room_chars.own_name.is_empty():
		return ports.session.room_chars.own_name
	return character_name

func note_candidate(named: String, tier: int) -> void:
	if tier == LastTeller.Tier.SEEN and known_as_mob(named):
		return
	tell_candidates.note(named, tier, own_player_name())

func known_as_mob(named: String) -> bool:
	var key: String = MobDatabase.key_of(LastTeller.teller(named))
	if key.is_empty():
		return false
	var group: GroupState = ports.session.group
	if group != null:
		for member: Dictionary in group.members.values():
			if MobDatabase.key_of(LastTeller.same_side_group_player(member)) == key:
				return false
	var mob: bool = ports.session.mob_db != null and not ports.session.mob_db.primary(key).is_empty()
	var chars: RoomChars = ports.session.room_chars
	if chars != null:
		for occupant: Dictionary in chars.occupants.values():
			if MobDatabase.key_of(str(occupant.get("name", ""))) == key:
				if RoomChars.is_player(occupant):
					return false
				mob = true
	return mob

func note_people(names: PackedStringArray) -> void:
	for at: int in range(names.size() - 1, -1, -1):
		note_candidate(LastTeller.speaker(names[at]), LastTeller.Tier.SEEN)

func forget_tellers() -> void:
	engine.vars.erase(CommandEngine.TELLER)
	engine.vars.erase(CommandEngine.TELLERS)
	tell_candidates.clear()

func told_by(named: String) -> void:
	var clean: String = LastTeller.teller(named)
	if clean.is_empty():
		return
	engine.vars[CommandEngine.TELLER] = clean
	engine.vars.erase(CommandEngine.TELLERS)
	note_candidate(clean, LastTeller.Tier.TELL)

func whois_command(args: String = "") -> void:
	for feature: Node in ports.ui.features:
		if feature is TextDialogs:
			(feature as TextDialogs).open_whois_command(args)
			return

func close_dialog() -> bool:
	return DialogStack.close_top(ports.ui.viewport().get_tree())

## Leave field: the text field with the caret lets go of it; what was typed stays.
func leave_field() -> bool:
	var focused: Control = ports.ui.viewport().gui_get_focus_owner()
	if focused == null or not (focused is LineEdit or focused is TextEdit):
		return false
	if ports.ui.hud != null and is_instance_valid(ports.ui.hud.skill_intel) and ports.ui.hud.skill_intel.has_lookup_focus():
		return ports.ui.hud.skill_intel.escape_lookup()
	focused.release_focus()
	ports.ui.viewport().gui_release_focus()
	return true

# -- Keys and the mouse --------------------------------------------------------------------------------------------

## A key press in the dialog or the text context (InputBindings.CONTEXTS): its Command run and true, ahead of the
## GUI; false when neither context is up or binds it. The play and global contexts are InputController's.
func context_key(key: InputEventKey) -> bool:
	for context: String in input_contexts():
		var command: String = bindings().command_for(context, key)
		if not command.is_empty():
			run_bound(command)
			return true
	return false

## The contexts over play that are up now, top-most first: the dialog's (a window open), the text's (a field typed
## into).
func input_contexts() -> Array[String]:
	var contexts: Array[String] = []
	join_known()
	if DialogStack.top(ports.ui.viewport().get_tree()) != null:
		contexts.append(InputBindings.DIALOG)
	var focused: Control = ports.ui.viewport().gui_get_focus_owner()
	if focused == ports.ui.console.input and ports.ui.console.is_typing():
		contexts.append(InputBindings.LINE)
	if focused is LineEdit or focused is TextEdit:
		contexts.append(InputBindings.TEXT)
	return contexts

## The one resolver (InputBindings), the HUD's.
func bindings() -> InputBindings:
	return ports.ui.hud.bindings

var _first_click: Dictionary[String, Variant] = {}
var _mouse_holds: Dictionary[int, HeldKeys.Hold] = {}

## A mouse press on the view: the play context's Binding for it run, true; false where none binds it (the view's own
## handling goes on: the camera, the room menu, the minimap) or a window is under the pointer (plain UI).
func cancel_mouse_holds() -> void:
	var held: Array[HeldKeys.Hold] = []
	for btn: int in _mouse_holds:
		held.append(_mouse_holds[btn])
	_mouse_holds.clear()
	for hold: HeldKeys.Hold in held:
		hold.finish(true)

func has_mouse_holds() -> bool:
	return not _mouse_holds.is_empty()

func _run_mouse_command(command: String, context: Dictionary, hold: HeldKeys.Hold = null) -> void:
	if hold == null:
		run(command, context)
		return
	var prev: HeldKeys.Hold = holding
	holding = hold
	run(command, context)
	holding = prev

func _track_mouse_hold(button_index: int, context_name: String) -> HeldKeys.Hold:
	if _mouse_holds.has(button_index):
		_mouse_holds[button_index].finish(true)
	var mhold := HeldKeys.Hold.new()
	mhold.context = context_name
	mhold.since = Time.get_ticks_msec()
	if input_controller != null and input_controller.presses_of().held.is_empty() and _mouse_holds.is_empty():
		input_controller.presses_of().owner = input_controller.keyboard_owner()
	_mouse_holds[button_index] = mhold
	return mhold

func mouse(button: InputEventMouseButton) -> bool:
	if bindings_page != null and bindings_page.is_visible_in_tree() and (bindings_page.capture.capturing or bindings_page.capture.mouse_pad.armed):
		return false
	if not button.pressed:
		var handled: bool = false
		if _mouse_holds.has(button.button_index):
			var ended: HeldKeys.Hold = _mouse_holds[button.button_index]
			_mouse_holds.erase(button.button_index)
			ended.finish(false)
			handled = true
		if ports.ui.pickers_open() or ports.ui.profile_open() or input_controller.before_play():
			return handled
		var rel_input: String = InputBindings.of_mouse(button)
		if not rel_input.is_empty():
			var global_rel: Array = bindings().mouse_binding_in(InputBindings.GLOBAL, rel_input, true)
			if global_rel[0] and not str(global_rel[1]).is_empty():
				run(str(global_rel[1]), {"point": button.position})
				return true
			if not WorldPointer.covered(ports.ui.viewport()):
				var play_rel: Array = bindings().mouse_binding_in(InputBindings.PLAY, rel_input, true)
				if play_rel[0] and not str(play_rel[1]).is_empty():
					run(str(play_rel[1]), {"point": button.position})
					return true
		return handled
	var first: Dictionary[String, Variant] = {}
	if button.button_index == MOUSE_BUTTON_LEFT:
		if button.double_click:
			first = _first_click
		_first_click = {}
	if ports.ui.pickers_open() or ports.ui.profile_open():
		return false
	if input_controller.before_play():
		return false
	var global_input: String = InputBindings.of_mouse(button)
	if not global_input.is_empty():
		var global_bound: Array = bindings().mouse_binding_in(InputBindings.GLOBAL, global_input, false)
		if global_bound[0]:
			var global_cmd: String = str(global_bound[1])
			if not global_cmd.is_empty() and not (global_cmd in InputBindings.CAMERA_BUTTONS):
				var global_ctx: Dictionary = {"point": button.position}
				var mhold: HeldKeys.Hold = _track_mouse_hold(button.button_index, InputBindings.GLOBAL) if str(global_bound[2]) == "hold" else null
				_run_mouse_command(global_cmd, global_ctx, mhold)
			return true
	if first.is_empty() and WorldPointer.covered(ports.ui.viewport()):
		return false
	if button.button_index == MOUSE_BUTTON_LEFT and input_controller.flee_held():
		return false
	if ports.body.first_person() and ports.ui.hud.map_large:
		return false
	var looking: bool = ports.body.look.looking
	var point: Vector2 = ports.ui.viewport().get_visible_rect().get_center() if looking else button.position
	var context: Dictionary = {"point": point}
	if looking:
		context["crosshair"] = true
	var on: String = str(first["on"]) if not first.is_empty() else thing_at(point, looking, context)
	if not first.is_empty():
		context = first["context"]
	elif button.button_index == MOUSE_BUTTON_LEFT and (context.has("figure") or looking and not on.is_empty()):
		_first_click = {"on": on, "context": context}
	if on == "zone" and button.button_index == MOUSE_BUTTON_LEFT and not (button.shift_pressed or button.alt_pressed or button.ctrl_pressed):
		land_zones.open_card(TypedRead.text(context, "zone"))
		return true
	if on.is_empty() and button.button_index == MOUSE_BUTTON_LEFT and not looking and own_card != null \
			and not (button.shift_pressed or button.alt_pressed or button.ctrl_pressed) \
			and object_at(point, false, {}) == OWN_FIGURE:
		own_card.press(point)
	var command: String = ""
	var when: String = ""
	var found: bool = false
	for input: String in [InputBindings.of_mouse(button, on), InputBindings.of_mouse(button)] if not on.is_empty() else [InputBindings.of_mouse(button)]:
		if input.is_empty():
			continue
		var bound: Array = bindings().mouse_binding_in(InputBindings.PLAY, input, false)
		if bound[0]:
			if str(bound[1]) in InputBindings.CAMERA_BUTTONS:
				return false
			if button.button_index == MOUSE_BUTTON_RIGHT and bindings().camera_button(button) == MOUSE_BUTTON_RIGHT and not profile_binds(input):
				return false
			found = true
			command = str(bound[1])
			when = str(bound[2])
			break
	if not found or command.is_empty():
		return found
	ports.ui.viewport().gui_release_focus()
	var hold: HeldKeys.Hold = _track_mouse_hold(button.button_index, InputBindings.PLAY) if when == "hold" else null
	_run_mouse_command(command, context, hold)
	return true

## The figure of the room `args` names (`2.orc`, as `examine` counts), else the clicked one when `args` is empty or
## is the clicked figure's own word; -1 for none.
func figure_of(args: String, context: Dictionary) -> int:
	var word: String = args.strip_edges()
	if word.is_empty() or (context.has("figure") and word in [str(context.get("mob", "")), str(context.get("player", ""))]):
		return TypedRead.int_of(context, "figure", -1)
	var target: Dictionary = ExamineCapture.examine_target("examine " + word)
	if target.is_empty():
		return -1
	return ports.session.room_chars.nth_answering(str(target["word"]), TypedRead.int_of(target, "index"))

func select(args: String, context: Dictionary) -> void:
	if context.has("loot") or context.has("thing") or context.has("item"):
		_select_room_item(args, context)
		if context.has("loot") or context.has("thing"):
			card("", context)
		return
	var id: int = figure_of(args, context)
	if id >= 0:
		input_controller.select_figure(id)
	elif args.strip_edges().to_lower() == "self" and ports.ui.combat != null:
		ports.ui.combat.targets.select_self()
	elif args.strip_edges().to_lower() == "clear" and ports.ui.combat != null:
		ports.ui.combat.targets.clear_selection()
	else:
		engine.said.emit("#select: no such figure here.", true)

func _room_item_info(args: String, context: Dictionary) -> Dictionary:
	var raw_word: String = args.strip_edges()
	if raw_word.is_empty():
		raw_word = TypedRead.text(context, "item")
	var thing_idx: int = TypedRead.int_of(context, "thing", -1)
	var title: String = ""
	if context.has("loot") and context["loot"] is Dictionary:
		var loot_row: Dictionary = context["loot"]
		title = TypedRead.text(loot_row, "name", TypedRead.text(loot_row, "line"))
		if raw_word.is_empty():
			raw_word = TypedRead.text(loot_row, "target")
	elif thing_idx >= 0 and session_controller != null and session_controller.readers != null:
		var obj: Dictionary = session_controller.readers.room_contents.object_at(thing_idx)
		if not obj.is_empty():
			title = InfoBar.thing_name(obj)
	var word: String = TargetState.qualify_word(TargetState.KIND_ROOM_ITEM, raw_word)
	return {
		"kind": TargetState.KIND_ROOM_ITEM,
		"word": word,
		"raw_word": raw_word,
		"title": title if not title.is_empty() else raw_word,
		"thing": thing_idx,
	}

func _select_room_item(args: String, context: Dictionary) -> void:
	if ports.ui.combat == null or ports.ui.combat.targets == null:
		return
	var info: Dictionary = _room_item_info(args, context)
	if not str(info["word"]).is_empty() or TypedRead.int_of(info, "thing", -1) >= 0:
		ports.ui.combat.targets.select_thing(TargetState.KIND_ROOM_ITEM, info)

## #cycle LIST typed or run from a button (a key's press is KeyPresses' own): the toggle, to the list's partner.
func cycle(args: String, _context: Dictionary) -> void:
	var cycles: KeyCycles = bindings().cycles
	var why: String = cycles.press(args.strip_edges().to_lower(), [], KEY_NONE)
	if not why.is_empty():
		engine.said.emit("#cycle: " + why, true)
		return
	for line: String in cycles.commit():
		run_bound(line)

func change(args: String, _context: Dictionary) -> void:
	var hud: Hud = ports.ui.hud
	var words: PackedStringArray = args.strip_edges().to_lower().split(" ", false)
	var setting: String = CharModes.setting_of(words[0]) if not words.is_empty() else ""
	if hud == null or hud.mode_row == null or setting.is_empty() or words.size() < 2:
		engine.said.emit("#change: mood, cast, alert or wimpy, then a value, next or prev (mood and cast: swap).", true)
		return
	var value: String = CharModes.word_of(setting, words[1])
	var step: int = 1 if value == "next" else -1 if value == "prev" else 0
	match setting:
		"mood":
			if value == "swap":
				hud.mode_row.swap_mood()
			elif step != 0:
				hud.mode_row.press_mood(step)
			else:
				hud.mode_row.choose_mood(value)
		"spellcasting":
			if value == "swap":
				hud.stats.swap_effort()
			elif step != 0:
				hud.stats.step_spellcasting(step)
			else:
				hud.stats.choose_spellcasting(value)
		"alertness":
			if step != 0:
				hud.mode_row.press_alertness()
			else:
				hud.mode_row.choose_alertness(value)
		"wimpy":
			if value.is_valid_int():
				hud.mode_row.ask_wimpy(value.to_int())
			else:
				engine.said.emit("#change wimpy: a number of hit points.", true)

func target(args: String, context: Dictionary) -> void:
	var word: String = args.strip_edges().to_lower()
	if word.is_empty() and on_marker(context):
		ground_loot.open()
		return
	var why: String = ""
	if context.has("loot") or context.has("thing") or (context.has("item") and (word.is_empty() or word == str(context["item"]).to_lower())):
		var info: Dictionary = _room_item_info(args, context)
		if ports.ui.combat == null or str(info["word"]).is_empty():
			why = "nothing to target here"
		else:
			ports.ui.combat.targets.target_thing(TargetState.KIND_ROOM_ITEM, info)
	elif context.has("dir") and context.has("door"):
		var door_dir: String = TypedRead.text(context, "dir")
		var door_word: String = ("%s %s" % [TypedRead.text(context, "door"), door_dir]).strip_edges()
		if ports.ui.combat != null and not door_word.is_empty():
			ports.ui.combat.targets.target_thing(TargetState.KIND_DOOR, {"word": door_word, "raw_word": door_word, "title": door_word, "dir": door_dir})
	elif word.is_empty() or word in TARGET_WORDS:
		why = input_controller.target(word)
	else:
		var id: int = figure_of(args, context)
		if ports.ui.combat == null or (id < 0 and context.has("figure")):
			why = "no such figure here"
		elif id >= 0:
			ports.ui.combat.targets.select(id)
		elif word != ports.ui.combat.targets.target_word().to_lower():
			ports.ui.combat.targets.select(-1)
			engine.vars["target"] = args.strip_edges()
			on_var_set("target", args.strip_edges(), {})
			why = "nobody here answers to %s; $target keeps the word" % args.strip_edges()
	if not why.is_empty():
		engine.said.emit("#target: " + why, true)
	_begin()

const TARGET_WORDS: Array[String] = ["next", "prev", "previous", "ally", "kind", "label", "a", "b", "c", "clear"]

func label_figure(args: String, context: Dictionary) -> void:
	var id: int = figure_of(args, context)
	if id < 0 or ports.ui.combat == null:
		engine.said.emit("#label: no such figure here.", true)
		return
	var targets: TargetState = ports.ui.combat.targets
	if targets.label_waiting():
		return
	var line: String = targets.label_line(id, targets.fresh_word())
	if line.is_empty():
		engine.said.emit("#label: nothing to label it by.", true)
		return
	if targets.aim_held(id):
		return
	var press: CommandPress = CommandPress.during(session_controller.sink.send.bind(line), "label")
	if press.went:
		targets.label_asked(line, press, id)

## #card [WORD]: the card of the clicked thing, or of the figure WORD names.
func card(args: String, context: Dictionary) -> void:
	var id: int = figure_of(args, context) if not args.strip_edges().is_empty() or context.has("figure") else -1
	if id >= 0:
		thing_card.click_figure(id, context.has("crosshair"))
	elif context.has("loot"):
		ground_loot.open()
	elif context.has("thing"):
		thing_card.click_thing(TypedRead.int_val(context["thing"]), context.has("crosshair"))
	else:
		engine.said.emit("#card: nothing to show a card of here.", true)

func examine(args: String, context: Dictionary) -> void:
	var word: String = args.strip_edges()
	var id: int = -1 if (context.has("item") and word == str(context["item"])) else figure_of(word, context)
	if id >= 0:
		if not thing_card.examine_dialog(id):
			engine.said.emit("#examine: no such figure here.", true)
		return
	if word.is_empty() and on_marker(context):
		ground_loot.open()
		return
	if word.is_empty():
		engine.said.emit("#examine: nothing to examine here.", true)
		return
	session_controller.sink.send("examine " + word)

func show_place(args: String, context: Dictionary) -> void:
	if not args.strip_edges().is_empty():
		engine.said.emit("#place takes no arguments.", true)
		return
	if land_zones == null or ports.ui.hud == null:
		return
	var slug: String = ports.ui.hud.place_slug
	if context.has("place_room"):
		var catalogue: MapCatalogue = ports.map.catalogue()
		var room: String = TypedRead.text(context, "place_room")
		var dir: String = TypedRead.text(context, "place_dir")
		slug = land_zones.place_for_context_room(catalogue, room) if dir.is_empty() else land_zones.place_for_entrance(catalogue, room, dir)
		if slug != TypedRead.text(context, "place_slug"):
			return
	if slug.is_empty():
		engine.said.emit("No place card here.", true)
		return
	land_zones.open_place_card(slug)

func clear_place_context() -> void:
	land_zones.place_card.dismiss()
	ports.ui.hud.show_place_art({})
	if _way_menu != null:
		_way_menu.hide()
		_way_menu.clear()
		_way_commands.clear()
		_way_place.clear()
		_way_target_door.clear()

func door_menu() -> PopupMenu:
	return _way_menu

func way(args: String, context: Dictionary) -> void:
	var words: PackedStringArray = args.strip_edges().to_lower().split(" ", false)
	var sub: String = words[0] if not words.is_empty() else "toggle"
	if sub not in ["toggle", "menu"]:
		engine.said.emit("#way: toggle or menu, then a direction.", true)
		return
	var dir_arg: String = words[1] if words.size() > 1 else ""
	var dir: String = DoorStateScript.direction_of(dir_arg) if not dir_arg.is_empty() else str(context.get("dir", ""))
	var door_row_ui: DoorRow = ports.ui.hud.doors if ports.ui.hud != null else null
	if dir.is_empty() and door_row_ui != null:
		dir = str(door_row_ui.door().get("dir", ""))
	var one: Dictionary = {}
	if door_row_ui != null:
		for candidate: Dictionary in door_row_ui.doors():
			if str(candidate.get("dir", "")) == dir:
				one = candidate
				break
	var word: String = DoorRow.word_of(one) if not one.is_empty() else str(context.get("door", ""))
	if word.is_empty() and session_controller != null and not dir.is_empty():
		word = session_controller.door_word(dir)
	if word.is_empty():
		word = DoorRow.ANY_DOOR
	var full_door: String = ("%s %s" % [word, dir]).strip_edges()
	engine.set_var("door", full_door)
	var state: String = door_row_ui.state_of(one) if (door_row_ui != null and not one.is_empty()) else "closed"
	if sub == "menu":
		var raw_point: Variant = context.get("point")
		var menu_point: Vector2 = raw_point if raw_point is Vector2 else ports.ui.viewport().get_mouse_position()
		var body: String = ports.body_view.body_room if not ports.body_view.body_room.is_empty() else ports.body_view.current
		_open_way_menu(one, word, dir, state, menu_point, TypedRead.text(context, "place_room", body))
		return
	var verb: String = "close" if state == "open" else "open"
	var line: String = ("%s %s %s" % [verb, word, dir]).strip_edges()
	send_line(line)

func _open_way_menu(one: Dictionary, word: String, dir: String, state: String, point: Vector2, here: String) -> void:
	if ports.ui.hud == null:
		return
	if _way_menu == null or not is_instance_valid(_way_menu):
		_way_menu = PopupMenu.new()
		_way_menu.name = "WayDoorMenu"
		_way_menu.id_pressed.connect(_on_way_menu_item)
		ports.ui.hud.mount(_way_menu, Hud.Mount.ROOT)
	_way_menu.clear()
	_way_commands.clear()
	_way_place.clear()
	_way_target_door.clear()
	_way_menu.add_separator("%s (%s)" % [word, dir] if not dir.is_empty() else word)
	var door_row_ui: DoorRow = ports.ui.hud.doors
	for action: Dictionary in DoorRow.ACTIONS:
		var key: String = str(action["key"])
		if door_row_ui != null:
			if door_row_ui.needed(action) == ActionFacts.NO or not door_row_ui.stands_at(action, one):
				continue
		var cmd: String = str(action["send"]).replace("$door", word).replace("$dir", dir).strip_edges()
		var item_id: int = _way_commands.size()
		_way_commands.append(cmd)
		_way_menu.add_item(str(action["text"]), item_id)
		var off: bool = (key == "open" and state == "open") or (key == "close" and state in DoorRow.SHUT)
		_way_menu.set_item_disabled(_way_menu.item_count - 1, off)
	_way_menu.add_separator("")
	var set_id: int = _way_commands.size()
	var full_door: String = ("%s %s" % [word, dir]).strip_edges()
	_way_commands.append("#var door=" + full_door)
	_way_menu.add_item("Set as current door", set_id)
	var tgt_id: int = _way_commands.size()
	_way_target_door = {"dir": dir, "door": word}
	_way_commands.append("#target")
	_way_menu.add_item("Set as combat target", tgt_id)
	var catalogue: MapCatalogue = ports.map.catalogue() if ports.map != null else null
	if land_zones != null and catalogue != null and not here.is_empty() and not dir.is_empty():
		var slug: String = land_zones.place_for_entrance(catalogue, here, dir)
		if not slug.is_empty():
			_way_place = {"place_room": here, "place_dir": dir, "place_slug": slug}
			_way_menu.add_item("Place: %s" % land_zones.places.title_of(slug), _way_commands.size())
			_way_commands.append("#place")
	WindowPlace.menu_at(_way_menu, point)

func _on_way_menu_item(id: int) -> void:
	if _way_menu != null:
		_way_menu.hide()
	if id < 0 or id >= _way_commands.size():
		return
	var cmd: String = _way_commands[id]
	if cmd == "#target" and not _way_target_door.is_empty():
		target("", _way_target_door)
		return
	if cmd.is_empty():
		return
	run_bound(cmd, _way_place if cmd == "#place" else {})

func right_click(point: Vector2) -> bool:
	var looking: bool = ports.body.look.looking
	var context: Dictionary = {"point": point}
	if looking:
		context["crosshair"] = true
	var on: String = thing_at(point, looking, context)
	if on not in ["mob", "player", "door"] and not (on == "item" and (on_marker(context) or not str(context.get("item", "")).is_empty())):
		return false
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	var bound: Array = mouse_binding(InputBindings.of_mouse(press, on))
	if not bound[0] or str(bound[1]).is_empty():
		return false
	ports.ui.viewport().gui_release_focus()
	run_bound(str(bound[1]), context)
	return true

static func on_marker(context: Dictionary) -> bool:
	return context.has("loot") and TypedRead.dict(context, "loot").is_empty()

func _thing_word(thing_index: int) -> String:
	if thing_card == null or thing_card.containers == null or thing_card.containers.contents == null:
		return ""
	var contents: RoomContentsScript = thing_card.containers.contents
	var word: String = contents.target_for(thing_index)
	if word.is_empty() and session_controller != null and session_controller.readers != null:
		word = LootRows.plain_target(contents.objects, thing_index, session_controller.readers.classifier())
	return word

func select_thing_by_index(thing_index: int) -> void:
	var word: String = _thing_word(thing_index)
	_select_room_item(word, {"thing": thing_index, "item": word})

func thing_press(thing_index: int, press: InputEventMouseButton) -> bool:
	var word: String = _thing_word(thing_index)
	return item_press({"point": ports.ui.viewport().get_mouse_position(), "thing": thing_index, "item": word}, press)

func item_press(context: Dictionary, press: InputEventMouseButton) -> bool:
	for input: String in [InputBindings.of_mouse(press, "item"), InputBindings.of_mouse(press)]:
		if input.is_empty():
			continue
		var bound: Array = mouse_binding(input)
		if bound[0] and str(bound[1]) not in InputBindings.CAMERA_BUTTONS:
			if str(bound[1]).is_empty():
				return true
			run_bound(str(bound[1]), context)
			return true
	return false

## A press on the figure `id` away from the scene -- its row in the room info panel (FIX.239) -- runs the Binding the
## same button runs on it in the world ("Left on mob", "Right on player", with modifiers), with $mob/$player and the
## figure as context. False where nothing is bound.
func figure_press(id: int, press: InputEventMouseButton) -> bool:
	if not ports.session.room_chars.occupants.has(id):
		return false
	var kind: String = "player" if RoomChars.is_player(ports.session.room_chars.occupants[id]) else "mob"
	var context: Dictionary = {"point": ports.ui.viewport().get_mouse_position(), "figure": id}
	context[kind] = ports.session.room_chars.exact_for(id)
	if press.button_index == MOUSE_BUTTON_LEFT:
		if press.double_click:
			return true
		_first_click = {"on": kind, "context": context}
	for input: String in [InputBindings.of_mouse(press, kind), InputBindings.of_mouse(press)]:
		if input.is_empty():
			continue
		var bound: Array = mouse_binding(input)
		if bound[0] and str(bound[1]) not in InputBindings.CAMERA_BUTTONS:
			if str(bound[1]).is_empty():
				return true
			run_bound(str(bound[1]), context)
			return true
	return false

## Whether a profile (Core or Character, or a file they include) binds `input` in the play context, as against the shipped defaults.
func profile_binds(input: String) -> bool:
	var key: String = InputBindings.PLAY + "|" + input
	return engine.own_layers().any(func(layer: InputProfile) -> bool: return layer.bindings.has(key))

## [bound at all, command] for a mouse input in the play context, from the resolver.
func mouse_binding(input: String) -> Array:
	return bindings().mouse_binding(input)

const OWN_FIGURE: String = "own"

func thing_at(point: Vector2, looking: bool, context: Dictionary) -> String:
	var kind: String = object_at(point, looking, context)
	if kind == OWN_FIGURE:
		return ""
	if not kind.is_empty():
		return kind
	var zone: String = zone_at(point, looking)
	if not zone.is_empty():
		context["zone"] = zone
		return "zone"
	var room: String = room_menu.room_at_screen(point) if not looking else ""
	if not room.is_empty():
		context["room"] = room
		return "room"
	return ""

func zone_at(point: Vector2, looking: bool) -> String:
	return land_zones.zone_under(point) if not looking and land_zones != null else ""

func object_at(point: Vector2, looking: bool, context: Dictionary) -> String:
	var camera: Camera3D = ports.ui.viewport().get_camera_3d()
	var figure: int = ports.session.occupants.figure_at(point, camera) if camera != null else -1
	if figure >= 0 and not looking and own_figure_nearer(figure, point, camera):
		return OWN_FIGURE
	var thing: Dictionary = thing_under(point, camera)
	if figure >= 0 and figure_over(figure, thing, point, camera):
		var who: Dictionary = ports.session.room_chars.occupants.get(figure, {})
		var kind: String = "player" if RoomChars.is_player(who) else "mob"
		context[kind] = ports.session.room_chars.exact_for(figure)
		context["figure"] = figure
		return kind
	if camera != null and not looking and not thing.get("pictured", false) and own_figure_at(point, camera):
		return OWN_FIGURE
	if thing.is_empty():
		return ""
	var found: Dictionary = thing["context"]
	context.merge(found, true)
	return str(thing["kind"])

func figure_over(figure: int, thing: Dictionary, point: Vector2, camera: Camera3D) -> bool:
	if thing.is_empty():
		return true
	var view: Node3D = ports.session.occupants.view_of(figure)
	var spot: Vector3 = thing.get("at", Vector3.ZERO)
	var behind: bool = FigurePick.stands_behind(view, spot, camera)
	var who: Dictionary = ports.session.room_chars.occupants.get(figure, {})
	var foe: bool = ports.session.gate.in_fight_self() and RoomChars.is_foe(who)
	var seen_through: bool = thing.get("seen_through", false)
	if FigurePick.score(view, point, camera, FigurePick.BODY_REACH) < 1.0:
		return foe or not behind or seen_through
	return foe and not behind and thing.get("kind", "") == "door"

func takes_figure(figure: int, point: Vector2) -> bool:
	var context: Dictionary = {}
	object_at(point, false, context)
	return context.get("figure", -1) == figure

func thing_under(point: Vector2, camera: Camera3D) -> Dictionary:
	var loot: Dictionary = ground_loot.loot_at(point)
	if not loot.is_empty():
		var row: Dictionary = loot.get("row", {})
		var drawn: Node3D = loot.get("icon", loot.get("node"))
		return {"kind": "item", "at": drawn.global_position, "pictured": loot.has("row"), "context": {"item": str(row.get("target", "")), "loot": row}}
	var held: int = thing_card.container_at(point)
	if held >= 0:
		var containers: ThingCard.ContainerViewScript = thing_card.containers
		return {"kind": "item", "at": containers.node_of(held).global_position, "context": {"item": containers.target_of(held), "thing": held}}
	var door: Dictionary = door_at(point, camera)
	if not door.is_empty():
		return {"kind": "door", "at": door["at"], "seen_through": door["seen_through"], "context": {"door": DoorRow.word_of(door), "dir": str(door["dir"])}}
	return {}

func door_at(point: Vector2, camera: Camera3D) -> Dictionary:
	if camera == null or ports.ui.hud == null or ports.ui.hud.doors == null:
		return {}
	var room: String = ports.body_view.body_room if not ports.body_view.body_room.is_empty() else ports.body_view.current
	var view: MapRoomView = ports.map.window().view_of(room) if not room.is_empty() else null
	if view == null:
		return {}
	for one: Dictionary in ports.ui.hud.doors.doors():
		var parts: Array[MeshInstance3D] = WayLid.door_parts(view, str(one["dir"]))
		for part: MeshInstance3D in parts:
			if box_on_screen(part, camera).has_point(point):
				return one.merged({"at": part.global_transform * part.get_aabb().get_center(), "seen_through": parts.any(PieceSurfaces.seen_through)})
	return {}

static func box_on_screen(part: MeshInstance3D, camera: Camera3D) -> Rect2:
	var box: AABB = part.get_aabb()
	var rect := Rect2()
	var first: bool = true
	for corner: int in range(8):
		var world: Vector3 = part.global_transform * box.get_endpoint(corner)
		if camera.is_position_behind(world):
			continue
		var at: Vector2 = camera.unproject_position(world)
		rect = Rect2(at, Vector2.ZERO) if first else rect.expand(at)
		first = false
	return rect.grow(6.0) if not first else Rect2()

func own_figure_at(point: Vector2, camera: Camera3D) -> bool:
	var own: Node3D = ports.body.actor
	return own != null and FigurePick.score(own, point, camera, FigurePick.BODY_REACH) < 1.0

func own_figure_nearer(other: int, point: Vector2, camera: Camera3D) -> bool:
	if ports.session.gate.in_fight_self() or not own_figure_at(point, camera):
		return false
	return FigurePick.score(ports.body.actor, point, camera) < FigurePick.score(ports.session.occupants.view_of(other), point, camera)

# -- Profiles ------------------------------------------------------------------------------------------------------

func load_rules(character: String, display_name: String = "") -> void:
	engine.tree.finish()
	var switched: bool = character != character_name
	if switched:
		engine.forget_fired()
		if not character_name.is_empty():
			timers.forget()
	character_name = character
	character_display_name = display_name.strip_edges()
	if character_display_name.is_empty() and not character.is_empty():
		character_display_name = "Offline" if character.begins_with(ProfileStore.OFFLINE_PREFIX) else character.capitalize()
	for line: String in RulesMigration.run(root):
		ports.ui.console.write_to("info", "Rules: " + line, "#c4a000")
	if not _mirrored:
		ConfigTree.mirror(root)
		_mirrored = true
	engine.tree.root = root
	engine.tree.notices = []
	var core: InputProfile = engine.tree.read_core()
	var mine: InputProfile = engine.tree.read_character(character)
	problems = engine.tree.notices.duplicate()
	engine.core = core
	engine.character = mine
	problems.append_array(engine.restack())
	engine.start_vars(switched)
	mark_cells()
	_stamps = rules_stamps()
	for line: String in problems:
		ports.ui.console.write_to("info", "Rules: " + line, "#c4a000")
	_sync_page_labels()

func mark_cells() -> void:
	if ports.ui.hud == null:
		return
	for row: ActionButtons in cell_rows():
		if row != null:
			row.touched()

func lay_bindings() -> PackedStringArray:
	var resolver: InputBindings = bindings()
	resolver.group_of = engine.group_of
	engine.shipped = engine.tree.system()
	resolver.shipped = engine.tree.system()
	places.read()
	engine.check_bind = resolver.refusal
	engine.developer = func() -> bool: return resolver.developer
	return resolver.lay(engine.own_layers())

func on_changed(kind: String, layer: InputProfile) -> void:
	if kind in ["tripped", "edited"]:
		return
	engine.tree.save(layer)
	if kind == "quicks":
		places.read()
	if kind == "includes":
		IoQueue.hurry_shared()
		for line: String in engine.restack():
			ports.ui.console.write_to("info", "Rules: " + line, "#c4a000")
	if kind in ["bindings", "includes"]:
		main_menu.lay_keys(main_menu.key_profile())

func rules_saved(answer: RuleSave.Answer) -> void:
	for line: String in answer.said:
		engine.said.emit("Rules: " + line, true)
	if answer.written:
		_stamps[answer.path] = answer.stamp
	if not answer.applied or (answer.taken.is_empty() and not answer.relaid):
		return
	engine.restack()
	if not answer.taken.is_empty():
		engine.start_vars()
		mark_cells()
		ports.ui.console.write_to("info", "Rules: %s was changed outside too and is read again." % answer.path.get_file())
	main_menu.lay_keys(main_menu.key_profile())
	if not answer.taken.is_empty():
		refresh_client_pages.call_deferred()

func rules_stamps() -> Dictionary[String, String]:
	var stamps: Dictionary[String, String] = {}
	var paths: PackedStringArray = [ConfigTree.core_path(root)]
	if not character_name.is_empty():
		paths.append(ConfigTree.character_path(root, character_name))
	for layer: InputProfile in engine.own_layers():
		if layer.path.begins_with(root) and layer.path not in paths:
			paths.append(layer.path)
	for path: String in engine.tree.missing_paths():
		if ConfigTree.has(path):
			paths.append(path)
	for path: String in paths:
		stamps[path] = ConfigTree.stamp_of(path)
	return stamps

func poll_rules() -> bool:
	if _released or engine.tree.saving():
		return false
	FrameBudget.begin(&"session.rules")
	var now: Dictionary[String, String] = rules_stamps()
	if _stamps.is_empty():
		_stamps = now
		FrameBudget.end(&"session.rules")
		return false
	for path: String in now:
		if now[path].ends_with(ConfigTree.UNREADABLE):
			if _stamps.has(path):
				now[path] = _stamps[path]
	if now == _stamps:
		FrameBudget.end(&"session.rules")
		return false
	var changed: PackedStringArray = []
	for path: String in now:
		if now[path] != _stamps.get(path, ""):
			changed.append(path.get_file())
	for layer: InputProfile in owned_layers():
		var path: String = engine.tree.own_path(layer)
		if now.has(path) and now[path] != _stamps.get(path, ""):
			IoQueue.ask(CharConfigCopy.keep_lost.bind(path, layer.seen), path, tell_lost)
	main_menu.load_key_layers()
	_stamps = rules_stamps()
	ports.ui.console.write_to("info", "Rules: %s read again%s." % [", ".join(changed),
		": " + "; ".join(problems) if not problems.is_empty() else ""])
	FrameBudget.end(&"session.rules")
	return true

func tell_lost(words: String) -> void:
	if not _released and not words.is_empty():
		engine.said.emit("Rules: " + words, true)

func reload(say: bool = false) -> void:
	if engine.tree.saving():
		_reload_says = _reload_says or say
		if not _reload_waits:
			_reload_waits = true
			engine.tree.settled.connect(reload_settled, CONNECT_ONE_SHOT)
			IoQueue.hurry_shared()
		return
	main_menu.load_key_layers()
	if say:
		engine.said.emit("Rules read again%s." % (": " + "; ".join(problems) if not problems.is_empty() else ""), not problems.is_empty())

func reload_settled() -> void:
	var say: bool = _reload_says
	_reload_waits = false
	_reload_says = false
	reload(say)
	refresh_client_pages()

func file_in_folder(args: String, fallback: String, writing: bool) -> String:
	var name: String = args.strip_edges()
	if name.is_empty():
		name = fallback
	var path: String = name if name.is_absolute_path() or name.begins_with("user://") else ConfigTree.folder(root).path_join(name)
	if engine.by_hand:
		return path
	var safe: String = ConfigTree.automated_path(root, path, writing)
	if safe.is_empty():
		engine.said.emit("Rules can only import and export files inside the config folder. Type the command yourself to choose another file.", true)
	return safe

func import_file(args: String) -> void:
	var into: InputProfile = engine.core
	var text: String = args.strip_edges()
	if text.get_slice(" ", 0) == "-char":
		if engine.character.character.is_empty():
			engine.said.emit("#import: choose a character first.", true)
			return
		into = engine.character
		text = text.trim_prefix("-char").strip_edges()
	var path: String = file_in_folder(text, "import.txt", false)
	if path.is_empty():
		return
	if not FileAccess.file_exists(path):
		engine.said.emit("#import: no file %s." % ProjectSettings.globalize_path(path), true)
		return
	var trial := InputProfile.new(into.character)
	var errors: PackedStringArray = trial.read_text(FileAccess.get_file_as_string(path), path.get_file())
	errors.append_array(trial.refuse_scripts(path.get_file()))
	into.aliases.merge(trial.aliases, true)
	into.bindings.merge(trial.bindings, true)
	into.vars.merge(trial.vars, true)
	into.lists.merge(trial.lists, true)
	into.actions.merge(trial.actions, true)
	for label: String in trial.buttons:
		into.button_icons.erase(label)
		into.button_slots.erase(label)
	into.buttons.merge(trial.buttons, true)
	into.quicks.merge(trial.quicks, true)
	into.button_icons.merge(trial.button_icons, true)
	into.button_slots.merge(trial.button_slots, true)
	for named: String in trial.includes:
		if named != ConfigTree.CORE and not into.includes.has(named):
			into.includes[named] = -1
	engine.tree.save(into)
	for variable: String in trial.vars:
		engine.vars.erase(variable)
	errors.append_array(engine.restack())
	engine.start_vars()
	mark_cells()
	main_menu.lay_keys(main_menu.key_profile())
	engine.said.emit("Imported %d aliases, %d bindings, %d variables, %d actions, %d buttons, %d quick buttons and %d lists into %s from %s.%s" % [
		trial.aliases.size(), trial.bindings.size(), trial.vars.size(), trial.actions.size(), trial.buttons.size(), trial.quicks.size(), trial.lists.size(),
		into.name, path.get_file(), ("\n" + "\n".join(errors)) if not errors.is_empty() else ""], not errors.is_empty())

## #export [FILE]: every rule of both profiles to one file of Client commands.
func export_file(args: String) -> void:
	var path: String = file_in_folder(args, "export.txt", true)
	if path.is_empty():
		return
	if path.get_extension().to_lower() != "txt":
		engine.said.emit("#export writes a .txt file, not %s." % path.get_file(), true)
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var written: Error = AtomicFile.write_text(path, engine.core.all_text() + ("\n" + engine.character.all_text() if not engine.character.character.is_empty() else ""))
	if written != OK:
		var err_msg: String = "#export: %s cannot be written (%s)." % [ProjectSettings.globalize_path(path), error_string(written)]
		engine.said.emit(err_msg, true)
		if files_page != null:
			files_page.reload_status.text = err_msg
		return
	var ok_msg: String = "Rules written to %s." % ProjectSettings.globalize_path(path)
	engine.said.emit(ok_msg, false)
	if files_page != null:
		files_page.reload_status.text = ok_msg

func load_map(path: String) -> void:
	var map_picker: FileDialog = ports.ui.map_picker
	if map_picker == null:
		return
	if path.strip_edges().is_empty():
		map_picker.popup_centered_ratio(0.7)
	elif not MapSeed.is_seed(path.strip_edges()):
		engine.said.emit("#loadmap: no map in %s (a map is a folder with %s in it)." % [path.strip_edges(), MapSeed.MAP_FILE], true)
	else:
		map_picker.dir_selected.emit(path.strip_edges())


func tell_folder() -> void:
	DirAccess.make_dir_recursive_absolute(ConfigTree.folder(root))
	engine.said.emit(paths.tell("Rules folder", ConfigTree.folder(root)), false)

func open_rules_file(path: String) -> void:
	for layer: InputProfile in [engine.core, engine.character]:
		if engine.tree.own_path(layer) == path and not engine.tree.saving(path) and not ConfigTree.has(path):
			engine.tree.save(layer)
	IoQueue.ask(stands.bind(path), path, open_standing.bind(path))

static func stands(path: String) -> bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)

func open_standing(there: bool, path: String) -> void:
	if _released:
		return
	if not there:
		engine.said.emit("Rules: there is no file %s." % ProjectSettings.globalize_path(path), true)
		return
	var told: String = paths.tell("Rules file", path)
	engine.said.emit(told, false)
	if files_page != null:
		files_page.reload_status.text = told
	var active_shells: Array[RuleEditorShell] = [
		bindings_page.shell if bindings_page != null and bindings_page.is_visible_in_tree() else null,
		aliases_page.shell if aliases_page != null and aliases_page.is_visible_in_tree() else null,
		actions_page.shell if actions_page != null and actions_page.is_visible_in_tree() else null,
		line_rules_page.shell if line_rules_page != null and line_rules_page.is_visible_in_tree() else null,
		variables_page.shell if variables_page != null and variables_page.is_visible_in_tree() else null,
	]
	for page_shell: RuleEditorShell in active_shells:
		if page_shell != null:
			page_shell.set_status(told, &"good")

func window(args: String, _values: Dictionary) -> void:
	var windows: WindowRegistry = ports.ui.hud.menu.windows
	if args.strip_edges().is_empty():
		engine.said.emit(windows.listing(), false)
		return
	var why: String = windows.run(args)
	if not why.is_empty():
		engine.said.emit("#window: " + why, true)

func refresh_window_help() -> void:
	engine.help["window"] = ports.ui.hud.menu.windows.help_text()

func comms(args: String) -> String:
	var hud: Hud = ports.ui.hud
	var words: PackedStringArray = args.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return hud.menu.windows.toggle("comms")
	if words[0] == "settings" and words.size() == 1:
		return comms_settings()
	if words[0] == "pin":
		var wanted: String = CommsLook.asked(words, hud.comms_pinned)
		if wanted.is_empty():
			return "pin, pin on or pin off"
		hud.set_comms_pinned(wanted == "on")
		ports.ui.remember_settings()
		return ""
	if CommsLook.names(words[0]):
		var why: String = hud.comms_look.run(words)
		if why.is_empty():
			ports.ui.remember_settings()
		return why
	var feed: CommsFeed = ports.session.readers.comms_feed
	return feed.show_command(args) if feed != null else "no Communications feed"

func comms_settings() -> String:
	var windows: WindowRegistry = ports.ui.hud.menu.windows
	if not windows.is_open("comms"):
		var why: String = windows.toggle("comms")
		if not why.is_empty():
			return why
	var drawer := ports.ui.hud.comms_drawer as CommsDrawer
	if drawer != null:
		drawer.settings_bar.visible = not drawer.settings_bar.visible
	return ""

func open_dialog(tab: String = "") -> void:
	if not tab.is_empty() and open_settings_tab.is_valid():
		var target: String = SettingsWindow.BINDINGS
		match tab:
			"slots": target = SettingsWindow.SLOTS
			"aliases": target = SettingsWindow.ALIASES
			"actions": target = SettingsWindow.ACTIONS
			"gags": target = SettingsWindow.LINE_RULES
			"vars": target = SettingsWindow.VARIABLES
			"files": target = SettingsWindow.FILES
		open_settings_tab.call(target)
		return
	if open_keys.is_valid():
		open_keys.call()
		return
	if open_settings_tab.is_valid():
		open_settings_tab.call(SettingsWindow.BINDINGS)

func _sync_page_labels() -> void:
	if bindings_page != null:
		bindings_page.character_label = character_display_name
	if aliases_page != null:
		aliases_page.character_label = character_display_name
	if actions_page != null:
		actions_page.character_label = character_display_name
	if line_rules_page != null:
		line_rules_page.character_label = character_display_name
	if variables_page != null:
		variables_page.character_label = character_display_name
	if files_page != null:
		files_page.character_label = character_display_name

func refresh_client_pages() -> void:
	_sync_page_labels()
	if bindings_page != null and bindings_page.is_visible_in_tree():
		bindings_page.refresh()
	if slots_page != null and slots_page.is_visible_in_tree():
		slots_page.refresh()
	if aliases_page != null and aliases_page.is_visible_in_tree():
		aliases_page.refresh()
	if actions_page != null and actions_page.is_visible_in_tree():
		actions_page.refresh()
	if line_rules_page != null and line_rules_page.is_visible_in_tree():
		line_rules_page.refresh()
	if variables_page != null and variables_page.is_visible_in_tree():
		variables_page.refresh()
	if files_page != null and files_page.is_visible_in_tree():
		files_page.refresh()

func ensure_bindings_page() -> BindingsPage:
	if bindings_page == null:
		bindings_page = BindingsPage.new()
		bindings_page.file_asked.connect(open_rules_file)
		bindings_page.guide_asked.connect(open_client_docs)
		bindings_page.keymap_asked.connect(func() -> void:
			if open_keymap_view.is_valid():
				open_keymap_view.call())
	bindings_page.slot_name_of = _slot_name_of
	bindings_page.bind(engine, ports.ui.hud.bindings, character_display_name)
	return bindings_page

func ensure_slots_page() -> SlotsPage:
	if slots_page == null:
		slots_page = SlotsPage.new()
	slots_page.bind(cell_rows(), engine, ports.ui.hud.bindings, ports.ui.hud.quick, ports.ui.hud.action_bar)
	return slots_page

func ensure_aliases_page() -> AliasesPage:
	if aliases_page == null:
		aliases_page = AliasesPage.new()
		aliases_page.file_asked.connect(open_rules_file)
		aliases_page.guide_asked.connect(open_client_docs)
		aliases_page.assign_slot_asked.connect(assign_alias_to_slot)
		aliases_page.bind_key_asked.connect(bind_alias_to_key)
	aliases_page.usages_of = _alias_usages
	aliases_page.bind(engine, character_display_name)
	return aliases_page

func ensure_actions_page() -> ActionsPage:
	if actions_page == null:
		actions_page = ActionsPage.new()
		actions_page.file_asked.connect(open_rules_file)
		actions_page.guide_asked.connect(open_client_docs)
		actions_page.assign_switch_asked.connect(assign_action_switch_to_slot)
	actions_page.bind(engine, character_display_name)
	return actions_page

func ensure_line_rules_page() -> LineRulesPage:
	if line_rules_page == null:
		line_rules_page = LineRulesPage.new()
		line_rules_page.file_asked.connect(open_rules_file)
	line_rules_page.bind(engine, character_display_name)
	return line_rules_page

func ensure_variables_page() -> VariablesPage:
	if variables_page == null:
		variables_page = VariablesPage.new()
		variables_page.file_asked.connect(open_rules_file)
	variables_page.bind(engine, character_display_name)
	return variables_page

func ensure_files_page() -> RulesFilesPage:
	if files_page == null:
		files_page = RulesFilesPage.new()
		files_page.file_asked.connect(open_rules_file)
		files_page.asked.connect(on_dialog_asked)
		files_page.rules_changed.connect(rules_file_changed)
		files_page.slots_copy_requested.connect(copy_character_slots)
		files_page.bindings_reset_asked.connect(func() -> void:
			reset_bindings(func(words: String) -> void:
				refresh_client_pages()
				if files_page != null:
					files_page.reset_done(words)))
	var played: Dictionary = main_menu.key_profile() if main_menu != null else {}
	var has_scripts: bool = scripts != null
	files_page.bind(engine,
		(func() -> bool: return scripts.allowed) if has_scripts else Callable(),
		(func(on: bool) -> void: scripts.switch(on)) if has_scripts else Callable(),
		(func() -> int: return scripts.runs.size()) if has_scripts else Callable(),
		(func() -> void: scripts.stop_all("stopped from Settings")) if has_scripts else Callable(),
		root, character_display_name, str(played.get("class", "")), str(played.get("race", "")), character_labels())
	return files_page

func ensure_slot_popover() -> SlotPopover:
	if slot_popover == null:
		slot_popover = SlotPopover.new()
		slot_popover.manage_requested.connect(open_slot_workbench)
		ports.ui.hud.mount(slot_popover, Hud.Mount.OVERLAY, slot_popover.close)
	slot_popover.bind(ports.ui.hud.action_bar, cell_rows(), engine, ports.ui.hud.bindings)
	return slot_popover

func open_slot(number: int) -> void:
	var popover: SlotPopover = ensure_slot_popover()
	popover.open_for(number, ports.ui.hud.action_bar.cell_rect_of(number))

func open_slot_workbench(number: int) -> void:
	var page: SlotsPage = ensure_slots_page()
	if open_settings_tab.is_valid():
		open_settings_tab.call(SettingsWindow.SLOTS)
	page.refresh()
	page.pick(number)

func _first_free_slot_number() -> int:
	for row: ActionButtons in cell_rows():
		if row == null:
			continue
		var free_place: int = row.first_free()
		if free_place >= 0:
			return row.first_slot + free_place
	return 1

func _slot_name_of(slot_num: int) -> String:
	for row: ActionButtons in cell_rows():
		if row == null:
			continue
		if slot_num >= row.first_slot and slot_num < row.first_slot + row.places:
			var entry: Dictionary = row.entry_at(slot_num - row.first_slot)
			if entry.is_empty():
				return "(empty)"
			return str(entry.get("name", entry.get("label", "")))
	return ""

func _alias_usages(alias_name: String) -> PackedStringArray:
	var needle: String = alias_name.strip_edges().to_lower()
	var out: PackedStringArray = []
	if needle.is_empty():
		return out
	for row: ActionButtons in cell_rows():
		if row == null:
			continue
		for entry: Dictionary in row.entries:
			var cmd: String = str(entry.get("command", "")).strip_edges()
			if _command_calls_alias(cmd, needle):
				out.append("Slot %d" % (row.first_slot + row.place_of(entry)))
	if engine != null:
		var all_binds: Dictionary = engine.effective_bindings()
		var keys: Array = all_binds.keys()
		keys.sort()
		for k: Variant in keys:
			var key_str: String = str(k)
			var bound: Array = all_binds[k]
			if _command_calls_alias(str(bound[0]).strip_edges(), needle):
				out.append(InputBindings.shown_key(key_str))
	return out

static func _command_calls_alias(command: String, needle: String) -> bool:
	if command.is_empty():
		return false
	for part: String in CommandEngine.split_commands(command, true):
		if part.strip_edges().get_slice(" ", 0).to_lower() == needle:
			return true
	return false

func assign_alias_to_slot(alias_name: String) -> void:
	var clean: String = alias_name.strip_edges()
	if clean.is_empty():
		return
	var page: SlotsPage = ensure_slots_page()
	open_slot_workbench(_first_free_slot_number())
	var idx: int = page.hold_names.find(SlotsPage.ALIAS_PREFIX + clean)
	if idx >= 0:
		page.holds.select(idx)
		page.holds.item_selected.emit(idx)
	else:
		page.customize_as_command()
		page.label_field.text = clean
		page.command_field.text = clean

func bind_alias_to_key(alias_name: String) -> void:
	var clean: String = alias_name.strip_edges()
	if clean.is_empty():
		return
	var page: BindingsPage = ensure_bindings_page()
	if open_settings_tab.is_valid():
		open_settings_tab.call(SettingsWindow.BINDINGS)
	page.open_for_command(clean)

func assign_action_switch_to_slot(action_label: String) -> void:
	var clean: String = action_label.strip_edges()
	if clean.is_empty():
		return
	var page: SlotsPage = ensure_slots_page()
	open_slot_workbench(_first_free_slot_number())
	var switch_cmd: String = "#action !" + clean
	var idx: int = page.hold_names.find(SlotsPage.SWITCH_PREFIX + switch_cmd)
	if idx >= 0:
		page.holds.select(idx)
		page.holds.item_selected.emit(idx)
	else:
		page.customize_as_command()
		page.label_field.text = clean
		page.command_field.text = switch_cmd

func copy_character_slots(from_character: String, to_character: String) -> void:
	var store: ProfileStore = ports.session.profiles() if ports != null and ports.session != null else null
	if store == null or ports.ui == null or ports.ui.hud == null:
		return
	var from_slug: String = ""
	var to_slug: String = ""
	for entry: Dictionary in store.list():
		var slug: String = str(entry.get("slug", ""))
		var full: Dictionary = store.load_profile(slug)
		var played_key: String = InputProfile.slug(ProfileStore.plays_of(full) if not full.is_empty() else slug)
		if played_key == InputProfile.slug(from_character):
			from_slug = slug
		if played_key == InputProfile.slug(to_character):
			to_slug = slug
	if from_slug.is_empty() or to_slug.is_empty() or from_slug == to_slug:
		return
	var live: Dictionary = ports.session.profile() if ports.session != null else {}
	var dst: Dictionary = live if not live.is_empty() and TypedRead.text(live, "slug") == to_slug else store.load_profile(to_slug)
	if dst.is_empty():
		return
	var err: Error = store.copy_groups(dst, from_slug, PackedStringArray([ProfileStore.GROUP_ACTION_BAR]), false)
	if err != OK:
		engine.said.emit("Could not copy action bar slots (%s)." % error_string(err), true)
		return
	for row: ActionButtons in cell_rows():
		if row != null and TypedRead.text(row.profile, "slug") == to_slug:
			row.open_profile(store, dst)
	if slots_page != null:
		slots_page.refresh()

func on_dialog_asked(what: String) -> void:
	match what:
		"ai_docs": open_client_docs()
		"copy_reset": open_copy_reset()
		"setup": ports.ui.hud.menu.windows.open("setup")
		"export": export_file("")
		"reload": reload(true)

func open_client_docs(tab_index: int = 0) -> void:
	if docs_dialog == null:
		docs_dialog = ClientDocsDialog.new()
		docs_dialog.config_root = func() -> String: return root
		docs_dialog.imported.connect(func(files: PackedStringArray) -> void:
			reload(true)
			refresh_client_pages()
			if setup_dialog != null and setup_dialog.visible:
				setup_dialog.page.imported(files)
			config_imported.emit(files)
			ports.ui.console.write_to("info", "Imported config files: %s" % ", ".join(files)))
		ports.ui.hud.add_popup(docs_dialog)
		DialogStack.join(docs_dialog, docs_dialog.close)
	docs_dialog.open(tab_index)

func open_setup() -> void:
	if setup_dialog == null:
		setup_dialog = SetupDialog.new()
		ports.ui.hud.add_popup(setup_dialog)
		DialogStack.join(setup_dialog, setup_dialog.close)
		setup_dialog.own_asked.connect(open_client_docs.bind(ClientDocsDialog.IMPORT_TAB))
		setup_dialog.done.connect(func(_words: String) -> void:
			reload(true)
			refresh_client_pages())
	var played: Dictionary = main_menu.key_profile()
	setup_dialog.open(root, engine.character.character, str(played.get("class", "")), str(played.get("race", "")))

func character_labels() -> Dictionary:
	var labels: Dictionary = {}
	var store: ProfileStore = ports.session.profiles() if ports != null and ports.session != null else null
	if store == null:
		return labels
	for entry: Dictionary in store.list():
		var slug: String = str(entry.get("slug", ""))
		var full: Dictionary = store.load_profile(slug)
		var key: String = InputProfile.slug(ProfileStore.plays_of(full) if not full.is_empty() else slug)
		if key.is_empty():
			continue
		labels[key] = MainMenu.display_name_of(full if not full.is_empty() else entry)
	return labels

func open_copy_reset() -> void:
	if copy_reset == null:
		copy_reset = CharCopyResetDialog.new()
		ports.ui.hud.add_popup(copy_reset)
		DialogStack.join(copy_reset, copy_reset.close)
		copy_reset.changed.connect(rules_file_changed)
		copy_reset.slots_copy_requested.connect(copy_character_slots)
		copy_reset.bindings_reset_asked.connect(func() -> void:
			reset_bindings(func(words: String) -> void:
				refresh_client_pages()
				copy_reset.done(words)))
		copy_reset.ai_docs_asked.connect(func() -> void:
			copy_reset.close()
			open_client_docs())
	var played: Dictionary = main_menu.key_profile()
	copy_reset.open(root, engine.character.character, character_display_name, str(played.get("class", "")),
		str(played.get("race", "")), character_labels())

func rules_file_changed(character: String, _words: String) -> void:
	if InputProfile.slug(character) != InputProfile.slug(engine.character.character):
		return
	reload(true)
	refresh_client_pages()

func reset_bindings(then: Callable = Callable()) -> void:
	var stood: Dictionary[String, Dictionary] = {}
	for layer: InputProfile in owned_layers():
		stood[engine.tree.own_path(layer)] = layer.bindings.duplicate()
	var paths := PackedStringArray(stood.keys())
	IoQueue.ask(CharConfigCopy.keep_all.bind(paths), ConfigTree.folder(root), clear_bindings.bind(stood, then))

func owned_layers() -> Array[InputProfile]:
	var owned: Array[InputProfile] = [engine.core]
	if not engine.character.character.is_empty():
		owned.append(engine.character)
	return owned

func clear_bindings(made: CharConfigCopy.Outcome, stood: Dictionary[String, Dictionary], then: Callable) -> void:
	if _released:
		return
	var names: PackedStringArray = []
	for path: String in made.files:
		names.append(path.get_file())
	var words: String = "Keys and clicks back to their defaults; %s." % (
		"there was no file to keep" if names.is_empty() else "kept as it was before: %s" % ", ".join(names))
	if not made.why.is_empty():
		words = made.refused("Nothing was reset")
	else:
		for layer: InputProfile in owned_layers():
			var path: String = engine.tree.own_path(layer)
			if not stood.has(path):
				continue
			for key: String in stood[path]:
				var command: String = stood[path][key]
				if layer.bindings.has(key) and layer.bindings[key] == command:
					layer.bindings.erase(key)
			engine.tree.save(layer)
		engine.restack()
		main_menu.lay_keys(main_menu.key_profile())
	engine.said.emit(words, not made.why.is_empty())
	if then.is_valid():
		then.call(words)
