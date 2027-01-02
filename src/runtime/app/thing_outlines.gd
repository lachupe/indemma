class_name ThingOutlines
extends RefCounted

const HOVER_STRENGTH: float = 1.5
const REVEAL_STRENGTH: float = 0.9
const MARK_STRENGTH: float = 1.25
const THING_FILL: float = 0.05
const PICTURE_LIT: float = 1.25

class Thing extends RefCounted:
	var figure: EntityView = null
	var meshes: Array[MeshInstance3D] = []
	var words: Array[Node] = []
	var pictures: Array[Sprite3D] = []
	var colour: Color = Color.WHITE
	var fill: float = THING_FILL

var revealing: bool = false
var _ports: Contexts = null
var _thing_card: ThingCard = null
var _ground_loot: GroundLoot = null
var _hovered: Thing = null
var _hovered_named: bool = false
var _hovered_as: Array = []
var _figures: Array = []
var _laid: Dictionary[int, Array] = {}
var _pictures: Dictionary[int, Array] = {}
var _listed: Array = []
var _told: Array = []
var _sources: Array[Signal] = []
var _targets: TargetState = null
var _due: bool = false

func bind(ports: Contexts, thing_card: ThingCard, ground_loot: GroundLoot) -> void:
	unbind()
	_ports = ports
	_thing_card = thing_card
	_ground_loot = ground_loot
	_targets = ports.ui.combat.targets if ports != null and ports.ui != null and ports.ui.combat != null else null
	if _targets != null:
		_targets.selection_changed.connect(_on_mark_changed)
		_targets.target_changed.connect(_on_target_mark_changed)

func unbind() -> void:
	if _targets != null:
		if _targets.selection_changed.is_connected(_on_mark_changed):
			_targets.selection_changed.disconnect(_on_mark_changed)
		if _targets.target_changed.is_connected(_on_target_mark_changed):
			_targets.target_changed.disconnect(_on_target_mark_changed)
	_targets = null
	for source: Signal in _sources:
		if not source.is_null() and source.is_connected(_on_change):
			source.disconnect(_on_change)
	_sources.clear()
	_ports = null
	_thing_card = null
	_ground_loot = null
	_lift()

func _on_mark_changed(_info: Dictionary) -> void:
	paint()

func _on_target_mark_changed() -> void:
	paint()

func hover(thing: Thing, named: bool) -> void:
	if thing != null and thing == _hovered and named == _hovered_named:
		return
	var as_drawn: Array = [] if thing == null else [thing.figure, thing.meshes, thing.words, thing.pictures, thing.colour, named]
	if as_drawn == _hovered_as:
		return
	_hovered_as = as_drawn
	_hovered = thing
	_hovered_named = named
	paint()

func reveal(on: bool) -> void:
	if revealing == on:
		return
	revealing = on
	for source: Signal in _sources:
		if not source.is_null() and source.is_connected(_on_change):
			source.disconnect(_on_change)
	_sources.clear()
	if on:
		_listen()
	paint()

func _listen() -> void:
	if _thing_card != null and _thing_card.containers != null:
		_sources.append(_thing_card.containers.shown_changed)
	if _ground_loot != null and _ground_loot.view != null:
		_sources.append(_ground_loot.view.redrawn)
	if _ports != null and _ports.session != null and _ports.session.occupants != null:
		_sources.append(_ports.session.occupants.corpses.changed)
	var doors: DoorRow = _doors()
	if doors != null and doors.model != null:
		_sources.append(doors.model.updated)
	for source: Signal in _sources:
		source.connect(_on_change)

func _on_change(_what: Variant = null) -> void:
	if _due:
		return
	_due = true
	_repaint_if_changed.call_deferred()

## The facts that signal a change are told far more often than the room's usable things change (every prompt of a fight).
func _repaint_if_changed() -> void:
	_due = false
	if not revealing:
		return
	var things: Array[Thing] = _room_things()
	if _list_of(things) != _listed:
		_paint(things)

