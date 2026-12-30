class_name GroundItemsView
extends Node3D

# A pile on the floor standing in for whatever MUME says is lying in the room, a herb patch beside it for the herbs,
# and over each a few little pictures of what lies there (FEAT.24, the user 2026-10-17: "little icons for loot").
#
# There are no models for MUME's objects, and there will not be a model for every one of them, so the pile is a
# marker rather than a depiction: a few shapes whose number follows how much is there, and a tooltip that names the
# actual things. The herb patch is one generic plant (the nature kit's, CC0) for every herb. Over each marker stand
# the pictures the inventory draws its items with (ItemClassifier.item_texture(): the generated art, else the kind's
# icon) of the most prominent things there, at most MAX_ICONS, chosen by LootRows' rule (Faine's lists' first rows
# first), each with its short name under it. Only what MMapper.Room.Contents (or, before it, the markup) named is
# shown, and nothing in a dark or unseen room, whose list is empty: nothing is invented.
#
# The pictures keep one size on screen, as the nameplates do (Nameplate): a row of them is scaled by its distance from
# the camera so that a picture stands ICON_PIXELS high and its name NAME_PIXELS, and turned to face the camera, so
# that they are legible at the play camera and small beside the figures; they are depth tested and stand low, just
# over the marker, so that a figure in front of them hides them and not the other way round. They fade out with the
# nameplates' distances.
#
# Clicks and the hover are the loot feature's (src/runtime/hud/ground_loot.gd): it asks loot_at() what is under a point --
# a picture's row, or a marker -- by projection, as the tooltip picks the pile, not by collision.

## Sits inside the ring the room's occupants stand in, and off the exact centre so it is not
## underneath the player.
const RADIUS: float = 1.35
const BEARING: float = 2.2
## The herb patch stands beside the heap, round the room's middle from it.
const HERB_BEARING: float = 2.85
## Most shapes drawn, however long the list is. Past this the tooltip carries the count.
const MAX_SHAPES: int = 8
const SHAPE_TINTS: Array[Color] = [
	Color(0.48, 0.42, 0.33), Color(0.40, 0.40, 0.43), Color(0.52, 0.45, 0.30),
	Color(0.35, 0.38, 0.34), Color(0.45, 0.36, 0.32),
]
## The one herb model, and the height it is drawn at in a full-size room.
const HERB_MODEL: String = "res://assets/nature/naturekit/plant_flatShort.glb"
const HERB_HEIGHT: float = 0.32
## The most pictures over one marker (the user: "e.g. at most 5").
const MAX_ICONS: int = 5
## How tall a picture and its name stand on screen, in pixels, wherever the camera is.
const ICON_PIXELS: float = 26.0
const NAME_PIXELS: float = 11.0
## A row's own units: a picture is one high; its name stands under it; pictures are ICON_GAP apart, centre to centre.
const ICON_GAP: float = 1.45
const NAME_FONT: int = 32
## How far over the marker's ground the row stands, in a full-size room.
const ROW_LIFT: float = 0.32
## Bounds on how large one row unit is in the world, in metres: past them the row shrinks or grows on screen.
const UNIT_LEAST: float = 0.05
const UNIT_MOST: float = 0.6
## The nameplates' distances, past which a row fades and goes.
const FADE_NEAR: float = Nameplate.FADE_NEAR
const FADE_FAR: float = Nameplate.FADE_FAR
const NAME_COLOUR := Color(0.88, 0.86, 0.78)

var anchor := Vector3.ZERO
var items: PackedStringArray = []
var pile := Node3D.new()
var herbs := Node3D.new()
## The rows of loot (LootRows) last shown, all of them: what the loot dialog lists.
var rows: Array[Dictionary] = []
## Makes the rows; the loot feature hands in its own, else one is made when first needed.
var loot: LootRows = null
## The rows of pictures over the heap and over the herb patch; each picture a Node3D with its row as meta "loot_row".
var heap_icons := RowWords.new()
var herb_icons := RowWords.new()

