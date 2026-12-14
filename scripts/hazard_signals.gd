extends RefCounted
# Shared presentation and collision thresholds for timed environmental hazards.
const WARNING_START: float = 0.40
const ACTIVE_START: float = 0.62
const SAFE := Color("86d8b6")
const AMBER := Color("f6ce83")
const DANGER := Color("fa9872")
const DARK := Color("28323e")

static func pulse_state(phase: float) -> String:
	if phase<0.0:
		return "disabled"
	if phase>=ACTIVE_START:
		return "active"
	if phase>=WARNING_START:
		return "warning"
	return "safe"

static func pulse_dangerous(phase: float) -> bool:
	return pulse_state(phase)=="active"

static func pulse_remaining(phase: float, period: float) -> float:
	match pulse_state(phase):
		"disabled": return 0.0
		"active": return maxf(0.0,1.0-phase)*period
	return maxf(0.0,ACTIVE_START-phase)*period

static func pulse_fraction(phase: float) -> float:
	match pulse_state(phase):
		"disabled": return 1.0
		"active": return clampf((1.0-phase)/(1.0-ACTIVE_START),0.0,1.0)
	return clampf((ACTIVE_START-phase)/ACTIVE_START,0.0,1.0)

static func pulse_hint(phase: float, period: float) -> String:
	match pulse_state(phase):
		"disabled": return ""
		"active": return "PERIGO · aguarde %.1fs" % pulse_remaining(phase,period)
		"warning": return "ATIVA EM %.1fs" % pulse_remaining(phase,period)
	return "PASSAGEM LIVRE · %.1fs" % pulse_remaining(phase,period)

static func progress_bar(canvas: CanvasItem, at: Vector2, width: float, fraction: float, tint: Color) -> void:
	if width<4.0:
		return
	canvas.draw_rect(Rect2(at,Vector2(width,5)),DARK)
	canvas.draw_rect(Rect2(at+Vector2(1,1),Vector2((width-2.0)*clampf(fraction,0.0,1.0),3)),tint)

static func draw_pulse(canvas: CanvasItem, rect: Rect2, phase: float) -> void:
	var state: String = pulse_state(phase)
	var tint: Color = DANGER if state=="active" else (AMBER if state=="warning" else SAFE)
	canvas.draw_rect(Rect2(rect.position+Vector2(0,rect.size.y-3),Vector2(rect.size.x,3)),DARK)
	if state=="active":
		canvas.draw_rect(rect,Color(0.95,0.52,0.20,0.32))
		for j in range(int(rect.size.x/16.0)):
			var at: Vector2 = rect.position+Vector2(j*16,0)
			canvas.draw_polyline(PackedVector2Array([at+Vector2(3,15),at+Vector2(9,5),at+Vector2(6,7),at+Vector2(13,0)]),Color("ffe19a"),2.0)
	elif state=="warning":
		canvas.draw_rect(rect,Color(1.0,0.85,0.26,0.24))
	# Edge brackets distinguish the area from a solid bridge, including while safe.
	for x in [rect.position.x,rect.end.x-2.0]:
		canvas.draw_rect(Rect2(x,rect.position.y,2,minf(rect.size.y,7.0)),tint)
	var width: float = minf(rect.size.x,48.0)
	var at := Vector2(rect.get_center().x-width*0.5,rect.position.y-7.0)
	progress_bar(canvas,at,width,pulse_fraction(phase),tint)
	# Disabled circuits show a check instead of a permanently active countdown.
	if state=="disabled":
		var p: Vector2 = rect.get_center()-Vector2(0,rect.size.y*0.5+13.0)
		canvas.draw_polyline(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-1,3),p+Vector2(5,-3)]),SAFE,1.5)

static func trap_warning(canvas: CanvasItem, origin: Vector2, landing: Vector2, remaining: float, duration: float) -> void:
	var tint: Color = AMBER if remaining>0.25 else DANGER
	canvas.draw_dashed_line(origin,landing,tint,1.0,5.0)
	# Draw the impact width, not a false platform.
	var p: Vector2 = landing+Vector2(0,7)
	canvas.draw_line(p+Vector2(-9,-5),p+Vector2(-9,2),tint,2.0)
	canvas.draw_line(p+Vector2(9,-5),p+Vector2(9,2),tint,2.0)
	canvas.draw_line(p+Vector2(-5,0),p+Vector2(5,0),tint,1.0)
	progress_bar(canvas,landing-Vector2(16,35),32.0,remaining/maxf(duration,0.01),tint)

static func safe_boundary(canvas: CanvasItem, x: float, center: Vector2) -> void:
	if absf(x-center.x)>250.0:
		return
	var y: float = center.y-87.0
	canvas.draw_dashed_line(Vector2(x,center.y-135.0),Vector2(x,center.y+135.0),Color(0.55,0.86,0.72,0.64),1.0,6.0)
	canvas.draw_rect(Rect2(x-31,y-13,62,17),DARK)
	canvas.draw_string(ThemeDB.fallback_font,Vector2(x-26,y),"ÁREA SEGURA",HORIZONTAL_ALIGNMENT_LEFT,-1,9,SAFE)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x+4,y+10),Vector2(x+13,y+15),Vector2(x+4,y+20)]),SAFE)
