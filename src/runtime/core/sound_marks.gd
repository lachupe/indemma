class_name SoundMarks
extends RefCounted

const FIRE: StringName = &"pt.fire"
const TORCH: StringName = &"pt.torch"
const LAVA: StringName = &"pt.lava"
const WATERFALL: StringName = &"pt.waterfall"
const DRIPS: StringName = &"pt.drips"
const SPRAY: StringName = &"pt.spray"
const LEAVES: StringName = &"pt.leaves"
const ROOM: StringName = &"sound_room"
const ALL: Array[StringName] = [FIRE, TORCH, LAVA, WATERFALL, DRIPS, SPRAY, LEAVES]

const FIRES: Dictionary[String, StringName] = {"torch": TORCH, "hearth": FIRE, "campfire": FIRE, "brazier": FIRE}
const LAMPS: Dictionary[String, StringName] = {"torch": TORCH, "fire": FIRE, "campfire": FIRE, "great_fire": FIRE, "lava": LAVA}
const PARTICLES: Dictionary[String, StringName] = {"drips": DRIPS, "spray": SPRAY, "leaves": LEAVES, "embers": FIRE}

static func mark(node: Node, group: StringName, room: String) -> void:
	node.add_to_group(group)
	node.set_meta(ROOM, room)