## A row of pictures and names over a marker as one word of the crowding (LabelKinds.WORDS, FIX.347): laid first and never
## moved, so the figures' names stack or give way clear of the heap's names instead of printing over them.
class RowWords extends Node3D:
	var kind: StringName = LabelKinds.THINGS
	var fixed_word: bool = true
	var _seen: Array = []
	func _ready() -> void:
		add_to_group(LabelKinds.WORDS)
	func _notification(what: int) -> void:
		if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_VISIBILITY_CHANGED:
			LabelKinds.words_changed()
	func note() -> void:
		var seen: Array = [global_transform, visible]
		if seen != _seen:
			_seen = seen
			LabelKinds.words_changed()
	## The row's box on `camera`'s screen: every picture with its name (as wide as the name), empty while it is not drawn.
	func word_box(camera: Camera3D) -> Rect2:
		if not is_visible_in_tree():
			return Rect2()
		var box := Rect2()
		for icon: Node in get_children():
			if not icon is Node3D or icon.is_queued_for_deletion():
				continue
			var row: Dictionary = icon.get_meta("loot_row", {})
			var rect: Rect2 = GroundItemsView.picture_box(icon as Node3D, camera, maxf(0.55, 0.5 * GroundItemsView.name_width(row)))
			if rect.has_area():
				box = rect if not box.has_area() else box.merge(rect)
		return box
var _source: GroundItems = null
var _room_scale: float = 1.0
## The factor the markers are drawn at (hold()); 0 until set_anchor() places them.
var _held: float = 0.0
## The room's people's ground (a world point -> the drawn ground's height there, looked for from the point's own height: the
## navigator hands in GroundField.stand_y(), the owner of where a thing on the floor stands, fact lying_thing.height); unset stands
## the markers at the height given. _version: that ground's version (GroundField.shaped_version()); _ground_version: the one the
## markers were last stood on (settle()).
var _ground: Callable = Callable()
var _version: Callable = Callable()
var _ground_version: int = -1
## Where the player stands (a Vector3, or null until said) and the way the camera looks, which the markers keep off (keep_off()).
var _player: Variant = null
var _look := Vector3(0.0, 0.0, -1.0)

func _init() -> void:
	pile.name = "ObjectPile"
	add_child(pile)
	herbs.name = "HerbPatch"
	add_child(herbs)
	heap_icons.name = "HeapIcons"
	add_child(heap_icons)
	herb_icons.name = "HerbIcons"
	add_child(herb_icons)
	pile.visible = false
	herbs.visible = false

## Follows what is lying in the room. The containers MMapper tells apart are not in the pile:
## the container view draws each as itself, so the pile shows the source's pile_items().
func bind(source: GroundItems) -> void:
	_source = source
	source.objects_changed.connect(func(_items: PackedStringArray) -> void: show_items(source.pile_items()))

## Stands the pile by the middle of the room, `centre`, at the size the room is drawn at (MapWindow.drawn_scale()): 1,
## but in a smaller room -- a miniature's -- as much smaller as everyone standing in it, and as much nearer the middle.
## It was drawn at full size in a miniature, and in the smallest ones stood out past the room's walls.
## `ground` (a point -> the drawn ground's height there) stands it on the ground where it lies (R.3 P1); it stood at the
## height of the room's middle, in the air or in the ground beside it on a slope.
## The floor the two markers (the heap and the herb patch) take, as circles in the world (x, z, radius), for keeping a keeper off
## them (FIX.347: the innkeeper stood on the bulletin board's heap, and a click on him opened the ground stack): where they
## stand now, shown or not, so that a keeper does not move when something is dropped. With each marker the floor
## before it on the camera's side (ROW_SHADOW_*), where a standing figure's name would print over the marker's names
## as the map camera looks down (FIX.347: the scholar at the Crown of Arnor Inn stood there, "Insolent scholar" over
## "fireplace").
const MARKER_RADIUS: float = 0.6
const ROW_SHADOW_REACH: float = 2.0
const ROW_SHADOW_RADIUS: float = 1.1
signal lying_changed
signal redrawn

func taken() -> Array[Vector3]:
	return circles_of([pile, herbs])

func lying() -> Array[Vector3]:
	return circles_of([pile, herbs].filter(func(marker: Node3D) -> bool: return marker.visible))

func circles_of(markers: Array) -> Array[Vector3]:
	var circles: Array[Vector3] = []
	for node: Node3D in markers:
		var at: Vector3 = node.global_position if node.is_inside_tree() else node.position
		circles.append(Vector3(at.x, at.z, MARKER_RADIUS * _room_scale))
		var before: Vector3 = at - _look * ROW_SHADOW_REACH * _room_scale
		circles.append(Vector3(before.x, before.z, ROW_SHADOW_RADIUS * _room_scale))
	return circles

