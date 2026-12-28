class_name GroupButton
extends Button

const ROOM: float = SystemButtons.SIDE + HudStyle.GAP_ROW
const WORDS: String = "Group"
const ENTRY: StringName = &"toolbox.group"

var registry: MenuRegistry
var key_of: Callable = Callable()

func _init() -> void:
	name = "GroupButton"
	HudStyle.on_theme(self, repaint)
	HudStyle.framed_button(self, WORDS, HudStyle.SMALL_SIZE)
	SystemButtons.pictured(self, WORDS)
	stand_at(0.0)
	pressed.connect(press)

func stand_at(down: float) -> void:
	position = Vector2(-ROOM, down)

func bind(source: MenuRegistry, keys: Callable = Callable()) -> void:
	registry = source
	key_of = keys
	refresh()

func press() -> bool:
	return registry != null and registry.run(ENTRY)

func refresh() -> void:
	var entry: MenuRegistry.Entry = registry.find(ENTRY) if registry != null else null
	SystemButtons.refresh_button(self, entry, WORDS, SystemButtons.key_in(key_of, entry))

func repaint() -> void:
	SystemButtons.tint(self)
