extends RefCounted
# Input forgiveness and acceleration policy; top speed and jump arc stay unchanged.
const JUMP_BUFFER_TIME: float = 0.16
const ATTACK_BUFFER_TIME: float = 0.16
const SHORT_JUMP: float = -95.0

static func buffer_time(remaining: float, delta: float, requested: bool, allowed: bool, window: float) -> float:
	if not allowed:
		return 0.0
	return window if requested else maxf(0.0,remaining-delta)

static func acceleration(theme: String, grounded: bool, move: float, current: float, target: float) -> float:
	# Keep the original ice friction and aerial acceleration.
	if theme=="snow":
		return 210.0 if absf(move)>0.01 else 80.0
	if not grounded:
		return 1000.0
	if absf(move)<=0.01 or current*target<0.0:
		return 1600.0
	return 1300.0
