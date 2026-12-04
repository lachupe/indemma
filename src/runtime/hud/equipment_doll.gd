class_name EquipmentDoll
extends Control

# The Equipment doll (CONTEXT.md "Equipment"; FEAT.25 decisions 2, 3, 7, 10, 11): one character's equipment, their
# figure slightly turned with each worn item in a large slot at its place on the body. The inventory window shows
# the player's own, which takes drags and actions; the same module shows an examined player's or mob's equipment
# view only (FEAT.33), where nothing is dragged.
#
# The figure is the character's own 3D body (set_body()), in a small stage of its own, darkened behind the slots and
# turned 25 degrees to the left, at one height for every race (troll to hobbit), so that the slots stand at the same body
# parts whatever the race. It wears what the world body wears (8.12): the weapon, the shield and what else is held,
# through RoomOccupantsBodies.player_gear().
#
# The two Hands are the character's right and left, marked R and L. A wielded weapon, a held thing and a light each
# take a Hand; there are no other "held" or "light" cells. A two-handed wield fills both, the second drawn fainter as
# the same weapon; a shield goes on the left Hand; a buckler is worn at the shoulder and takes no Hand. Shield and
# buckler are told apart by MUME's label ("worn on forearm"), the name and what players wrote down of the item
# (is_buckler()). While a weapon known to allow both modes is dragged, a target spanning both Hands is offered
# (offer_both_hands()): a drop there is `wield X 2`, a drop on one Hand `wield X`.
#
# The largest slots are the Hands, the body armour, the helmet, the vambraces and the greaves; the rest are smaller
# (decision 11). A thin condition bar is drawn only where MUME gave the condition, an empty slot shows a faint outline
# of what goes there, and there are no rarity colours.
#
# The layout after the user's look (2026-10-16): the helm, the breastplate, the belt, the greaves and the boots stand in
# one column down the middle, the helm the largest of them and the highest item; the cloak and the buckler level with
# each other; the quiver on the left and the backpack at the same height on the right (decision 6, chosen by
# looking); the Hands twice as tall as they are wide, a weapon in one drawn upright to fill it (upright_angle()).
#
# The doll's cells are ItemSlots; whoever is `owner_window` answers their drags and cards (the inventory window), or,
# view only, this doll itself, which takes no drop.

const CarriedLight = preload("res://src/runtime/bodies/carried_light.gd")
const ItemSlot = preload("res://src/runtime/hud/item_slot.gd")
const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")
const Model = preload("res://src/runtime/hud/inventory_model.gd")

## The space the cells are placed in; the doll scales it to its size, keeping its shape.
const DESIGN := Vector2(520, 680)
const HELM: float = 92.0
## The breastplate, the largest of the middle column (the user, 2026-10-16: "Breastplate should be bigger").
const CHEST: float = 104.0
const HUGE: float = 96.0
const LARGE: float = 76.0
const MEDIUM: float = 58.0
const SMALL: float = 44.0
## How much taller than wide a Hand is.
const HAND_TALL: float = 2.0
## The cells, character's right on the screen's left (the figure faces the viewer): [slot, place, centre in DESIGN,
## width, outline]. An outline is a pack picture's name (ItemClassifier.icon_texture()) or "glyph:" and an ItemGlyphs id.
const CELLS: Array = [
	["head", 0, Vector2(260, 56), HELM, "glyph:helmet"],
	["across_back", 0, Vector2(90, 70), MEDIUM, "Arrow"],
	["back", 0, Vector2(430, 70), MEDIUM, "Backpack"],
	["neck", 0, Vector2(236, 130), SMALL, "Necklace1"],
	["neck", 1, Vector2(284, 130), SMALL, "Necklace1"],
	["about", 0, Vector2(150, 150), MEDIUM, "glyph:cloak"],
	["buckler", 0, Vector2(370, 150), MEDIUM, "glyph:shield"],
	["body", 0, Vector2(260, 212), CHEST, "Armor_Metal"],
	["hands", 0, Vector2(148, 240), MEDIUM, "Glove"],
	["arms", 0, Vector2(372, 240), LARGE, "Armor_Metal2"],
	["waist", 0, Vector2(260, 302), MEDIUM, "glyph:belt"],
	["hand", 0, Vector2(58, 320), HUGE, "Sword"],
	["hand", 1, Vector2(462, 320), HUGE, "glyph:shield"],
	["wrist", 0, Vector2(150, 320), SMALL, "Ring6"],
	["wrist", 1, Vector2(372, 320), SMALL, "Ring6"],
	["finger", 0, Vector2(150, 372), SMALL, "Ring1"],
	["finger", 1, Vector2(372, 372), SMALL, "Ring1"],
	["legs", 0, Vector2(260, 400), LARGE, "glyph:greaves"],
	["feet", 0, Vector2(260, 500), MEDIUM, "glyph:boots"],
]
## The belt's attachments, below the figure: five cells, more where MUME lists more.
const BELT_CELLS: int = 5
const BELT_Y: float = 620.0
const BELT_STEP: float = 64.0
const BELT_ROW: int = 7
## The figure's stage: where it stands in DESIGN, how tall every race is drawn, how far it is turned, how dark.
const FIGURE_RECT := Rect2(110, 10, 300, 560)
const FIGURE_HEIGHT: float = EntityView.MANNEQUIN_HEIGHT
## Turned 25 degrees to the viewer's left (the user, 2026-10-16); the models face +Z, the camera, at no turn.
const FIGURE_TURN: float = -0.436
const FIGURE_SHADE := Color(0.40, 0.42, 0.46)
const HANDS: PackedStringArray = ["right", "left"]
## The joining line of a two-handed wield and the both-Hands target: muted gold.
const BOTH_COLOUR := Color(0.78, 0.68, 0.42, 0.55)

