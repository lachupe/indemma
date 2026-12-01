class_name RequestPictureDialog
extends ConfirmationDialog

# FEAT.363: asked when a map request (#createticket) is filed while the player's choice is "ask": may a picture of this view
# go with it? Yes / No for this request, Always / Never for every later one (kept by FindsShare, changeable in
# Settings › Data and logs › Picture with map requests). It only asks; FindsShare takes the picture and keeps the choice.

const TITLE: String = "Picture with the map request"
const ASK: String = ("Add a picture of this view to the request?\n\n" +
	"Only the 3D view as it was when you typed #createticket: no windows, chat or log text.")
const YES: String = "yes"
const NO: String = "no"
const ALWAYS: String = "always"
const NEVER: String = "never"

## Called once with YES, NO, ALWAYS or NEVER (closing the window is NO).
var answered: Callable = Callable()
var _settled: bool = false

func _init() -> void:
	title = TITLE
	dialog_text = ASK
	dialog_autowrap = true
	exclusive = false
	ok_button_text = "Yes"
	get_cancel_button().text = "No"
	add_button("Always", false, ALWAYS)
	add_button("Never", false, NEVER)
	confirmed.connect(func() -> void: settle(YES))
	canceled.connect(func() -> void: settle(NO))
	custom_action.connect(func(action: StringName) -> void:
		hide()
		settle(String(action)))

## Shows the question for one request; a later request asks again.
func open() -> void:
	_settled = false
	if is_inside_tree():
		WindowPlace.popup(self, Vector2i(460, 0))

func settle(choice: String) -> void:
	if _settled:
		return
	_settled = true
	if answered.is_valid():
		answered.call(choice)
