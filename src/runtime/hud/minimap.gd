class_name Minimap
extends Control

# A plain 2D map in the top right corner: MMapper's own grid around the room being looked at,
# north up, one square per room.
#
# It shows terrain, roads, shops and guilds, walls, doors, one-way exits, ways up and down and the
# names of the local spaces, the lines between rooms that are not a plain step apart and the mapper's
# own texts, lines and arrows (FEAT.495), and nothing else, on purpose. Walls, doors and one-ways are thin line
# symbols a paper map would use: a wall is a line along a side with no exit, a door is that line
# with a small tick across it, and a one-way exit is a short stroke with a solid triangle pointing
# the only way it goes. A way up is a ring with a dot in the square's top right corner and a way
# down a ring with a cross in its bottom left, as MMapper marks them: the head of an arrow coming
# up at the reader and the tail of one going away. A shop is an S and a guild a G.
#
# Lines (FEAT.495, as MMapper draws its connections, in our own strokes): an exit whose room is not the
# plain step's cell -- a long jump, a loop, a way out of an odd side, the Dunland seam's rows apart -- is a
# thin line from the side it leaves by to the side it comes in by, with one arrowhead at the far end when
# there is no way back; an adjacent one-way keeps its triangle inside the room. A way to another level
# that is not straight up or down is a short stub ending in a dot, and the pointer over it names the room
# it leads to. A line waits for both its rooms to be shown (Discovery mode); a stub only for its own.
# The mapper's marks (MMapper's infomarks): texts in their class's colour on a faint ground of it, an
# action's in italics, a locality's underlined, turned by their angle; lines and arrows as drawn. In the
# corner only the places', localities', rivers' and roads' texts; opened up every class. A text is left out
# where it would cover a name or another text, a class only from its zoom on, and any mark until a room
# near it is shown. Each space's name
# stands over its rooms, small, and only where it covers no other name. It reads its grid -- each
# room's (x, y, z), the rooms in a cell, the exits, the names -- only through its MinimapSource (fact
# minimap.cell), so it stays right whatever the 3D view later decides about its own coordinates, and a
# player's own MMapper map can later be drawn in it without the world being touched. Where the body is and where a ghost is looking are marked separately, so a peek
# never loses the way back.
#
# The group (TODO 12.4; the list of markers was closed until the user's OK of 2026-10-01): each member of the
# group but the player is a filled dot in the member's own colour on the room the group says it is in, with its
# name beside it, small; a follower's dot is smaller; members sharing a room stand side by side with their names
# one under the other; one in the player's room has no dot, its figure and its frame being there. A member whose
# room is outside the map in sight is an arrowhead at the map's edge pointing towards it, the name beside it. On
# another level the dot is smaller and carries a small triangle, over it for a level above and under it for one
# below. Discovery mode: a member in a room not entered is not marked at all, not even by an arrow, which would
# say where an unknown room lies. A space's name that a member's name would be written across is left out while
# it is. show_group() takes the members as plain data; nothing is polled.
#
# M, or Map > Large map, opens it up over the world above the window along the bottom: the same
# map with each square half as large again, so the symbols grow with it, and as many rooms each way
# as the room it is given holds. In the first-person view a small arrow on the room the eyes are in
# points the way they look.
#
# On any level but MMapper's main one, z 0, the main level is drawn behind it, dimmed: the same
# squares and lines, nothing more, so a small upper room over the main floor stands on the land
# around it instead of on nothing, and the level being looked at is drawn over it as it always is.
#
# A left drag pans it, the land following the pointer, as far as the level's rooms reach -- and the
# main level's, while it is drawn behind; a double click brings it back to the room being looked
# at, and so does any move of the view. The wheel -- a touchpad's two-finger scroll -- zooms it in
# and out about its middle as it zooms the map, a tenth at a time, from half to three times its own
# size, the corner and the large map each keeping their own zoom. A right click opens its menu: on a room the
# room menu for it, as on the map, and anywhere its View and Map sections (FEAT.59): the minimap says which room,
# "" for none, and where (room_menu_requested), and the explorer shows the menu. Where the main level is drawn behind, a click on one of its rooms
# that no room of the level in sight covers is for that room.
#
# The map itself is drawn in tiles of TILE by TILE rooms, each drawn once and kept: a step or a drag
# only moves them, and draws the few that come into sight. A zoom stretches them, each from the size
# it was drawn at, and once the wheel has been still for ZOOM_SETTLE they are drawn afresh at the new
# size, REFRESH_TILES a frame, the nearest the middle first. Each tile is two canvas items, the
# squares and roads on one layer and the walls, doors, one-ways and dots on a layer over every
# square, so no tile covers half of a line on its neighbour's edge. The main level's tiles drawn
# behind another level are kept apart from its own, on two dimmed layers under the level's. Over
# them the marks -- the body, the ghost, the arrow, the frame and the N -- are cheap and drawn again
# on every change, so the mouse turns the arrow every frame without the map under it being drawn
# again.
#
# The four layers stand in a SubViewport of their own (the cache), drawn only in a frame something in
# it changed -- a tile made, drawn again, moved or let go, the layers moved, the map's size -- and
# shown the other frames as one texture: drawn directly the map's squares, lines and signs took some
# 360 draw calls a frame in the corner, four fifths of the whole HUD's, every frame whether anything
# moved or not (TODO P.8, the iGPU report's HUD canvas at about 2 ms). The texture is let through with
# premultiplied alpha, since the tiles' see-through strokes are blended into a clear target.
#
# In its corner it lives on the highest canvas layer, so nothing drawn over the world ever covers
# it, and the window along the bottom, opened up, stops short of it; opened up large it stands
# under the menu, which comes down over it as over the world.

## A right click on the map, for its menu, with the room under it ("" for none) and where the click was in the window.
signal room_menu_requested(id: String, at: Vector2)
## A left press on a room while the host takes the presses (take_presses): Space held, to escape towards it.
signal room_pressed(id: String)
## The large map's frame (FEAT.437): Find a room… was pressed, and its Close.
signal find_requested
signal close_requested
## Whether a left press on a room is the host's rather than the start of a drag; never, when not given.
var take_presses: Callable

