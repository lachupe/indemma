class_name WallPieceFacts
extends RefCounted
const LapSpy_wall_piece_facts = preload("res://tools/lap_spy.gd")
## What a wall piece says of itself that its mesh no longer does (ARCH.15): which piece of the kit it is (a course's own
## mesh is a slice or a plain wall), the look its material was dressed in, and the seed its kit variant is drawn by. One
## record on the piece. A piece is copied with its metas (Node.duplicate() shares the record), so every write puts a new
## record on the node and never changes one in place.

const META: StringName = &"wall_piece_facts"

## The kit's piece the node is, or "" where it is as its mesh says (CaveKit.piece_of()).
var kind: String = ""
## "kit" / "tint" / a look's name once RoomMaterials.dress_piece() dressed it, else "".
var look: String = ""
## The seed a kit that draws its variant with one of several files picks by (MapRoomView.vary_wall()).
var vary_key: String = ""

static func of(node: Node) -> WallPieceFacts:
	LapSpy_wall_piece_facts.lap("wall_piece_facts:18")
	if node == null or not node.has_meta(META):
		LapSpy_wall_piece_facts.lap("wall_piece_facts:19")
		return null
	LapSpy_wall_piece_facts.lap("wall_piece_facts:20")
	return node.get_meta(META) as WallPieceFacts

static func kind_of(node: Node) -> String:
	LapSpy_wall_piece_facts.lap("wall_piece_facts:23")
	var facts: WallPieceFacts = of(node)
	LapSpy_wall_piece_facts.lap("wall_piece_facts:24")
	return facts.kind if facts != null else ""

static func look_of(node: Node) -> String:
	LapSpy_wall_piece_facts.lap("wall_piece_facts:27")
	var facts: WallPieceFacts = of(node)
	LapSpy_wall_piece_facts.lap("wall_piece_facts:28")
	return facts.look if facts != null else ""

static func vary_key_of(node: Node) -> String:
	LapSpy_wall_piece_facts.lap("wall_piece_facts:31")
	var facts: WallPieceFacts = of(node)
	LapSpy_wall_piece_facts.lap("wall_piece_facts:32")
	return facts.vary_key if facts != null else ""

static func set_kind(node: Node, kind: String) -> void:
	LapSpy_wall_piece_facts.lap("wall_piece_facts:35")
	var facts: WallPieceFacts = _copy(node)
	LapSpy_wall_piece_facts.lap("wall_piece_facts:36")
	facts.kind = kind
	LapSpy_wall_piece_facts.lap("wall_piece_facts:37")
	node.set_meta(META, facts)

static func set_look(node: Node, look: String) -> void:
	LapSpy_wall_piece_facts.lap("wall_piece_facts:40")
	var facts: WallPieceFacts = _copy(node)
	LapSpy_wall_piece_facts.lap("wall_piece_facts:41")
	facts.look = look
	LapSpy_wall_piece_facts.lap("wall_piece_facts:42")
	node.set_meta(META, facts)

static func _copy(node: Node) -> WallPieceFacts:
	LapSpy_wall_piece_facts.lap("wall_piece_facts:45")
	var facts := WallPieceFacts.new()
	LapSpy_wall_piece_facts.lap("wall_piece_facts:46")
	var was: WallPieceFacts = of(node)
	LapSpy_wall_piece_facts.lap("wall_piece_facts:47")
	if was != null:
		LapSpy_wall_piece_facts.lap("wall_piece_facts:48")
		facts.kind = was.kind
		LapSpy_wall_piece_facts.lap("wall_piece_facts:49")
		facts.look = was.look
		LapSpy_wall_piece_facts.lap("wall_piece_facts:50")
		facts.vary_key = was.vary_key
	LapSpy_wall_piece_facts.lap("wall_piece_facts:51")
	return facts