## Whoever answers the cells' can_drop, drop, tooltip_for, select_item, context_for and browse_container: the
## inventory window for the player's own doll; this doll itself while view only.
var owner_window: Object = null
## View only (FEAT.33): no drag out, no drop, no menu.
var view_only: bool = false
var classifier: ItemClassifier
## What players wrote down of items, for is_buckler() and allows_both_modes(); null where there is none.
var item_stats: ItemStats = null
## What examining items showed (the inventory window's), for the item card; may be null.
var item_database: ItemDatabase = null
## Every cell, the Hands, the buckler and the belt's included.
var cells: Array[Control] = []
## The items shown, as Char.Equipment gave them, and how they were arranged (arrange()).
var items: Array[Dictionary] = []
var arrangement: Dictionary = {}
## Shown only while a weapon known to allow both modes is dragged: a drop on it is a two-handed wield.
var both_target: Control
## For the cells' selected look; the inventory window keeps its own.
var selected_source: Dictionary = {}
var figure_frame := TextureRect.new()
var figure_stage := SubViewport.new()
var figure_camera := Camera3D.new()
var figure: EntityView = null
var figure_model: String = ""
var _belt_count: int = 0
## What the cells were last placed for (the doll's size and the belt's cells): place_cells() runs once per real change.
var _placed_for: Array = []
## upright_angle()'s answers by picture, so that each is measured once.
var _uprights: Dictionary = {}

func _init(sorter: ItemClassifier = null) -> void:
	name = "EquipmentDoll"
	classifier = sorter if sorter != null else SessionReaders.bare_classifier()
	custom_minimum_size = DESIGN * 0.6
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_stage()
	for spec: Array in CELLS:
		add_cell(str(spec[0]), int(spec[1]), float(spec[3]), str(spec[4]))
	fill_belt(BELT_CELLS)
	both_target = ItemSlot.new(SMALL)
	both_target.name = "BothHands"
	both_target.role = "equipment"
	both_target.slot = "two_handed"
	both_target.caption = "Both hands"
	both_target.visible = false
	add_child(both_target)
	hand(HANDS[0]).mark = "R"
	hand(HANDS[1]).mark = "L"
	resized.connect(place_cells)

func _ready() -> void:
	attach(owner_window, view_only)
	place_cells()

## Gives the cells to `answering` (the inventory window), or, `only_view` or with none, to this doll, which takes no
## drop (FEAT.33's view).
func attach(answering: Object, only_view: bool = false) -> void:
	owner_window = answering
	view_only = only_view or answering == null
	# The figure itself takes a drop where it falls between the cells (FIX.820): only an answering doll.
	mouse_filter = Control.MOUSE_FILTER_IGNORE if view_only else Control.MOUSE_FILTER_PASS
	for found: Control in cells + [both_target]:
		found.window = self if view_only else answering
		if found != both_target:
			found.role = "view" if view_only else "equipment"

