class_name GeometryOps
extends RefCounted


class OpResult:
	var ok: bool = false
	var code: StringName = &""
	var message: String = ""
	var blocking: Array[String] = []
	var diff: Dictionary = {"rooms": {}, "spaces": {}}
	var relayout: bool = false
	var selection: EditSelection

const CODES: Array[StringName] = [&"no_map", &"no_such_room", &"no_such_space", &"nothing_selected", &"cell_taken",
	&"footprint_taken", &"footprint_reach", &"not_in_frame", &"invalid_value", &"discovery_mode",
	&"unknown_verb", &"bad_args"]

const HEIGHTS_FILE: String = "res://data/overlays/heights_hand.json"

const VERBS: Array[String] = ["mincx", "mincy", "mincz", "mdecx", "mdecy", "mdecz", "msetx", "msety", "msetz", "mset", "msize",
	"mraise", "mscale", "mframe", "mreset", "mkeep", "mwhere", "mstale", "mselect", "madd", "mdrop", "mclear", "mcarry", "sselect", "shere", "sclear", "sadd",
	"sremove", "snew", "ssquash", "sinto", "sdraw", "smodel", "sscale", "sname", "sincx", "sincy", "sdecx", "sdecy", "ssetx",
	"ssety", "sset", "ssize", "sface", "salias", "sreject", "srestore", "sreset", "msquash", "mpack", "mrelax", "smerge", "ssplit", "sfront", "sportal", "mlift", "mput", "mclashes", "msqueeze", "mstorey", "mheight"]
const GONE: Dictionary = {"sdoor": "sdoor went with the anchor (FEAT.83): a space's ways in are its Portals, all of them, and FEAT.84 adds sfront WAY to choose the main one; sremove or sadd the rooms to change its ways in"}
const ALIASES: Dictionary = {"select": "mselect", "space": "sselect"}
const READS_LAYOUT: Array[String] = ["snew", "ssquash", "sinto", "sadd", "sremove", "sreject", "mstale", "mframe", "smerge", "ssplit",
	"sfront", "sportal", "mput"]
const SETTLES: Array[String] = ["mstale", "sdraw", "smodel", "sreject", "srestore", "sreset", "sadd", "sremove",
	"snew", "ssquash", "sinto", "mframe", "smerge", "ssplit", "sfront", "sportal", "mput"]
const FRONT_DEPTH: float = 8.0
const NO_SPACE: String = "no space selected, and the room looked at is in none and opens into none"
const NO_ROOMS: String = "select the rooms first (Rooms in the editor, or mselect)."

const HELP: Dictionary = {
	"mincx": ["Rooms", "mincx|mincy|mincz [N]", "step the rooms N cells east, north or up, N a float (mincx 0.25), one where no N is given; a storey is whole"],
	"mincy": ["Rooms", "mincx|mincy|mincz [N]", "step the rooms N cells east, north or up, N a float (mincx 0.25), one where no N is given; a storey is whole"],
	"mincz": ["Rooms", "mincx|mincy|mincz [N]", "step the rooms N cells east, north or up, N a float (mincx 0.25), one where no N is given; a storey is whole"],
	"mdecx": ["Rooms", "mdecx|mdecy|mdecz [N]", "step the rooms N cells west, south or down, N a float (mdecy 0.5), one where no N is given; a storey is whole"],
	"mdecy": ["Rooms", "mdecx|mdecy|mdecz [N]", "step the rooms N cells west, south or down, N a float (mdecy 0.5), one where no N is given; a storey is whole"],
	"mdecz": ["Rooms", "mdecx|mdecy|mdecz [N]", "step the rooms N cells west, south or down, N a float (mdecy 0.5), one where no N is given; a storey is whole"],
	"msetx": ["Rooms", "msetx|msety|msetz V", "set one coordinate of the first room; the rest keep their places beside it"],
	"msety": ["Rooms", "msetx|msety|msetz V", "set one coordinate of the first room; the rest keep their places beside it"],
	"msetz": ["Rooms", "msetx|msety|msetz V", "set one coordinate of the first room; the rest keep their places beside it"],
	"mset": ["Rooms", "mset X Y [Z]", "put the first room at X, Y and the storey Z; the rest keep their places beside it"],
	"msize": ["Rooms", "msize W H|off", "draw the rooms W cells wide and H deep, floats from 0.25 to 6, the south-west corner kept; off for one cell"],
	"mraise": ["Rooms", "mraise U|off|auto", "stand the rooms U room units off their level (a storey is 4.6), keep them on it, or leave it to the rule"],
	"mscale": ["Rooms", "mscale S|auto", "the scale the rooms' contents are drawn at -- walls' height, props, doors -- over 0 and up to 1; auto for the smaller of width, depth and 1 (a space's scale is sscale)"],
	"mframe": ["Rooms", "mframe SPACE|world", "put the rooms into that space (its id, name or nickname), as sadd, or take them out into the world, as sremove"],
	"msquash": ["Spaces", "msquash A B [C side]", "squash B into A's rectangle: the two side by side at half its size, joined as their way across says; with C and a side, B and C share that half of it and A keeps the other"],
	"mpack": ["Spaces", "mpack A B [C ...]", "lay the rooms in a row in A's rectangle, from its west edge, each 1/n of its width"],
	"mrelax": ["Rooms", "mrelax X0 Y0 X1 Y1 [options]",
		"lay the selected rooms (at most 300, of one frame) out again inside the box of cells X0 to X1 and Y0 to Y1, both inclusive -- the rectangle from X0-0.5 to X1+0.5 and Y0-0.5 to Y1+0.5 -- every way across between them touching where it can, near where they stand and near one size; options: scale S (0.25 to 1, or auto for the median of their picture fitted into the box), order W (how hard their order on the map is kept, 1), iterations N (200), pin ID ... (rooms that stay); one step, written with origin relax"],
	"mlift": ["Frames", "mlift", "take the rooms up with their arrangement -- places, sizes, the rooms over and under them where mcarry says -- for mput to put down; writes nothing"],
	"mput": ["Frames", "mput [X Y [Z]] [in SPACE|world] | mput front [SPACE]",
		"put the rooms lifted down in the frame looked at, or the one named, the first at X, Y and storey Z (where lifted, with none), the rest beside it as they stood, joining that frame; front: in front of the space's front Portal"],
	"mclashes": ["Clashes", "mclashes", "list the rooms a rough move left standing in the same place, numbered"],
	"msqueeze": ["Clashes", "msqueeze [N]", "mpack the rooms of clash N, or of the one a room selected or looked at is in, in the rectangle of the room that stood there"],
	"mreset": ["Rooms", "mreset", "put the rooms back where the map and the rules put them"],
	"mkeep": ["Rooms", "mkeep", "keep the rooms where MMapper has them, out of the rules' way"],
	"mwhere": ["Rooms", "mwhere", "say where the rooms stand and why, and every hand position the layout does not apply"],
	"mstorey": ["Heights", "mstorey N", "the room is on storey N of the world (MMapper's is wrong): drawn there now, a storey statement for the bake; needs bake"],
	"mheight": ["Heights", "mheight [above B [by U] | level B | at U | off]", "the room is higher than room B (by at least U), level with B, or its floor at U units; off takes them out; alone lists the room's; needs bake"],
	"mstale": ["Rooms", "mstale [move|keep|drop [ID...]]", "list the lost hand places (positions the map moved since, or whose space is gone); answer them: move them with the map, keep them, or drop them"],
	"snew": ["Spaces", "snew|ssquash|sinto|ssplit [NAME]", "make a local space of the rooms; squash them into the first one's cell; or into its front"],
	"ssquash": ["Spaces", "snew|ssquash|sinto|ssplit [NAME]", "make a local space of the rooms; squash them into the first one's cell; or into its front"],
	"sinto": ["Spaces", "snew|ssquash|sinto|ssplit [NAME]", "make a local space of the rooms; squash them into the first one's cell; or into its front"],
	"sadd": ["Spaces", "sadd", "put the rooms into the space"],
	"smerge": ["Spaces", "smerge [A] B", "B's rooms join A (the space selected where only B is named) as they stand in B, and B goes with its Portals"],
	"ssplit": ["Spaces", "snew|ssquash|sinto|ssplit [NAME]", "the rooms leave their space as a new space of the same kind, standing as they stood, its Portals where its ways lead in"],
	"sfront": ["Footprints", "sfront [ROOM] DIR", "enter the space first by that way in, from the room named or the one looked at: its front Portal"],
	"sportal": ["Footprints", "sportal [[ROOM] DIR [look|icon|model|size|sink V|auto] [reset]]", "list the space's Portals, select one, or restyle it: look model or none, its icon, model, width and sink in metres"],
	"sremove": ["Spaces", "sremove", "take the rooms out of their spaces"],
	"sdraw": ["Spaces", "sdraw MODE", "draw the space as MODE: miniature, instance, hidden, group, legendhome or auto (legendhome: the town's roofed house by its way in where the cell across is free, else nothing but a door there); group writes a miniature's rooms as rooms of the frame round it, where they are drawn, and keeps the space only to select them together"],
	"smodel": ["Spaces", "smodel MODEL|auto", "the model an instance is drawn as"],
	"sscale": ["Spaces", "sscale S|auto", "the scale a miniature is drawn at, over 0 and up to 1"],
	"sname": ["Spaces", "sname NAME", "name the space; its id stays"],
	"salias": ["Spaces", "salias add|remove NAME", "a nickname players use for the space (vellum), which every space search finds it by"],
	"sreject": ["Spaces", "sreject", "turn a rule's space down, or dissolve a hand's"],
	"srestore": ["Spaces", "srestore", "take a space turned down back"],
	"sreset": ["Spaces", "sreset", "drop the file's changes to the space"],
	"sincx": ["Footprints", "sincx|sincy|sdecx|sdecy [N]", "step the space's front Portal (its footprint), or the other way's Portal selected (its model), N cells, one where no N is given"],
	"sincy": ["Footprints", "sincx|sincy|sdecx|sdecy [N]", "step the space's front Portal (its footprint), or the other way's Portal selected (its model), N cells, one where no N is given"],
	"sdecx": ["Footprints", "sincx|sincy|sdecx|sdecy [N]", "step the space's front Portal (its footprint), or the other way's Portal selected (its model), N cells, one where no N is given"],
	"sdecy": ["Footprints", "sincx|sincy|sdecx|sdecy [N]", "step the space's front Portal (its footprint), or the other way's Portal selected (its model), N cells, one where no N is given"],
	"ssetx": ["Footprints", "ssetx|ssety V", "put the selected Portal's middle (the front one's, else) on that cell of its frame, one axis"],
	"ssety": ["Footprints", "ssetx|ssety V", "put the selected Portal's middle (the front one's, else) on that cell of its frame, one axis"],
	"sset": ["Footprints", "sset X Y", "put the selected Portal's middle (the front one's, else) on that cell of its frame"],
	"ssize": ["Footprints", "ssize W H", "the front Portal's size in cells"],
	"sface": ["Footprints", "sface DEG", "the way the selected Portal (the front one, else) faces, a compass bearing"],
	"mselect": ["EditSelection", "mselect [ID...]", "select rooms by id, or the room looked at"],
	"madd": ["EditSelection", "madd [ID...]", "add rooms by id, or the room looked at, to the selection"],
	"mdrop": ["EditSelection", "mdrop [ID...]", "take rooms by id, or the room looked at, out of the selection"],
	"mclear": ["EditSelection", "mclear", "select no rooms: the room commands act on the room looked at"],
	"mcarry": ["EditSelection", "mcarry on|off", "whether the rooms over and under a moved room go with it"],
	"sselect": ["EditSelection", "sselect [ID|NAME]", "select a space by id, name or nickname, one turned down too"],
	"shere": ["EditSelection", "shere", "select the space the room looked at is in, or else the one entered from it"],
	"sclear": ["EditSelection", "sclear", "select no space: the space commands act on the one here"],
}
const HELP_KINDS: Array[Array] = [["Rooms", ""], ["Spaces", "msquash, mpack preferred"], ["Footprints", ""],
	["EditSelection", "With nothing selected, room commands act on the room looked at, space commands on its space or the one it opens into."],
	["Frames", "mlift takes the rooms up with their arrangement, mput puts them down in another frame (FEAT.80)"],
	["Clashes", "The editor's moves may stand a room on another (FEAT.78); each clash is resolved before the pack closes"],
	["Heights", "The world's heights are the bake's: these write data/overlays/heights_hand.json, drawn after the next bake (FEAT.81). -- WORDS gives the reason"]]