## Where the two markers stand about the room's middle `centre`, at `room_scale`, kept off the player standing at `player`
## with the map camera looking along `look` (flat): no nearer them than PLAYER_CLEAR, and a marker's row of pictures
## never over the player's figure as the camera sees it -- beside them by ROW_CLEAR_SIDE, or before them (on the
## camera's side) by ROW_CLEAR_BEFORE, where the row stands under their feet (FIX.347: at the Crown of Arnor Inn the heap
## stood a metre from the player set down in the room's middle, its pictures over their head, and a click on the
## player's figure -- taken for the innkeeper -- opened "On the ground"). The first bearing round from the usual one
## (BEARING, HERB_BEARING), nearest the middle first, that keeps both clear; with no player given, the usual places.
const PLAYER_CLEAR: float = 1.4
const ROW_CLEAR_SIDE: float = 2.0
const ROW_CLEAR_BEFORE: float = 1.6
const RADII: Array[float] = [RADIUS, 2.0, 2.6]
static func marker_places(centre: Vector3, room_scale: float = 1.0, player: Variant = null,
		look: Vector3 = Vector3(0.0, 0.0, -1.0)) -> Array[Vector3]:
	var usual: Array[Vector3] = [around(centre, BEARING, RADIUS, room_scale), around(centre, HERB_BEARING, RADIUS, room_scale)]
	if not player is Vector3:
		return usual
	var player_at: Vector3 = player
	for radius: float in RADII:
		for turn: int in range(12):
			var shift: float = TAU * float(turn) / 12.0
			var places: Array[Vector3] = [around(centre, BEARING + shift, radius, room_scale),
				around(centre, HERB_BEARING + shift, radius, room_scale)]
			if clear_of_player(places[0], player_at, look, room_scale) and clear_of_player(places[1], player_at, look, room_scale):
				return places
	return usual

static func around(centre: Vector3, bearing: float, radius: float, room_scale: float) -> Vector3:
	return centre + Vector3(sin(bearing) * radius, 0.0, cos(bearing) * radius) * room_scale