## The cell a drop on the figure, between the cells, goes to (FIX.820; the user, 2026-12-03: "to drag on it"): the
## first cell the item is made for (the window's hints()) that is free, else the first it is made for; null where
## nothing says (an unknown thing: the player drops it on a cell). Dragging the doll's own item onto it is no move.
func figure_cell(data: Dictionary) -> Control:
	if view_only or owner_window == null or not owner_window.has_method(&"hints") or str(data.get("role", "")) == "equipment":
		return null
	var made_for: Control = null
	for found: Control in cells:
		if not is_instance_valid(found) or not found.visible or not bool(owner_window.call(&"hints", found, data)):
			continue
		if found.item.is_empty():
			return found
		if made_for == null:
			made_for = found
	return made_for

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var found: Control = figure_cell(data)
	return found != null and bool(owner_window.call(&"can_drop", found, data))

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var found: Control = figure_cell(data) if data is Dictionary else null
	if found != null:
		owner_window.call(&"drop", found, data)

# -- The figure -------------------------------------------------------------------------------------

## A world of its own for the figure, as the profile screen's preview has, lit from the front; its picture is drawn
## darkened behind the slots.
func build_stage() -> void:
	figure_frame.name = "Figure"
	figure_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figure_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figure_frame.modulate = FIGURE_SHADE
	add_child(figure_frame)
	figure_stage.size = Vector2i(FIGURE_RECT.size * 2.0)
	figure_stage.own_world_3d = true
	figure_stage.transparent_bg = true
	figure_stage.msaa_3d = Viewport.MSAA_4X
	figure_stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	figure_frame.add_child(figure_stage)
	figure_frame.texture = figure_stage.get_texture()
	figure_camera.fov = 30.0
	# Framed to the one height every race is drawn at, so the slots stand at the same body parts for all.
	var at := Vector3(0.0, FIGURE_HEIGHT * 0.52, FIGURE_HEIGHT * 2.25)
	figure_camera.transform = Transform3D(Basis.looking_at(Vector3(0.0, FIGURE_HEIGHT * 0.5, 0.0) - at), at)
	figure_stage.add_child(figure_camera)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.5, 0.4, 0.0)
	light.light_energy = 1.0
	figure_stage.add_child(light)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.64, 0.68)
	environment.ambient_light_energy = 0.4
	var world := WorldEnvironment.new()
	world.environment = environment
	figure_stage.add_child(world)

## Stands the character's body in the doll: `model` is the body's scene, as the player's profile chose it, or "" for
## none. Every race at FIGURE_HEIGHT (decision 10). The same model again keeps the figure as it is.
func set_body(model: String) -> void:
	if model == figure_model and (figure != null or model.is_empty()):
		return
	figure_model = model
	if figure != null:
		figure.queue_free()
		figure = null
	if model.is_empty() or not ResourceLoader.exists(model):
		return
	figure = EntityView.new()
	figure.high_quality_preview = true
	figure_stage.add_child(figure)
	figure.configure_creature({"model": model, "height": FIGURE_HEIGHT, "tint": Color(0.5, 0.5, 0.5)}, "")
	figure.rotation.y = FIGURE_TURN
	# The doll is not a figure of the room: no ring under it, no plate over it.
	for child: Node in figure.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is TorusMesh:
			(child as MeshInstance3D).visible = false
	if is_instance_valid(figure.plate):
		figure.plate.visible = false
	dress_figure()

## The figure wears what the world body wears: the weapon (in both hands where MUME said so), the shield and what
## else is held (RoomOccupantsBodies.player_gear(), 8.12).
func dress_figure() -> void:
	if figure == null:
		return
	var gear: Dictionary = RoomOccupantsBodies.player_gear(items)
	figure.weapons.set_weapon(str(gear["weapon"]), bool(gear["two_handed"]), str(gear["weapon"]).is_empty())
	figure.weapons.set_shield(str(gear["shield"]))
	figure.weapons.set_offhand(str(gear["offhand"]))
	figure.set_carried_light(CarriedLight.of(items, classifier))      # FIX.844: the light it carries, as in the world

# -- The cells --------------------------------------------------------------------------------------

