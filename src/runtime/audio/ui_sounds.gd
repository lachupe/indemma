class_name UiSounds
extends Node

const CLICK: String = "ui.click"
const TOGGLE: String = "ui.click.toggle"
const PAGE: String = "ui.page"
const OPEN: String = "ui.open"
const CLOSE: String = "ui.close"
const ALERT: String = "ui.alert"
const EVENTS: Array[String] = [CLICK, TOGGLE, PAGE, OPEN, CLOSE, ALERT]

var shots: ShotVoices
var settings: SoundSettings
var root: Node = null
var windows: StringName = &""
var shown: Dictionary[int, bool] = {}

func _init(voices: ShotVoices) -> void:
	name = "Ui"
	shots = voices
	settings = voices.engine.settings
	var ids: Array[String] = []
	for event: String in EVENTS:
		var id: String = shots.sounds.heard_on(event)
		if not id.is_empty() and not ids.has(id):
			ids.append(id)
	shots.warm(ids)

func watch(under: Node, window_group: StringName) -> void:
	if under == null or under == root:
		return
	root = under
	windows = window_group
	under.get_tree().node_added.connect(on_added)
	for node: Node in under.find_children("*", "Control", true, false):
		take(node)

func on_added(node: Node) -> void:
	if root != null and is_instance_valid(root) and node is Control and root.is_ancestor_of(node):
		take.call_deferred(node)

static func press_event(button: BaseButton) -> String:
	return TOGGLE if button.toggle_mode else CLICK

static func shown_event(visible_now: bool) -> String:
	return OPEN if visible_now else CLOSE

func take(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is BaseButton:
		var button: BaseButton = node
		if not button.pressed.is_connected(play.bind(press_event(button))):
			button.pressed.connect(play.bind(press_event(button)))
	elif node is TabContainer:
		var tabs: TabContainer = node
		if not tabs.tab_selected.is_connected(paged):
			tabs.tab_selected.connect(paged)
	if node is Control and node.is_in_group(windows) and not shown.has(node.get_instance_id()):
		var window: Control = node
		shown[window.get_instance_id()] = window.is_visible_in_tree()
		window.visibility_changed.connect(seen.bind(window))

func paged(_tab: int) -> void:
	play(PAGE)

func seen(window: Control) -> void:
	var now: bool = window.is_visible_in_tree()
	var key: int = window.get_instance_id()
	if shown.get(key, false) == now:
		return
	shown[key] = now
	play(shown_event(now))

func alerted() -> void:
	play(ALERT)

func play(event: String) -> bool:
	if not settings.on(SoundSettings.UI_ON):
		return false
	var id: String = shots.sounds.heard_on(event)
	if id.is_empty():
		return false
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.rank = int(shots.sounds.number(id, "priority", 1.0))
	shot.urgent = event == ALERT
	return shots.play(shot)
