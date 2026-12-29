extends RefCounted

const WALK_USEC: int = 8000
const STILL_USEC: int = 15000
const FILL_FRAME_USEC: int = 33333
const LEAST_TURN_USEC: int = 2000
const ENEMY_USEC: int = 1000
const FIGHT_USEC: int = 2000
const ACTIVE_USEC: int = 2000
const UNKNOWN_USEC: int = 4000
const RECOVERY_USEC: int = 1500000
const BUSY_USEC: int = 400000
const MARGIN_USEC: int = 2000
const FILL_USEC: int = FILL_FRAME_USEC - MARGIN_USEC
const BURST: int = 8

var online: bool = false
var reason: String = "offline"
var limit: int = 0
var _enemy_until: int = 0
var _fight_until: int = 0
var _busy_until: int = 0
var _last: int = -1

func blow(_event: Dictionary) -> void:
	_fight_until = Time.get_ticks_usec() + RECOVERY_USEC

func update(now: int, connected: bool, enemy: bool, fight: bool, known: bool, traffic: DelayMeter, maximum: int = FILL_USEC) -> void:
	online = connected
	if not online:
		reason = "offline"
		_last = -1
		_enemy_until = 0
		_fight_until = 0
		_busy_until = 0
		return
	if enemy:
		_enemy_until = now + RECOVERY_USEC
	if fight:
		_fight_until = now + RECOVERY_USEC
	if traffic.backed_up or traffic.poll_packages >= BURST:
		_busy_until = now + BUSY_USEC
	_busy_until = maxi(_busy_until, traffic.activity_at + BUSY_USEC)
	var desired: int = maximum
	if traffic.backed_up:
		reason = "backlog"
		desired = 0
	elif now < _enemy_until:
		reason = "enemy"
		desired = ENEMY_USEC
	elif now < _fight_until:
		reason = "combat"
		desired = FIGHT_USEC
	elif now < _busy_until:
		reason = "traffic"
		desired = ACTIVE_USEC
	elif not known:
		reason = "unknown"
		desired = UNKNOWN_USEC
	else:
		reason = "clear"
	@warning_ignore("integer_division")
	var rise: int = mini(1000, maxi(0, now - _last) / 100)
	limit = mini(desired, ACTIVE_USEC if _last < 0 else limit + rise)
	_last = now

func quiet() -> bool:
	return online and reason == "clear"

func least_turn() -> int:
	return mini(limit, LEAST_TURN_USEC) if quiet() else 0

func frame_usec(period: int, base: int, filling: bool) -> int:
	return maxi(period, FILL_FRAME_USEC) if filling or base + MARGIN_USEC >= period else period

func allowance(target: int, base: int, still: bool, floor_usec: int, filling: bool) -> int:
	var ceiling: int = WALK_USEC
	if still:
		ceiling = FILL_USEC if filling else STILL_USEC
	var spare: int = target - base - MARGIN_USEC
	return mini(mini(limit, ceiling), maxi(floor_usec, spare))

func remaining(left: int, target: int, elapsed: int, now: int) -> int:
	if not online:
		return left
	if limit <= ACTIVE_USEC:
		left = clampi(limit - (now - _last), 0, left)
	return clampi(target - MARGIN_USEC - elapsed, 0, left)