func add_cell(slot: String, place: int, side: float, outline: String) -> Control:
	var cell: Control = ItemSlot.new(side)
	cell.role = "view" if view_only else "equipment"
	cell.window = self if view_only or owner_window == null else owner_window
	cell.slot = slot
	cell.place = place
	cell.caption = ""
	cell.condition_bar = true
	cell.clip_contents = slot == "hand"
	cell.name = "Slot_%s_%d" % [slot, place]
	cell.set_meta(&"side", side)
	if outline.begins_with("glyph:"):
		cell.set_outline_glyph(outline.trim_prefix("glyph:"))
	else:
		cell.outline_texture = classifier.icon_texture(outline)
	add_child(cell)
	cells.append(cell)
	return cell

## Makes sure the belt row has at least `count` cells.
func fill_belt(count: int) -> void:
	while _belt_count < count:
		add_cell("belt", _belt_count, MEDIUM, "Pouch")
		_belt_count += 1
	place_cells()

func cell(slot: String, place: int = 0) -> Control:
	for found: Control in cells:
		if found.slot == slot and found.place == place:
			return found
	return null

## A Hand's cell: "right" or "left", the character's.
func hand(side: String) -> Control:
	return cell("hand", HANDS.find(side))

## The scale from DESIGN to the doll's size, and where DESIGN's corner stands.
func design_scale() -> float:
	var room: Vector2 = size if size.x > 0.0 and size.y > 0.0 else custom_minimum_size
	return minf(room.x / DESIGN.x, room.y / DESIGN.y)

func design_corner() -> Vector2:
	var room: Vector2 = size if size.x > 0.0 and size.y > 0.0 else custom_minimum_size
	return (room - DESIGN * design_scale()) * 0.5

## Where a point of DESIGN is in the doll.
func to_doll(point: Vector2) -> Vector2:
	return design_corner() + point * design_scale()

## Where a cell's centre stands in DESIGN.
func centre_of(found: Control) -> Vector2:
	if found.slot == "belt":
		# Seven to a row at most, further rows above the first.
		var across: int = mini(_belt_count, BELT_ROW)
		var first: float = DESIGN.x * 0.5 - BELT_STEP * (across - 1) * 0.5
		var row: int = floori(found.place / float(BELT_ROW))
		return Vector2(first + BELT_STEP * (found.place % BELT_ROW), BELT_Y - row * BELT_STEP)
	for spec: Array in CELLS:
		if spec[0] == found.slot and spec[1] == found.place:
			return spec[2]
	return Vector2.ZERO

## Places the cells, the figure and the both-Hands target for the doll's size; nothing again for the same size and
## belt (FIX.818: each placing queues a redraw and a minimum update per cell, which multiplied a layout loop).
func place_cells() -> void:
	var placing: Array = [size, custom_minimum_size, _belt_count]
	if placing == _placed_for:
		return
	_placed_for = placing
	var scale: float = design_scale()
	figure_frame.position = to_doll(FIGURE_RECT.position)
	figure_frame.size = FIGURE_RECT.size * scale
	for found: Control in cells:
		var side: float = maxf(28.0, float(found.get_meta(&"side", MEDIUM)) * scale)
		var extent := Vector2(side, side * (HAND_TALL if found.slot == "hand" else 1.0))
		# The least size first: a cell keeps at least its minimum, which an earlier, larger placement set.
		found.custom_minimum_size = extent
		found.size = extent
		found.position = to_doll(centre_of(found)) - found.size * 0.5
	if both_target == null:
		return
	# Across both Hands at their tops, over the figure's waist, only while it is offered.
	var right: Control = hand(HANDS[0])
	var left: Control = hand(HANDS[1])
	var band: float = maxf(24.0, 30.0 * scale)
	both_target.position = Vector2(right.position.x, right.position.y - band - 4.0)
	both_target.custom_minimum_size = Vector2(left.get_rect().end.x - right.position.x, band)
	both_target.size = both_target.custom_minimum_size
	queue_redraw()

