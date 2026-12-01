class_name WallPieceFacts
extends RefCounted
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
	if node == null or not node.has_meta(META):
		return null
	return node.get_meta(META) as WallPieceFacts

static func kind_of(node: Node) -> String:
	var facts: WallPieceFacts = of(node)
	return facts.kind if facts != null else ""

static func look_of(node: Node) -> String:
	var facts: WallPieceFacts = of(node)
	return facts.look if facts != null else ""

static func vary_key_of(node: Node) -> String:
	var facts: WallPieceFacts = of(node)
	return facts.vary_key if facts != null else ""

static func set_kind(node: Node, kind: String) -> void:
	var facts: WallPieceFacts = _copy(node)
	facts.kind = kind
	node.set_meta(META, facts)

static func set_look(node: Node, look: String) -> void:
	var facts: WallPieceFacts = _copy(node)
	facts.look = look
	node.set_meta(META, facts)

static func set_vary_key(node: Node, key: String) -> void:
	var facts: WallPieceFacts = _copy(node)
	facts.vary_key = key
	node.set_meta(META, facts)

static func _copy(node: Node) -> WallPieceFacts:
	var facts := WallPieceFacts.new()
	var was: WallPieceFacts = of(node)
	if was != null:
		facts.kind = was.kind
		facts.look = was.look
		facts.vary_key = was.vary_key
	return facts