var catalogue: MapCatalogue
var overlay: MapOverlay
var layout: MapLayout
var land: Callable
var carry: bool = true
var rough: bool = false
var lifted: Dictionary = {}
var lost_after: Dictionary[String, String] = {}
var heights_path: String = HEIGHTS_FILE
var heights: Dictionary = {}
var heights_stamp: int = -1
var settling: bool = false
var warning: String = ""
var _pending_rooms: Dictionary[String, bool] = {}
var _pending_spaces: Dictionary[StringName, bool] = {}
var _edits: int = 0
var _off: Dictionary = {}
var _off_key: Array = []

func _init(catalogue_: MapCatalogue = null, overlay_: MapOverlay = null, layout_: MapLayout = null, land_: Callable = Callable()) -> void:
	bind(catalogue_, overlay_, layout_, land_)

func bind(catalogue_: MapCatalogue, overlay_: MapOverlay, layout_: MapLayout = null, land_: Callable = Callable()) -> void:
	catalogue = catalogue_
	overlay = overlay_
	layout = layout_ if layout_ != null or catalogue_ == null else catalogue_.layout
	land = land_ if land_.is_valid() or layout == null else LandRead.land_sampler(layout)


static func underscored(typed: String) -> bool:
	return typed.length() > 2 and typed[1] == "_" and (typed[0] == "m" or typed[0] == "s")

static func verb_of(text: String) -> String:
	var words: PackedStringArray = text.strip_edges().split(" ", false)
	if words.is_empty():
		return ""
	var typed: String = words[0].to_lower()
	return typed.left(1) + typed.substr(2) if underscored(typed) else typed

static func number_at(words: PackedStringArray, index: int) -> bool:
	return index < words.size() and words[index].is_valid_float()

static func canonical(line: String) -> String:
	var text: String = line.strip_edges()
	var words: PackedStringArray = text.split(" ", false)
	if words.is_empty() or not ALIASES.has(words[0].to_lower()):
		return text
	words[0] = str(ALIASES[words[0].to_lower()])
	return " ".join(words)