## Whether a marker at `at` keeps clear of the player at `player` and its row off their figure, the camera looking along `look`.
static func clear_of_player(at: Vector3, player: Vector3, look: Vector3, room_scale: float = 1.0) -> bool:
	var flat := Vector3(look.x, 0.0, look.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	var towards := Vector3(at.x - player.x, 0.0, at.z - player.z)
	if towards.length() < PLAYER_CLEAR * room_scale:
		return false
	var side: float = absf(towards.dot(Vector3(-flat.z, 0.0, flat.x)))
	return side >= ROW_CLEAR_SIDE * room_scale or towards.dot(flat) <= -ROW_CLEAR_BEFORE * room_scale

## Stands the pile by the middle of the room, `centre`, at the size the room is drawn at (MapWindow.drawn_scale()): 1,
## but in a smaller room -- a miniature's -- as much smaller as everyone standing in it, and as much nearer the middle.
## It was drawn at full size in a miniature, and in the smallest ones stood out past the room's walls.
## `ground` (the crowd's own ground, Walker.ground_field().stand_y(), with its `version`) stands it on the drawn ground where it lies, by the one query the
## room's people stand by (GroundField.stand_y(), RoomOccupants.grounded()): the shaped room's floor, a level room's floor, the land a
## room the land holds, a deck. It read the shaped rooms' surface alone, which answers for a shaped room only: in any other room the
## heap stood at the room's level, over the land or a lower floor (FIX.829, the user: "loot in the room was floating above the
## ground"); and it was stood once, before the room's ground was built. Both markers keep off where the player
## was last said to stand (keep_off(), marker_places()).
## `keep_in` (a point of the world -> one inside the room's active area, RoomArea.hold_in(); unset: unchanged) keeps both markers
## on the area: a play zone's (FEAT.268) may be narrower than they lie apart (Durin's Bridge's deck).
var keep_in: Callable = Callable()
func set_anchor(centre: Vector3, room_scale: float = 1.0, ground: Callable = Callable(), version: Callable = Callable()) -> void:
	anchor = centre
	_room_scale = room_scale
	_ground = ground
	_version = version
	var places: Array[Vector3] = marker_places(centre, room_scale, _player, _look)
	for index: int in range(2):
		var node: Node3D = [pile, herbs][index]
		node.scale = Vector3.ONE * room_scale
		node.position = keep_in.call(places[index]) if keep_in.is_valid() else places[index]
	settle(true)
	_held = -1.0
	hold(ReadableSize.factor(get_viewport().get_camera_3d(), pile.global_position) if is_inside_tree() else 1.0)

## Stands both markers on the drawn ground under them (STAND, Placement), from the height set_anchor() gave them (the room's floor,
## which tells one storey from the next): at once with `now`, else only where the room's ground was built or rebuilt since
## (GroundField.shaped_version()), as RoomOccupants.settle_heights() stands the room's people again.
func settle(now: bool = false) -> void:
	if not _ground.is_valid():
		return
	var version: int = int(TypedRead.num_of(_version.call())) if _version.is_valid() else 0
	if not now and version == _ground_version:
		return
	_ground_version = version
	var places: Array[Vector3] = marker_places(anchor, _room_scale, _player, _look)
	for index: int in range(2):
		var node: Node3D = [pile, herbs][index]
		# From the room's floor, not from where the marker was last stood: a marker once stood on a lower floor stays off this one.
		var hint: float = places[index].y
		Placement.place(node, Placement.spot(func(at: Vector3) -> float: return stand_height(at, hint)), Placement.Footing.STAND)
	heap_icons.position = pile.position + Vector3(0.0, ROW_LIFT * _room_scale * maxf(_held, 0.0), 0.0)
	herb_icons.position = herbs.position + Vector3(0.0, ROW_LIFT * _room_scale * maxf(_held, 0.0), 0.0)

## The drawn ground's height under `at` (this node's frame), looked for from `hint`: the ground set_anchor() was given (the room's
## people's own, RoomOccupants.grounded()); `hint` itself where none was given.
func stand_height(at: Vector3, hint: float) -> float:
	if not _ground.is_valid():
		return hint
	var world: Vector3 = to_global(Vector3(at.x, hint, at.z)) if is_inside_tree() else Vector3(at.x, hint, at.z)
	var y: float = TypedRead.num_of(_ground.call(world), world.y)
	return to_local(Vector3(world.x, y, world.z)).y if is_inside_tree() else y

## Draws the two markers at `factor` of their size (FEAT.299, ReadableSize: loot keeps a readable size far off), the rows of
## pictures standing over them as much higher; where they stand never changes.
func hold(factor: float) -> void:
	if is_equal_approx(factor, _held):
		return
	_held = factor
	for node: Node3D in [pile, herbs]:
		node.scale = Vector3.ONE * _room_scale * factor
	heap_icons.position = pile.position + Vector3(0.0, ROW_LIFT * _room_scale * factor, 0.0)
	herb_icons.position = herbs.position + Vector3(0.0, ROW_LIFT * _room_scale * factor, 0.0)

## Where the player stands and the way the map camera looks (flat): both markers are stood again off them, about the
## same middle (marker_places(), FIX.347). The explorer says it when it lays the room's crowd out (Navigator.place_people()).
func keep_off(player: Vector3, look: Vector3) -> void:
	_player = player
	var flat := Vector3(look.x, 0.0, look.z)
	_look = flat.normalized() if flat.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	set_anchor(anchor, _room_scale, _ground, _version)

func show_items(new_items: PackedStringArray) -> void:
	items = new_items
	var shown: Array[bool] = [pile.visible, herbs.visible]
	rows = _source.loot_rows(rows_maker()) if _source != null else rows_maker().from_names(new_items)
	for child: Node in pile.get_children() + herbs.get_children() + heap_icons.get_children() + herb_icons.get_children():
		child.queue_free()
	var lying: PackedStringArray = []
	var growing: PackedStringArray = []
	var heaped: PackedStringArray = []
	for row: Dictionary in rows:
		for copy: int in range(clampi(TypedRead.int_of(row, "count", 1), 1, MAX_SHAPES)):
			if TypedRead.flag(row, "herb"):
				growing.append(str(row["name"]))
				continue
			lying.append(str(row["name"]))
			if not TypedRead.flag(row, "own_model"):
				heaped.append(str(row["name"]))
	# Nothing known to be a herb or a row (a name the rows dropped): the old pile of what the source named.
	if rows.is_empty():
		lying = items
		heaped = items
	for marker: Array in [[pile, lying, "On the ground", heaped], [herbs, growing, "Herbs here", growing]]:
		var node: Node3D = marker[0]
		var named: PackedStringArray = marker[1]
		var shapes: PackedStringArray = marker[3]
		node.visible = not named.is_empty()
		if named.is_empty():
			# The tooltip picks by the extent and reads the words, hidden or not; left behind, they
			# would name the last room's things wherever the pile next stands.
			node.remove_meta("extent")
			node.remove_meta("tooltip")
			continue
		if node == pile:
			build(shapes)
		else:
			build_herbs(shapes)
		node.set_meta("tooltip", describe(named, str(marker[2])))
	place_icons(heap_icons, LootRows.shown(rows, false, MAX_ICONS))
	place_icons(herb_icons, LootRows.shown(rows, true, MAX_ICONS))
	LabelKinds.words_changed()
	if shown != ([pile.visible, herbs.visible] as Array[bool]):
		lying_changed.emit()
	redrawn.emit()

## The rows' maker: GroundLoot hands it in with bind().
func rows_maker() -> LootRows:
	return loot

func build(named: PackedStringArray = items) -> void:
	var count: int = mini(named.size(), MAX_SHAPES)
	var extent := AABB(Vector3(-0.42, 0.0, -0.42), Vector3(0.84, 0.1, 0.84))
	for index: int in range(count):
		# Seeded from the item's own name, so a given thing keeps its shape and colour for
		# as long as it is lying there, and two rooms holding the same item look alike.
		var seed: int = absi(named[index].hash())
		var mesh := MeshInstance3D.new()
		var size := Vector3(
			0.16 + float(seed % 7) * 0.03,
			0.07 + float((seed / 7) % 5) * 0.03,
			0.22 + float((seed / 35) % 6) * 0.03)
		var box := ShapeLibrary.make_box(size)
		mesh.mesh = box
		mesh.material_override = tinted(SHAPE_TINTS[seed % SHAPE_TINTS.size()])
		# Scattered and stacked a little, so it reads as a heap rather than a grid.
		var angle: float = TAU * float(index) / float(maxi(count, 1)) + float(seed % 16) * 0.05
		var spread: float = 0.10 + 0.055 * float(index)
		mesh.position = Vector3(sin(angle) * spread, size.y * 0.5 + 0.02 * float(index % 3),
			cos(angle) * spread)
		mesh.rotation.y = float(seed % 360) * 0.0174533
		pile.add_child(mesh)
		extent = extent.merge(AABB(mesh.position - size * 0.5, size))
	# Read by the tooltip, which picks by projecting this extent rather than by collision.
	pile.set_meta("extent", extent)

## The herb patch: the one plant model, a tuft more for each further herb up to three, HERB_HEIGHT high.
func build_herbs(named: PackedStringArray) -> void:
	var extent := AABB(Vector3(-0.3, 0.0, -0.3), Vector3(0.6, HERB_HEIGHT, 0.6))
	for index: int in range(mini(named.size(), 3)):
		var plant: Node3D = KitLoad.instance(HERB_MODEL, herbs) as Node3D
		if plant == null:
			var mesh := MeshInstance3D.new()
			var mound := ShapeLibrary.make_sphere(0.16, 0.16)
			mesh.mesh = mound
			mesh.material_override = tinted(Color(0.36, 0.43, 0.28))
			plant = mesh
			herbs.add_child(plant)
		var seed: int = absi(named[index].hash())
		var tall: float = model_height(plant)
		plant.scale = Vector3.ONE * (HERB_HEIGHT / tall if tall > 0.001 else 1.0) * (1.0 - 0.18 * float(index))
		var angle: float = TAU * float(index) / 3.0 + float(seed % 16) * 0.05
		plant.position = Vector3(sin(angle), 0.0, cos(angle)) * (0.0 if index == 0 else 0.18)
		plant.rotation.y = float(seed % 360) * 0.0174533
	herbs.set_meta("extent", extent)

## The height of a model as it comes, by its meshes' boxes.
static func model_height(node: Node3D) -> float:
	var box := AABB()
	var first: bool = true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var each: Node = stack.pop_back()
		stack.append_array(each.get_children())
		var mesh := each as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var placed: AABB = (node.global_transform.affine_inverse() * mesh.global_transform if node.is_inside_tree() else mesh.transform) * mesh.mesh.get_aabb()
		box = placed if first else box.merge(placed)
		first = false
	return box.size.y

## The one material of the pile's shapes, of a tint.
static func tinted(colour: Color) -> StandardMaterial3D:
	return MaterialLibrary.standard(colour, 0.8)

## One name's width in a row's units: a picture is one high, a name is as high as NAME_PIXELS / ICON_PIXELS and about half as wide
## as high per letter, so "bulletin board" is wider than the room ICON_GAP leaves it.
const NAME_LETTER: float = 0.22
static func name_width(row: Dictionary) -> float:
	return NAME_LETTER * float(str(row.get("short", "")).length()) + 0.3

## Where each picture of a row stands (x, in a row's units, the row centred): ICON_GAP apart, or as far as the wider of two
## neighbouring names needs, so that two names never print over each other (FIX.347: "fireplace" and "bulletin board" did).
static func icon_centres(picked: Array[Dictionary]) -> PackedFloat32Array:
	var centres := PackedFloat32Array()
	var at: float = 0.0
	for place: int in range(picked.size()):
		if place > 0:
			at += maxf(ICON_GAP, 0.5 * (name_width(picked[place - 1]) + name_width(picked[place])))
		centres.append(at)
	var middle: float = 0.5 * at
	for place: int in range(centres.size()):
		centres[place] -= middle
	return centres

## The pictures of `picked` over a marker, side by side, each with its short name under it, hidden until the thing is
## hovered or revealed (ThingOutlines).
func place_icons(row_node: Node3D, picked: Array[Dictionary]) -> void:
	var centres: PackedFloat32Array = icon_centres(picked)
	for place: int in range(picked.size()):
		var row: Dictionary = picked[place]
		var icon := Node3D.new()
		icon.name = "Icon%d" % place
		icon.position = Vector3(centres[place], 0.0, 0.0)
		icon.set_meta("loot_row", row)
		icon.add_child(picture_sprite(rows_maker().picture(row)))
		var named: Label3D = name_label(str(row.get("short", "")))
		named.name = "Name"
		named.visible = false
		icon.add_child(named)
		row_node.add_child(icon)
	row_node.visible = not picked.is_empty()

static func names(row_node: Node3D) -> Array[Label3D]:
	var found: Array[Label3D] = []
	for icon: Node in row_node.get_children():
		if not icon.is_queued_for_deletion():
			var named := icon.get_node_or_null("Name") as Label3D
			if named != null:
				found.append(named)
	return found

static func pictures_of(icon: Node) -> Array[Sprite3D]:
	var found: Array[Sprite3D] = []
	for child: Node in icon.get_children():
		if child is Sprite3D:
			found.append(child)
	return found

static func picture_sprite(texture: Texture2D) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.shaded = false
	sprite.double_sided = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if sprite.texture != null:
		sprite.pixel_size = 1.0 / float(maxi(sprite.texture.get_height(), 1))
	# The picture's bottom over the name, the name's bottom at the row's foot.
	sprite.position = Vector3(0.0, NAME_PIXELS / ICON_PIXELS + 0.6, 0.0)
	return sprite

static func name_label(short: String) -> Label3D:
	var label := Label3D.new()
	label.text = short
	label.font_size = NAME_FONT
	label.pixel_size = (NAME_PIXELS / ICON_PIXELS) / float(NAME_FONT)
	label.outline_size = 8
	label.outline_modulate = Color(0.04, 0.05, 0.07, 0.85)
	label.modulate = NAME_COLOUR
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.position = Vector3(0.0, 0.0, 0.0)
	label.shaded = false
	label.double_sided = true
	return label

static func warm_drawn() -> Array[Dictionary]:
	return [{"piece": picture_sprite(null)}, {"piece": name_label("A")}]

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"bodies.ground_items_view")
	process_frame_work(_delta)
	FrameBudget.end(&"bodies.ground_items_view")

