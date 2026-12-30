class_name SessionState
extends RefCounted

# MMapper.Session.State, read once (ARCH.5). Every reader that asks "is a character in the game", "is MUME gone" or "what
# does MMapper offer" asks here, and nothing else in src/ names the payload's `game` and `upstream` keys (the
# `session_parse` count of tests/architecture_smoke.gd). PackageRouter keeps the current one (`PackageRouter.session`) and
# applies it before it delivers the package, so a handler of that package sees the state it announces.

## The versions MMapper may offer, by the payload's key; a missing or non-numeric one is 0 (not offered).
const CAPABILITIES: PackedStringArray = ["quiet", "hidden", "log", "trade", "commandState"]

## The least MMapper this client works with (ARCH.8), the versions its session state must offer: the integration branch's
## own. The client keeps no text fallback for an older MMapper (ARCH.8: they are deleted), and missing() says what is short.
const MINIMUM: Dictionary[String, int] = {"quiet": 1, "hidden": 1}

## The packages and package fields this MMapper sends that the client may stop parsing MUME's text for (ARCH.8), by the
## payload's `packages`, named without "MMapper." ("Account.Reply.prompt", "Char.Refused", "Char.Needs", "Char.Affects", "Char.Consider", "Comm.Group", "Room.Social", "Xml.Element.verb"). The client no longer reads it (nothing gates on it); it stays as the announced set that the protocol smokes check.
const PREFIX: String = "MMapper."

## The names `packages` lists that this client knows (sent_packages()).
static func sent_packages() -> PackedStringArray:
	return PackedStringArray([Protocol.MMAPPER_ACCOUNT_REPLY.trim_prefix(PREFIX) + ".prompt",
		Protocol.MMAPPER_CHAR_REFUSED.trim_prefix(PREFIX),
		Protocol.MMAPPER_CHAR_NEEDS.trim_prefix(PREFIX), Protocol.MMAPPER_CHAR_AFFECTS.trim_prefix(PREFIX),
		Protocol.MMAPPER_CHAR_CONSIDER.trim_prefix(PREFIX), Protocol.MMAPPER_COMM_GROUP.trim_prefix(PREFIX),
		Protocol.MMAPPER_ROOM_SOCIAL.trim_prefix(PREFIX), Protocol.MMAPPER_QUESTION_STATE.trim_prefix(PREFIX),
		Protocol.MMAPPER_XML_ELEMENT.trim_prefix(PREFIX) + ".verb"])

## MMapper's word on its link to MUME ("connected", "disconnected", ...); "" where the payload says none.
var upstream: String = ""
## Whether the payload carried `upstream` at all: MMapper always writes it, a test's payload may not.
var has_upstream: bool = false
## Whether a character is in the game ("playing", "void", "menu", "rented", "quit", "unknown"); "" where none was said.
## "void" (FEAT.195): idle too long, MUME pulled the character out of its room; still in the game, and the next command
## brings it back.
var game: String = ""
## "driving" or "observing".
var role: String = "observing"
## `game` is "playing" and MUME is not gone.
var playing: bool = false
## `game` is "void" and MUME is not gone: in the game, out of its room until the next command (FEAT.195).
var in_void: bool = false
## A character is in the game: playing or in the void. What decides whether the world and the HUD are shown (MapGate).
var in_game: bool = false
var echoes: bool = true
## capability name -> the version MMapper offers (0 for none).
var capabilities: Dictionary[String, int] = {}
## The names `packages` lists; empty where it is missing (an old MMapper that sends none of them).
var packages: PackedStringArray = []

## The state a payload says.
static func of(payload: Variant) -> SessionState:
	var state := SessionState.new()
	var fields: Dictionary = payload if payload is Dictionary else {}
	state.has_upstream = fields.has("upstream")
	state.upstream = str(fields.get("upstream", ""))
	state.game = str(fields.get("game", ""))
	state.role = str(fields.get("role", "observing"))
	state.playing = state.game == "playing" and state.upstream != "disconnected"
	state.in_void = state.game == "void" and state.upstream != "disconnected"
	state.in_game = state.playing or state.in_void
	state.echoes = not fields.get("echo") is bool or bool(fields["echo"])
	for key: String in CAPABILITIES:
		state.capabilities[key] = whole(fields.get(key))
	var listed: Variant = fields.get("packages")
	if listed is Array:
		for name: Variant in listed as Array:
			if name is String:
				state.packages.append(name as String)
	return state

## `value` as a whole number (an int, a float or a string of digits), 0 for anything else.
static func whole(value: Variant) -> int:
	if value is int or value is float:
		return int(value)
	if value is String and (value as String).strip_edges().is_valid_int():
		return int(value)
	return 0

## What MMapper offers under `name` (0 for none).
func capability(name: String) -> int:
	return int(capabilities.get(name, 0))

## Whether MMapper says it sends the package or field `name` ("Char.Refused"), as `packages` lists it. Nothing in src/ gates on
## it any more (the client keeps no text fallback for an older MMapper); the protocol smokes ask it of the golden state.
func mapper_sends(name: String) -> bool:
	return name in packages

## What this state offers below MINIMUM, as "name (has N, needs M)": nothing for a payload that says nothing of MMapper's own
## session (no `upstream`: MMapper always writes it), as a test's or a demo's may.
func missing() -> PackedStringArray:
	var short: PackedStringArray = []
	if not has_upstream:
		return short
	for key: String in MINIMUM:
		if capability(key) < int(MINIMUM[key]):
			short.append("%s (has %d, needs %d)" % [key, capability(key), int(MINIMUM[key])])
	return short

## MUME has gone from under MMapper.
func gone() -> bool:
	return upstream == "disconnected"

## MUME is there (a payload that says nothing of it counts as there).
func up() -> bool:
	return not has_upstream or upstream == "connected"

## A character is out of the game with the session up: at the menu, rented or quit.
func away() -> bool:
	return game in ["rented", "quit", "menu"]

func driving() -> bool:
	return role == "driving" or role == "shared"

func shared() -> bool:
	return role == "shared"