static func script_lines(text: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var number: int = 0
	for raw: String in text.split("\n"):
		number += 1
		var line: String = raw.strip_edges()
		if line.begins_with("#"):
			continue
		for cut: String in [" #", "\t#"]:
			if line.contains(cut):
				line = line.left(line.find(cut)).strip_edges()
		if line.is_empty():
			continue
		lines.append({"line": number, "text": canonical(line)})
	return lines


func verbs() -> Array[String]:
	var found: Array[String] = []
	for kind: Array in HELP_KINDS:
		for verb: String in HELP:
			if HELP[verb][0] == kind[0]:
				found.append(verb)
	return found

func describe(verb: String) -> String:
	var entry: Variant = HELP.get(verb.to_lower())
	return "%s: %s" % [entry[1], entry[2]] if entry is Array else ""


func run(line: String, sel: EditSelection, allow_bare_ids: bool = false) -> OpResult:
	warning = ""
	var chosen: EditSelection = sel.copy() if sel != null else EditSelection.new()
	var words: PackedStringArray = canonical(line).split(" ", false)
	if words.is_empty():
		return refused(&"bad_args", "an empty line is no command.", [], chosen)
	var verb: String = verb_of(" ".join(words))
	if GONE.has(verb):
		return refused(&"unknown_verb", "%s." % GONE[verb], [], chosen)
	if not verb in VERBS:
		return refused(&"unknown_verb", "%s is not a command of the map scripts (GeometryOps.HELP lists them)." % words[0].to_lower(), [], chosen)
	if catalogue == null or overlay == null or layout == null:
		return refused(&"no_map", "no map is loaded to change.", [], chosen)
	if DiscoveryPolicy.of(catalogue).enabled:
		return refused(&"discovery_mode", "turn off Discovery mode in the Map menu to edit the map.", [], chosen)
	var rest: PackedStringArray = words.slice(1)
	var target: StringName = target_space(chosen)
	match verb:
		"mincx", "mincy", "mincz", "mdecx", "mdecy", "mdecz":
			if not rest.is_empty() and not number_at(rest, 0):
				return refused(&"bad_args", "%s takes a number of cells, as %s 5, or none for one." % [verb, verb], [], chosen)
			var cells: float = float(rest[0]) if not rest.is_empty() else 1.0
			var axis: int = "xyz".find(verb.right(1))
			var step: float = (float(roundi(cells)) if axis == 2 else snappedf(cells, 0.001)) * (-1.0 if verb.begins_with("mdec") else 1.0)
			var delta := Vector3.ZERO
			delta[axis] = step
			var group: Array[String] = targets(chosen)
			return OpsRooms.move_centres(self, group, delta, "Move %s %s by %s" % [label_of(group), verb.right(1), str(OverlayIO.whole_or_float(step))], chosen)
		"msetx", "msety", "msetz":
			if not number_at(rest, 0):
				return refused(&"bad_args", "%s takes a coordinate, as %s 240." % [verb, verb], [], chosen)
			var axis: int = "xyz".find(verb.right(1))
			return OpsRooms.set_axis(self, targets(chosen), axis, float(roundi(float(rest[0]))) if axis == 2 else float(rest[0]), chosen)
		"msize":
			var reset: bool = rest.size() == 1 and rest[0].to_lower() in ["off", "auto", "reset"]
			if not reset and (not number_at(rest, 0) or not number_at(rest, 1)):
				return refused(&"bad_args", "msize takes the width and depth in cells, as msize 2 1 or msize 0.75 0.5, or off for one cell.", [], chosen)
			return OpsRooms.size_rooms(self, targets(chosen), Vector2.ONE if reset else Vector2(snappedf(float(rest[0]), 0.001), snappedf(float(rest[1]), 0.001)), chosen)
		"mraise":
			var raise: String = rest[0].to_lower() if not rest.is_empty() else ""
			var group: Array[String] = targets(chosen)
			if raise == "off":
				return OpsRooms.raise_rooms(self, group, null, "Keep %s on its level" % label_of(group), chosen)
			if raise == "auto":
				return OpsRooms.raise_rooms(self, group, "auto", "Let the raised rooms' rule lift %s" % label_of(group), chosen)
			if not raise.is_valid_float() or absf(float(raise)) > 9.2:
				return refused(&"invalid_value" if raise.is_valid_float() else &"bad_args",
					"mraise takes room units off the level, up to 9.2 either way (a storey is 4.6), or off, or auto.", [], chosen)
			return OpsRooms.raise_rooms(self, group, snappedf(float(raise), 0.01), "Raise %s by %s" % [label_of(group), raise], chosen)
		"mset":
			if not number_at(rest, 0) or not number_at(rest, 1):
				return refused(&"bad_args", "mset takes X Y and a storey if wanted, as mset 240 -112 0.", [], chosen)
			var group: Array[String] = targets(chosen)
			if group.is_empty():
				return refused(&"nothing_selected", NO_ROOMS, [], chosen)
			var first: Vector3 = centre_now(group[0])
			var at := Vector3(float(rest[0]), float(rest[1]), float(roundi(float(rest[2]))) if number_at(rest, 2) else first.z)
			var shown: Array = cell_array(at)
			return OpsRooms.move_centres(self, group, at - first, "Put %s at %s, %s, %s" % [label_of(group), shown[0], shown[1], shown[2]], chosen)
		"mscale":
			var said: String = rest[0].to_lower() if not rest.is_empty() else ""
			var group: Array[String] = targets(chosen)
			if said in ["auto", "off"]:
				return OpsRooms.scale_rooms(self, group, null, chosen)
			if not said.is_valid_float() or float(said) <= 0.0 or float(said) > 1.0:
				return refused(&"invalid_value" if said.is_valid_float() else &"bad_args",
					"mscale takes the scale of the rooms' contents, over 0 and up to 1, as mscale 0.5, or auto; a space's scale is sscale.", [], chosen)
			return OpsRooms.scale_rooms(self, group, snappedf(float(said), 0.001), chosen)
		"mframe":
			var into: String = " ".join(rest)
			if into.is_empty():
				return refused(&"bad_args", "mframe takes a space's id, name or nickname, or world.", [], chosen)
			if into.to_lower() == "world":
				return OpsMembership.take_rooms_out(self, targets(chosen), chosen)
			var frame: StringName = space_named(into)
			if layout.space(frame).is_empty() and not known_space(frame):
				return refused(&"no_such_space", "no space %s is laid out or named in the overlay." % into, [into], chosen)
			return OpsMembership.add_rooms_to_space(self, targets(chosen), frame, chosen)
		"mlift":
			if not rest.is_empty():
				return refused(&"bad_args", "mlift takes the rooms selected, or the room looked at; mselect names them.", [], chosen)
			return OpsLift.lift(self, targets(chosen), chosen)
		"mput":
			if not rest.is_empty() and rest[0].to_lower() == "front":
				return OpsLift.put_front(self, space_named(" ".join(rest.slice(1))) if rest.size() > 1 else target, chosen)
			var at: Variant = null
			var index: int = 0
			if number_at(rest, 0):
				if not number_at(rest, 1):
					return refused(&"bad_args", "mput takes X Y and a storey if wanted, then in SPACE or in world if wanted, as mput 240 -112 0 in world; or front.", [], chosen)
				var lifted_z: float = (lifted["centres"][lifted["rooms"][0]] as Vector3).z if not lifted.is_empty() else 0.0
				at = Vector3(float(rest[0]), float(rest[1]), float(roundi(float(rest[2]))) if number_at(rest, 2) else lifted_z)
				index = 3 if number_at(rest, 2) else 2
			var into: StringName = layout.space_of(chosen.looked_at) if not chosen.looked_at.is_empty() else StringName(lifted.get("frame", MapLayout.WORLD))
			if index < rest.size():
				if rest[index].to_lower() != "in" or index + 1 >= rest.size():
					return refused(&"bad_args", "mput takes X Y and a storey if wanted, then in SPACE or in world if wanted, as mput 240 -112 0 in world; or front.", [], chosen)
				var named: String = " ".join(rest.slice(index + 1))
				into = MapLayout.WORLD if named.to_lower() == "world" else space_named(named)
				if into != MapLayout.WORLD and layout.space(into).is_empty() and not known_space(into):
					return refused(&"no_such_space", "no space %s is laid out or named in the overlay." % named, [named], chosen)
			return OpsLift.put(self, into, at, chosen)
		"mclashes":
			if not rest.is_empty():
				return refused(&"bad_args", "mclashes takes nothing: it lists every clash.", [], chosen)
			return said(OpsClashes.report(self), chosen)
		"msqueeze":
			if rest.size() > 1 or (rest.size() == 1 and (not rest[0].is_valid_int() or int(rest[0]) < 1)):
				return refused(&"bad_args", "msqueeze takes the number mclashes gives a clash, as msqueeze 2, or none for the one here.", [], chosen)
			return OpsClashes.squeeze(self, int(rest[0]) if rest.size() == 1 else 0, chosen)
		"mstorey", "mheight":
			var cut: int = rest.find("--")
			var reason: String = " ".join(rest.slice(cut + 1)) if cut >= 0 else ""
			var args: PackedStringArray = rest.slice(0, cut) if cut >= 0 else rest
			var typed: String = " ".join(PackedStringArray([verb]) + args)
			if reason.is_empty():
				reason = "set in the editor: %s" % typed
			var group: Array[String] = targets(chosen)
			if verb == "mstorey":
				if args.size() != 1 or not args[0].is_valid_int() or absi(int(args[0])) > 20:
					return refused(&"bad_args", "mstorey takes a whole storey, as mstorey 1 or mstorey -2.", [], chosen)
				return OpsHeights.storey(self, group, int(args[0]), reason, typed, chosen)
			var kind: String = args[0].to_lower() if not args.is_empty() else ""
			if kind.is_empty():
				return said(OpsHeights.report(self, group), chosen)
			if kind == "off" and args.size() == 1:
				return OpsHeights.clear(self, group, chosen)
			if kind == "at" and args.size() == 2 and args[1].is_valid_float():
				return OpsHeights.state(self, group, "at", "", snappedf(float(args[1]), 0.1), reason, typed, chosen)
			var by_ok: bool = args.size() == 2 or (args.size() == 4 and args[2].to_lower() == "by" and args[3].is_valid_float() and float(args[3]) > 0.0)
			if not kind in ["above", "level"] or not by_ok or (kind == "level" and args.size() != 2):
				return refused(&"bad_args", "mheight takes above B [by U], level B, at U or off, a reason after --, as mheight above 8253 by 5 -- the ledge looks down on the camp.", [], chosen)
			var named: Dictionary = rooms_named(args.slice(1, 2), allow_bare_ids)
			if not (named["bare"] as Array).is_empty():
				return refused(&"bad_args", bare_text(named["bare"]), named["bare"], chosen)
			if (named["rooms"] as Array).is_empty():
				return refused(&"no_such_room", "no room %s in this map." % args[1], [args[1]], chosen)
			return OpsHeights.state(self, group, kind, str(named["rooms"][0]), snappedf(float(args[3]), 0.1) if args.size() == 4 else null, reason, typed, chosen)
		"mreset":
			return OpsRooms.reset_rooms(self, targets(chosen), false, chosen)
		"mkeep":
			return OpsRooms.reset_rooms(self, targets(chosen), true, chosen)
		"mwhere":
			return said(OpsWhere.where_report(self, targets(chosen)), chosen)
		"mstale":
			if rest.is_empty():
				return said(OpsWhere.lost_report(self), chosen)
			var answer: String = rest[0].to_lower()
			if not answer in ["move", "keep", "drop"]:
				return refused(&"bad_args", "mstale lists the lost hand places; mstale move, keep or drop answers them, all or the room ids named, as mstale move or mstale drop 2474.", [], chosen)
			var named: Dictionary = rooms_named(rest.slice(1), allow_bare_ids)
			if not (named["bare"] as Array).is_empty():
				return refused(&"bad_args", bare_text(named["bare"]), named["bare"], chosen)
			if not (named["missing"] as Array).is_empty():
				return refused(&"no_such_room", "no room %s in this map." % ", ".join(PackedStringArray(named["missing"])), named["missing"], chosen)
			return OpsWhere.answer_off(self, answer, named["rooms"], chosen)
		"mselect":
			var named: Dictionary = rooms_named(rest, allow_bare_ids)
			if not (named["bare"] as Array).is_empty():
				return refused(&"bad_args", bare_text(named["bare"]), named["bare"], chosen)
			if not (named["missing"] as Array).is_empty():
				return refused(&"no_such_room", "no room %s in this map; the selection stays as it was." % ", ".join(PackedStringArray(named["missing"])),
					named["missing"], chosen)
			var picked: Array[String] = named["rooms"]
			if rest.is_empty():
				if chosen.looked_at.is_empty():
					return refused(&"nothing_selected", "no room is looked at to select; name the rooms, as mselect mume:2474.", [], chosen)
				picked = [chosen.looked_at]
			chosen.rooms = picked
			return done("selected %s." % label_of(chosen.rooms), chosen)
		"madd", "mdrop":
			var named: Dictionary = rooms_named(rest, allow_bare_ids)
			if not (named["bare"] as Array).is_empty():
				return refused(&"bad_args", bare_text(named["bare"]), named["bare"], chosen)
			if not (named["missing"] as Array).is_empty():
				return refused(&"no_such_room", "no room %s in this map; the selection stays as it was." % ", ".join(PackedStringArray(named["missing"])),
					named["missing"], chosen)
			var these: Array[String] = named["rooms"]
			if rest.is_empty():
				if chosen.looked_at.is_empty():
					return refused(&"nothing_selected", "no room is looked at; name the rooms, as %s mume:2474." % verb, [], chosen)
				these = [chosen.looked_at]
			var kept: Array[String] = chosen.rooms.duplicate()
			for room: String in these:
				if verb == "madd" and not room in kept:
					kept.append(room)
				elif verb == "mdrop":
					kept.erase(room)
			chosen.rooms = kept
			if kept.is_empty():
				return done("nothing selected: the room commands act on the room looked at.", chosen)
			return done("selected %s." % label_of(chosen.rooms), chosen)
		"mclear":
			chosen.rooms = []
			return done("nothing selected: the room commands act on the room looked at.", chosen)
		"mcarry":
			var said_word: String = rest[0].to_lower() if not rest.is_empty() else "on"
			if not said_word in ["on", "off", "yes", "no", "true", "false", "1", "0"]:
				return refused(&"bad_args", "mcarry takes on or off.", [], chosen)
			carry = said_word in ["on", "yes", "true", "1"]
			return done("the rooms over and under a moved room %s." % ("go with it" if carry else "stay"), chosen)
		"sselect", "shere":
			var id: StringName = space_here(chosen.looked_at) if rest.is_empty() or verb == "shere" else space_named(" ".join(rest))
			if id.is_empty():
				return refused(&"nothing_selected", NO_SPACE + ".", [], chosen)
			if layout.space(id).is_empty() and not known_space(id):
				return refused(&"no_such_space", "no space %s is laid out or named in the overlay; the selection stays as it was." % id, [id], chosen)
			if chosen.space != id:
				chosen.portal = ""
			chosen.space = id
			return done("selected " + OpsSpaceFields.space_text(self, id), chosen)
		"sclear":
			chosen.space = &""
			chosen.portal = ""
			var here: StringName = target_space(chosen)
			return done("no space selected: the space commands act on the one here, %s." % space_name(here) if not here.is_empty()
				else "no space selected, and the room looked at is in none and opens into none.", chosen)
		"msquash", "mpack":
			var named_words: PackedStringArray = rest
			var side_word: String = ""
			if verb == "msquash" and not rest.is_empty() and rest[rest.size() - 1].to_lower() in MapLayout.HORIZONTAL:
				side_word = rest[rest.size() - 1].to_lower()
				named_words = rest.slice(0, rest.size() - 1)
			var group: Array[String] = targets(chosen)
			if not named_words.is_empty():
				var named: Dictionary = rooms_named(named_words, allow_bare_ids)
				if not (named["bare"] as Array).is_empty():
					return refused(&"bad_args", bare_text(named["bare"]), named["bare"], chosen)
				if not (named["missing"] as Array).is_empty():
					return refused(&"no_such_room", "no room %s in this map." % ", ".join(PackedStringArray(named["missing"])), named["missing"], chosen)
				group = named["rooms"]
			return OpsMacros.squash_macro(self, group, side_word, chosen) if verb == "msquash" else OpsMacros.pack_macro(self, group, chosen)
		"mrelax":
			if not (number_at(rest, 0) and number_at(rest, 1) and number_at(rest, 2) and number_at(rest, 3)):
				return refused(&"bad_args", "mrelax takes the box X0 Y0 X1 Y1, cells of the rooms' frame, both inclusive, then scale S, order W, iterations N and pin ID ... as wanted.", [], chosen)
			var corner := Vector2(minf(float(rest[0]), float(rest[2])), minf(float(rest[1]), float(rest[3])))
			var far := Vector2(maxf(float(rest[0]), float(rest[2])), maxf(float(rest[1]), float(rest[3])))
			var box := Rect2(corner - Vector2.ONE * 0.5, far - corner + Vector2.ONE)
			var options: Dictionary = OpsRelax.relax_options(self, rest.slice(4), allow_bare_ids)
			if options.has("refused"):
				return refused(options["code"], options["refused"], options.get("ids", []), chosen)
			return OpsRelax.relax_rooms(self, targets(chosen), box, options["pins"], float(options["scale"]), float(options["order"]), int(options["iterations"]), chosen)
		"sadd":
			return OpsMembership.add_rooms_to_space(self, targets(chosen), target, chosen)
		"sremove":
			return OpsMembership.take_rooms_out(self, targets(chosen), chosen)
		"snew":
			return OpsMembership.make_space(self, targets(chosen), " ".join(rest), chosen)
		"ssquash":
			return OpsMembership.squash_rooms(self, targets(chosen), " ".join(rest), chosen)
		"sinto":
			return OpsMembership.squash_into(self, targets(chosen), " ".join(rest), chosen)
		"sdraw":
			var said_word: String = rest[0].to_lower() if not rest.is_empty() else ""
			if said_word == "group":
				return OpsGroups.group_space(self, target, chosen)
			var display: String = {"miniature": "miniature", "instance": "portal", "portal": "portal", "hidden": "hidden", "legendhome": "legendhome", "auto": ""}.get(said_word, "?")
			if display == "?":
				return refused(&"bad_args", "sdraw takes miniature, instance, hidden, group, legendhome or auto.", [], chosen)
			return OpsSpaceFields.set_space_field(self, "display", display, "Draw %s as %s" % [space_name(target), said_word], chosen)
		"smodel":
			var model: String = rest[0].to_lower() if not rest.is_empty() else ""
			if model == "auto":
				return OpsSpaceFields.set_space_field(self, "icon", "", "Let the rooms say what %s is drawn as" % space_name(target), chosen)
			if not model in MapLayout.ICONS:
				return refused(&"bad_args", "smodel takes one of %s, or auto." % ", ".join(MapLayout.ICONS), [], chosen)
			return OpsSpaceFields.set_space_field(self, "icon", model, "Draw %s as a %s" % [space_name(target), model.replace("_", " ")], chosen)
		"sscale":
			if layout.is_group(target):
				if not number_at(rest, 0) or float(rest[0]) <= 0.0 or float(rest[0]) > GROUP_SCALE_MOST:
					return refused(&"invalid_value" if number_at(rest, 0) else &"bad_args",
						"sscale on a group takes how much larger or smaller its rooms are drawn about its middle, over 0 and up to %s, as sscale 0.5." % GROUP_SCALE_MOST, [], chosen)
				return OpsGroups.scale_group(self, target, snappedf(float(rest[0]), 0.001), chosen)
			if not rest.is_empty() and rest[0].to_lower() == "auto":
				return OpsSpaceFields.set_space_field(self, "scale", null, "Let the footprint say what %s is drawn at" % space_name(target), chosen)
			if not number_at(rest, 0) or float(rest[0]) <= 0.0 or float(rest[0]) > 1.0:
				return refused(&"invalid_value" if number_at(rest, 0) else &"bad_args", "sscale takes a scale over 0 and up to 1, or auto.", [], chosen)
			return OpsSpaceFields.set_space_field(self, "scale", snappedf(float(rest[0]), 0.01), "Draw %s at %s" % [space_name(target), rest[0]], chosen)
		"sname":
			if rest.is_empty():
				return refused(&"bad_args", "sname takes the name.", [], chosen)
			return OpsSpaceFields.set_space_field(self, "name", " ".join(rest), "Name the space %s" % " ".join(rest), chosen)
		"sincx", "sincy", "sdecx", "sdecy", "ssetx", "ssety":
			var stepping: bool = not verb.begins_with("sset")
			if layout.is_group(target) and (number_at(rest, 0) or (stepping and rest.is_empty())):
				var by: float = float(rest[0]) if not rest.is_empty() else 1.0
				var axis: int = 0 if verb.right(1) == "x" else 1
				var shift := Vector3.ZERO
				if stepping:
					shift[axis] = by * (-1.0 if verb.begins_with("sdec") else 1.0)
				else:
					shift[axis] = by - group_rect(SpaceRead.members_of(layout, target)).get_center()[axis]
				return OpsRooms.move_centres(self, SpaceRead.members_of(layout, target), shift, "Move %s by %s cells %s" % [space_name(target), str(OverlayIO.whole_or_float(snappedf(shift[axis], 0.001))),
					"east" if axis == 0 else "north"], chosen)
			if not number_at(rest, 0) and not (stepping and rest.is_empty()):
				return refused(&"bad_args", "%s takes a number of cells, as %s 1 or %s 0.5%s." % [verb, verb, verb, ", or none for one" if stepping else ""], [], chosen)
			var cells: float = float(rest[0]) if not rest.is_empty() else 1.0
			if verb.begins_with("sdec"):
				return OpsPortals.move_footprint(self, "sinc" + verb.right(1), -cells, 0.0, chosen)
			return OpsPortals.move_footprint(self, verb, cells, 0.0, chosen)
		"sset":
			if not number_at(rest, 0) or not number_at(rest, 1):
				return refused(&"bad_args", "sset takes the X and Y of the cell its middle stands on, as sset 162 -76.", [], chosen)
			if layout.is_group(target):
				var middle: Vector2 = group_rect(SpaceRead.members_of(layout, target)).get_center()
				return OpsRooms.move_centres(self, SpaceRead.members_of(layout, target), Vector3(float(rest[0]) - middle.x, float(rest[1]) - middle.y, 0.0),
					"Put the middle of %s at %s, %s" % [space_name(target), rest[0], rest[1]], chosen)
			return OpsPortals.move_footprint(self, "sset", float(rest[0]), float(rest[1]), chosen)
		"ssize", "sface":
			if layout.is_group(target):
				return refused(&"invalid_value", "%s is a group, which has no footprint: sscale scales its rooms about its middle, sincx and sset move them." % space_name(target), [target], chosen)
			if verb == "sface":
				if not number_at(rest, 0):
					return refused(&"bad_args", "sface takes a compass bearing, as sface 180.", [], chosen)
				return OpsPortals.set_footprint_key(self, "facing", fposmod(float(rest[0]), 360.0), "Turn %s to %s" % [space_name(target), rest[0]], chosen)
			if not number_at(rest, 0) or not number_at(rest, 1):
				return refused(&"bad_args", "ssize takes the width and depth in cells, as ssize 2 2.", [], chosen)
			return OpsPortals.size_footprint(self, Vector2(float(rest[0]), float(rest[1])) * Grid.SIZE, chosen)
		"smerge":
			if rest.is_empty() or rest.size() > 2:
				return refused(&"bad_args", "smerge takes the space that stays and the one joining it, as smerge A B, or the one joining the space selected, as smerge B (ids, names or nicknames; one word each).", [], chosen)
			var keeps: StringName = target if rest.size() == 1 else space_named(rest[0])
			return OpsMembership.merge_spaces(self, keeps, space_named(rest[rest.size() - 1]), chosen)
		"ssplit":
			return OpsMembership.split_space(self, targets(chosen), " ".join(rest), chosen)
		"sfront", "sportal":
			if verb == "sportal" and rest.is_empty():
				return OpsPortals.list_portals(self, chosen)
			var way: Dictionary = way_named(rest, chosen, allow_bare_ids)
			if way.has("refused"):
				return refused(way["code"], way["refused"], way.get("ids", []), chosen)
			var after: PackedStringArray = way["rest"]
			if verb == "sfront":
				if not after.is_empty():
					return refused(&"bad_args", "sfront takes the way: the room outside and the direction, as sfront mume:2474 north, or the direction from the room looked at.", [], chosen)
				return OpsPortals.set_front(self, way["room"], way["dir"], chosen)
			if after.is_empty():
				return OpsPortals.select_portal(self, way["room"], way["dir"], chosen)
			var field: String = after[0].to_lower()
			if field != "reset" and after.size() != 2:
				return refused(&"bad_args", "sportal takes the way, then look, icon, model, size or sink and a value (or auto), or reset.", [], chosen)
			return OpsPortals.style_portal(self, way["room"], way["dir"], field, after[1] if after.size() > 1 else "", chosen)
		"salias":
			var how: String = rest[0].to_lower() if not rest.is_empty() else ""
			if not how in ["add", "remove"] or rest.size() < 2:
				return refused(&"bad_args", "salias takes add or remove and the nickname, as salias add vellum.", [], chosen)
			return OpsSpaceFields.set_alias(self, target, " ".join(rest.slice(1)), how == "add", chosen)
		"sreject":
			return OpsSpaceFields.reject_space(self, target, chosen)
		"srestore":
			return OpsSpaceFields.restore_space(self, target, chosen)
		"sreset":
			return OpsSpaceFields.reset_space(self, target, chosen)
	return refused(&"unknown_verb", "%s is not a command of the map scripts (GeometryOps.HELP lists them)." % verb, [], chosen)

static func refused(code: StringName, why: String, ids: Array, sel: EditSelection) -> OpResult:
	var result := OpResult.new()
	result.code = code
	var named: PackedStringArray = []
	for id: Variant in ids:
		if not str(id).is_empty() and not str(id) in named:
			named.append(str(id))
	result.blocking.assign(Array(named))
	result.message = "Refused: %s%s" % [why, " [%s]" % ", ".join(named) if not named.is_empty() else ""]
	result.selection = sel
	return result

static func said(text: String, sel: EditSelection) -> OpResult:
	var result := OpResult.new()
	result.ok = true
	result.message = text
	result.selection = sel
	return result

static func done(what: String, sel: EditSelection) -> OpResult:
	return said("Done: " + what, sel)

static func label_of_done(message: String) -> String:
	return message.trim_prefix("Done: ").trim_suffix(".")

func written(label: String, rooms_changed: Dictionary, spaces_changed: Dictionary, sel: EditSelection) -> OpResult:
	var diff: Dictionary = {"rooms": {}, "spaces": {}}
	for id: Variant in spaces_changed:
		var pair: Array = spaces_changed[id]
		if not OverlayIO.same(pair[0], pair[1]):
			diff["spaces"][str(id)] = {"before": (pair[0] as Dictionary).duplicate(true), "after": (pair[1] as Dictionary).duplicate(true)}
	for room: Variant in rooms_changed:
		var pair: Array = rooms_changed[room]
		if not OverlayIO.same(pair[0], pair[1]):
			diff["rooms"][str(room)] = {"before": (pair[0] as Dictionary).duplicate(true), "after": (pair[1] as Dictionary).duplicate(true)}
	if (diff["rooms"] as Dictionary).is_empty() and (diff["spaces"] as Dictionary).is_empty():
		return said("Nothing to change: %s." % label.to_lower(), sel)
	for id: String in diff["spaces"]:
		var reason: String = OverlaySchema.space_error(diff["spaces"][id]["after"])
		if not reason.is_empty():
			return refused(&"invalid_value", "%s cannot be written: %s." % [space_name(StringName(id)), reason], [id], sel)
	var result := said("Done: %s." % label, sel)
	result.diff = diff
	result.relayout = true
	return result

static func diff_empty(diff: Dictionary) -> bool:
	return EditStep.of(diff).is_empty()

static func merge_diff(merged: Dictionary, diff: Dictionary) -> void:
	EditStep.merge(merged, diff)


func write(diff: Dictionary, back: bool = false) -> void:
	apply_step(EditStep.of(diff), back)

func write_room(room: String, entry: Dictionary) -> void:
	note_entry(room, entry)
	overlay.set_room_entry(room, entry)

func write_space(id: StringName, entry: Dictionary) -> void:
	_pending_spaces[id] = true
	_edits += 1
	overlay.set_space_entry(str(id), entry)

func note_room(room: String) -> void:
	_pending_rooms[room] = true
	_edits += 1

func note_entry(room: String, entry: Dictionary) -> void:
	note_room(room)
	if layout == null or catalogue == null or not catalogue.room_table.has(room):
		return
	var position: Variant = placing_line(room, entry)
	var handed_back: bool = not position is Dictionary or (not bool((position as Dictionary).get("keep", false)) and not applies(room, position))
	if handed_back and (layout.kept(room) or str(layout.moved(room).get("by", "")) == "hand"):
		settling = true

func laid_out_again(fresh: MapLayout = null) -> void:
	if fresh != null:
		layout = fresh
	_pending_rooms.clear()
	_pending_spaces.clear()
	settling = false
	_edits += 1

func forget() -> void:
	_pending_rooms.clear()
	_pending_spaces.clear()
	settling = false
	_edits += 1
	_off = {}

func copy_on(copied: MapOverlay) -> GeometryOps:
	var trial := GeometryOps.new(catalogue, copied, layout, land)
	trial.carry = carry
	trial.rough = rough
	trial.lifted = lifted.duplicate(true)
	trial.heights = OpsHeights.document(self).duplicate(true) if not heights_path.is_empty() or not heights.is_empty() else {"schema": 1, "statements": []}
	trial.heights_path = ""
	trial.settling = settling
	trial._pending_rooms = _pending_rooms.duplicate()
	trial._pending_spaces = _pending_spaces.duplicate()
	return trial


func plan(lines: Array[String], sel: EditSelection, allow_bare_ids: bool = false, areas: PackedStringArray = PackedStringArray()) -> Dictionary:
	var trial: GeometryOps = copy_on(overlay.snapshot())
	var steps: Array[Dictionary] = []
	var merged: Dictionary = {"rooms": {}, "spaces": {}}
	var chosen: EditSelection = sel.copy() if sel != null else EditSelection.new()
	var ok: bool = true
	var relaid: int = 0
	for line: String in lines:
		if trial.hold_for(line):
			trial.laid_out_again(trial.fresh_layout())
			relaid += 1
		var result: OpResult = trial.run(line, chosen, allow_bare_ids)
		steps.append({"line": line, "result": result, "warning": trial.warning})
		if not result.ok:
			ok = false
			break
		trial.write(result.diff)
		trial.settle_after(line, result)
		merge_diff(merged, result.diff)
		chosen = result.selection
	return {"ok": ok, "steps": steps, "diff": merged, "selection": chosen, "laid_out": relaid, "after": trial.measure_after(areas, self) if ok else {}}

func hold_for(line: String) -> bool:
	return settling or (pending() and verb_of(canonical(line)) in READS_LAYOUT)

func settle_after(line: String, result: OpResult) -> void:
	if not diff_empty(result.diff) and verb_of(canonical(line)) in SETTLES:
		settling = true

func fresh_layout() -> MapLayout:
	var opts := LayoutPipeline.Options.new()
	opts.share_from = layout
	opts.check_edits = false
	opts.live_edits = true
	return LayoutPipeline.relayout(catalogue, overlay, opts).layout

func apply(lines: Array[String], sel: EditSelection, allow_bare_ids: bool = false, areas: PackedStringArray = PackedStringArray()) -> Dictionary:
	var planned: Dictionary = plan(lines, sel, allow_bare_ids, areas)
	planned["applied"] = false
	if not bool(planned["ok"]):
		return planned
	var merged: Dictionary = {"rooms": {}, "spaces": {}}
	var chosen: EditSelection = sel.copy() if sel != null else EditSelection.new()
	for line: String in lines:
		if hold_for(line):
			laid_out_again(fresh_layout())
		var result: OpResult = run(line, chosen, allow_bare_ids)
		if not result.ok:
			write(merged, true)
			planned["ok"] = false
			planned["steps"] = [{"line": line, "result": result, "warning": warning}]
			return planned
		write(result.diff)
		settle_after(line, result)
		merge_diff(merged, result.diff)
		chosen = result.selection
	planned["diff"] = merged
	planned["selection"] = chosen
	planned["applied"] = not diff_empty(merged)
	return planned

func measure_after(areas: PackedStringArray = PackedStringArray(), before: GeometryOps = null) -> Dictionary:
	var fresh: MapLayout = fresh_layout()
	var after: Dictionary = {"warnings": Array(fresh.warnings), "stale": [], "dead": [], "dead_measured": false, "jumps": -1, "report": {}}
	for item: Dictionary in fresh.places.stale:
		var room: String = str(item.get("room", ""))
		(after["stale"] as Array).append({"room": room, "key": SpaceRead.key_of(fresh, room) if catalogue.room_table.has(room) else room, "reason": str(item.get("reason", ""))})
	var report: Dictionary = MapMeasures.measure(catalogue, fresh, overlay, areas)
	after["report"] = report
	after["warnings"] = report.get("warnings", after["warnings"])
	after["stale"] = report.get("stale", after["stale"])
	after["dead"] = report.get("dead", [])
	after["dead_measured"] = bool(report.get("dead_measured", false))
	after["jumps"] = int((report.get("totals", {}) as Dictionary).get("jumps", -1))
	if before != null:
		after["conflicts"] = OpsConflicts.made(before, GeometryOps.new(catalogue, overlay, fresh, land))
	return after


func selected_rooms(sel: EditSelection) -> Array[String]:
	var found: Array[String] = []
	for room: String in sel.rooms:
		if catalogue.room_table.has(room):
			found.append(room)
	return found

func targets(sel: EditSelection) -> Array[String]:
	var found: Array[String] = selected_rooms(sel)
	if found.is_empty() and not sel.looked_at.is_empty():
		found.append(sel.looked_at)
	return found

func target_space(sel: EditSelection) -> StringName:
	if not sel.space.is_empty():
		return sel.space
	return space_here(sel.looked_at) if not sel.looked_at.is_empty() else &""

static func bare(word: String) -> bool:
	return not RoomKey.kind_of(word) in [RoomKey.Kind.SERVER, RoomKey.Kind.MAP_WORD, RoomKey.Kind.LINEAGE]

static func bare_text(words: Array) -> String:
	return "a script names a room with its prefix, as mume:2474, map:2474 or mm:2474; %s %s none." % [
		", ".join(PackedStringArray(words)), "has" if words.size() == 1 else "have"]

func resolve_room(word: String, allow_bare: bool = true) -> String:
	var kind: RoomKey.Kind = RoomKey.kind_of(word)
	if kind == RoomKey.Kind.MAP_WORD:
		return RoomKey.resolve(catalogue, word)
	if kind == RoomKey.Kind.SERVER:
		return MapLayout.resolve_key(layout, word)
	if kind == RoomKey.Kind.LINEAGE:
		return RoomKey.resolve(catalogue, word)
	if not allow_bare:
		return ""
	if catalogue.room_table.has(word):
		return word
	return MapLayout.resolve_key(layout, RoomKey.server(word))

func rooms_named(words: PackedStringArray, allow_bare: bool) -> Dictionary:
	var found: Array[String] = []
	var missing: Array[String] = []
	var bare_words: Array[String] = []
	for word: String in words:
		if not allow_bare and bare(word):
			bare_words.append(word)
			continue
		var room: String = resolve_room(word, allow_bare)
		if room.is_empty():
			missing.append(word)
		elif not room in found:
			found.append(room)
	return {"rooms": found, "missing": missing, "bare": bare_words}

func label_of(group: Array[String]) -> String:
	if group.is_empty():
		return "nothing"
	if group.size() == 1:
		return "%s (%s)" % [catalogue.room_table.name_of(group[0]), group[0]]
	return "%d rooms" % group.size()


static func cell_from(value: Variant, level: int) -> Variant:
	if value is Vector3i:
		return value
	if value is Vector3:
		return Vector3i(roundi((value as Vector3).x), roundi((value as Vector3).y), roundi((value as Vector3).z))
	if value is Array and (value as Array).size() >= 2:
		var at: Array = value
		return Vector3i(roundi(float(at[0])), roundi(float(at[1])), roundi(float(at[2])) if at.size() > 2 else level)
	return null

static func cell_array(point: Vector3) -> Array:
	var result: Array = []
	for axis: int in range(3):
		var value: float = snappedf(point[axis], 0.001)
		result.append(roundi(value) if is_equal_approx(value, roundf(value)) else value)
	return result

func tidy(room: String, entry: Dictionary) -> Dictionary:
	var result: Dictionary = entry.duplicate(true)
	var server: String = catalogue.room_table.server_of(room)
	result.erase("server_id")
	if result.is_empty():
		return {}
	if not server.is_empty():
		result["server_id"] = server
	return result


func placing_line(room: String, entry: Dictionary) -> Variant:
	var frame: StringName = layout.space_of(room)
	var line: Dictionary = SpaceSchema.place_in(entry, "" if frame == MapLayout.WORLD else str(frame))
	return null if line.is_empty() else line

func applies(room: String, position: Dictionary) -> bool:
	var level: int = layout.mmapper_cell(room).z
	var was: Variant = cell_from(position.get("was"), level)
	return cell_from(position.get("at"), level) != null and (was == null or was == RoomPositions.base_cell(layout, room))

func cell_now(room: String) -> Vector3i:
	if not _pending_rooms.has(room):
		return RectIndex.authored_cell(layout, room)
	var centre: Vector3 = centre_now(room)
	return RectIndex.centre_cell(Vector2(centre.x, centre.y), roundi(centre.z))

func centre_now(room: String) -> Vector3:
	var drawn := Vector3(RectIndex.authored_centre(layout, room).x, RectIndex.authored_centre(layout, room).y, RectIndex.authored_storey(layout, room))
	if not _pending_rooms.has(room):
		return drawn
	var base: Vector3i = RoomPositions.base_cell(layout, room)
	var position: Variant = placing_line(room, overlay.room_entry(room))
	var at := Vector3(base)
	if position is Dictionary and bool((position as Dictionary).get("keep", false)):
		pass
	elif position is Dictionary and applies(room, position):
		var line: Array = (position as Dictionary)["at"]
		at = Vector3(float(line[0]), float(line[1]), float(roundi(float(line[2]))) if line.size() > 2 else float(layout.mmapper_cell(room).z))
	elif not (layout.kept(room) or str(layout.moved(room).get("by", "")) == "hand"):
		at = Vector3(RectIndex.authored_cell(layout, room))
	return at + Vector3(shift_now(room).x, shift_now(room).y, 0.0)

func shift_now(room: String) -> Vector2:
	var size: Variant = overlay.room_entry(room).get("size")
	if not size is Dictionary or str((size as Dictionary).get("grow", "")) != "ne":
		return Vector2.ZERO
	return (dims_now(room) - Vector2.ONE) * 0.5

func rect_now(room: String) -> Rect2:
	var centre: Vector3 = centre_now(room)
	var size: Vector2 = dims_now(room)
	return Rect2(Vector2(centre.x, centre.y) - size * 0.5, size)

func size_now(room: String) -> Vector2i:
	if not _pending_rooms.has(room):
		return RectIndex.authored_size(layout, room)
	var size: Vector2 = dims_now(room)
	return Vector2i(maxi(1, ceili(size.x - MapLayout.RECT_EPSILON)), maxi(1, ceili(size.y - MapLayout.RECT_EPSILON)))

func dims_now(room: String) -> Vector2:
	if not _pending_rooms.has(room):
		return RectIndex.authored_dims(layout, room)
	var size: Variant = overlay.room_entry(room).get("size")
	if not size is Dictionary or not (size as Dictionary).get("cells") is Array or ((size as Dictionary)["cells"] as Array).size() != 2:
		return Vector2.ONE
	var frame: StringName = layout.space_of(room)
	if SpaceSchema.size_frame(overlay.room_entry(room)) != ("" if frame == MapLayout.WORLD else str(frame)):
		return Vector2.ONE
	var cells: Array = size["cells"]
	return Vector2(clampf(float(cells[0]), MapLayout.ROOM_SIZE_MIN, MapLayout.ROOM_SIZE_MAX), clampf(float(cells[1]), MapLayout.ROOM_SIZE_MIN, MapLayout.ROOM_SIZE_MAX))

func pending_room(room: String) -> bool:
	return _pending_rooms.has(room) and (not rect_now(room).is_equal_approx(RectIndex.authored_rect(layout, room)) or cell_now(room).z != RectIndex.authored_storey(layout, room))

func pending() -> bool:
	return not _pending_rooms.is_empty() or not _pending_spaces.is_empty()


func authored_now(room: String) -> Vector3i:
	if layout.realised(room):
		return RectIndex.authored_cell(layout, room)
	return cell_now(room)

func space_name(id: StringName) -> String:
	if id.is_empty():
		return "no space"
	var record: Dictionary = layout.space(id)
	if not record.is_empty():
		return str(record.get("name", id))
	var stated: Dictionary = overlay.space_entry(str(id))
	if stated.has("name"):
		return str(stated["name"])
	return str((layout.derived.get(id, {}) as Dictionary).get("name", id))

func drawn_word(id: StringName) -> String:
	return str(DrawnPlace.DRAWN_AS.get(str(layout.space(id).get("display", "")), "?"))

func space_here(room: String) -> StringName:
	if room.is_empty():
		return &""
	if layout.editing_space_of(room) != MapLayout.WORLD:
		return layout.editing_space_of(room)
	var entered: StringName = &""
	for portal: Dictionary in layout.portals_from(room):
		if bool(portal["front"]):
			return StringName(str(portal["space"]))
		if entered.is_empty():
			entered = StringName(str(portal["space"]))
	return entered

func space_named(text: String) -> StringName:
	var id := StringName(text.strip_edges())
	if not layout.space(id).is_empty() or known_space(id):
		return id
	var found: Array[StringName] = SpaceNames.find(layout, text)
	return found[0] if not found.is_empty() else id

func way_named(words: PackedStringArray, sel: EditSelection, allow_bare: bool) -> Dictionary:
	var directions: Array = MapLayout.HORIZONTAL + MapLayout.VERTICAL
	if not words.is_empty() and words[0].to_lower() in directions:
		if sel.looked_at.is_empty():
			return {"refused": "no room is looked at for the way from; name it, as mume:2474 north.", "code": &"nothing_selected"}
		return {"room": sel.looked_at, "dir": words[0].to_lower(), "rest": words.slice(1)}
	if words.size() < 2 or not words[1].to_lower() in directions:
		return {"refused": "a way is the room outside and a direction, as mume:2474 north, or the direction from the room looked at.", "code": &"bad_args"}
	if not allow_bare and bare(words[0]):
		return {"refused": bare_text([words[0]]), "code": &"bad_args", "ids": [words[0]]}
	var room: String = resolve_room(words[0], allow_bare)
	if room.is_empty():
		return {"refused": "no room %s in this map." % words[0], "code": &"no_such_room", "ids": [words[0]]}
	return {"room": room, "dir": words[1].to_lower(), "rest": words.slice(2)}

func known_space(id: StringName) -> bool:
	return not overlay.space_entry(str(id)).is_empty() or layout.derived.has(id)

func turned_down(id: StringName) -> bool:
	return SpaceIds.is_rejected(overlay.space_entry(str(id)))

func unlaid_reason(id: StringName) -> String:
	if turned_down(id):
		if SpaceIds.is_rejected(overlay.space_under(str(id))):
			return "turned down by a layer under the file being edited (data/overlays/layout_hand.json ships such lines); srestore takes it back"
		return "turned down in the file being edited; srestore takes it back"
	if layout.superseded.has(id):
		return "a hand's space for the same rooms stands in for it, %s" % layout.superseded[id]
	if layout.space(id).is_empty() and not known_space(id):
		return "no layer names it and no rule finds it"
	return "left out by the layout, whose warnings say why (its entrance may belong to another space)"

func unlaid(id: StringName, sel: EditSelection) -> OpResult:
	if not layout.space(id).is_empty():
		return null
	return refused(&"no_such_space", "%s is not laid out: %s." % [space_name(id), unlaid_reason(id)], [id], sel)


const GROUP_SCALE_MOST: float = 4.0


func group_rect(rooms: Array[String]) -> Rect2:
	var bounds := Rect2()
	var first: bool = true
	for room: String in rooms:
		bounds = rect_now(room) if first else bounds.merge(rect_now(room))
		first = false
	return bounds


func apply_step(step: EditStep, back: bool = false) -> void:
	step.walk(back, {"spaces": func(id: StringName, entry: Dictionary) -> void: write_space(id, entry),
		"rooms": func(room: String, entry: Dictionary) -> void: write_room(room, entry),
		"heights": func(list: Array) -> void: OpsHeights.store(self, list)})

func step_files(step: EditStep) -> PackedStringArray:
	var found: PackedStringArray = []
	if step.diff.has("heights") and not heights_path.is_empty():
		found.append(ProjectSettings.globalize_path(heights_path))
	return found
