class_name SideColumn
extends VBoxContainer

const GROUPS: Array[Array] = [
	[["Comms", &"game.comms"], ["Group", &"toolbox.group"], ["News", &"game.news"], ["War", &"game.war"]],
	[["People", &"toolbox.people"], ["Journal", &"toolbox.journal"], ["Field", &"toolbox.field"]],
]
const NAMES: Dictionary[String, String] = {
	"News": "News, Help & Maps",
	"War": "War (War of the Ring, Warlords, Conquerors, Explorers)",
	"People": "People (Who, Where, Whois)",
	"Journal": "Journal (Quests, Achievements)",
	"Field": "Field (Track, Locate, Scout, Custom)",
}

var registry: MenuRegistry
var key_of: Callable = Callable()
var _entries: Array[Array] = []

func _init() -> void:
	name = "SideColumn"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.on_theme(self, repaint)
	add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	for index: int in range(GROUPS.size() - 1, -1, -1):
		if index < GROUPS.size() - 1:
			add_child(SystemButtons.group_divider(index + 1, true))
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

func set_badge(button_name: String, count: int, quiet: int = 0) -> void:
	SystemButtons.badge_on(get_node_or_null(NodePath(button_name)) as Button, count, quiet)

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
		if badge != null and badge.shows():
			badge.queue_redraw()