## A two-handed wield: a thin line under the figure joining the two Hands, so they read as one weapon in both.
func _draw() -> void:
	if not bool(arrangement.get("two_handed", false)):
		return
	var right: Rect2 = hand(HANDS[0]).get_rect()
	var left: Rect2 = hand(HANDS[1]).get_rect()
	var y: float = right.end.y + 5.0
	draw_line(Vector2(right.get_center().x, right.end.y), Vector2(right.get_center().x, y), BOTH_COLOUR, 1.0)
	draw_line(Vector2(right.get_center().x, y), Vector2(left.get_center().x, y), BOTH_COLOUR, 1.0)
	draw_line(Vector2(left.get_center().x, y), Vector2(left.get_center().x, left.end.y), BOTH_COLOUR, 1.0)

# -- What is worn -----------------------------------------------------------------------------------

## Shows `worn` (Char.Equipment items, in MUME's order) in the cells, and dresses the figure. What fits no cell is in
## arrangement.other, for the window to show beside the doll.
func show_items(worn: Array) -> void:
	items.assign(Model._copy(worn))
	arrangement = arrange(items, is_buckler)
	var belt: int = 0
	for key: String in arrangement["cells"]:
		if key.begins_with("belt:"):
			belt += 1
	fill_belt(maxi(BELT_CELLS, belt))
	for found: Control in cells:
		found.shared = false
		var index: int = int(arrangement["cells"].get("%s:%d" % [found.slot, found.place], -1))
		put(found, index)
	if bool(arrangement["two_handed"]):
		hand(HANDS[1]).shared = true
	for found: Control in cells:
		found.queue_redraw()
	dress_figure()
	queue_redraw()

func put(found: Control, index: int) -> void:
	found.upright = 0.0
	if index < 0 or index >= items.size():
		found.show_item({}, -1)
		return
	var item: Dictionary = items[index]
	var info: Dictionary = classifier.classify(str(item.get("name", "")))
	var picture: Texture2D = classifier.item_texture(str(item.get("name", "")), str(info.icon))
	if found.slot == "hand" and str(info.get("category", "")) == "weapon":
		found.upright = upright_angle(picture)
	found.show_item(item, index, info, picture)

## The turn that stands a long weapon's picture upright in a Hand: +45 degrees for one drawn from the upper left to
## the lower right, -45 for one from the lower left to the upper right, by where the picture's opaque pixels lie along
## its two diagonals; 0 where neither diagonal clearly holds it (an axe head, a round thing), or with no picture.
func upright_angle(picture: Texture2D) -> float:
	if picture == null:
		return 0.0
	var key: String = picture.resource_path if not picture.resource_path.is_empty() else str(picture.get_instance_id())
	if _uprights.has(key):
		return float(_uprights[key])
	var angle: float = 0.0
	var image: Image = GpuReadback.image(picture)
	if image != null and not image.is_empty():
		if image.is_compressed():
			image.decompress()
		image.resize(16, 16, Image.INTERPOLATE_BILINEAR)
		var falling: float = 0.0
		var rising: float = 0.0
		for y: int in range(16):
			for x: int in range(16):
				var alpha: float = image.get_pixel(x, y).a
				if absi(x - y) <= 2:
					falling += alpha
				if absi(x + y - 15) <= 2:
					rising += alpha
		if falling > rising * 1.4:
			angle = PI / 4.0
		elif rising > falling * 1.4:
			angle = -PI / 4.0
	_uprights[key] = angle
	return angle

