class_name PieceSurfaces
extends RefCounted

const CUT_AT: StringName = &"storey_cut_y"
const DECK: StringName = &"deck_opacity"
const SIDE: StringName = &"side_faded"
const IN_WAY: StringName = &"faded"
const SHELL: StringName = &"shell_open"
const REQUESTS: Array[StringName] = [CUT_AT, DECK, SIDE, IN_WAY, SHELL]
const FAINT_LOOK: StringName = &"faint_look"
const FADE_HIDES: StringName = &"fade_hides"
const HELD: StringName = &"held_surfaces"

class Held:
	extends RefCounted
	var own: Array[Material] = []
	var looks: Array[Material] = []
	var put: Array[Material] = []
	var shadow: int = -1
	var hides: bool = false
	var shown: bool = true

static func is_stair(piece: Node) -> bool:
	return piece.is_in_group(RoomWaysBuilder.STAIR_MODELS)

static func claim(piece: GeometryInstance3D, name: StringName, value: Variant) -> void:
	if value == null:
		if not piece.has_meta(name):
			return
		piece.remove_meta(name)
	else:
		if claims(piece, name, value):
			return
		piece.set_meta(name, value)
	var held: Held = held_of(piece)
	_draw(piece, held, _own_of(piece, held))

static func fade(piece: GeometryInstance3D, name: StringName, on: bool, faint_look: Callable = Callable(), key: Variant = true) -> void:
	if on and faint_look.is_valid():
		piece.set_meta(FAINT_LOOK, faint_look)
	claim(piece, name, key if on else null)

static func ask_side(piece: GeometryInstance3D, asker: int, side: int, on: bool) -> void:
	var asked: Dictionary[int, int] = {}
	if piece.has_meta(SIDE):
		var before: Dictionary[int, int] = piece.get_meta(SIDE)
		asked.merge(before)
	var sides: int = asked.get(asker, 0)
	sides = sides | (1 << side) if on else sides & ~(1 << side)
	if sides == 0:
		asked.erase(asker)
	else:
		asked[asker] = sides
	claim(piece, SIDE, null if asked.is_empty() else asked)

static func claims(piece: GeometryInstance3D, name: StringName, value: Variant) -> bool:
	if not piece.has_meta(name):
		return false
	var before: Variant = piece.get_meta(name)
	return typeof(before) == typeof(value) and before == value and _stands(piece, held_of(piece))

static func redress(piece: GeometryInstance3D, change: Callable) -> void:
	var held: Held = held_of(piece)
	var own: Array[Material] = _own_of(piece, held)
	if own[0] == null:
		return
	var changed: Material = change.call(own[0])
	own[0] = changed
	_draw(piece, held, own)

static func restyle(piece: GeometryInstance3D, change: Callable) -> void:
	var held: Held = held_of(piece)
	var own: Array[Material] = _own_of(piece, held)
	var looks: Array[Material] = _looks_of(piece, own)
	if own[0] == null and piece is MeshInstance3D:
		for slot: int in range(1, own.size()):
			if looks[slot - 1] != null:
				var changed: Material = change.call(looks[slot - 1])
				own[slot] = changed
	elif own[0] != null:
		var whole: Material = change.call(own[0])
		own[0] = whole
	_draw(piece, held, own)

static func wear_as(piece: MeshInstance3D, other: MeshInstance3D) -> void:
	var held: Held = held_of(piece)
	var own: Array[Material] = _own_of(piece, held)
	var given: Array[Material] = _own_of(other, held_of(other))
	for slot: int in range(own.size()):
		own[slot] = given[slot] if slot < given.size() else null
	_draw(piece, held, own)

static func own_override(piece: GeometryInstance3D) -> Material:
	return _own_of(piece, held_of(piece))[0]

static func clear_storey_cut(piece: GeometryInstance3D) -> void:
	claim(piece, CUT_AT, null)

static func opens_over_head(piece: GeometryInstance3D) -> bool:
	return _looks_of(piece, _own_of(piece, held_of(piece))).any(_thins)

static func held_of(piece: GeometryInstance3D) -> Held:
	if not piece.has_meta(HELD):
		return null
	var held: Held = piece.get_meta(HELD)
	return held

static func _thins(look: Material) -> bool:
	return look != null and (not look is ShaderMaterial or Palette.lies_over(look as ShaderMaterial))

static func _asked(piece: GeometryInstance3D) -> bool:
	for name: StringName in REQUESTS:
		if piece.has_meta(name):
			return true
	return false

static func _worn_by(piece: GeometryInstance3D) -> Array[Material]:
	var worn: Array[Material] = [piece.material_override]
	var single := piece as MeshInstance3D
	if single != null:
		for surface: int in range(single.get_surface_override_material_count()):
			worn.append(single.get_surface_override_material(surface))
	return worn

static func _own_of(piece: GeometryInstance3D, held: Held) -> Array[Material]:
	var own: Array[Material] = _worn_by(piece)
	if held != null:
		for slot: int in range(mini(own.size(), held.put.size())):
			if own[slot] == held.put[slot]:
				own[slot] = held.own[slot]
	return own

