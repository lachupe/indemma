extends RefCounted

# What a key does in a HUD with no world scene (FEAT.365): the key goes through the resolver (hud.bindings) and the
# command it answers is done by the very part the click reaches, as InputController does for a bound command
# (`#assist`, `#rescue`, `#target ...`, `#slot N`, `kill $target`, `flee`, `order $follower ...`). The key to command
# half is tests/client_bindings_smoke.gd's; this is for the tests of what the buttons and bars then do.

## The command bound to a chord in play, "" for none.
static func command_of(hud: Hud, chord: String) -> String:
	return hud.bindings.command_for(InputBindings.PLAY, InputBindings.parse_chord(chord).event())

## The chord pressed: its command done, unless a window shades the world or the key would type into a line being
## typed (InputController.may_press()). False for a key bound to nothing, or to a command this HUD alone cannot do.
static func press(hud: Hud, chord: String) -> bool:
	if not may_press(hud, InputBindings.parse_chord(chord).event()):
		return false
	return dispatch(hud, command_of(hud, chord))

static func may_press(hud: Hud, event: InputEventKey) -> bool:
	var fight: FightKeys = hud.fight_keys()
	return not fight.modal_open() and not (FightKeys.types_a_character(event) and fight.line_busy())

static func dispatch(hud: Hud, command: String) -> bool:
	var line: String = InputBindings.normal(command)
	var bar: TargetBar = hud.target
	var targets: TargetState = hud.fight_keys().targets
	match line:
		"":
			return false
		"#assist":
			bar.press_assist()
		"#rescue":
			bar.key_rescue()
		"#rescue worst":
			bar.press_save()
		"#target next":
			targets.cycle()
		"#target prev":
			targets.cycle(-1)
		"#target ally":
			targets.cycle(1, true)
		"#target friend":
			targets.cycle_friends()
		"#target kind":
			targets.cycle_kind()
		"#target label":
			bar.press_label()
		"#target a", "#target b", "#target c":
			bar.press_target(line.right(1))
		"kill $target":
			bar.press_hit()
		"flee":
			bar.press_flee()
		_:
			if line.begins_with("#slot "):
				return hud.fight_keys().press_slot(int(line.substr(6)))
			for order: Dictionary in OrderBar.ORDERS:
				if OrderBar.command_line(str(order["key"])) == line:
					return hud.orders.press(str(order["key"]))
			return false
	return true
