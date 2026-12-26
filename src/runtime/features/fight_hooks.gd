extends Node

# The fight's few ties to the explorer that are not movement: joined through the explorer's
# add_feature hook, so that the explorer itself needs only the one line.
#
#   * A step MUME refused -- too tired, get up first, the door closed, the mount refusing, engaged --
#     is said in a few words on the room panel's line under the exits, where the explorer already
#     says why a step of its own could not be taken (MapExplorer.flash). The same words float
#     beside the player (CombatDirector.on_move_refused).
#   * On a disconnect the director drops the flags and holds it kept about the player: a death
#     waiting for its relocation, a knockdown, the escape run's sprint, a spell being held.

## The typed contexts, bound by add_feature before this joins the tree (ARCH.17).
var ctx: Contexts = null

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	if ctx == null or ctx.ui.combat == null:
		return
	ctx.ui.combat.step_refused.connect(refused)

## A refused step's words, on the room panel's line.
func refused(words: String) -> void:
	if words.is_empty() or ctx == null or ctx.ui.hud == null:
		return
	ctx.ui.hud.notice().say(words, ActionNotice.SHOW_SECONDS, HudStyle.ink(null, &"warning"), true)

## Nothing observed outlives the link.
func forget() -> void:
	if ctx != null and ctx.ui.combat != null:
		ctx.ui.combat.forget()