static func _mesh_of(piece: GeometryInstance3D) -> Mesh:
	var single := piece as MeshInstance3D
	if single != null:
		return single.mesh
	var batch := piece as MultiMeshInstance3D
	return batch.multimesh.mesh if batch != null and batch.multimesh != null else null

static func _looks_of(piece: GeometryInstance3D, own: Array[Material]) -> Array[Material]:
	var looks: Array[Material] = []
	if own[0] != null:
		looks.append(own[0])
		return looks
	var mesh: Mesh = _mesh_of(piece)
	if mesh == null:
		return looks
	for surface: int in range(mesh.get_surface_count()):
		var over: Material = own[surface + 1] if surface + 1 < own.size() else null
		looks.append(over if over != null else mesh.surface_get_material(surface))
	return looks

static func _stands(piece: GeometryInstance3D, held: Held) -> bool:
	return held != null and _worn_by(piece) == held.put and _looks_of(piece, held.own) == held.looks and not (held.hides and piece.visible)

static func _draw(piece: GeometryInstance3D, held: Held, own: Array[Material]) -> void:
	var next: Held = null
	if _asked(piece):
		next = Held.new()
		next.own = own
		next.looks = _looks_of(piece, own)
		next.put = _picture(piece, own, next.looks)
	_put_on(piece, next.put if next != null else own)
	_cast(piece, held, next)
	_show(piece, held, next)
	if next != null:
		piece.set_meta(HELD, next)
		return
	for name: StringName in [HELD, FAINT_LOOK]:
		if piece.has_meta(name):
			piece.remove_meta(name)

static func _picture(piece: GeometryInstance3D, own: Array[Material], looks: Array[Material]) -> Array[Material]:
	var put: Array[Material] = []
	put.assign(own)
	if looks.is_empty():
		return put
	if own[0] != null or piece.has_meta(SHELL) or piece is MultiMeshInstance3D:
		if looks[0] != null and (not piece is MultiMeshInstance3D or _one_look(looks)):
			var whole: Material = _look(piece, looks[0])
			if whole != looks[0]:
				put[0] = whole
		return put
	for slot: int in range(1, own.size()):
		var look: Material = looks[slot - 1]
		if look == null:
			continue
		var shown: Material = _look(piece, look)
		if shown != look:
			put[slot] = shown
	return put

static func _one_look(looks: Array[Material]) -> bool:
	return looks.count(looks[0]) == looks.size()

static func _put_on(piece: GeometryInstance3D, materials: Array[Material]) -> void:
	Palette.wear(piece, materials[0])
	var single := piece as MeshInstance3D
	if single == null:
		return
	for slot: int in range(1, materials.size()):
		if single.get_surface_override_material(slot - 1) != materials[slot]:
			single.set_surface_override_material(slot - 1, materials[slot])

static func _cast(piece: GeometryInstance3D, held: Held, next: Held) -> void:
	var taken: bool = held != null and held.shadow >= 0 and piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if next != null and piece.has_meta(DECK):
		next.shadow = held.shadow if taken else int(piece.cast_shadow)
		DrawReach.none(piece)
	elif taken:
		DrawReach.put_back(piece, held.shadow)

static func _show(piece: GeometryInstance3D, held: Held, next: Held) -> void:
	var taken: bool = held != null and held.hides and not piece.visible
	var shown: bool = held.shown if taken else piece.visible
	if next != null and _hides(piece, next):
		next.hides = true
		next.shown = shown
		piece.visible = false
	elif taken:
		piece.visible = shown

static func _hides(piece: GeometryInstance3D, held: Held) -> bool:
	if not piece is MultiMeshInstance3D or held.own[0] != null or held.looks.is_empty():
		return false
	return piece.has_meta(SIDE) or ((piece.has_meta(DECK) or piece.has_meta(IN_WAY)) and not _one_look(held.looks))

static func _look(piece: GeometryInstance3D, look: Material) -> Material:
	if piece.has_meta(SHELL):
		var values: Dictionary[StringName, Variant] = piece.get_meta(SHELL)
		return WindowRoofs.shell_look(look, values)
	var shown: Material = look
	var faint: bool = false
	if piece.has_meta(DECK) and _thins(look):
		var opacity: float = piece.get_meta(DECK)
		shown = WallFade.over_head(look, opacity)
		faint = true
	elif piece.has_meta(SIDE) or piece.has_meta(IN_WAY):
		shown = _faint(piece, look)
		faint = true
	if not piece.has_meta(CUT_AT):
		return shown
	var cut_y: float = piece.get_meta(CUT_AT)
	if faint or WallFade.is_fade_material(shown):
		return Palette.cut_fade(shown, cut_y)
	var shaded := shown as ShaderMaterial
	return Palette.cut(shaded, cut_y) if Palette.cuts(shaded) else Chamber.faint(shown)

static func _faint(piece: GeometryInstance3D, look: Material) -> Material:
	if piece.has_meta(FAINT_LOOK):
		var faint_look: Callable = piece.get_meta(FAINT_LOOK)
		if faint_look.is_valid():
			var shown: Material = faint_look.call(look, piece)
			return shown
	return Chamber.faint(look) if piece.has_meta(FADE_HIDES) else Chamber.translucent_copy(look)