## Where each worn item goes: {cells: {"slot:place": index}, two_handed, other: [index]}. Hands: the weapon wielded
## takes the right Hand, both in a two-handed wield; a shield the left; a buckler (`buckler` says which shield is one)
## its own cell at the shoulder; what is held or used as a light the first free Hand, right first. Two necks, wrists
## and fingers, one of everything else; the belt's attachments as many as there are. What finds no free cell, or
## names a slot the doll does not know, is `other`, never dropped.
static func arrange(worn: Array, buckler: Callable = Callable()) -> Dictionary:
	var placed: Dictionary = {}
	var other: Array[int] = []
	var two_handed: bool = false
	var counts: Dictionary = {"neck": 2, "wrist": 2, "finger": 2}
	var used: Dictionary = {}
	var hand_items: Array[int] = []
	for index: int in range(worn.size()):
		var item: Dictionary = worn[index]
		var slot: String = Model.cell_of(item)
		if slot in ["wielded", "shield", "held", "light"]:
			hand_items.append(index)
			continue
		if slot == "other":
			other.append(index)
			continue
		var place: int = int(used.get(slot, 0))
		if slot != "belt" and place >= int(counts.get(slot, 1)):
			other.append(index)
			continue
		used[slot] = place + 1
		placed["%s:%d" % [slot, place]] = index
	# The weapon first, then the shield, then what is held: the order of the Hands' rules, whatever MUME's order.
	for wanted: String in ["wielded", "shield", "held", "light"]:
		for index: int in hand_items:
			var item: Dictionary = worn[index]
			if Model.cell_of(item) != wanted:
				continue
			var free: Array[String] = []
			for side: int in range(2):
				if not placed.has("hand:%d" % side):
					free.append("hand:%d" % side)
			match wanted:
				"wielded":
					if bool(item.get("twoHanded", false)) and free.size() == 2:
						placed["hand:0"] = index
						placed["hand:1"] = index
						two_handed = true
					elif not free.is_empty():
						placed[free[0]] = index
					else:
						other.append(index)
				"shield":
					if buckler.is_valid() and bool(buckler.call(item)) and not placed.has("buckler:0"):
						placed["buckler:0"] = index
					elif not placed.has("hand:1"):
						placed["hand:1"] = index
					else:
						other.append(index)
				_:
					if not free.is_empty():
						placed[free[0]] = index
					else:
						other.append(index)
	return {"cells": placed, "two_handed": two_handed, "other": other}

## Whether a shield worn is a buckler, which takes no Hand: MUME's label for one ("worn on forearm"), its name, or
## what players wrote down of it (its type or identify words).
func is_buckler(item: Dictionary) -> bool:
	return buckler_named(item, item_stats)

## As is_buckler(), with the stats given; static for the window's tests and FEAT.33's views.
static func buckler_named(item: Dictionary, stats: ItemStats) -> bool:
	if "forearm" in str(item.get("label", "")).to_lower():
		return true
	var name: String = str(item.get("name", "")).to_lower()
	if "buckler" in name or "targe" in name:
		return true
	if stats == null:
		return false
	var entry: Dictionary = stats.find(str(item.get("name", "")))
	return "buckler" in JSON.stringify(entry.get("type", "")).to_lower() or "buckler" in str(entry.get("slot", "")).to_lower()

## Whether a weapon is known to allow both modes, one Hand and two: what players wrote down of it says it "can be
## wielded either one- or two-handed" (MumeDB's identify or consider). Unknown is no: the both-Hands target and the
## menu's Wield two-handed are offered only where it is known (decision 14).
static func allows_both_modes(item_name: String, stats: ItemStats) -> bool:
	if stats == null or item_name.is_empty():
		return false
	var entry: Dictionary = stats.find(item_name)
	var mumedb: Dictionary = entry.get("mumedb", {}) if entry.get("mumedb") is Dictionary else {}
	for part: String in ["identify", "consider"]:
		var block: Dictionary = mumedb.get(part, {}) if mumedb.get(part) is Dictionary else {}
		if "either" in str(block.get("wield", "")).to_lower():
			return true
	return "either" in str(entry.get("wield", "")).to_lower()

## Offers the target spanning both Hands while `data` (a drag) is a weapon known to allow both modes; anything else,
## or null, takes it away.
func offer_both_hands(data: Variant) -> void:
	var offered: bool = false
	if not view_only and data is Dictionary and str((data as Dictionary).get("kind", "")) == "mume_item" \
			and str((data as Dictionary).get("role", "")) in ["inventory", "equipment"]:
		offered = allows_both_modes(str((data as Dictionary).get("name", "")), item_stats)
	both_target.visible = offered
	if offered:
		move_child(both_target, get_child_count() - 1)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAG_BEGIN:
			offer_both_hands(get_viewport().gui_get_drag_data())
		NOTIFICATION_DRAG_END:
			both_target.visible = false

# -- View only: this doll answers its own cells -----------------------------------------------------

func can_drop(_cell: Control, _data: Dictionary) -> bool:
	return false

func drop(_cell: Control, _data: Dictionary) -> void:
	pass

## The one item card (ItemTooltip.for_item(), FIX.234), with the stats and the examined entry as the inventory's.
func tooltip_for(found: Control) -> Control:
	return ItemTooltip.for_item(found.item, classifier, item_stats, item_database, {}, found.info)

func select_item(_cell: Control) -> void:
	pass

func context_for(_cell: Control) -> void:
	pass

func browse_container(_cell: Control) -> void:
	pass