func paint() -> void:
	var things: Array[Thing] = []
	if revealing:
		things = _room_things()
	_paint(things)

static func _list_of(things: Array[Thing]) -> Array:
	var out: Array = []
	for thing: Thing in things:
		var one: Array = [thing.figure.get_instance_id() if is_instance_valid(thing.figure) else 0, thing.colour]
		for mesh: MeshInstance3D in thing.meshes:
			one.append(mesh.get_instance_id())
		for picture: Sprite3D in thing.pictures:
			one.append(picture.get_instance_id())
		for word: Node in thing.words:
			one.append(word.get_instance_id())
		out.append(one)
	return out

func _paint(things: Array[Thing]) -> void:
	_lift()
	_listed = _list_of(things)
	var told: Array = []
	if revealing:
		for thing: Thing in things:
			_lay(thing, REVEAL_STRENGTH if _hovered == null or not _same(thing, _hovered) else HOVER_STRENGTH)
			for word: Node in thing.words:
				told.append(word)
	for marked: Thing in _marked_things():
		_lay(marked, MARK_STRENGTH)
	if _hovered != null:
		_lay(_hovered, HOVER_STRENGTH)
		for word: Variant in _hovered.words:
			if not is_instance_valid(word):
				continue
			if _hovered_named:
				told.erase(word)
			else:
				told.append(word)
	for word: Variant in _told:
		if is_instance_valid(word) and word not in told:
			var gone: Node = word
			_tell(gone, false)
	for word: Node in told:
		_tell(word, true)
	_told = told

static func _same(one: Thing, other: Thing) -> bool:
	if one.figure != null or other.figure != null:
		return one.figure == other.figure
	return one.meshes == other.meshes

func _lay(thing: Thing, strength: float) -> void:
	var material: ShaderMaterial = WorldHover.rim(thing.colour, strength, thing.fill)
	var unfilled: ShaderMaterial = WorldHover.rim(thing.colour, strength)
	var figure: Variant = thing.figure
	if is_instance_valid(figure):
		var view: EntityView = figure
		view.marks.set_hover(material)
		_figures.append(view)
	for index: int in range(thing.meshes.size()):
		var found: Variant = thing.meshes[index]
		if not is_instance_valid(found):
			continue
		var mesh: MeshInstance3D = found
		var worn: ShaderMaterial = unfilled if cut_out(mesh) else material
		_laid[mesh.get_instance_id()] = [mesh, worn]
		BodyMarks.highlight_prop(mesh, worn)
	for index: int in range(thing.pictures.size()):
		var held: Variant = thing.pictures[index]
		if is_instance_valid(held):
			var picture: Sprite3D = held
			_grow(picture)

func _grow(picture: Sprite3D) -> void:
	var id: int = picture.get_instance_id()
	if _pictures.has(id):
		return
	_pictures[id] = [picture, picture.scale]
	picture.scale *= PICTURE_LIT

