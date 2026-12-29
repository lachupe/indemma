class_name CombatTargets
extends RefCounted

# MUME's `label`s on the nameplates. The pick, the aim and the labels' bookkeeping are TargetState's (ARCH.20, part 3);
# the nameplates' words (`_plates`) stay on the CombatDirector it is handed.

## Writes each figure's labels on its nameplate, as MUME's room line has them: "Orc (a)".
static func sync_plates(dir: CombatDirector) -> void:
	dir._plates_stale = false
	if dir.chars == null or dir.occupants == null:
		return
	for id: int in dir.chars.occupants:
		var mob: Dictionary = dir.chars.occupants[id]
		var labels: String = ", ".join(RoomChars.labels_of(mob))
		if dir.occupants.is_dead(id) or labels == str(dir._plates.get(id, "")):
			continue
		var view: EntityView = dir.occupants.view_of(id)
		if view == null:
			# Not drawn yet: looked at again on the next change.
			dir._plates_stale = true
			continue
		dir._plates[id] = labels
		view.plate.set_title(RoomChars.plate_title(mob) + (" (%s)" % labels if not labels.is_empty() else ""))