func process_frame_work(_delta: float) -> void:
	settle()
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return
	hold(ReadableSize.factor(camera, pile.global_position))
	for row_node: RowWords in [heap_icons, herb_icons]:
		if row_node.get_child_count() == 0:
			continue
		face(row_node, camera)
		row_node.note()

## Turns a row of pictures to the camera and sizes it so that a picture stands ICON_PIXELS high on screen.
func face(row_node: Node3D, camera: Camera3D) -> void:
	var distance: float = camera.global_position.distance_to(row_node.global_position)
	var unit: float = clampf(LabelKinds.world_per_pixel(camera, row_node.global_position) * ICON_PIXELS, UNIT_LEAST, UNIT_MOST) * LabelKinds.size_factor(LabelKinds.THINGS)
	var basis: Basis = camera.global_transform.basis.orthonormalized()
	row_node.global_transform = Transform3D(basis.scaled(Vector3.ONE * unit), row_node.global_position)
	var alpha: float = 1.0 - clampf((distance - FADE_NEAR) / maxf(FADE_FAR - FADE_NEAR, 0.001), 0.0, 1.0)
	alpha *= LabelKinds.share(LabelKinds.THINGS, row_node.global_position)
	row_node.visible = alpha > 0.02 and row_node.get_parent() != null and (pile.visible if row_node == heap_icons else herbs.visible)