## Rooms shown each way from the middle in the corner. Eight rather than ten: fewer rooms across
## leave each square large enough for the wall and door strokes to read.
const RADIUS: int = 8
## How much larger each square is on the large map than in the corner. The strokes, the dots and
## the arrow are drawn in proportion to the square, so they grow with it; the rest of the room the
## large map is given goes to showing more of the land around.
const LARGE_SCALE: float = 1.5
## Rooms along each side of a tile. Drawing the whole large map at 1920 by 1080 at once took about
## 26 ms; a tile of eight by eight takes about half a millisecond, so a drag or a step draws only the
## row or column of tiles that comes into sight.
const TILE: int = 8
## How many drawn tiles are kept out of sight, as a multiple of those in sight, before the farthest
## are let go.
const TILES_KEPT: int = 3
## What one notch of the wheel zooms by, as the map's camera does, and how far the zoom goes either
## way from the map's own size. Zoomed out further, the rooms in sight, and so the tiles to draw,
## grow as the square of it.
const ZOOM_STEP: float = 0.9
const ZOOM_LEAST: float = 0.5
const ZOOM_MOST: float = 3.0
## How long the wheel must be still before the stretched tiles are drawn again at the new size, and
## how many are drawn again a frame: about half a millisecond each, so that the large map, zoomed out,
## with some 220 tiles in sight, is drawn again over a few frames rather than in one of 90 ms.
const ZOOM_SETTLE: float = 0.25
const REFRESH_TILES: int = 24
## How many tiles coming into sight are made a frame, the nearest the middle first, and in how long:
## a zoom out or the large map opened brings in dozens at once, each drawn in about half a
## millisecond, and each room never drawn before takes some 50 microseconds more to work out
## (look()), so the edges fill in over the next frames instead of the frame waiting for them.
const NEW_TILES: int = 16
const NEW_TILES_USEC: int = 8000
## What stands on one side of a room: nothing, a wall, or a door.
const EDGE_OPEN: int = 0
const EDGE_WALL: int = 1
const EDGE_DOOR: int = 2
const SHOP_FLAGS: PackedStringArray = ["SHOP", "FOOD_SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "PET_SHOP"]
const GUILD_FLAGS: PackedStringArray = ["GUILD", "MAGE_GUILD", "CLERIC_GUILD", "SCOUT_GUILD", "WARRIOR_GUILD", "RANGER_GUILD"]
## MMapper's main level, drawn dimmed behind any other, and how dimmed: its colours darkened and
## let through a little to the dark ground under them, so the level in sight reads first.
const MAIN_LEVEL: int = 0
# The colours below are the palette's default palette ("claude", data/ui/themes/claude.json): what is drawn reads the live
# palette through ink() (bind_palette()), and a palette change drops every cached tile of both sizes. The constants
# stay as the default's names for the tests and for code outside a running Hud.
const BEHIND := Color(0.62, 0.62, 0.62, 0.8)
const ROAD := Color(0.722, 0.616, 0.424)
## The letters for shops and guilds, over a dark rim, as the dots they replaced were coloured.
const SHOP := Color(0.839, 0.682, 0.361)
const GUILD := Color(0.561, 0.651, 0.769)
## The spaces' names: a pale ink over a dark rim, so that they read on any square and on none.
const NAME := Color(0.937, 0.898, 0.800, 0.95)
const RIM := Color(0.0, 0.0, 0.0, 0.85)
const BODY := Color(0.965, 0.937, 0.863)
const GHOST := Color(0.659, 0.784, 0.816)
## Walls and doors are dark ink on the lightened squares, as on a paper map. The squares touch,
## so a wall is the only strong line between two rooms; where a way is open there is just a
## faint seam, enough to count the rooms by.
const WALL := Color(0.11, 0.09, 0.07, 0.92)
const SEAM := Color(0.0, 0.0, 0.0, 0.22)
## A muted rust for one-way exits: set apart from roads and walls, never a warning red.
const ONE_WAY := Color(0.753, 0.478, 0.353)
## The mapper's text classes written in the corner; opened up, every class is.
const CORNER_MARK_CLASSES: PackedStringArray = ["PLACE", "LOCALITY", "RIVER", "ROAD"]
## The least square side, in pixels, a class of text is written from (thinned by zoom as PlaceLabels' tiers are).
const MARK_LEAST_CELL: Dictionary[String, float] = {"PLACE": 5.0, "LOCALITY": 5.0, "RIVER": 5.0, "ROAD": 5.0,
	"HERB": 14.0, "MOB": 14.0, "OBJECT": 14.0, "COMMENT": 14.0, "ACTION": 14.0, "GENERIC": 14.0}
## How far from a mark, in rooms, a room shown lets Discovery mode show it.
const MARK_REACH: int = 2
## The palette's colour of the mapper's text classes (MMapper's defaults, a little softened); a river's is the water's
## and a road's the road's; the other texts on map_mark_plain (black, as MMapper's), lines and arrows map_mark_line.
const MARK_TOKENS: Dictionary[String, StringName] = {"HERB": &"map_mark_herb", "MOB": &"map_mark_mob",
	"OBJECT": &"map_mark_object", "COMMENT": &"map_mark_comment", "RIVER": &"map_water", "ROAD": &"map_road"}
## How opaque a mark's ground and a mapper's line are (MMapper: 0.55).
const MARK_ALPHA: float = 0.55
## Water in blues of its own, by its terrain, rather than its ground's colour lightened as the land's
## is: the 3D ground lays water in the land's muted grey-green, and a region lays its own ground over
## it, so that a river read as a field a shade darker, and in Mirkwood as the wood. Deep water is a
## steel blue darker than the land, the way under it darker still, the shallows paler and greener,
## and rapids paler and bluer.
const WATERS: Dictionary = {
	"WATER": Color(0.290, 0.416, 0.522), "SHALLOW": Color(0.435, 0.561, 0.592),
	"RAPIDS": Color(0.416, 0.518, 0.627), "UNDERWATER": Color(0.204, 0.286, 0.373),
}

## The water terrains' palette tokens.
const WATER_TOKENS: Dictionary[String, StringName] = {
	"WATER": &"map_water", "SHALLOW": &"map_shallow", "RAPIDS": &"map_rapids", "UNDERWATER": &"map_underwater",
}

## Where every room stands and what it shows: the one owner of the minimap's grid (MinimapSource); null before a map.
var source: MinimapSource = null
## Discovery's minimap choice "Everything" (FEAT.9, DiscoveryOptions): every room of the map drawn, entered or not --
## the user's deliberate exception to Discovery hiding an unentered room. Off, only what the catalogue maps. Set by
## DiscoveryController.apply_options(), which forgets the tiles when it changes.
var show_all: bool = false
## The HUD's palette (bind_palette()); null draws the default preset.
var palette: HudPalette = null
## The room being looked at, which the map is centred on unless it has been dragged, and the room
## the body stands in.
var centre: String = ""
var body: String = ""
## Opened up large (M), with squares `large_cell` pixels across: the HUD sets both, and the size.
var large: bool = false
## The large map's frame (FEAT.437; the dialogs review, page 7: "a restrained frame with location, Find, recenter and a
## clear exit; legend and view settings in one corner"): a strip along its top with the room looked at and its zone,
## Find a room…, Recenter while the map is dragged off the room, Map ▾ (the right-click menu's View and Map sections:
## the camera presets, Go through, Discovery mode) and Close. Shown only while the map is large; the corner map has none.
var frame := HBoxContainer.new()
var frame_place := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var find_button := Button.new()
var recentre_button := Button.new()
var map_button := Button.new()
var close_button := Button.new()
var large_cell: float = 0.0
## Which way the eyes look, as a compass bearing in radians clockwise from north, while the view is
## the character's own; NAN otherwise, and no arrow is drawn.
var heading: float = NAN
## How far each map is zoomed, as a multiple of its own square: the corner's and the large map's.
var corner_zoom: float = 1.0
var large_zoom: float = 1.0
## How far the map has been dragged from the room being looked at, in rooms, east as x and north as
## y. A double click or any move of the view brings it back to nothing.
var pan := Vector2.ZERO
## The group's members to mark (show_group()): each {"id", "name", "colour", "mapid", "follower"}, in the group's
## order, the player not among them; and MUME's id of the player's own room, 0 where the group does not say.
var group_members: Array[Dictionary] = []
var group_own: int = 0
## Where MUME's room id is on the map: (mapid: int) -> {"cell": Vector3i, "known": bool}, or {} for a room the
## map does not have. place_of(), the loaded map's, unless one is given (the tests').
var group_place: Callable
## How many times the group's marks changed and were drawn again for it: an identical list is not one.
var group_changes: int = 0
## What each room is drawn as, worked out once: the colour, which sides carry a road, whether a
## shop or a guild is there, what stands on each side and which sides are one-way exits.
var _cells: Dictionary[String, Dictionary] = {}
## The tiles drawn, by their place (x and y in tiles, z the level): their squares, and their lines.
var _tiles: Dictionary[Vector3i, Array] = {}
## The main level's tiles drawn behind another level, dimmed, by place as _tiles: kept apart from
## the main level's own tiles, which stand on the layers over them.
var _behind: Dictionary[Vector3i, Array] = {}
## The map's own square, before any zoom, that the tiles were made for: another -- a new size of
## window, the large map opened or shut -- lets them all go. A zoom keeps them, stretched.
var _tile_base: float = 0.0
## How long until a zoom has settled and the stretched tiles are drawn again; nothing while none is.
var _settle: float = 0.0
## Whether tiles in sight are still to be made, NEW_TILES a frame.
var _filling: bool = false
## Set while place() moves and sizes the map, so that the tiles are laid out once, for all of it.
var _placing: bool = false
## Per level of the map, the cells its rooms stand in: a drag keeps the middle within them. Worked
## out on the first drag after the map is shown.
var _extent: Dictionary[int, Rect2i] = {}
## The place names' candidates (PlaceLabels.candidates()), worked out when first asked for after the map is shown, from `registry`.
var _places: Array[Dictionary] = []
## The entrance arrows' ways in (PlaceLabels.entrances()), worked out when first drawn after the map is shown.
var _entrances: Array[Dictionary] = []
## FEAT.137 P5: the landmark registry whose labels the names are chosen from (LandmarkRegistry.read(), once per load), set by
## whoever calls show_map(); an empty one when not set, and the names are then the proper-named spaces' alone.
var registry: LandmarkRegistry = null
## The names last written by names_in_sight(), and the view they were written for: the middle of the
## map, its size and the square's, and the level. The marks are drawn again as the eyes turn, which
## moves no name.
var _written: Array[Dictionary] = []
var _written_for: Array = []
## The mapper's marks last worked out by marks_in_sight(), and the view they were worked out for.
var _marked: Array[Dictionary] = []
var _marked_for: Array = []
## The rooms worked out (look()) with a line to a room, by that room: drawn again when it is shown (reveal()).
var _lines_into: Dictionary[String, PackedStringArray] = {}
## The italic face for ACTION texts, made when first needed.
var _italic: FontVariation = null
var _dragging: bool = false
## Where the pointer was at the last step of a drag, in the map's own coordinates.
var _drag_at := Vector2.ZERO
## Where the right button went down, while it is held: a click opens the room menu when it is let go
## near there, as on the map, where a drag of it turns the camera instead.
var _right_at := Vector2.ZERO
var _right_down: bool = false
## The two layers the tiles stand on, whose origin is MMapper's cell (0, 0): moved as the view moves;
## and under them the two the main level's tiles stand on when drawn behind another level, dimmed.
var _ground := Node2D.new()
var _lines := Node2D.new()
var _behind_ground := Node2D.new()
var _behind_lines := Node2D.new()
var _marks := Marks.new()
## The SubViewport the four layers are drawn in, only in a frame after mark_stale(), and the texture
## that shows it under the marks.
var _cache := SubViewport.new()
var _cached := TextureRect.new()

## One layer of one tile: its squares and roads, or its walls, doors, one-ways, signs and letters.
class TilePart extends Node2D:
	var map: Minimap
	var place: Vector3i
	var lines: bool
	## The square's side it was drawn at; it is stretched to the one it is seen at.
	var step: float

	func _draw() -> void:
		map.draw_tile(self, place, lines, step)
		map.mark_stale()

## What is drawn over the map, over the whole of it: the body, the ghost, the arrow and the frame.
class Marks extends Control:
	func _init() -> void:
		name = "Marks"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var map := get_parent() as Minimap
		if map != null:
			map.draw_marks(self)

func _init() -> void:
	name = "Minimap"
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_ground.name = "Ground"
	_lines.name = "Lines"
	_behind_ground.name = "BehindGround"
	_behind_lines.name = "BehindLines"
	_cache.name = "Cache"
	_cache.transparent_bg = true
	_cache.disable_3d = true
	_cache.gui_disable_input = true
	_cache.size = Vector2i.ONE
	_cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	_cached.name = "Cached"
	_cached.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cached.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cached.texture = _cache.get_texture()
	var premultiplied := CanvasItemMaterial.new()
	premultiplied.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_cached.material = premultiplied
	for layer: Node2D in [_behind_ground, _behind_lines]:
		layer.modulate = ink(&"map_behind")
		layer.visible = false
		_cache.add_child(layer)
	_cache.add_child(_ground)
	_cache.add_child(_lines)
	add_child(_cache)
	add_child(_cached)
	add_child(_marks)
	build_frame()

## The large map's frame (see `frame`).
func build_frame() -> void:
	frame.name = "Frame"
	frame.visible = false
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_theme_constant_override("separation", 6)
	var ground := PanelContainer.new()
	ground.name = "FrameGround"
	ground.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.window_ground(ground, 6.0)
	frame_place.name = "Place"
	frame_place.clip_text = true
	frame_place.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	frame_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(frame_place)
	for part: Array in [[find_button, "Find", "Find a room…", func() -> void: find_requested.emit()],
			[recentre_button, "Recentre", "Recenter", recentre],
			[map_button, "MapMenu", "Map ▾", open_frame_menu]]:
		var button: Button = part[0]
		button.name = str(part[1])
		HudStyle.bare_button(button, str(part[2]), HudStyle.SMALL_SIZE)
		HudStyle.hit_floor(button)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(part[3] as Callable)
		frame.add_child(button)
	close_button.name = "Close"
	HudStyle.close_button(close_button)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(func() -> void: close_requested.emit())
	frame.add_child(close_button)
	ground.add_child(frame)
	add_child(ground)

## The frame's ground (the strip's panel), which holds the frame.
func frame_ground() -> PanelContainer:
	return frame.get_parent() as PanelContainer

## Map ▾: the right-click menu's View and Map sections, under the button (no room: the menu shows only those).
func open_frame_menu() -> void:
	room_menu_requested.emit("", map_button.get_global_transform_with_canvas() * Vector2(0.0, map_button.size.y))

## The frame's words and buttons for the map now: the room looked at and its zone, Recenter only while dragged off it.
func update_frame() -> void:
	var ground: PanelContainer = frame_ground()
	if ground == null:
		return
	ground.visible = large
	frame.visible = large
	if not large:
		return
	frame_place.text = place_words(centre)
	recentre_button.visible = pan != Vector2.ZERO
	ground.position = Vector2.ZERO
	ground.size = Vector2(size.x, 0.0)
	ground.reset_size()
	ground.size.x = size.x

## "The Prancing Pony · Bree": the room's name and its zone, "" for none.
func place_words(id: String) -> String:
	if source == null or not source.has(id):
		return ""
	var named: String = source.name_of(id)
	var zone: String = source.field(id, "area").strip_edges()
	return named if zone.is_empty() else "%s · %s" % [named, zone]

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not _placing:
		_settle = 0.0
		place_tiles()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"minimap")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	if _filling:
		place_tiles()
	if _settle > 0.0:
		_settle -= delta
		return
	if not refresh_tiles(REFRESH_TILES) and not _filling:
		set_process(false)

## Has the cache drawn again in this frame's drawing: something in it changed.
func mark_stale() -> void:
	_cache.render_target_update_mode = SubViewport.UPDATE_ONCE

## The layer the tiles are drawn on by name (Ground, Lines, BehindGround, BehindLines), in the cache: for the tests.
func layer(which: String) -> Node2D:
	return _cache.get_node_or_null(which) as Node2D

## Draws the seed map `map_data` with its overlay: the minimap's source is the seed itself (the identity pairing).
func show_map(map_data: MapCatalogue, visual_data: MapOverlay) -> void:
	show_source(MinimapSource.new(map_data, visual_data) if map_data != null else null)

