class_name SoundMarks
extends RefCounted

const FIRE: StringName = &"pt.fire"
const TORCH: StringName = &"pt.torch"
const LAVA: StringName = &"pt.lava"
const WATERFALL: StringName = &"pt.waterfall"
const DRIPS: StringName = &"pt.drips"
const SPRAY: StringName = &"pt.spray"
const LEAVES: StringName = &"pt.leaves"
const ALL: Array[StringName] = [FIRE, TORCH, LAVA, WATERFALL, DRIPS, SPRAY, LEAVES]

const FIRES: Dictionary[String, StringName] = {"torch": TORCH, "hearth": FIRE, "campfire": FIRE, "brazier": FIRE}
const LAMPS: Dictionary[String, StringName] = {"torch": TORCH, "fire": FIRE, "campfire": FIRE, "lava": LAVA}
const PARTICLES: Dictionary[String, StringName] = {"drips": DRIPS, "spray": SPRAY, "leaves": LEAVES, "embers": FIRE}
