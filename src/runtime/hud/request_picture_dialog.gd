class_name RequestPictureDialog
extends ConfirmationDialog

# FEAT.363: asked when a map request (#createticket) is filed while the player's choice is "ask": may a picture of the
# whole screen (FEAT.686: windows and chat included) go with it? Yes / No for this request, Always / Never for every later one (kept by FindsShare, changeable in
# Settings › Profiles & Data › Picture with map requests). It only asks; FindsShare takes the picture and keeps the choice.
#
# FEAT.438 slice 2: the two answers say what they do -- Attach picture, Send without picture -- and the lasting choice
# is its own labelled check under the question (remember): ticked, Attach is Always and Send without is Never.
# Escape and the window's close send this request without a picture and keep nothing.

const TITLE: String = "Picture with the map request"
const ASK: String = ("Add a picture of your screen to the request?\n\n" +
	"The whole screen as it was when you typed #createticket, your windows, chat and log text included.")
const YES: String = "yes"
const NO: String = "no"
const ALWAYS: String = "always"
const NEVER: String = "never"
## The custom action of Send without picture.
const WITHOUT: StringName = &"without"
const REMEMBER_WORDS: String = "Do the same for every later request (Settings › Profiles & Data)"

## Called once with YES, NO, ALWAYS or NEVER (closing the window is NO).
var answered: Callable = Callable()
var _settled: bool = false
## The lasting choice, apart from the answer.
var remember := CheckBox.new()
var question := Label.new()

func _init() -> void:
	title = TITLE
	exclusive = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	question.text = ASK
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question.custom_minimum_size.x = 420.0
	column.add_child(question)
	remember.name = "Remember"
	remember.text = REMEMBER_WORDS
	column.add_child(remember)
	add_child(column)
	ok_button_text = "Attach picture"
	# Escape and the close: this request without a picture (canceled); the visible answer is a button of its own.
	get_cancel_button().visible = false
	add_button("Send without picture", true, WITHOUT)
	confirmed.connect(func() -> void: settle(ALWAYS if remember.button_pressed else YES))
	canceled.connect(func() -> void: settle(NO))
	custom_action.connect(func(action: StringName) -> void:
		hide()
		if action == WITHOUT:
			settle(NEVER if remember.button_pressed else NO)
		else:
			settle(String(action)))

## Shows the question for one request; a later request asks again.
func open() -> void:
	_settled = false
	remember.button_pressed = false
	if is_inside_tree():
		WindowPlace.popup(self, Vector2i(460, 0), "RequestPictureDialog")

func settle(choice: String) -> void:
	if _settled:
		return
	_settled = true
	if answered.is_valid():
		answered.call(choice)
