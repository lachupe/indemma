class_name RuleSave
extends RefCounted

signal answered(answer: Answer)

class Request extends RefCounted:
	var number: int = 0
	var applied: int = 0
	var mine: InputProfile
	var seen: String = ""
	var moves: Array[Dictionary] = []

class Answer extends RefCounted:
	var number: int = 0
	var path: String = ""
	var said: PackedStringArray = []
	var error: String = ""
	var unsaved: String = ""
	var awaited: bool = false
	var written: bool = false
	var applied: bool = false
	var relaid: bool = false
	var stamp: String = ""
	var text: String = ""
	var state: InputProfile
	var read: InputProfile
	var taken: PackedStringArray = []

	func fail(why: String, after: String = "") -> void:
		error = why
		unsaved = after

class Wait extends RefCounted:
	var number: int = 0
	var then: Callable

var path: String = ""
var layer: InputProfile
var _asked: int = 0
var _answered: int = 0
var _applied: int = 0
var _lock := Mutex.new()
var _request: Request = null
var _answers: Array[Answer] = []
var _waits: Array[Wait] = []
var _written: int = 0
var _written_text: String = ""
var _written_state: InputProfile = null

func _init(of_path: String, of_layer: InputProfile) -> void:
	path = of_path
	layer = of_layer

func saving() -> bool:
	return _answered < _asked

func ask(then: Callable = Callable()) -> void:
	_asked += 1
	if then.is_valid():
		var wait := Wait.new()
		wait.number = _asked
		wait.then = then
		_waits.append(wait)
	var request := Request.new()
	request.number = _asked
	request.applied = _applied
	request.mine = layer.copied()
	request.seen = layer.seen
	request.moves = layer.moves.duplicate(true)
	layer.behind = true
	_lock.lock()
	var waiting: bool = _request != null
	_request = request
	_lock.unlock()
	if not waiting:
		IoQueue.in_order(work.bind(self), path)
	if then.is_valid():
		IoQueue.hurry_shared()
	if IoQueue.shared() == null:
		deliver()

static func work(save: RuleSave) -> void:
	save.write_waiting()

func write_waiting() -> void:
	_lock.lock()
	var request: Request = _request
	_request = null
	_lock.unlock()
	if request == null:
		return
	var answer: Answer = _write(request)
	_lock.lock()
	_answers.append(answer)
	_lock.unlock()
	deliver.call_deferred()

func _write(request: Request) -> Answer:
	var answer := Answer.new()
	answer.number = request.number
	answer.path = path
	var ahead: bool = request.applied < _written
	var known: String = _written_text if ahead else request.seen
	var held: Variant = ConfigTree.whole_text(path) if FileAccess.file_exists(path) else known
	if held == null:
		answer.fail(ConfigTree.unread(path), ", so it is not saved over: this change is written with your next one, once it can be read")
		return answer
	var text: String = str(held)
	var state: InputProfile = request.mine
	if ahead or text != known:
		state = request.mine.copied()
		var stood: InputProfile = InputProfile.parsed(known)
		var now: InputProfile = InputProfile.parsed(text)
		var clashes: PackedStringArray = state.take_outside(_written_state if ahead else stood, now)
		var lost: bool = Array(stood.keys()).any(func(key: String) -> bool: return not now.has_line(key))
		var why: String = CharConfigCopy.keep_text(path, known) if lost else ""
		if why.is_empty() and not clashes.is_empty():
			why = CharConfigCopy.keep(path)
		if not why.is_empty():
			answer.fail("%s was changed outside too and is not saved: %s" % [path.get_file(), why])
			return answer
		if lost:
			answer.said.append("%s lost lines outside the game: the file as it stood before is kept as %s" % [path.get_file(),
				CharConfigCopy.kept_as(path, known)])
		if not clashes.is_empty():
			answer.said.append("%s was changed outside too: your change here stands, the file as it was is kept as %s (%s)" % [
				path.get_file(), CharConfigCopy.kept_as(path, text), " · ".join(clashes)])
		answer.taken = state.other_keys(request.mine)
	var out: String = state.written_over(ConfigText.moved(text, request.moves))
	IoQueue.write_replace(path, out)
	answer.stamp = ConfigTree.stamp_of(path)
	if not ConfigTree.holds(path, out):
		answer.fail("%s cannot be written" % path.get_file(), ": this change lasts for this session only")
		return answer
	answer.written = true
	answer.text = out
	answer.state = state
	answer.read = InputProfile.parsed(out)
	_written = request.number
	_written_text = out
	_written_state = request.mine
	return answer

func deliver() -> void:
	_lock.lock()
	var got: Array[Answer] = _answers
	_answers = []
	_lock.unlock()
	for answer: Answer in got:
		var covered: int = answer.number - _answered
		_answered = answer.number
		if answer.written and answer.number == _asked:
			_applied = answer.number
			answer.applied = true
			answer.relaid = layer.take_saved(answer.text, answer.state, answer.read, answer.taken)
		var told: Array[Wait] = []
		while not _waits.is_empty() and _waits[0].number <= answer.number:
			told.append(_waits.pop_front())
		answer.awaited = told.size() == covered
		if not answer.error.is_empty() and not answer.awaited:
			answer.said.append(answer.error + answer.unsaved)
		for wait: Wait in told:
			wait.then.call(answer)
		answered.emit(answer)
