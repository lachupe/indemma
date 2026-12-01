class_name MouseLook
extends RefCounted

# The mouse turning the view with the pointer held (FEAT.307): one state for every view that looks so. First person always
# looks so; third person does when Settings > Interface > "Mouse turns the camera in third person" is ticked. While it
# looks, the pointer is hidden and held, moving the mouse turns the view (FirstPersonView in the eyes, OrbitRig in third
# person), a click acts on the middle of the screen (CommandRunner.mouse()) and the crosshair shows. Escape frees the
# pointer and takes it back (InputController.escape()), as it did in first person; whatever needs the pointer frees it
# here (the large map, the character sheet, the inventory, the profile and start screens), whichever view looks.

## The pointer was taken for looking, or given back.
signal looking_changed(on: bool)

## True while the mouse turns the view, with the pointer held.
var looking: bool = false
## Whether the view shown may look so (the explorer's: first person, or third person with the setting): asked at every
## set_looking(true); none, never.
var allowed: Callable = Callable()

## Holds the pointer so that moving the mouse turns the view (where the view shown allows it), or lets it go.
func set_looking(on: bool) -> void:
	var was: bool = looking
	looking = on and allowed.is_valid() and bool(allowed.call())
	if looking != was:
		looking_changed.emit(looking)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if looking else Input.MOUSE_MODE_VISIBLE
