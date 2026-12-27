class_name SideColumn
extends VBoxContainer

const GROUPS: Array[Array] = [
	[["Who", &"toolbox.who"], ["Where", &"toolbox.where"], ["Whois", &"toolbox.whois"], ["Comms", &"game.comms"]],
	[["Quests", &"toolbox.quests"], ["Achievements", &"toolbox.achievements"], ["News", &"game.news"]],
	[["Track", &"toolbox.track"], ["Locate", &"toolbox.locate"], ["Scout", &"toolbox.scout"]],
]
const NAMES: Dictionary[String, String] = {"News": "News & Help"}
const REFRESH_SECONDS: float = 0.5

var registry: MenuRegistry
var key_of: Callable = Callable()
var _since: float = 0.0
var _entries: Array[Array] = []

func _init() -> void:
	name = "SideColumn"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.on_theme(self, repaint)
	add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	for index: int in range(GROUPS.size() - 1, -1, -1):
		if index < GROUPS.size() - 1:
			var divider := HSeparator.new()
			divider.name = "Divider%d" % (index + 1)
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(divider)
		for pair: Array in GROUPS[index]:
			add_child(_button(str(pair[0]), pair[1]))

static func width() -> float:
	return SystemButtons.SIDE

func _button(label: String, id: StringName) -> Button:
	var button := Button.new()
	HudStyle.framed_button(button, label, HudStyle.SMALL_SIZE)
	SystemButtons.pictured(button, label)
	button.name = label
	button.add_child(SystemButtons.BadgeOverlay.new())
	button.pressed.connect(func() -> void: run(id))
	_entries.append([button, id])
	return button

func bind(source: MenuRegistry, keys: Callable = Callable()) -> void:
	registry = source
	key_of = keys
	refresh()

func run(id: StringName) -> bool:
	return registry != null and registry.run(id)

func words_of(button: Button) -> String:
	return str(NAMES.get(str(button.name), str(button.name)))

func refresh() -> void:
	for pair: Array in _entries:
		var button: Button = pair[0]
		var entry: MenuRegistry.Entry = registry.find(pair[1]) if registry != null else null
		SystemButtons.refresh_button(button, entry, words_of(button), SystemButtons.key_in(key_of, entry))

func set_badge(button_name: String, count: int) -> void:
	SystemButtons.badge_on(get_node_or_null(NodePath(button_name)) as Button, count)

func button_of(id: StringName) -> Button:
	for pair: Array in _entries:
		if pair[1] == id:
			return pair[0]
	return null

func repaint() -> void:
	for pair: Array in _entries:
		var button: Button = pair[0]
		SystemButtons.tint(button)
		var badge := button.get_node_or_null("Badge") as SystemButtons.BadgeOverlay
		if badge != null and badge.count > 0:
			badge.queue_redraw()

func _process(delta: float) -> void:
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = 0.0
		refresh()
