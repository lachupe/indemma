class_name CombatTethers
extends RefCounted

# Who fights whom, drawn (TODO 12.8): the pairs read from Room.Chars and a tether on the floor for each. Moved out of
# combat_director.gd as a group; the state (_pairs, _pair_strip, _pairs_stale, PAIR_*) stays on the CombatDirector it is handed.

static func pair_key(a: int, b: int) -> String:
	return "%d:%d" % [a, b] if b == RoomChars.PLAYER else "%d:%d" % [mini(a, b), maxi(a, b)]

## The pairs fighting in the room, by Room.Chars: pair_key() -> PAIR_YOU (one fighting the player; the player's own
## opponent is left to its tether), PAIR_TARGET (the player's target -- the one picked, and the opponent, which
## is picked by itself while nothing else is (on_vitals()) -- and whom it fights, where that is not the player) or
## PAIR_OTHER. A pair counts once whichever of the two names the
## other.
static func fight_pairs(dir: CombatDirector) -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	if dir.chars == null or dir.occupants == null:
		return found
	var opponent: int = dir.targets.opponent_id()
	for id: int in dir.chars.order:
		if dir.occupants.view_of(id) == null:
			continue
		var foe: int = dir.occupants.foe_of(id)
		if foe == RoomChars.PLAYER:
			if id != opponent:
				found[pair_key(id, foe)] = CombatDirector.PAIR_YOU
			continue
		if foe < 0:
			continue
		var key: String = pair_key(id, foe)
		if id == dir.targets.selected or id == opponent:
			found[key] = CombatDirector.PAIR_TARGET
		elif not found.has(key):
			found[key] = CombatDirector.PAIR_OTHER
	return found

## Holds the tethers against fight_pairs(): a new pair gets one, fading in; one whose pair is no more fades out; a
## pair that became the target's, or stopped being, changes its look in place. Only when something changed
## (_pairs_stale); where the figures stand is followed every frame (update_pairs()).
static func sync_pairs(dir: CombatDirector) -> void:
	dir._pairs_stale = false
	var wanted: Dictionary[String, String] = fight_pairs(dir)
	for tether: CombatDirector.PairTether in dir._pairs:
		if not wanted.has(tether.key):
			tether.leaving = true
			continue
		tether.leaving = false
		dress_pair(dir, tether, wanted[tether.key])
		wanted.erase(tether.key)
	for key: String in wanted:
		var ids: PackedStringArray = key.split(":")
		var tether := CombatDirector.PairTether.new()
		tether.key = key
		tether.a = int(ids[0])
		tether.b = int(ids[1])
		tether.mesh = MeshInstance3D.new()
		tether.mesh.name = "Pair" + key.replace(":", "_").replace("-", "p")
		tether.mesh.mesh = dir._pair_strip
		tether.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tether.mesh.visible = false
		dir.add_child(tether.mesh)
		dress_pair(dir, tether, wanted[key])
		dir._pairs.append(tether)

static func dress_pair(dir: CombatDirector, tether: CombatDirector.PairTether, kind: String) -> void:
	if tether.kind == kind:
		return
	tether.kind = kind
	tether.width = CombatDirector.PAIR_WIDTHS[kind]
	tether.mesh.material_override = MaterialLibrary.standard(CombatDirector.PAIR_COLOURS[kind], 1.0, MaterialLibrary.UNSHADED | MaterialLibrary.ALPHA)

## Every frame: the tethers follow their figures and fade; one faded out is dropped. Reads the pairs again first
## where they changed. Nothing is made here.
static func update_pairs(dir: CombatDirector, delta: float) -> void:
	if dir._pairs_stale:
		sync_pairs(dir)
	for index: int in range(dir._pairs.size() - 1, -1, -1):
		var tether: CombatDirector.PairTether = dir._pairs[index]
		tether.shown = move_toward(tether.shown, 0.0 if tether.leaving else 1.0, delta / CombatDirector.PAIR_FADE)
		if tether.leaving and tether.shown <= 0.0:
			tether.mesh.queue_free()
			dir._pairs.remove_at(index)
			continue
		place_pair(dir, tether)

static func place_pair(dir: CombatDirector, tether: CombatDirector.PairTether) -> void:
	var first: EntityView = dir.occupants.view_of(tether.a) if dir.occupants != null else null
	var second: EntityView = dir.actor if tether.b == RoomChars.PLAYER else (dir.occupants.view_of(tether.b) if dir.occupants != null else null)
	if first == null or second == null or not is_instance_valid(first) or not is_instance_valid(second) \
			or not first.is_inside_tree() or not second.is_inside_tree() or not second.is_visible_in_tree() or tether.shown <= 0.0:
		tether.mesh.visible = false
		return
	var from: Vector3 = first.global_position + Vector3(0.0, CombatDirector.PAIR_LIFT, 0.0)
	var to: Vector3 = second.global_position + Vector3(0.0, CombatDirector.PAIR_LIFT, 0.0)
	var length: float = from.distance_to(to)
	if length < 0.1:
		tether.mesh.visible = false
		return
	var along: Vector3 = (to - from) / length
	var side: Vector3 = Vector3.UP.cross(along)
	if side.length() < 0.01:
		tether.mesh.visible = false
		return
	side = side.normalized()
	tether.mesh.global_transform = Transform3D(Basis(side * (tether.width * tether.shown), Vector3.UP, along * length), (from + to) * 0.5)
	tether.mesh.transparency = 1.0 - tether.shown
	tether.mesh.visible = true

## The pairs a tether is drawn for now, those fading out left out: pair_key() -> the kind. Read again first where
## Room.Chars, the pick or the opponent changed.
static func pair_tethers(dir: CombatDirector) -> Dictionary[String, String]:
	if dir._pairs_stale:
		sync_pairs(dir)
	var drawn: Dictionary[String, String] = {}
	for tether: CombatDirector.PairTether in dir._pairs:
		if not tether.leaving:
			drawn[tether.key] = tether.kind
	return drawn

## The tether between two of the room (`b` RoomChars.PLAYER for the player), or null: for the tests.
static func pair_mesh(dir: CombatDirector, a: int, b: int) -> MeshInstance3D:
	var key: String = pair_key(a, b)
	for tether: CombatDirector.PairTether in dir._pairs:
		if tether.key == key:
			return tether.mesh
	return null

static func clear_pairs(dir: CombatDirector) -> void:
	for tether: CombatDirector.PairTether in dir._pairs:
		tether.mesh.queue_free()
	dir._pairs.clear()
	dir._pairs_stale = true