## Draws what `grid` says: every cell, exit, name and mark from it alone (fact minimap.cell).
func show_source(grid: MinimapSource) -> void:
	source = grid
	_lines_into.clear()
	_cells.clear()
	_extent.clear()
	_places.clear()
	_entrances.clear()
	_written_for.clear()
	_marked_for.clear()
	pan = Vector2.ZERO
	forget_tiles()
	place_tiles()

## Takes the HUD's palette: from now on the minimap draws in it, and each change of it draws everything again.
func bind_palette(source: HudPalette) -> void:
	palette = source
	palette.changed.connect(restyle)
	restyle()

## The palette changed: every room's colour worked out again and every cached tile of both sizes drawn again.
func restyle() -> void:
	for layer_of: Node2D in [_behind_ground, _behind_lines]:
		layer_of.modulate = ink(&"map_behind")
	invalidate()
	mark_stale()
	queue_redraw()
	for child: Node in get_children():
		if child is CanvasItem:
			(child as CanvasItem).queue_redraw()

## A palette token's colour now: the bound palette's, or the live one's (HudStyle.ink()) before one is bound.
func ink(token: StringName) -> Color:
	return palette.colour(token) if palette != null else HudStyle.ink(self, token)

## The overlay changed what a room looks like; forget what was worked out from it.
func invalidate() -> void:
	_cells.clear()
	_extent.clear()
	_places.clear()
	_entrances.clear()
	_written_for.clear()
	_marked_for.clear()
	forget_tiles()
	place_tiles()

## Rooms Discovery mode has just shown, or whose ways a secret found has changed: each drawn again with
## the rooms beside it, whose walls and one-way arrows follow it, and the names and the levels' extents
## worked out again -- rather than every tile, which invalidate() lets go.
func reveal(ids: Array[String]) -> void:
	if source == null:
		return
	_extent.clear()
	# The candidates and the ways in do not hang on discovery (PlaceLabels.choose() asks it): only the names are written again.
	_written_for.clear()
	_marked_for.clear()
	for id: String in ids:
		if not source.has(id):
			continue
		var cell: Vector3i = source.cell(id)
		var near: Array[Vector3i] = [cell]
		for offset: Vector3i in MapPresentation.OFFSETS:
			near.append(cell + offset)
		for place: Vector3i in near:
			for other: String in source.rooms_at(place):
				_cells.erase(other)
			redraw_tile_of(place)
		# A line from afar waits for its far room: the rooms drawn with a line to here draw theirs again.
		for other: String in _lines_into.get(id, PackedStringArray()):
			_cells.erase(other)
			redraw_tile_of(source.cell(other))
	_marks.queue_redraw()

## Centres the map on the room being looked at, which forgets any drag, and marks the body's room.
func centre_on(view_id: String, body_id: String) -> void:
	if view_id == centre and body_id == body:
		return
	# A room that shares its cell with another is drawn there only while it is the one looked at or
	# the body's, so a change of either in such a cell needs that cell's tile drawn again.
	var redraw: Array[String] = [centre, body, view_id, body_id]
	if view_id != centre:
		pan = Vector2.ZERO
	centre = view_id
	body = body_id
	for id: String in redraw:
		if shares_cell(id):
			redraw_tile_of(source.cell(id))
	place_tiles()

## Stands the map in `rect`, in its corner or opened up large with squares `cell` pixels across, and
## lays its tiles out once for all of it: the HUD's way in. A size and a new kind of map given one
## after the other would lay out tiles for the one only to let them go for the other.
func place(rect: Rect2, open_large: bool, cell: float = 0.0) -> void:
	_placing = true
	position = rect.position
	size = rect.size
	_placing = false
	if open_large != large or not is_equal_approx(cell, large_cell):
		set_large(open_large, cell)
	else:
		place_tiles()

## Opens the map up large with squares `cell` pixels across, or puts it back in its corner, in the
## rectangle it has.
func set_large(on: bool, cell: float = 0.0) -> void:
	if on == large and is_equal_approx(cell, large_cell):
		return
	large = on
	large_cell = cell
	_settle = 0.0
	place_tiles()

## The compass needle left of the minimap, or inside the expanded map (HUD v1 round 3; the user, 2026-10-10: "replace with a usual N/S
## arrow (north needle) that rotates with where the camera is looking, both in FPS and non-FPS camera"): the way the
## camera looks is up, so the needle's north end points where north lies from there -- straight up looking north,
## to the left looking east. The map itself stays north up. The camera's bearing, clockwise from north in radians,
## comes every frame from the explorer (set_compass()); 0 until then.
class CompassIndicator extends Control:
	var map: Minimap

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if map != null:
			map.draw_needle(self, ThemeDB.fallback_font, size * 0.5)

var compass_indicator: Control
var compass_bearing: float = 0.0
const NEEDLE: float = 11.0
const NEEDLE_LARGE: float = 15.0

func set_compass(bearing: float) -> void:
	if is_nan(bearing) or absf(angle_difference(compass_bearing, bearing)) < 0.004:
		return
	compass_bearing = bearing
	_marks.queue_redraw()
	if compass_indicator != null:
		compass_indicator.queue_redraw()

## The needle's middle and its north end's direction on the screen, for the drawing and the tests.
func needle_axis() -> Array:
	var length: float = NEEDLE_LARGE if large else NEEDLE
	var middle := Vector2(size.x - length - 14.0, length + 14.0)
	var north := Vector2(-sin(compass_bearing), -cos(compass_bearing))
	return [middle, north, length]

func draw_needle(canvas: CanvasItem, font: Font, centre_at: Vector2 = Vector2.INF) -> void:
	var axis: Array = needle_axis()
	var middle: Vector2 = axis[0] if centre_at == Vector2.INF else centre_at
	var north: Vector2 = axis[1]
	var length: float = axis[2]
	var across := Vector2(-north.y, north.x) * length * 0.3
	canvas.draw_circle(middle, length + 3.0, Color(0.0, 0.0, 0.0, 0.35))
	canvas.draw_arc(middle, length + 3.0, 0.0, TAU, 24, Color(ink(&"map_north"), 0.45), 1.0, true)
	var tip_n: Vector2 = middle + north * length
	var tip_s: Vector2 = middle - north * length
	canvas.draw_colored_polygon(PackedVector2Array([tip_n, middle + across, middle - across]), ink(&"danger"))
	canvas.draw_colored_polygon(PackedVector2Array([tip_s, middle - across, middle + across]), ink(&"map_body"))
	canvas.draw_polyline(PackedVector2Array([tip_n, middle + across, tip_s, middle - across, tip_n]), Color(0, 0, 0, 0.8), 1.0, true)
	var letter: int = 10 if large else 8
	var at: Vector2 = middle + north * (length + 9.0)
	var lift: float = (font.get_ascent(letter) - font.get_descent(letter)) * 0.5
	canvas.draw_string_outline(font, at + Vector2(-letter, lift), "N", HORIZONTAL_ALIGNMENT_CENTER, letter * 2, letter, 3, ink(&"map_rim"))
	canvas.draw_string(font, at + Vector2(-letter, lift), "N", HORIZONTAL_ALIGNMENT_CENTER, letter * 2, letter, ink(&"map_north"))

## Points the arrow the way the eyes look, as a compass bearing in radians clockwise from north,
## or takes it away with NAN. Only the marks are drawn again.
func look_towards(bearing: float) -> void:
	if is_nan(bearing) and is_nan(heading):
		return
	if not is_nan(bearing) and not is_nan(heading) and absf(angle_difference(heading, bearing)) < 0.002:
		return
	heading = bearing
	_marks.queue_redraw()

## Drags the map by `pixels` on the screen, the land following the pointer: dragged to the right it
## shows more of the west, dragged down more of the north.
func pan_by(pixels: Vector2) -> void:
	var step: float = cell_size()
	if step > 0.0:
		set_pan(pan + Vector2(-pixels.x, pixels.y) / step)

## Puts the middle of the map `cells` rooms from the room being looked at, east as x and north as y,
## but no further than the level's rooms reach, or the main level's where it is drawn behind.
func set_pan(cells: Vector2) -> void:
	if source != null and source.has(centre):
		if _extent.is_empty():
			_extent = source.extents(Callable() if show_all else shows)
		var middle: Vector3i = source.cell(centre)
		var level: Rect2i = _extent.get(middle.z, Rect2i(middle.x, middle.y, 1, 1))
		if middle.z != MAIN_LEVEL and _extent.has(MAIN_LEVEL):
			level = level.merge(_extent[MAIN_LEVEL])
		cells.x = clampf(cells.x, float(level.position.x - middle.x), float(level.end.x - 1 - middle.x))
		cells.y = clampf(cells.y, float(level.position.y - middle.y), float(level.end.y - 1 - middle.y))
	if cells == pan:
		return
	pan = cells
	place_tiles()

## Brings the map back to the room being looked at.
func recentre() -> void:
	set_pan(Vector2.ZERO)

## How far the map in sight is zoomed: the corner's zoom or the large map's.
func zoom() -> float:
	return large_zoom if large else corner_zoom

## Zooms the map in sight by `factor` about its middle, over one in and under one out, within
## ZOOM_LEAST and ZOOM_MOST. The tiles in sight are stretched to the new size at once, those coming
## into sight drawn at it, and the stretched ones drawn again at it once the zoom has settled.
func zoom_by(factor: float) -> void:
	var next: float = clampf(zoom() * factor, ZOOM_LEAST, ZOOM_MOST)
	if is_equal_approx(next, zoom()):
		return
	if large:
		large_zoom = next
	else:
		corner_zoom = next
	_settle = ZOOM_SETTLE
	set_process(true)
	place_tiles()

## Ends a zoom at once: every stretched tile in sight is drawn again at the size it is seen at.
func settle_zoom() -> void:
	_settle = 0.0
	refresh_tiles(_tiles.size() + _behind.size())

## Draws again, at the size of square they are seen at, up to `most` of the tiles in sight that a
## zoom stretched, the nearest the middle first. True while any are left.
func refresh_tiles(most: int) -> bool:
	if not in_sight():
		return false
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var here := Vector2(middle.x / TILE, middle.y / TILE)
	# The tiles as [cache, place], the level in sight's and the main level's behind it alike.
	var stale: Array[Array] = []
	for cache: Dictionary[Vector3i, Array] in [_tiles, _behind]:
		for place: Vector3i in cache:
			var part: TilePart = cache[place][0]
			if part.visible and not is_equal_approx(part.step, step):
				stale.append([cache, place])
	stale.sort_custom(func(a: Array, b: Array) -> bool:
		var p: Vector3i = a[1]
		var q: Vector3i = b[1]
		return Vector2(p.x, p.y).distance_squared_to(here) < Vector2(q.x, q.y).distance_squared_to(here))
	for entry: Array in stale.slice(0, most):
		var place: Vector3i = entry[1]
		for part: TilePart in entry[0][place]:
			part.step = step
			part.position = tile_corner(place, step)
			part.scale = Vector2.ONE
			part.queue_redraw()
	return stale.size() > most

## The point of the map at the middle of the minimap, in MMapper's cells, x east and y north: the room
## being looked at, moved by the drag. A cell's square is centred on its whole numbers.
func focus() -> Vector2:
	var cell: Vector3i = source.cell(centre)
	return Vector2(cell.x, cell.y) + pan

