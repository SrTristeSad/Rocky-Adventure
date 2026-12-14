extends RefCounted
# Presentation-only motion helpers. Never write velocity or combat timers here.
static func air_phase(vertical: float, previous: String) -> String:
	if vertical < -18.0:
		return "rise"
	if vertical > 18.0:
		return "fall"
	return "fall" if previous=="fall" else "apex"

static func run_rate(horizontal: float, normal_speed: float) -> float:
	return clampf(absf(horizontal)/maxf(normal_speed,1.0),0.65,1.30)

static func pose_frame(count: int, fraction: float) -> int:
	return clampi(roundi(float(maxi(0,count-1))*clampf(fraction,0.0,1.0)),0,maxi(0,count-1))

static func swim_fraction(vertical: float) -> float:
	if vertical < -22.0:
		return 0.25
	if vertical > 22.0:
		return 0.75
	return 0.5