func describe(named: PackedStringArray = items, heading: String = "On the ground") -> String:
	var lines: String = heading if named.size() <= MAX_SHAPES else "%s (%d things)" % [heading, named.size()]
	for item: String in named:
		lines += "\n· " + item
	return lines

## The node the tooltip should test the mouse against, or null while nothing is lying here.
func tooltip_target() -> Node3D:
	return pile if pile.visible and pile.has_meta("tooltip") else null

## The pictures shown now, over both markers.
func icons() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for row_node: Node3D in [heap_icons, herb_icons]:
		if not row_node.is_visible_in_tree():
			continue
		for child: Node in row_node.get_children():
			if child is Node3D and not child.is_queued_for_deletion():
				found.append(child)
	return found

## Where a picture stands on screen: its picture and its name, as `camera` draws them; empty when behind it.
func icon_rect(icon: Node3D, camera: Camera3D) -> Rect2:
	return picture_box(icon, camera, 0.55)

## A picture's box on screen with `half` its width either side (in a row's units), its name under it; empty behind the camera.
static func picture_box(icon: Node3D, camera: Camera3D, half: float) -> Rect2:
	var foot: Vector3 = icon.global_position
	var up: Vector3 = icon.global_transform.basis.y
	var side: Vector3 = icon.global_transform.basis.x
	var top: Vector3 = foot + up * (NAME_PIXELS / ICON_PIXELS + 1.1)
	if camera.is_position_behind(foot) or camera.is_position_behind(top):
		return Rect2()
	var rect := Rect2(camera.unproject_position(foot), Vector2.ZERO)
	for corner: Vector3 in [top - side * half, top + side * half, foot - side * half, foot + side * half]:
		rect = rect.expand(camera.unproject_position(corner))
	return rect