## Keeps the tiles under the view: the layers moved so that the middle of the map is in the middle,
## every tile in sight -- and a room more each way, for the lines on its edges -- shown, and made if
## it has not been, NEW_TILES a frame, the level in sight's first and then the main level's behind
## it, the rest hidden, and the farthest let go once more than TILES_KEPT times those in sight are
## kept. A new size of the map's own square lets every tile go. The marks are drawn again every time.
func place_tiles() -> void:
	update_frame()
	_marks.queue_redraw()
	mark_stale()
	var pixels := Vector2i(maxi(1, ceili(size.x)), maxi(1, ceili(size.y)))
	if _cache.size != pixels:
		_cache.size = pixels
	_cached.size = Vector2(pixels)
	var shown: bool = in_sight()
	var level: int = source.cell(centre).z if shown else MAIN_LEVEL
	_ground.visible = shown
	_lines.visible = shown
	_behind_ground.visible = shown and level != MAIN_LEVEL
	_behind_lines.visible = _behind_ground.visible
	if not shown:
		return
	var step: float = cell_size()
	if step <= 0.0:
		return
	var base: float = step / zoom()
	if not is_equal_approx(base, _tile_base):
		forget_tiles()
		_tile_base = base
	var middle: Vector2 = focus()
	var origin: Vector2 = size * 0.5 + Vector2(-middle.x, middle.y) * step
	for layer: Node2D in [_ground, _lines, _behind_ground, _behind_lines]:
		layer.position = origin
	var half: Vector2 = size * 0.5 / step + Vector2.ONE
	var low := Vector2i(floori((middle.x - half.x) / TILE), floori((middle.y - half.y) / TILE))
	var high := Vector2i(floori((middle.x + half.x) / TILE), floori((middle.y + half.y) / TILE))
	var wanted: Dictionary[Vector3i, bool] = {}
	var wanted_behind: Dictionary[Vector3i, bool] = {}
	for ty: int in range(low.y, high.y + 1):
		for tx: int in range(low.x, high.x + 1):
			wanted[Vector3i(tx, ty, level)] = true
			if level != MAIN_LEVEL:
				wanted_behind[Vector3i(tx, ty, MAIN_LEVEL)] = true
	var here := Vector2(middle.x / TILE, middle.y / TILE)
	var missing: Array[Vector3i] = missing_tiles(_tiles, wanted, here)
	var missing_behind: Array[Vector3i] = missing_tiles(_behind, wanted_behind, here)
	var started: int = Time.get_ticks_usec()
	var made: int = 0
	for index: int in range(missing.size() + missing_behind.size()):
		if made >= NEW_TILES or (made > 0 and Time.get_ticks_usec() - started > NEW_TILES_USEC):
			break
		var behind: bool = index >= missing.size()
		var place: Vector3i = missing_behind[index - missing.size()] if behind else missing[index]
		# Its rooms worked out here, where the time can be counted, rather than as it is drawn.
		for y: int in range(place.y * TILE, (place.y + 1) * TILE):
			for x: int in range(place.x * TILE, (place.x + 1) * TILE):
				var id: String = drawn(Vector3i(x, y, place.z))
				if not id.is_empty():
					look(id)
		make_tile(place, step, behind)
		made += 1
	_filling = made < missing.size() + missing_behind.size()
	if _filling:
		set_process(true)
	# Each tile in sight stands where its cells are at this size of square, stretched from the size it
	# was drawn at; any so stretched is drawn again once the zoom settles (_process()).
	var stretched: bool = lay_out_tiles(_tiles, wanted, step)
	stretched = lay_out_tiles(_behind, wanted_behind, step) or stretched
	if stretched:
		set_process(true)
	let_go_tiles(_tiles, wanted, wanted.size() * TILES_KEPT, here, level)
	let_go_tiles(_behind, wanted_behind, wanted.size() * TILES_KEPT, here, MAIN_LEVEL)

## The tiles wanted that `cache` has not made yet, the nearest the middle (`here`, in tiles) first
## when there are more than a frame makes.
static func missing_tiles(cache: Dictionary[Vector3i, Array], wanted: Dictionary[Vector3i, bool], here: Vector2) -> Array[Vector3i]:
	var missing: Array[Vector3i] = []
	for place: Vector3i in wanted:
		if not cache.has(place):
			missing.append(place)
	if missing.size() > NEW_TILES:
		missing.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
			return Vector2(a.x, a.y).distance_squared_to(here) < Vector2(b.x, b.y).distance_squared_to(here))
	return missing

## Shows the tiles of `cache` in sight where their cells are, for squares `step` across, stretched from
## the size each was drawn at, and hides the rest. True when any in sight is stretched.
static func lay_out_tiles(cache: Dictionary[Vector3i, Array], wanted: Dictionary[Vector3i, bool], step: float) -> bool:
	var stretched: bool = false
	for place: Vector3i in cache:
		var in_sight: bool = wanted.has(place)
		for part: TilePart in cache[place]:
			part.visible = in_sight
			if not in_sight:
				continue
			var corner: Vector2 = tile_corner(place, step)
			if part.position != corner:
				part.position = corner
			var stretch := Vector2.ONE * (step / part.step)
			if part.scale != stretch:
				part.scale = stretch
			stretched = stretched or not is_equal_approx(part.step, step)
	return stretched

## Lets go the tiles of `cache` out of sight past the `kept` nearest, the farthest from `level` and
## from the middle (`here`, in tiles) first.
static func let_go_tiles(cache: Dictionary[Vector3i, Array], wanted: Dictionary[Vector3i, bool], kept: int, here: Vector2, level: int) -> void:
	if cache.size() <= kept:
		return
	var spare: Array[Vector3i] = []
	for place: Vector3i in cache:
		if not wanted.has(place):
			spare.append(place)
	spare.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return absf(a.z - level) * 1000.0 + Vector2(a.x, a.y).distance_to(here) > absf(b.z - level) * 1000.0 + Vector2(b.x, b.y).distance_to(here))
	for place: Vector3i in spare.slice(0, cache.size() - kept):
		for part: Node2D in cache[place]:
			part.queue_free()
		cache.erase(place)

## Makes the two layers of a tile, drawn for squares `step` across: the level in sight's, or with
## `behind` the main level's under it.
func make_tile(place: Vector3i, step: float, behind: bool = false) -> void:
	var parts: Array = []
	for layer: Node2D in ([_behind_ground, _behind_lines] if behind else [_ground, _lines]):
		var part := TilePart.new()
		part.map = self
		part.place = place
		part.lines = layer == _lines or layer == _behind_lines
		part.step = step
		part.position = tile_corner(place, step)
		layer.add_child(part)
		parts.append(part)
	if behind:
		_behind[place] = parts
	else:
		_tiles[place] = parts

## Where a tile stands among the others, on layers whose origin is MMapper's cell (0, 0), for squares
## `step` across: its north-west corner at its westmost cell's west edge and its northmost cell's
## north edge.
static func tile_corner(place: Vector3i, step: float) -> Vector2:
	return Vector2((place.x * TILE - 0.5) * step, -((place.y + 1) * TILE - 1 + 0.5) * step)

## Lets every drawn tile go, the main level's behind another too, to be drawn again as it comes into
## sight.
func forget_tiles() -> void:
	mark_stale()
	for cache: Dictionary[Vector3i, Array] in [_tiles, _behind]:
		for place: Vector3i in cache:
			for part: Node2D in cache[place]:
				part.queue_free()
		cache.clear()

## Draws again the tile a cell is in, where it has been drawn: on its own level, and for a cell of the
## main level behind another as well.
func redraw_tile_of(cell: Vector3i) -> void:
	var place := Vector3i(floori(float(cell.x) / TILE), floori(float(cell.y) / TILE), cell.z)
	for part: Node2D in _tiles.get(place, []) + _behind.get(place, []):
		part.queue_redraw()

## The tiles drawn, by place: for the tests.
func tiles() -> Dictionary[Vector3i, Array]:
	return _tiles

## The main level's tiles drawn behind another level, by place: for the tests.
func tiles_behind() -> Dictionary[Vector3i, Array]:
	return _behind

## Whether a room is being looked at on a map: the minimap has something to draw.
func in_sight() -> bool:
	return source != null and source.has(centre)

## Whether a room shares its cell with another.
func shares_cell(id: String) -> bool:
	if source == null or not source.has(id):
		return false
	return source.rooms_at(source.cell(id)).size() > 1

## The arrow, as a triangle in the map's own coordinates with its tip first, or nothing while no
## heading is given or the room the eyes are in is not in sight. It stands on the edge of the
## body's dot, or of the ghost's ring while a ghost is out, since the eyes are the ghost's then, and
## points out of it: north up, east to the right.
func view_arrow() -> PackedVector2Array:
	if is_nan(heading):
		return PackedVector2Array()
	var box: Rect2 = square(centre)
	if not box.has_area():
		return PackedVector2Array()
	var step: float = cell_size()
	var rim: float = maxf(2.0, step * 0.34) if centre == body else maxf(2.5, step * 0.4)
	var ahead := Vector2(sin(heading), -cos(heading))
	var side := Vector2(-ahead.y, ahead.x)
	var middle: Vector2 = box.get_center()
	var foot: Vector2 = middle + ahead * (rim + 0.5)
	return PackedVector2Array([middle + ahead * rim * 2.2, foot + side * rim * 0.6, foot - side * rim * 0.6])

## Where a room's square is drawn, in the map's own coordinates, or an empty rectangle when it is not
## on the part of the map in sight.
func square(id: String) -> Rect2:
	if not in_sight() or not source.has(id):
		return Rect2()
	var cell: Vector3i = source.cell(id)
	if cell.z != source.cell(centre).z:
		return Rect2()
	var step: float = cell_size()
	var middle: Vector2 = focus()
	# North up: map y grows northwards, the screen's grows downwards.
	var at: Vector2 = size * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
	var box := Rect2(at - Vector2.ONE * step * 0.5, Vector2.ONE * step)
	return box if box.intersects(Rect2(Vector2.ZERO, size)) else Rect2()

## The room drawn under a point of the map, in its own coordinates, or "" where there is none: the
## level in sight's, or where it has none there the main level's drawn behind it.
func room_at(point: Vector2) -> String:
	if not in_sight() or not Rect2(Vector2.ZERO, size).has_point(point):
		return ""
	var at: Vector2 = focus() + Vector2(point.x - size.x * 0.5, size.y * 0.5 - point.y) / cell_size()
	var level: int = source.cell(centre).z
	var id: String = drawn(Vector3i(roundi(at.x), roundi(at.y), level))
	if id.is_empty() and level != MAIN_LEVEL:
		id = drawn(Vector3i(roundi(at.x), roundi(at.y), MAIN_LEVEL))
	return id

## A square's side in pixels: the corner map's is a seventeenth of its side and the large map's what
## the HUD gave it, each times its zoom.
func cell_size() -> float:
	if large and large_cell > 0.0:
		return large_cell * large_zoom
	return minf(size.x, size.y) / float(RADIUS * 2 + 1) * corner_zoom

## How many rooms are in sight each way from the middle, east and west as x, north and south as y:
## as many as reach the map's edges, the last ones cut there -- RADIUS in the corner at its own size.
func reach() -> Vector2i:
	var step: float = cell_size()
	if step <= 0.0:
		return Vector2i(RADIUS, RADIUS)
	# A hair under, so that the corner's seventeen squares, which fit exactly, are not taken for more.
	return Vector2i(maxi(1, ceili((size.x / step - 1.0) * 0.5 - 0.001)), maxi(1, ceili((size.y / step - 1.0) * 0.5 - 0.001)))

