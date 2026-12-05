class_name DemoStage
extends RefCounted

# The demo studio's made-up map (TODO 7.14): one stage per kind of room, each with a neighbour on every side,
# built as MapCatalogue rooms the game draws with its own code (MapWindow, MapRoomView, MapLighting). The stages
# stand far apart on one map, so that going from one to another is a step of the game's own (confirm_room), and
# one overlay file holds the props of all of them. Nothing here is MUME's: the rooms have no server id, so the
# overlay keys them by their map ids, which are numbers as MMapper's are (SpaceRules reads them as such): a stage
# is FIRST + 10 * its index in KINDS, its neighbours the next four.

## The kinds, in the order the Studio menu offers them: the stage's terrain, its neighbours' terrains (north, east,
## south, west), the side with a door and what the door is called, and the area that gives the region's look.
const KINDS: Array[Dictionary] = [
	{"id": "indoor", "label": "Indoor room", "terrain": "INDOORS", "around": ["INDOORS", "INDOORS", "CITY", "INDOORS"],
		"door": "south", "door_name": "door", "area": "Bree",
		"name": "The Studio Hall", "description": "A plain hall with a floor of boards and whitewashed walls."},
	{"id": "street", "label": "City street", "terrain": "CITY", "around": ["INDOORS", "CITY", "CITY", "CITY"],
		"door": "north", "door_name": "door", "area": "Bree",
		"name": "A Studio Street", "description": "A cobbled street runs between the houses."},
	{"id": "forest", "label": "Forest", "terrain": "FOREST", "around": ["FOREST", "FOREST", "FOREST", "FOREST"],
		"door": "", "door_name": "", "area": "the Old Forest",
		"name": "In the Studio Wood", "description": "Old trees stand close together here."},
	{"id": "cave", "label": "Cave", "terrain": "CAVERN", "around": ["TUNNEL", "CAVERN", "FIELD", "CAVERN"],
		"door": "", "door_name": "", "area": "the Misty Mountains",
		"name": "A Studio Cave", "description": "A wide cave opens in the rock."},
	{"id": "field", "label": "Field or road", "terrain": "ROAD", "around": ["ROAD", "FIELD", "ROAD", "FIELD"],
		"door": "", "door_name": "", "area": "the Old East Road",
		"name": "On the Studio Road", "description": "A road runs north and south across open fields."},
	{"id": "tunnel", "label": "Tunnel", "terrain": "TUNNEL", "around": ["TUNNEL", "CAVERN", "TUNNEL", "CAVERN"],
		"door": "east", "door_name": "door", "area": "Moria",
		"name": "A Studio Tunnel", "description": "A narrow tunnel runs through the rock."},
]
const SIDES: Array[String] = ["north", "east", "south", "west"]
const OPPOSITE: Dictionary = {"north": "south", "east": "west", "south": "north", "west": "east"}
const STEP: Dictionary = {"north": Vector3i(0, 1, 0), "east": Vector3i(1, 0, 0), "south": Vector3i(0, -1, 0), "west": Vector3i(-1, 0, 0)}
## How far apart the stages stand, in cells: beyond MapWindow's radius, so that one stage's neighbourhood is drawn
## without the next.
const SPACING: int = 24
## The first stage's room id.
const FIRST: int = 9000

static func kind_ids() -> Array[String]:
	var ids: Array[String] = []
	for kind: Dictionary in KINDS:
		ids.append(str(kind["id"]))
	return ids

static func kind_of(id: String) -> Dictionary:
	for kind: Dictionary in KINDS:
		if str(kind["id"]) == id:
			return kind
	return {}

## A kind's stage, as a room id; "" for no such kind.
static func room_of(kind: String) -> String:
	var index: int = kind_ids().find(kind)
	return "" if index < 0 else str(FIRST + 10 * index)

## The kind a room of the studio's map belongs to, its stage or a neighbour; "" for another room.
static func kind_at(room: String) -> String:
	if not room.is_valid_int(): return ""
	var index: int = (int(room) - FIRST) / 10
	return str(KINDS[index]["id"]) if int(room) >= FIRST and index < KINDS.size() else ""

## The neighbour's room id on one side of a stage.
static func neighbour(stage: String, side: String) -> String:
	return str(int(stage) + 1 + SIDES.find(side))

## Every stage and its neighbours, as a map the game can draw.
static func catalogue() -> MapCatalogue:
	var map := MapCatalogue.new()
	map.discovery = DiscoveryPolicy.new()
	for index: int in KINDS.size():
		var kind: Dictionary = KINDS[index]
		var stage: String = str(FIRST + 10 * index)
		var origin := Vector3i(index * SPACING, 0, 0)
		map.index_room(room(stage, str(kind["name"]), str(kind["terrain"]), str(kind["description"]), str(kind["area"]), origin))
		for side_index: int in SIDES.size():
			var side: String = SIDES[side_index]
			var step: Vector3i = STEP[side]
			map.index_room(room(neighbour(stage, side), "Beside " + str(kind["name"]), str(kind["around"][side_index]), "",
				str(kind["area"]), origin + step))
		# Exits once every room is in, both ways, with the kind's door on its side.
		for side: String in SIDES:
			var door: bool = side == str(kind["door"])
			var back: String = OPPOSITE[side]
			link(map, stage, side, neighbour(stage, side), door, str(kind["door_name"]))
			link(map, neighbour(stage, side), back, stage, door, str(kind["door_name"]))
	return map

static func room(id: String, name: String, terrain: String, description: String, area: String, cell: Vector3i) -> Dictionary:
	var dark: String = "NO_SUNDEATH" if terrain in ["INDOORS", "TUNNEL", "CAVERN"] else "SUNDEATH"
	return {"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": [terrain], "description": [description], "sundeath": [dark], "area": [area]},
		"exits": {}}

static func link(map: MapCatalogue, from: String, side: String, to: String, door: bool, door_name: String) -> void:
	map.rooms[from]["exits"][side] = {"flags": ["EXIT", "DOOR"] if door else ["EXIT"], "door_flags": [],
		"door_name": door_name if door else "", "outgoing": [to]}
