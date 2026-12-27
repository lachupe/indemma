class_name GroupButton
extends Button

const ROOM: float = SystemButtons.SIDE + HudStyle.GAP_ROW
const WORDS: String = "Group"
const ENTRY: StringName = &"toolbox.group"
const REFRESH_SECONDS: float = 0.5

var registry: MenuRegistry
var key_of: Callable = Callable()
var _since: float = 0.0

func _init() -> void:
	name = "GroupButton"
	HudStyle.on_theme(self, repaint)
	HudStyle.framed_button(self, WORDS, HudStyle.SMALL_SIZE)
	SystemButtons.pictured(self, WORDS)
	position = Vector2(-ROOM, 0.0)
	pressed.connect(press)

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

func _process(delta: float) -> void:
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = 0.0
		refresh()