func look(id: String) -> Dictionary:
	if _cells.has(id):
		return _cells[id]
	var terrain: String = source.field(id, "terrain", "FIELD")
	var colour: Color = source.ground_colour(id, str(MapRoomView.COLORS.get(terrain, "73796c")))
	var roads: Array[bool] = []
	for side: String in MapPresentation.SIDES:
		roads.append(source.road(id, side))
	var flags: Array = source.flags(id, "mobflag")
	var record: Dictionary = {
		# The land lighter than the 3D ground, water in its own blues: squares this small need
		# contrast more than mood.
		"colour": ink(WATER_TOKENS[terrain]) if WATER_TOKENS.has(terrain) else colour.lightened(0.22),
		"roads": roads,
		"shop": flags.any(func(flag: Variant) -> bool: return str(flag) in SHOP_FLAGS),
		"guild": flags.any(func(flag: Variant) -> bool: return str(flag) in GUILD_FLAGS),
		"edges": edges(id),
		"one_way": one_ways(id),
		"links": source.links(id),
		"up": MapPresentation.visible_exit(source.exits_of(id).get("up", {})),
		"down": MapPresentation.visible_exit(source.exits_of(id).get("down", {})),
	}
	for link: Dictionary in record["links"]:
		if not _lines_into.has(link["to"]):
			_lines_into[link["to"]] = PackedStringArray()
		if not id in _lines_into[link["to"]]:
			_lines_into[link["to"]].append(id)
	_cells[id] = record
	return record

## What stands on each side of a room, west, north, east and south: EDGE_WALL where neither this
## room nor the one next to it has an exit across that side, EDGE_DOOR where either has a door
## there, and EDGE_OPEN otherwise. The neighbour counts only through an exit that leads back
## here, so both rooms work a shared side out alike and it can be drawn once. A secret door is
## drawn as a door: the map knows it, and this is the map.
func edges(id: String) -> Array[int]:
	var result: Array[int] = []
	var exits: Dictionary = source.exits_of(id)
	var cell: Vector3i = source.cell(id)
	for side: int in range(4):
		var entry: Dictionary = exits.get(MapPresentation.SIDES[side], {})
		if source.secret_unknown(id, MapPresentation.SIDES[side]):
			result.append(EDGE_WALL)
			continue
		var open: bool = MapPresentation.visible_exit(entry)
		var door: bool = open and "DOOR" in entry.get("flags", [])
		var back: String = MapPresentation.SIDES[(side + 2) % 4]
		for neighbour: String in source.rooms_at(cell + MapPresentation.OFFSETS[side]):
			if not shows(neighbour): continue
			var other: Dictionary = source.exits_of(neighbour).get(back, {})
			if MapPresentation.visible_exit(other) and id in other.get("outgoing", []):
				open = true
				door = door or "DOOR" in other.get("flags", [])
		result.append(EDGE_DOOR if door else (EDGE_OPEN if open else EDGE_WALL))
	return result

## Which of a room's four sides are one-way exits: an exit whose destination has no exit back. Where
## the map gives an exit several rooms, the one a step takes (MapPresentation.step_target()): a stray
## destination beside the true one does not make the exit one way. None on a way that leads at random or by MUME's
## own rule, and none in a maze's room (MapPresentation.says_one_way(), as the warnings on the floor).
func one_ways(id: String) -> Array[bool]:
	var result: Array[bool] = []
	for side: String in MapPresentation.SIDES:
		var taken: String = source.step_target(id, side)
		result.append(not taken.is_empty() and source.one_way(id, side, taken))
	return result

## Adds a room's wall, door and one-way strokes to `into`, for its square centred at `half` with
## sides `step` long: "walls", "ticks" and "seams" (the open sides) are pairs of points for
## draw_multiline(), "arrows" the triangles, and "stems" the short strokes behind them. A side two
## rooms share is taken from one of them only, the west or north one of its two sides, so the room
## to the east or south of a filled cell leaves that side to it.
func room_strokes(record: Dictionary, cell: Vector3i, half: Vector2, step: float, into: Dictionary) -> void:
	var sides: Array = record["edges"]
	var one_way: Array = record["one_way"]
	for side: int in range(4):
		var towards: Vector3i = MapPresentation.OFFSETS[side]
		var out := Vector2(towards.x, -towards.y)
		var across := Vector2(-out.y, out.x)
		var edge: Vector2 = half + out * step * 0.5
		var shared: bool = side >= 2 and not drawn(cell + towards).is_empty()
		if not shared and sides[side] == EDGE_OPEN:
			into["seams"].append(edge - across * step * 0.5)
			into["seams"].append(edge + across * step * 0.5)
		elif not shared:
			into["walls"].append(edge - across * step * 0.5)
			into["walls"].append(edge + across * step * 0.5)
			if sides[side] == EDGE_DOOR:
				into["ticks"].append(edge - out * step * 0.2)
				into["ticks"].append(edge + out * step * 0.2)
		if one_way[side]:
			# The tip stops on the room's own side, so two rooms whose one-way exits face
			# each other meet point to point instead of overlapping.
			into["stems"].append(half + out * step * 0.08)
			into["stems"].append(half + out * step * 0.26)
			into["arrows"].append(PackedVector2Array([half + out * step * 0.5,
				half + out * step * 0.22 + across * step * 0.15, half + out * step * 0.22 - across * step * 0.15]))
	for link: Dictionary in record.get("links", []):
		link_strokes(link, cell, half, step, into)

## Where a line leaves or comes into a room by `side`, in a square centred at `half`: the middle of that side, or
## for a way up or down its sign in the corner; and which way out of the room that is.
static func link_end(side: String, half: Vector2, step: float) -> Array:
	if side == "up" or side == "down":
		var at: Vector2 = sign_centre(side, half, step)
		return [at, (at - half).normalized()]
	var towards: Vector3i = MapPresentation.OFFSETS[MapPresentation.SIDES.find(side)]
	var out := Vector2(towards.x, -towards.y)
	return [half + out * step * 0.5, out]

## Adds one of a room's lines (MinimapSource.links()) to `into`: "links" pairs of points for the line, "link_arrows"
## the arrowhead at the far end of a one-way, "stubs" pairs for a way to another level and "stub_dots" their ends.
## A line waits for its far room to be shown; a two-way is drawn from both ends alike, in a solid ink, so whichever
## end's tile is in sight draws it and the two never darken each other.
func link_strokes(link: Dictionary, cell: Vector3i, half: Vector2, step: float, into: Dictionary) -> void:
	var start: Array = link_end(link["side"], half, step)
	var from: Vector2 = start[0]
	var out: Vector2 = start[1]
	if link["level"]:
		var tip: Vector2 = from + out * step * 0.45
		into["stubs"].append(from)
		into["stubs"].append(tip)
		into["stub_dots"].append(tip)
		return
	if not shows(link["to"]):
		return
	var there: Vector3i = source.cell(link["to"])
	var far: Vector2 = half + Vector2(there.x - cell.x, cell.y - there.y) * step
	var finish: Array = link_end(link["back"], far, step)
	var to: Vector2 = finish[0]
	var bend: float = step * 0.25
	var points := PackedVector2Array([from, from + out * bend, to + (finish[1] as Vector2) * bend, to])
	if link["side"] == "up" or link["side"] == "down":
		points = PackedVector2Array([from, to])
	for i: int in range(points.size() - 1):
		into["links"].append(points[i])
		into["links"].append(points[i + 1])
	if link["one_way"]:
		var last: Vector2 = points[points.size() - 2]
		var ahead: Vector2 = (to - last).normalized()
		var across := Vector2(-ahead.y, ahead.x)
		into["link_arrows"].append(PackedVector2Array([to, to - ahead * step * 0.28 + across * step * 0.15,
			to - ahead * step * 0.28 - across * step * 0.15]))

## Empty lists for room_strokes() to fill.
static func no_strokes() -> Dictionary:
	var arrows: Array[PackedVector2Array] = []
	var link_arrows: Array[PackedVector2Array] = []
	return {"walls": PackedVector2Array(), "seams": PackedVector2Array(), "ticks": PackedVector2Array(),
		"stems": PackedVector2Array(), "arrows": arrows, "links": PackedVector2Array(), "link_arrows": link_arrows,
		"stubs": PackedVector2Array(), "stub_dots": PackedVector2Array()}

## The strokes of the rooms in sight, in the map's own coordinates, worked out as the tiles work
## them out: for the tests, which cannot see what a tile drew.
func strokes() -> Dictionary:
	var result: Dictionary = no_strokes()
	if not in_sight():
		return result
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var level: int = source.cell(centre).z
	var half: Vector2 = size * 0.5 / step
	for y: int in range(floori(middle.y - half.y), ceili(middle.y + half.y) + 1):
		for x: int in range(floori(middle.x - half.x), ceili(middle.x + half.x) + 1):
			var cell := Vector3i(x, y, level)
			var id: String = drawn(cell)
			if id.is_empty():
				continue
			var at: Vector2 = size * 0.5 + Vector2(x - middle.x, middle.y - y) * step
			if Rect2(at - Vector2.ONE * step * 0.5, Vector2.ONE * step).intersects(Rect2(Vector2.ZERO, size)):
				room_strokes(look(id), cell, at, step, result)
	return result

## Whether room `id` is drawn on the minimap: mapped (Discovery mode: entered), or any room with show_all.
func shows(id: String) -> bool:
	return source != null and source.shown(id, show_all)

## The room drawn in a cell: the body's or the one being looked at when either is there,
## otherwise the first, or "" for an empty cell.
func drawn(cell: Vector3i) -> String:
	var here: Array = source.rooms_at(cell)
	here = here.filter(shows)
	if here.is_empty():
		return ""
	if centre in here:
		return centre
	if body in here:
		return body
	return str(here[0])

# -- Drawing -----------------------------------------------------------------------------------------

## In its corner only the map itself is drawn, on no panel (the user, 2026-10-10: "Minimap could in theory also be
## transparent? Or almost transparent. Just the actual map be drawn"); opened up large (M) it has its ground, as a
## window over the world.
func _draw() -> void:
	if large:
		draw_rect(Rect2(Vector2.ZERO, size), ink(&"map_ground"))

