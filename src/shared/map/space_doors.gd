class_name SpaceDoors
extends RefCounted
const LapSpy_space_doors = preload("res://tools/lap_spy.gd")

# The ways into the spaces, as one state object (ARCH.16): the models standing at a portal's other ways in, the ways up
# and down into a place, the legend homes' doors, the Portals of every space and the main way into each. SpaceEntries
# is the only writer (place_side_doors(), list_portals()) and MapLayout.apply_spaces() clears it and records each
# space's main way; everyone else asks MapLayout's readers (side_door(), portals_of() ...), which answer from here.

## The models standing at a portal's other ways in (SpaceEntries.place_side_doors()): {room: {side: {"space", "member",
## "inside", "cell"}}}, by the room of the parent each way is taken from; and the cells those standing across a side
## take, by frame: {frame: {cell: space}}. Not claims: the land is drawn under them, and the land baked under a space's
## footprint is not laid level in them.
var side_doors: Dictionary[String, Dictionary] = {}
var side_cells: Dictionary[StringName, Dictionary] = {}
## The ways up and down into a place from a room outside it: {room: {"up" | "down": {"space", "member"}}} (way_door()).
var way_doors: Dictionary[String, Dictionary] = {}
## The sides of rooms that are nothing but a door into a legend's home (SpaceSchema.door_only(),
## SpaceEntries.place_side_doors()): {room: {side: space}}.
var door_only: Dictionary[String, Dictionary] = {}
var way_fronts: Dictionary[String, Dictionary] = {}
## The Portals of each space, the front first (SpaceEntries.list_portals(), portals_of()), and the same Portals by the
## room outside each is taken from (portals_from()).
var portals: Dictionary[StringName, Array] = {}
var portals_from: Dictionary[String, Array] = {}
## The main way into each space (SpaceEntries.list_portals(), front_way()).
var front_ways: Dictionary[StringName, Dictionary] = {}

## What apply_spaces() starts from: no door, Portal or main way. The ways up and down and the legend homes' doors are
## the pass of place_side_doors() alone (clear_doors()).
func reset() -> void:
	LapSpy_space_doors.lap("space_doors:31")
	side_doors.clear()
	LapSpy_space_doors.lap("space_doors:32")
	side_cells.clear()
	LapSpy_space_doors.lap("space_doors:33")
	portals.clear()
	LapSpy_space_doors.lap("space_doors:34")
	portals_from.clear()
	LapSpy_space_doors.lap("space_doors:35")
	front_ways.clear()
	LapSpy_space_doors.lap("space_doors:36")
	way_fronts.clear()

## What place_side_doors() starts from.
func clear_doors() -> void:
	LapSpy_space_doors.lap("space_doors:40")
	side_doors.clear()
	LapSpy_space_doors.lap("space_doors:41")
	side_cells.clear()
	LapSpy_space_doors.lap("space_doors:42")
	way_doors.clear()
	LapSpy_space_doors.lap("space_doors:43")
	door_only.clear()
	LapSpy_space_doors.lap("space_doors:44")
	way_fronts.clear()

## A space's main way in, as apply_spaces() read it (record["front"]).
func set_front_way(space: StringName, way: Dictionary) -> void:
	LapSpy_space_doors.lap("space_doors:48")
	front_ways[space] = way

## Records the way up or down `direction` from `room` into `space` (place_side_doors()).
func add_way_door(room: String, direction: String, space: StringName, member: String) -> void:
	LapSpy_space_doors.lap("space_doors:52")
	if not way_doors.has(room):
		LapSpy_space_doors.lap("space_doors:53")
		way_doors[room] = {}
	LapSpy_space_doors.lap("space_doors:54")
	(way_doors[room] as Dictionary)[direction] = {"space": space, "member": member}

## Records that side `side` of `room` is nothing but a door into the legend's home `space`.
func add_door_only(room: String, side: int, space: StringName) -> void:
	LapSpy_space_doors.lap("space_doors:58")
	if not door_only.has(room):
		LapSpy_space_doors.lap("space_doors:59")
		door_only[room] = {}
	LapSpy_space_doors.lap("space_doors:60")
	(door_only[room] as Dictionary)[side] = space

## Records the cell of `frame` a model standing across a side takes.
func take_side_cell(frame: StringName, cell: Vector3i, space: StringName) -> void:
	LapSpy_space_doors.lap("space_doors:64")
	if not side_cells.has(frame):
		LapSpy_space_doors.lap("space_doors:65")
		side_cells[frame] = {}
	LapSpy_space_doors.lap("space_doors:66")
	(side_cells[frame] as Dictionary)[cell] = space

## Records the model standing at side `side` of `room`.
func put_side_door(room: String, side: int, door: Dictionary) -> void:
	LapSpy_space_doors.lap("space_doors:70")
	if not side_doors.has(room):
		LapSpy_space_doors.lap("space_doors:71")
		side_doors[room] = {}
	LapSpy_space_doors.lap("space_doors:72")
	(side_doors[room] as Dictionary)[side] = door

## Whether any model stands at a side of `room`.
func has_side_doors(room: String) -> bool:
	LapSpy_space_doors.lap("space_doors:76")
	return side_doors.has(room)

## Whether a model stands across a side in `cell` of `frame`.
func side_cell_taken(frame: StringName, cell: Vector3i) -> bool:
	LapSpy_space_doors.lap("space_doors:80")
	return side_cells.has(frame) and (side_cells[frame] as Dictionary).has(cell)

## The cells models standing across a side take in `frame`, {cell: space}; never changed by the caller.
func side_cells_of(frame: StringName) -> Dictionary:
	LapSpy_space_doors.lap("space_doors:84")
	return side_cells.get(frame, {})

## The room ids with a model at some side, in the order they were placed.
func side_door_rooms() -> Array:
	LapSpy_space_doors.lap("space_doors:88")
	return side_doors.keys()

## Every way up or down recorded, {room: {direction: {"space", "member"}}}; never changed by the caller.
func way_door_table() -> Dictionary:
	LapSpy_space_doors.lap("space_doors:92")
	return way_doors

## Appends `portal` to the ones taken from its room (list_portals()).
func add_portal_from(portal: Dictionary) -> void:
	LapSpy_space_doors.lap("space_doors:96")
	var room: String = str(portal["room"])
	LapSpy_space_doors.lap("space_doors:97")
	if not portals_from.has(room):
		LapSpy_space_doors.lap("space_doors:98")
		portals_from[room] = []
	LapSpy_space_doors.lap("space_doors:99")
	(portals_from[room] as Array).append(portal)