## Where a marker (the pile or the herb patch) stands on screen, by its extent; empty while it is not shown.
func marker_rect(marker: Node3D, camera: Camera3D) -> Rect2:
	if not marker.is_visible_in_tree() or not marker.has_meta("extent"):
		return Rect2()
	var box: AABB = marker.get_meta("extent")
	var rect := Rect2()
	var first: bool = true
	for corner: int in range(8):
		var point: Vector3 = marker.global_transform * box.get_endpoint(corner)
		if camera.is_position_behind(point):
			return Rect2()
		var at: Vector2 = camera.unproject_position(point)
		rect = Rect2(at, Vector2.ZERO) if first else rect.expand(at)
		first = false
	return rect

## What is under `point` of the screen: {"row": a picture's loot row} for a picture, {"marker": "heap" or "herbs"} for
## a marker, {} for neither. A picture over a marker is the picture's.
func loot_at(point: Vector2, camera: Camera3D) -> Dictionary:
	if camera == null or not is_visible_in_tree():
		return {}
	for icon: Node3D in icons():
		if icon_rect(icon, camera).has_point(point):
			return {"row": icon.get_meta("loot_row"), "icon": icon}
	for marker: Array in [[pile, "heap"], [herbs, "herbs"]]:
		var marker_node: Node3D = marker[0]
		if marker_rect(marker_node, camera).has_point(point):
			return {"marker": marker[1]}
	return {}