## One layer of the tile at `place`, in the tile's own coordinates, for squares `step` across: the
## squares with their colours and roads, or over every square the walls, doors and one-ways, then the
## signs for ways up and down and the shops' and guilds' letters.
func draw_tile(canvas: CanvasItem, place: Vector3i, lines: bool, step: float) -> void:
	if source == null:
		return
	var west: int = place.x * TILE
	var north: int = (place.y + 1) * TILE - 1
	var marks: Dictionary = no_strokes()
	var signs: Array[Array] = []
	for y: int in range(north, north - TILE, -1):
		for x: int in range(west, west + TILE):
			var cell := Vector3i(x, y, place.z)
			var id: String = drawn(cell)
			if id.is_empty():
				continue
			var box := Rect2(Vector2(x - west, north - y) * step, Vector2.ONE * step)
			var half: Vector2 = box.get_center()
			var record: Dictionary = look(id)
			if lines:
				room_strokes(record, cell, half, step, marks)
				if record["up"] or record["down"] or not initial(record).is_empty():
					signs.append([half, record])
				continue
			canvas.draw_rect(box, record["colour"])
			var roads: Array = record["roads"]
			for side: int in range(4):
				if not roads[side]:
					continue
				var towards: Vector3i = MapPresentation.OFFSETS[side]
				canvas.draw_line(half, half + Vector2(towards.x, -towards.y) * step * 0.5, ink(&"map_road"), maxf(1.0, step * 0.22))
	if not lines:
		return
	var thin: float = maxf(1.5, step * 0.13)
	var fine: float = maxf(1.0, step * 0.08)
	var line_ink: Color = exit_line_ink()
	if not marks["links"].is_empty():
		canvas.draw_multiline(marks["links"], line_ink, fine, true)
	for arrow: PackedVector2Array in marks["link_arrows"]:
		canvas.draw_colored_polygon(arrow, Color(ink(&"map_one_way"), 1.0))
	if not marks["stubs"].is_empty():
		canvas.draw_multiline(marks["stubs"], line_ink, fine, true)
	for dot: Vector2 in marks["stub_dots"]:
		canvas.draw_circle(dot, maxf(1.5, step * 0.09), line_ink)
	if not marks["seams"].is_empty():
		canvas.draw_multiline(marks["seams"], ink(&"map_seam"), 1.0)
	if not marks["walls"].is_empty():
		canvas.draw_multiline(marks["walls"], ink(&"map_wall"), thin)
	if not marks["ticks"].is_empty():
		canvas.draw_multiline(marks["ticks"], ink(&"map_wall"), thin)
	if not marks["stems"].is_empty():
		canvas.draw_multiline(marks["stems"], ink(&"map_one_way"), thin)
	for arrow: PackedVector2Array in marks["arrows"]:
		canvas.draw_colored_polygon(arrow, ink(&"map_one_way"))
	var font: Font = get_theme_default_font()
	var ring: float = maxf(2.5, step * 0.16)
	var pen: float = maxf(1.0, step * 0.07)
	var letter: int = maxi(8, roundi(step * 0.55))
	for sign: Array in signs:
		var half: Vector2 = sign[0]
		var record: Dictionary = sign[1]
		if record["up"]:
			var up: Vector2 = sign_centre("up", half, step)
			canvas.draw_arc(up, ring, 0.0, TAU, 16, ink(&"map_wall"), pen, true)
			canvas.draw_circle(up, maxf(0.9, ring * 0.32), ink(&"map_wall"))
		if record["down"]:
			var down: Vector2 = sign_centre("down", half, step)
			var reach_of: float = ring * 0.7
			canvas.draw_arc(down, ring, 0.0, TAU, 16, ink(&"map_wall"), pen, true)
			canvas.draw_line(down - Vector2(reach_of, reach_of), down + Vector2(reach_of, reach_of), ink(&"map_wall"), pen, true)
			canvas.draw_line(down + Vector2(-reach_of, reach_of), down + Vector2(reach_of, -reach_of), ink(&"map_wall"), pen, true)
		var text: String = initial(record)
		if not text.is_empty():
			var baseline := Vector2(half.x - step * 0.5, half.y + (font.get_ascent(letter) - font.get_descent(letter)) * 0.5)
			canvas.draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, step, letter, 2, ink(&"map_rim"))
			canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, step, letter, ink(&"map_shop") if record["shop"] else ink(&"map_guild"))

## Where a way's sign stands in a square centred at `half`: a way up in the top right corner, a way
## down in the bottom left, as MMapper puts them, clear of the roads, the one-ways and the letter.
static func sign_centre(way: String, half: Vector2, step: float) -> Vector2:
	return half + (Vector2(0.29, -0.29) if way == "up" else Vector2(-0.29, 0.29)) * step

## The letter a room is marked with: S for a shop, G for a guild, or "" for neither. A shop that is a
## guild as well is a shop.
static func initial(record: Dictionary) -> String:
	return "S" if record.get("shop", false) else ("G" if record.get("guild", false) else "")