static func cut_out(mesh: MeshInstance3D) -> bool:
	if mesh.mesh == null:
		return false
	for surface: int in range(mesh.mesh.get_surface_count()):
		var material: Material = mesh.get_active_material(surface)
		if material is BaseMaterial3D:
			if (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				return true
		elif material is ShaderMaterial and (material as ShaderMaterial).get_shader_parameter("alpha_cut") != null:
			return true
	return false

func _lift() -> void:
	for figure: Variant in _figures:
		if is_instance_valid(figure):
			var view: EntityView = figure
			view.marks.set_hover(null)
	_figures.clear()
	for id: int in _laid:
		var one: Array = _laid[id]
		var found: Variant = one[0]
		if is_instance_valid(found):
			var mesh: MeshInstance3D = found
			var material: Material = one[1]
			BodyMarks.lift_prop(mesh, material)
	_laid.clear()
	for id: int in _pictures:
		var one: Array = _pictures[id]
		var found: Variant = one[0]
		if is_instance_valid(found):
			var picture: Sprite3D = found
			var before: Vector3 = one[1]
			picture.scale = before
	_pictures.clear()

static func _tell(word: Node, on: bool) -> void:
	if word is Nameplate:
		(word as Nameplate).tell(on)
	elif word is Label3D:
		(word as Label3D).visible = on

func _doors() -> DoorRow:
	if _ports == null or _ports.ui == null or _ports.ui.hud == null:
		return null
	return _ports.ui.hud.doors

func _room_things() -> Array[Thing]:
	var out: Array[Thing] = []
	if _ports == null or _ports.ui == null or _ports.ui.hud == null:
		return out
	var hud: Hud = _ports.ui.hud
	var item: Color = WorldHover.color_for(_ports, hud, "item", {})
	if _thing_card != null and _thing_card.containers != null:
		for drawn: Dictionary in _thing_card.containers.drawn_things():
			out.append(thing_of(drawn, item))
	if _ground_loot != null and _ground_loot.view != null and _ground_loot.view.is_visible_in_tree():
		var view: GroundItemsView = _ground_loot.view
		for marker: Array in [[view.pile, view.heap_icons], [view.herbs, view.herb_icons]]:
			var node: Node3D = marker[0]
			if not node.visible:
				continue
			var lying := Thing.new()
			lying.colour = item
			WorldHover.append_meshes(node, lying.meshes)
			var icons: Node3D = marker[1]
			lying.words.assign(GroundItemsView.names(icons))
			for icon: Node in icons.get_children():
				if not icon.is_queued_for_deletion():
					lying.pictures.append_array(GroundItemsView.pictures_of(icon))
			out.append(lying)
	var doors: DoorRow = _doors()
	if doors != null:
		var focus: Color = WorldHover.color_for(_ports, hud, "door", {})
		for one: Dictionary in doors.doors():
			var door := Thing.new()
			door.colour = focus
			door.meshes = WorldHover.door_meshes(_ports, TypedRead.text(one, "dir"))
			out.append(door)
	return out

func _marked_things() -> Array[Thing]:
	var out: Array[Thing] = []
	if _targets == null or _ports == null:
		return out
	var sel_thing: Thing = _thing_for_mark(_targets.selection_kind(), _targets.selection_thing_index(), _targets.selection_dir(), BodyMarks.CHOSEN_COLOUR)
	if sel_thing != null:
		out.append(sel_thing)
	var tgt_thing: Thing = _thing_for_mark(_targets.target_kind, _targets.target_thing_index(), _targets.target_dir(), BodyMarks.TARGET_COLOUR)
	if tgt_thing != null:
		out.append(tgt_thing)
	return out

func _thing_for_mark(kind: StringName, thing_idx: int, door_dir: String, colour: Color) -> Thing:
	if kind == TargetState.KIND_DOOR and not door_dir.is_empty():
		var meshes: Array[MeshInstance3D] = WorldHover.door_meshes(_ports, door_dir)
		if meshes.is_empty():
			return null
		var door := Thing.new()
		door.colour = colour
		door.meshes = meshes
		return door
	if kind == TargetState.KIND_ROOM_ITEM and thing_idx >= 0 and _thing_card != null and _thing_card.containers != null:
		var node: Node3D = _thing_card.containers.node_of(thing_idx)
		if node != null and is_instance_valid(node):
			return thing_of({"node": node}, colour)
	return null

## A thing from what the container view draws: {"node": its Node3D, "label": its words or null}.
static func thing_of(drawn: Dictionary, colour: Color) -> Thing:
	var thing := Thing.new()
	thing.colour = colour
	var node: Variant = drawn.get("node")
	if node is EntityView:
		thing.figure = node
	elif node is Node:
		var root: Node = node
		WorldHover.append_meshes(root, thing.meshes)
	var label: Variant = drawn.get("label")
	if label is Node:
		thing.words.append(label)
	return thing
