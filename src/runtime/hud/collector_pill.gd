class_name CollectorPill
extends Button

# The collector's state on the top row (FEAT.462; the user, 2026-12-02: "Capture has state (should show above)"):
# Developer, Careful, Shunned m:ss (counting down), Disabled, as Collector.pill_text() words it. A click on an active
# mode gives Disabled, a click on Disabled the last mode (Collector.toggle()). It only reads and sets the collector:
# the mode is the collector's alone. Shown to every player, beside LiveCapture's developer-only capture mark.

const NAME: String = "CollectorPill"

var collector: Collector = null
var _shown: String = ""

## Made, bound to `collector` and put in `hud`'s top row (Hud.attach_capture_mark()).
static func attach(hud: Hud, bound: Collector) -> CollectorPill:
	var made := CollectorPill.new()
	made.bind(bound)
	if hud != null:
		hud.attach_capture_mark(made)
	return made

func _init() -> void:
	name = NAME
	HudStyle.bare_button(self, "", HudStyle.TINY_SIZE)
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Examining automatically: a click turns it off, or back on"
	pressed.connect(func() -> void:
		if collector != null:
			collector.toggle())

func bind(bound: Collector) -> void:
	collector = bound
	refresh()

## The words and colour for the state; cheap when nothing changed, so it runs each frame for the countdown.
func refresh() -> void:
	if collector == null:
		return
	var words: String = "examine: " + collector.pill_text()
	if words == _shown:
		return
	_shown = words
	text = words
	var token: StringName = &"text_dim"
	if collector.shunned():
		token = &"warning"
	elif collector.mode == Collector.DEVELOPER:
		token = &"danger"
	elif collector.mode == Collector.CAREFUL:
		token = &"good"
	HudStyle.tint(self, token)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.collector_pill")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.collector_pill")

func process_frame_work(_delta: float) -> void:
	refresh()
