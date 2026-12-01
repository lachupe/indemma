class_name ClientVerbs
extends RefCounted

# The client's own bare words, which never reach MUME (ARCH.1, FEAT.147): asked once by SessionController.run_line().
# A verb that takes a line runs it and the line goes no further, so a verb cannot lose its `return` and send itself to
# MUME. Each verb carries an example line it takes; the contract test feeds every example and sees nothing sent.

class Verb extends RefCounted:
	var name: String
	## (text: String) -> bool: whether the verb takes the line.
	var takes: Callable
	## (text: String) -> void: what the verb does with a line it took.
	var run: Callable
	## Whether the line is echoed in the transcript before the verb runs (when the caller echoes at all).
	var echo: bool = true
	## A line the verb takes, for the contract test.
	var example: String

## The only bare client words (FEAT.364): a word without `#` only goes to MUME, except these two, which take a line
## only with no game to send it to. Every other client command is a `#` command (CommandRunner).
const ALLOWED: Array[String] = ["offline-door", "offline-step"]

var _verbs: Array[Verb] = []

## Registers a verb after the ones before it; the first that takes a line has it. `example` is required: a line `takes`
## accepts (where it can be at all: the offline step is taken only in free travel).
func add(name: String, takes: Callable, run: Callable, example: String, echo: bool = true) -> void:
	assert(not example.is_empty(), "client verb %s: an example line is required" % name)
	assert(name in ALLOWED, "client verb %s: a new client word is a # command (CommandRunner.add()), not a bare word" % name)
	var verb := Verb.new()
	verb.name = name
	verb.takes = takes
	verb.run = run
	verb.echo = echo
	verb.example = example
	_verbs.append(verb)

## The first verb that takes `text`, or null.
func find(text: String) -> Verb:
	for verb: Verb in _verbs:
		if bool(verb.takes.call(text)):
			return verb
	return null

func names() -> PackedStringArray:
	var out := PackedStringArray()
	for verb: Verb in _verbs:
		out.append(verb.name)
	return out

## The verb called `name`, or null.
func named(name: String) -> Verb:
	for verb: Verb in _verbs:
		if verb.name == name:
			return verb
	return null