## The marks over the map: the body's dot, the ghost's ring, the arrow with a dark rim under its
## fill, so that it reads on the palest square as the dots do, the N, and the frame.
func draw_marks(canvas: CanvasItem) -> void:
	if in_sight():
		var step: float = cell_size()
		var font: Font = get_theme_default_font()
		var type: int = name_size()
		# The group's names first, to leave out a space's name one of them would be written across.
		var marks: Array[Dictionary] = group_marks()
		var labels: Array[Dictionary] = group_labels_in_sight(marks, font, type)
		draw_entrances(canvas)
		for entry: Dictionary in names_in_sight():
			var box: Rect2 = entry["box"]
			if labels.any(func(label: Dictionary) -> bool: return (label["box"] as Rect2).intersects(box)):
				continue
			var style: StringName = entry["style"]
			var letter: int = name_type(style)
			var baseline := Vector2(box.position.x, box.get_center().y + (font.get_ascent(letter) - font.get_descent(letter)) * 0.5)
			canvas.draw_string_outline(font, baseline, entry["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, letter, name_rim(style), ink(&"map_rim"))
			canvas.draw_string(font, baseline, entry["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, letter, name_ink(style))
		draw_map_marks(canvas, font, labels)
		# Under the player's own marks, which nothing covers.
		draw_group(canvas, font, type, marks, labels)
		var body_box: Rect2 = square(body)
		if body_box.has_area():
			canvas.draw_circle(body_box.get_center(), maxf(2.0, step * 0.34), ink(&"map_body"))
			canvas.draw_arc(body_box.get_center(), maxf(2.0, step * 0.34), 0.0, TAU, 16, Color(0, 0, 0, 0.9), 1.5, true)
		var ghost_box: Rect2 = square(centre) if body != centre else Rect2()
		if ghost_box.has_area():
			canvas.draw_arc(ghost_box.get_center(), maxf(2.5, step * 0.4), 0.0, TAU, 16, ink(&"map_ghost"), 2.0, true)
		var arrow: PackedVector2Array = view_arrow()
		if not arrow.is_empty():
			var rim: PackedVector2Array = arrow.duplicate()
			rim.append(arrow[0])
			canvas.draw_polyline(rim, Color(0, 0, 0, 0.9), 2.0, true)
			canvas.draw_colored_polygon(arrow, ink(&"map_body") if centre == body else ink(&"map_ghost"))
		if large:
			draw_needle(canvas, font)
	if large:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), ink(&"outline"), false, 1.0)

# -- The group (TODO 12.4) ---------------------------------------------------------------------------

## A member's dot and a follower's, as shares of the square, and the least each is in pixels.
const GROUP_DOT: float = 0.30
const GROUP_FOLLOWER: float = 0.20
const GROUP_DOT_LEAST: float = 3.0
const GROUP_FOLLOWER_LEAST: float = 2.0
## How far apart the dots of members sharing a room stand, in squares.
const GROUP_FAN: float = 0.36
## How much smaller a dot on another level is.
const GROUP_OTHER_LEVEL: float = 0.8
## A name longer than this is cut, and ends in an ellipsis.
const GROUP_NAME_LONGEST: int = 9
## The arrowhead for a member off the map: its length in squares, and in pixels at least and at most.
const GROUP_ARROW: float = 0.75
const GROUP_ARROW_LEAST: float = 9.0
const GROUP_ARROW_MOST: float = 16.0
const GROUP_RIM := Color(0.0, 0.0, 0.0, 0.9)
## The one who leads (a member's "leader", GroupState.map_marks(); TODO 12.9): the dot this much larger, and a thin
## ring in the title colour this far outside it.
const GROUP_LEADER: float = 1.25
const GROUP_LEADER_RING: float = 2.5
const GROUP_LEADER_COLOUR := Color(0.878, 0.788, 0.541, 0.95)

## Marks the group: `members` as GroupState.map_marks() gives them, `own` MUME's id of the player's room. Whether
## anything changed; the same list again draws nothing.
func show_group(members: Array[Dictionary], own: int = 0) -> bool:
	if own == group_own and members == group_members:
		return false
	group_members = members.duplicate(true)
	group_own = own
	group_changes += 1
	_marks.queue_redraw()
	return true

## Where the minimap has MUME's room `mapid` (group_place's default): its cell, and whether Discovery mode lets
## the room be shown; {} for a room the map does not have.
func place_of(mapid: int) -> Dictionary:
	if source == null:
		return {}
	var room: String = source.room_of_server(mapid)
	if room.is_empty():
		return {}
	return {"cell": source.cell(room), "known": shows(room)}

## The group's marks on the map as it is in sight (group_marks_for()), or none without a map.
func group_marks() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if group_members.is_empty() or not in_sight():
		return none
	var view: Dictionary = {"size": size, "step": cell_size(), "middle": focus(), "level": source.cell(centre).z,
		"own": group_own}
	if source.has(body):
		view["body"] = source.cell(body)
	return group_marks_for(group_members, view, group_place if group_place.is_valid() else place_of)

## The marks for `members`, one a room, in the map's own pixels. `view` is {"size": the map's, "step": a square's
## side, "middle": the cell at the map's middle (x east, y north), "level": the level in sight, "own": MUME's id of
## the player's room or 0, "body": the player's cell, where known}; `place` as group_place. Left out: a member with
## no room id, one the map does not have, one in the player's room, and one in a room Discovery mode hides. Each is
##   {"kind": "dot", "at", "cell", "level": -1, 0 or 1 against the level in sight, "ids", "names": [{"text",
##    "colour"}], "dots": [{"id", "at", "radius", "colour", "follower", "leader"}], "label": "left" or "right"}
## for a room in sight, or for one outside it
##   {"kind": "arrow", "at", "cell", "level", "ids", "names", "side": "north", "east", "south" or "west",
##    "towards": the unit vector, "points": the arrowhead with its tip first, "colour": the first member's}.
static func group_marks_for(members: Array[Dictionary], view: Dictionary, place: Callable) -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	var extent: Vector2 = view["size"]
	var step: float = view["step"]
	var middle: Vector2 = view["middle"]
	var level: int = view["level"]
	var own: int = int(view.get("own", 0))
	var by_cell: Dictionary[Vector3i, Array] = {}
	for member: Dictionary in members:
		var mapid: int = int(member.get("mapid", 0))
		if mapid <= 0 or (own > 0 and mapid == own):
			continue
		var where: Dictionary = place.call(mapid)
		if where.is_empty() or not bool(where.get("known", true)):
			continue
		var cell: Vector3i = where["cell"]
		if view.get("body") is Vector3i and cell == view["body"]:
			continue
		if not by_cell.has(cell):
			by_cell[cell] = []
		by_cell[cell].append(member)
	var frame := Rect2(Vector2.ZERO, extent)
	for cell: Vector3i in by_cell:
		var here: Array = by_cell[cell]
		var at: Vector2 = extent * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
		var above: int = signi(cell.z - level)
		var mark: Dictionary = {"at": at, "cell": cell, "level": above, "ids": [], "names": []}
		for member: Dictionary in here:
			var text: String = str(member.get("name", ""))
			if text.length() > GROUP_NAME_LONGEST:
				text = text.left(GROUP_NAME_LONGEST - 1).strip_edges() + "…"
			mark["ids"].append(int(member.get("id", 0)))
			mark["names"].append({"text": text, "colour": member.get("colour", HudStyle.fade(1.0))})
		if frame.grow(-step * 0.3).has_point(at):
			var dots: Array[Dictionary] = []
			for index: int in range(here.size()):
				var member: Dictionary = here[index]
				var follower: bool = bool(member.get("follower", false))
				var radius: float = maxf(GROUP_FOLLOWER_LEAST, step * GROUP_FOLLOWER) if follower else maxf(GROUP_DOT_LEAST, step * GROUP_DOT)
				var leads: bool = bool(member.get("leader", false))
				dots.append({"id": int(member.get("id", 0)),
					"radius": radius * (GROUP_OTHER_LEVEL if above != 0 else 1.0) * (GROUP_LEADER if leads else 1.0),
					"at": at + Vector2((index - (here.size() - 1) * 0.5) * step * GROUP_FAN, 0.0),
					"colour": member.get("colour", HudStyle.fade(1.0)), "follower": follower, "leader": leads})
			mark["kind"] = "dot"
			mark["dots"] = dots
			# The name on the side away from the map's middle, where the player's own mark usually is.
			mark["label"] = "left" if at.x < extent.x * 0.5 else "right"
		else:
			var length: float = clampf(step * GROUP_ARROW, GROUP_ARROW_LEAST, GROUP_ARROW_MOST)
			var towards: Vector2 = (at - extent * 0.5).normalized()
			var half: Vector2 = extent * 0.5 - Vector2.ONE * (length * 0.5 + 3.0)
			var along_x: float = half.x / absf(towards.x) if not is_zero_approx(towards.x) else INF
			var along_y: float = half.y / absf(towards.y) if not is_zero_approx(towards.y) else INF
			var point: Vector2 = extent * 0.5 + towards * minf(along_x, along_y)
			var across := Vector2(-towards.y, towards.x) * length * 0.45
			mark["kind"] = "arrow"
			mark["at"] = point
			mark["towards"] = towards
			if along_x <= along_y:
				mark["side"] = "east" if towards.x > 0.0 else "west"
			else:
				mark["side"] = "south" if towards.y > 0.0 else "north"
			mark["points"] = PackedVector2Array([point + towards * length * 0.5, point - towards * length * 0.5 + across,
				point - towards * length * 0.5 - across])
			mark["colour"] = (here[0] as Dictionary).get("colour", HudStyle.fade(1.0))
		marks.append(mark)
	return marks

## Where the marks' names are written: each {"text", "colour", "box"}, the names of one mark one under the other,
## beside its dots or on the inner side of its arrowhead, moved to stay inside `frame` and off the names already
## written. `width_of` gives a text's width in the type they are written in, `line` a line's height.
static func group_labels(marks: Array[Dictionary], frame: Rect2, line: float, width_of: Callable) -> Array[Dictionary]:
	var labels: Array[Dictionary] = []
	for mark: Dictionary in marks:
		var names: Array = mark["names"]
		var widest: float = 0.0
		for entry: Dictionary in names:
			widest = maxf(widest, float(width_of.call(entry["text"])))
		var block := Vector2(widest, line * names.size())
		var at: Vector2 = mark["at"]
		var corner: Vector2
		var right_aligned: bool = false
		if mark["kind"] == "dot":
			var dots: Array = mark["dots"]
			var low: float = (dots[0]["at"] as Vector2).x - float(dots[0]["radius"]) - 3.0
			var high: float = (dots[dots.size() - 1]["at"] as Vector2).x + float(dots[dots.size() - 1]["radius"]) + 3.0
			right_aligned = mark["label"] == "left"
			# The other side where this one has no room for it.
			if right_aligned and low - block.x < frame.position.x:
				right_aligned = false
			elif not right_aligned and high + block.x > frame.end.x:
				right_aligned = true
			corner = Vector2(low - block.x if right_aligned else high, at.y - block.y * 0.5)
		else:
			var points: PackedVector2Array = mark["points"]
			var reach: Rect2 = Rect2(points[0], Vector2.ZERO).expand(points[1]).expand(points[2])
			match str(mark["side"]):
				"east":
					right_aligned = true
					corner = Vector2(reach.position.x - 3.0 - block.x, at.y - block.y * 0.5)
				"west":
					corner = Vector2(reach.end.x + 3.0, at.y - block.y * 0.5)
				"north":
					corner = Vector2(at.x - block.x * 0.5, reach.end.y + 1.0)
				_:
					corner = Vector2(at.x - block.x * 0.5, reach.position.y - 1.0 - block.y)
		corner.x = clampf(corner.x, frame.position.x + 2.0, maxf(frame.position.x + 2.0, frame.end.x - 2.0 - block.x))
		corner.y = clampf(corner.y, frame.position.y + 2.0, maxf(frame.position.y + 2.0, frame.end.y - 2.0 - block.y))
		# Off the names already written: down a line at a time, then up from where it stood.
		var box := Rect2(corner, block)
		for attempt: int in range(1, 9):
			if not labels.any(func(other: Dictionary) -> bool: return (other["box"] as Rect2).intersects(box)):
				break
			var shift: float = line * floorf((attempt + 1) * 0.5) * (1.0 if attempt % 2 == 1 else -1.0)
			box.position.y = clampf(corner.y + shift, frame.position.y + 2.0, maxf(frame.position.y + 2.0, frame.end.y - 2.0 - block.y))
		for index: int in range(names.size()):
			var entry: Dictionary = names[index]
			var width: float = float(width_of.call(entry["text"]))
			labels.append({"text": entry["text"], "colour": entry["colour"],
				"box": Rect2(box.position.x + (block.x - width if right_aligned else 0.0), box.position.y + line * index, width, line)})
	return labels

## The marks' names as they are written on the map in sight (group_labels()), in the type the spaces' names have.
func group_labels_in_sight(marks: Array[Dictionary], font: Font, type: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if marks.is_empty():
		return none
	var width_of: Callable = func(text: String) -> float: return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
	return group_labels(marks, Rect2(Vector2.ZERO, size), type + 2.0, width_of)

## Draws the group's marks: the arrowheads and the dots over a dark rim, as the player's dot has one, then the names.
func draw_group(canvas: CanvasItem, font: Font, type: int, marks: Array[Dictionary], labels: Array[Dictionary]) -> void:
	if marks.is_empty():
		return
	var step: float = cell_size()
	for mark: Dictionary in marks:
		if mark["kind"] == "arrow":
			var points: PackedVector2Array = mark["points"]
			var rim: PackedVector2Array = points.duplicate()
			rim.append(points[0])
			canvas.draw_colored_polygon(points, mark["colour"])
			canvas.draw_polyline(rim, GROUP_RIM, 1.5, true)
			continue
		for dot: Dictionary in mark["dots"]:
			var at: Vector2 = dot["at"]
			var radius: float = dot["radius"]
			if int(mark["level"]) != 0:
				# A small triangle over the dot for a level above, under it for one below.
				var way: float = -1.0 if int(mark["level"]) > 0 else 1.0
				var tall: float = maxf(3.5, step * 0.24)
				var foot: Vector2 = at + Vector2(0.0, way * (radius + 1.5))
				var sign: PackedVector2Array = [foot + Vector2(0.0, way * tall), foot + Vector2(tall * 0.75, 0.0), foot - Vector2(tall * 0.75, 0.0)]
				var sign_rim: PackedVector2Array = sign.duplicate()
				sign_rim.append(sign[0])
				canvas.draw_colored_polygon(sign, dot["colour"])
				canvas.draw_polyline(sign_rim, GROUP_RIM, 1.0, true)
			canvas.draw_circle(at, radius, dot["colour"])
			canvas.draw_arc(at, radius, 0.0, TAU, 16, GROUP_RIM, 1.2, true)
			if bool(dot.get("leader", false)):
				canvas.draw_arc(at, radius + GROUP_LEADER_RING, 0.0, TAU, 24, ink(&"map_leader"), 1.0, true)
	for label: Dictionary in labels:
		var box: Rect2 = label["box"]
		var baseline := Vector2(box.position.x, box.get_center().y + (font.get_ascent(type) - font.get_descent(type)) * 0.5)
		canvas.draw_string_outline(font, baseline, label["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, type, 4, GROUP_RIM)
		canvas.draw_string(font, baseline, label["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, type, (label["colour"] as Color).lightened(0.3))

# -- The spaces' names --------------------------------------------------------------------------------

## The type the spaces' names are written in, in pixels: small in the corner, a little larger on the
## large map, and never growing with the squares.
func name_size() -> int:
	return 11 if large else 9

## FEAT.137 P5 (the user's look, 2026-10-29): a region's name (PlaceLabels.style_of()) larger than a town's, a notable room's
## smaller; the type in pixels.
func name_type(style: StringName) -> int:
	match style:
		&"region":
			return name_size() + 3
		&"notable":
			return name_size() - 1
	return name_size()

## A region's name brighter, over a wider dark rim, so it reads on the land; a notable room's lighter and cooler than a town's.
func name_ink(style: StringName) -> Color:
	var base: Color = ink(&"map_name")
	match style:
		&"region":
			return Color(base.lightened(0.45), 1.0)
		&"notable":
			return Color(base.lerp(NOTABLE_TINT, 0.55), base.a * 0.9)
	return base

## The width of the dark rim round a name, in pixels: a region's wider, to read on the land.
static func name_rim(style: StringName) -> int:
	return 5 if style == &"region" else 3

const NOTABLE_TINT := Color(0.80, 0.87, 0.93)

## FEAT.137 P5: the entrance arrows, close up only (PlaceLabels.ENTRANCE_LEAST_CELL): a small arrowhead on the side of the
## room outside a way into an instance, a cave or a town, pointing in, in the rim colour of the player's arrow.
const ENTRANCE_INK := Color(0.98, 0.80, 0.36, 0.95)

## The entrance arrows drawn now, each {"room", "dir", "points"}: the ways in on this level whose rooms are both discovered.
func entrances_in_sight() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	var step: float = cell_size()
	if not in_sight() or step < PlaceLabels.ENTRANCE_LEAST_CELL:
		return drawn
	if _entrances.is_empty():
		_entrances = source.entrances()
	var level: int = source.cell(centre).z
	var half: float = step * 0.5
	for entrance: Dictionary in _entrances:
		if int(entrance["level"]) != level or not PlaceLabels.entrance_shown(entrance, shows, space_shown):
			continue
		var box: Rect2 = square(entrance["room"])
		if not box.has_area():
			continue
		var towards: Vector2 = {"north": Vector2.UP, "east": Vector2.RIGHT, "south": Vector2.DOWN, "west": Vector2.LEFT}[entrance["dir"]]
		var across := Vector2(-towards.y, towards.x)
		var tip: Vector2 = box.get_center() + towards * half * 1.05
		var long: float = maxf(5.0, step * 0.42)
		var points := PackedVector2Array([tip, tip - towards * long + across * long * 0.7, tip - towards * long - across * long * 0.7])
		drawn.append({"room": entrance["room"], "dir": entrance["dir"], "points": points})
	return drawn

func draw_entrances(canvas: CanvasItem) -> void:
	for arrow: Dictionary in entrances_in_sight():
		var points: PackedVector2Array = arrow["points"]
		var rim: PackedVector2Array = points.duplicate()
		rim.append(points[0])
		canvas.draw_colored_polygon(points, ENTRANCE_INK)
		canvas.draw_polyline(rim, Color(0, 0, 0, 0.9), 1.2, true)

## The place names' candidates, worked out from the registry and the map's layout when first asked for after the map is shown.
func places() -> Array[Dictionary]:
	if _places.is_empty() and source != null:
		_places = source.places(registry)
	return _places

## Whether a local space's name may be written: its way in is drawn (every space with show_all).
func space_shown(id: StringName) -> bool:
	return source != null and source.space_shown(id, show_all)

## The names written on the map as it is in sight, each {"text", "box"} in the map's own
## coordinates, chosen by PlaceLabels (the registry's places by their fame tier, then the proper-named spaces, a tier shown
## only from its zoom, one with a room discovered) and left out where it would cover one already written, or the N.
func names_in_sight() -> Array[Dictionary]:
	var written: Array[Dictionary] = []
	if not in_sight():
		return written
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var key: Array = [middle, size, step, source.cell(centre).z]
	if _written_for == key:
		return _written
	var font: Font = get_theme_default_font()
	var frame := Rect2(Vector2.ZERO, size)
	var taken: Array[Rect2] = [Rect2(size.x * 0.5 - 8.0, 0.0, 16.0, 16.0)]
	var project: Callable = func(cand: Dictionary) -> Vector2:
		var cell: Vector2 = cand["cell"]
		return size * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
	var measure: Callable = func(text: String, style: StringName) -> Vector2:
		var letter: int = name_type(style)
		return Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x, letter * 1.2)
	for entry: Dictionary in PlaceLabels.choose(places(), source.cell(centre).z, PlaceLabels.visible_tiers(&"minimap", step),
			shows, space_shown, project, frame, measure, taken):
		written.append({"text": entry["text"], "box": entry["box"], "style": entry["style"]})
	_written = written
	_written_for = key
	return written

# -- The mapper's marks --------------------------------------------------------------------------------

## Whether Discovery mode lets a mark at `at` (the minimap's cells) on `level` be drawn: a room within MARK_REACH of it
## is shown (any mark with show_all).
func mark_shown(at: Vector2, level: int) -> bool:
	if show_all:
		return true
	var middle := Vector2i(roundi(at.x), roundi(at.y))
	for y: int in range(middle.y - MARK_REACH, middle.y + MARK_REACH + 1):
		for x: int in range(middle.x - MARK_REACH, middle.x + MARK_REACH + 1):
			if not drawn(Vector3i(x, y, level)).is_empty():
				return true
	return false

## Whether a text of `kind` (MMapper's class) is written on the map as it is now: its class in the corner or opened up,
## and the squares large enough for it.
func writes_class(kind: String) -> bool:
	if not large and not kind in CORNER_MARK_CLASSES:
		return false
	return cell_size() >= float(MARK_LEAST_CELL.get(kind, 14.0))

## The type a mark's text is written in, in pixels.
func mark_size() -> int:
	return name_size() - 1

## The mapper's marks drawn now, each {"type", "class", "text", "angle", "at" and "to" in the map's own pixels, and for
## a text "box": where it is written before it is turned, "size": the type}: those on the level in sight, near a room
## shown, in sight, and for a text one of a class written now that covers no place name, no group name (`taken`) and no
## text written before it.
func marks_in_sight(taken: Array[Rect2] = []) -> Array[Dictionary]:
	var written: Array[Dictionary] = []
	if not in_sight():
		return written
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var level: int = source.cell(centre).z
	var key: Array = [middle, size, step, level, large, taken]
	if _marked_for == key:
		return _marked
	var font: Font = get_theme_default_font()
	var frame := Rect2(Vector2.ZERO, size)
	var type: int = mark_size()
	var boxes: Array[Rect2] = taken.duplicate()
	for entry: Dictionary in names_in_sight():
		boxes.append(entry["box"])
	for mark: Dictionary in source.marks(level):
		var at: Vector2 = mark["at"]
		var to: Vector2 = mark["to"]
		var here: Vector2 = size * 0.5 + Vector2(at.x - middle.x, middle.y - at.y) * step
		var there: Vector2 = size * 0.5 + Vector2(to.x - middle.x, middle.y - to.y) * step
		var kind: String = mark["class"]
		if mark["type"] == "TEXT":
			var text: String = str(mark["text"]).strip_edges()
			if text.is_empty() or not writes_class(kind) or not frame.has_point(here) or not mark_shown(at, level):
				continue
			var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
			# MMapper writes a text from its point, the point at the text's left end, a line high.
			var box := Rect2(here + Vector2(0.0, -type * 1.2), Vector2(width + 4.0, type * 1.3))
			if boxes.any(func(other: Rect2) -> bool: return other.grow(1.0).intersects(box)):
				continue
			boxes.append(box)
			written.append({"type": "TEXT", "class": kind, "text": text, "angle": mark["angle"], "at": here, "to": here,
				"box": box, "size": type})
		elif mark["type"] == "LINE" or mark["type"] == "ARROW":
			if not Rect2(here, Vector2.ZERO).expand(there).grow(step).intersects(frame):
				continue
			if not mark_shown(at, level) and not mark_shown(to, level):
				continue
			written.append({"type": mark["type"], "class": kind, "text": "", "angle": 0.0, "at": here, "to": there})
	_marked = written
	_marked_for = key
	return written

## The colour of the exits between rooms (long jumps, stubs and their dots): the palette's map_exit_line, the normal
## view's own (ExitLines.colour()), FEAT.501.
func exit_line_ink() -> Color:
	return Color(ink(&"map_exit_line"), 1.0)

## A mark's colour: its class's, or for the classes MMapper leaves plain map_mark_plain for a text and map_mark_line
## for a line or arrow.
func mark_colour(mark: Dictionary) -> Color:
	var plain: StringName = &"map_mark_plain" if mark["type"] == "TEXT" else &"map_mark_line"
	return ink(MARK_TOKENS.get(str(mark["class"]), plain))

## The face a mark's text is written in: an action's in italics.
func mark_font(font: Font, kind: String) -> Font:
	if kind != "ACTION":
		return font
	if _italic == null or _italic.base_font != font:
		_italic = FontVariation.new()
		_italic.base_font = font
		_italic.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.22, 1.0), Vector2.ZERO)
	return _italic

## Draws the mapper's marks in sight (marks_in_sight()): lines and arrows first, then the texts, each on a faint ground of
## its class's colour, in black or white to read on it, an action's in italics and a locality's underlined, turned by its
## angle (anticlockwise on the map) about its point.
func draw_map_marks(canvas: CanvasItem, font: Font, labels: Array[Dictionary]) -> void:
	var taken: Array[Rect2] = []
	for label: Dictionary in labels:
		taken.append(label["box"])
	var marks: Array[Dictionary] = marks_in_sight(taken)
	if marks.is_empty():
		return
	var step: float = cell_size()
	var pen: float = maxf(1.0, step * 0.1)
	for mark: Dictionary in marks:
		if mark["type"] == "TEXT":
			continue
		var colour: Color = Color(mark_colour(mark), maxf(MARK_ALPHA, 0.8))
		var here: Vector2 = mark["at"]
		var there: Vector2 = mark["to"]
		canvas.draw_line(here, there, colour, pen, true)
		if mark["type"] == "ARROW" and here.distance_to(there) > 1.0:
			var ahead: Vector2 = (there - here).normalized()
			var across := Vector2(-ahead.y, ahead.x)
			var head: float = maxf(4.0, step * 0.25)
			canvas.draw_colored_polygon(PackedVector2Array([there, there - ahead * head + across * head * 0.5,
				there - ahead * head - across * head * 0.5]), colour)
	for mark: Dictionary in marks:
		if mark["type"] != "TEXT":
			continue
		var box: Rect2 = mark["box"]
		var here: Vector2 = mark["at"]
		var type: int = mark["size"]
		var ground: Color = Color(mark_colour(mark), MARK_ALPHA)
		var ink_of: Color = ink(&"map_rim") if mark_colour(mark).get_luminance() > 0.5 else ink(&"map_body")
		var face: Font = mark_font(font, mark["class"])
		var turn: float = -deg_to_rad(float(mark["angle"]))
		canvas.draw_set_transform(here, turn)
		var local := Rect2(box.position - here, box.size)
		canvas.draw_rect(local, ground)
		var baseline := Vector2(local.position.x + 2.0, local.get_center().y + (face.get_ascent(type) - face.get_descent(type)) * 0.5)
		canvas.draw_string(face, baseline, mark["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, type, ink_of)
		if mark["class"] == "LOCALITY":
			canvas.draw_line(baseline + Vector2(0.0, 1.5), baseline + Vector2(local.size.x - 4.0, 1.5), ink_of, 1.0)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

## The pointer over a way to another level names the room it leads to (FEAT.495): the stub nearest the pointer, within
## half a square, of the room under it or one beside it.
func _get_tooltip(at_position: Vector2) -> String:
	var step: float = cell_size()
	var id: String = room_at(at_position)
	if not in_sight() or step <= 0.0:
		return ""
	var candidates: Array[String] = []
	if not id.is_empty():
		candidates.append(id)
	var level: int = source.cell(centre).z
	var middle: Vector2 = focus()
	var at: Vector2 = middle + Vector2(at_position.x - size.x * 0.5, size.y * 0.5 - at_position.y) / step
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var other: String = drawn(Vector3i(roundi(at.x) + x, roundi(at.y) + y, level))
			if not other.is_empty() and not other in candidates:
				candidates.append(other)
	var best: String = ""
	var nearest: float = step * 0.5
	for room: String in candidates:
		var cell: Vector3i = source.cell(room)
		var half: Vector2 = size * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
		for link: Dictionary in look(room)["links"]:
			if not link["level"]:
				continue
			var start: Array = link_end(link["side"], half, step)
			var tip: Vector2 = (start[0] as Vector2) + (start[1] as Vector2) * step * 0.45
			var distance: float = tip.distance_to(at_position)
			if distance <= nearest:
				nearest = distance
				best = source.name_of(link["to"]) if shows(link["to"]) else "an unknown room"
				var way: int = source.cell(link["to"]).z - cell.z
				best = "%s (%s)" % [best, "a level up" if way > 0 else "a level down"]
	return best

# -- The pointer -------------------------------------------------------------------------------------

## The seed room a minimap room stands for, as the room menu and the routes know it (MinimapSource.seed_room()).
func seed_room(id: String) -> String:
	return source.seed_room(id) if source != null and not id.is_empty() else ""

## A left drag pans the map and a double click brings it back; the wheel zooms it; a right click on
## a room asks for its room menu, when the button is let go where it went down. The press keeps the
## pointer's events coming here until it is let go, wherever it goes.
func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		# One notch, one step, however far the wheel says it turned: as the map's camera zooms.
		if button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if button.pressed:
				zoom_by(1.0 / ZOOM_STEP if button.button_index == MOUSE_BUTTON_WHEEL_UP else ZOOM_STEP)
			accept_event()
			return
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed and take_presses.is_valid() and bool(take_presses.call()):
				room_pressed.emit(seed_room(room_at(button.position)))
				accept_event()
				return
			if button.pressed and button.double_click:
				recentre()
			_dragging = button.pressed
			_drag_at = button.position
			mouse_default_cursor_shape = Control.CURSOR_DRAG if _dragging else Control.CURSOR_ARROW
			accept_event()
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			if button.pressed:
				_right_down = true
				_right_at = button.position
			elif _right_down:
				_right_down = false
				var id: String = room_at(button.position)
				if button.position.distance_to(_right_at) <= 6.0:
					room_menu_requested.emit(seed_room(id), get_global_transform_with_canvas() * button.position)
			accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		# The release can be missed, as when the window loses the pointer mid-drag.
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
			_dragging = false
			mouse_default_cursor_shape = Control.CURSOR_ARROW
		else:
			# By where the pointer is rather than by the event's relative motion, which an event made
			# by the program rather than the mouse does not carry.
			pan_by(motion.position - _drag_at)
			_drag_at = motion.position
		accept_event()
