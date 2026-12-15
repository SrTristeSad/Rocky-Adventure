extends RefCounted
# Optional pressure-powered lifts. A separate valve starts a repeating cycle.
# Only an active jet launches a grounded hero; it shares the normal spring rules.
const Art = preload("res://scripts/art.gd")
const Signals = preload("res://scripts/hazard_signals.gd")
const TouchInput = preload("res://scripts/touch_input.gd")
const ATLAS: String = "medieval/steam_vents.svg"
const CHARGE_TIME: float = 0.90
const ACTIVE_END: float = 2.0
const CYCLE: float = 3.60
const GOLD := Color("e7bd80")
const STEAM := Color("d1eeea")
const GREEN := Color("a5e1bc")
const DARK := Color("473b41")
var world
var vents: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("steam_vents",[]):
		vents.append({"valve":world.point(cfg["valve"]),"pad":world.point(cfg["pad"]),"enabled":false,"age":0.0})

func phase(vent: Dictionary) -> String:
	if not bool(vent["enabled"]):
		return "off"
	var age: float = float(vent["age"])
	if age<CHARGE_TIME:
		return "charging"
	if age<ACTIVE_END:
		return "active"
	return "cooling"

func toggle(index: int) -> bool:
	var vent: Dictionary = vents[index]
	vent["enabled"] = not bool(vent["enabled"])
	vent["age"] = 0.0
	var at: Vector2 = vent["valve"]
	world.cue("mechanism",at,0.35,GOLD)
	world.announce("Válvula aberta: vapor pressurizando." if vent["enabled"] else "Válvula fechada.")
	return true

func request(feet: Vector2, grounded: bool) -> bool:
	if world.in_bonus or not grounded:
		return false
	for i in range(vents.size()):
		var at: Vector2 = vents[i]["valve"]
		if absf(feet.x-at.x)<=13.0 and absf(feet.y-at.y)<3.0:
			return toggle(i)
	return false

func advance(index: int, delta: float) -> void:
	var vent: Dictionary = vents[index]
	if not bool(vent["enabled"]):
		return
	var old_phase: String = phase(vent)
	vent["age"] = fposmod(float(vent["age"])+maxf(delta,0.0),CYCLE)
	if old_phase!="active" and phase(vent)=="active":
		var at: Vector2 = vent["pad"]
		world.cue("water",at)
		world.add_fx("splash",at)

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	if TouchInput.just_pressed("interact"):
		request(world.hero.position,world.hero.is_on_floor())
	for i in range(vents.size()):
		advance(i,delta)

func launch_near(feet: Vector2, grounded: bool) -> bool:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return false
	for vent in vents:
		if phase(vent)=="active" and world.try_spring_at(vent["pad"],feet,grounded,STEAM):
			return true
	return false

func snapshot() -> Array:
	var saved: Array = []
	for vent in vents:
		saved.append(bool(vent["enabled"]))
	return saved

func restore(saved: Array) -> void:
	for i in range(vents.size()):
		vents[i]["enabled"] = i<saved.size() and bool(saved[i])
		# Warn before the first jet on retry, even if saved during emission.
		vents[i]["age"] = 0.0

func remaining(vent: Dictionary) -> float:
	var age: float = float(vent["age"])
	match phase(vent):
		"charging": return maxf(0.0,CHARGE_TIME-age)
		"active": return maxf(0.0,ACTIVE_END-age)
		"cooling": return maxf(0.0,CYCLE-age+CHARGE_TIME)
	return 0.0

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var feet: Vector2 = world.hero.position
	for vent in vents:
		var valve: Vector2 = vent["valve"]
		var pad: Vector2 = vent["pad"]
		var state: String = phase(vent)
		if feet.distance_to(valve)<22.0:
			return "V / LB: abra a válvula de vapor." if state=="off" else "V / LB: feche a válvula de vapor."
		if feet.distance_to(pad)>82.0:
			continue
		match state:
			"charging","cooling": return "VAPOR EM %.1fs" % remaining(vent)
			"active": return "SUBA NO JATO · %.1fs" % remaining(vent)
			"off": return "Abra a válvula próxima para usar o jato."
	return ""

func draw(camera: Vector2) -> void:
	if world.in_bonus or vents.is_empty():
		return
	var tex: Texture2D = Art.tex(ATLAS)
	for vent in vents:
		var valve: Vector2 = vent["valve"]
		var pad: Vector2 = vent["pad"]
		if absf(pad.x-camera.x)>300.0 or absf(pad.y-camera.y)>200.0:
			continue
		var state: String = phase(vent)
		var on: bool = state!="off"
		var active: bool = state=="active"
		world.draw_line(valve-Vector2(0,3),pad-Vector2(0,3),DARK,5.0)
		world.draw_line(valve-Vector2(0,3),pad-Vector2(0,3),Color("a98d70"),2.0)
		world.draw_texture_rect_region(tex,Rect2(valve-Vector2(12,24),Vector2(24,24)),Rect2(32 if on else 0,64,32,32))
		if active:
			var frame: int = int(world.clock*10.0)%4
			world.draw_texture_rect_region(tex,Rect2(pad-Vector2(16,64),Vector2(32,64)),Rect2(frame*32,0,32,64),Color(1,1,1,0.84))
		world.draw_texture_rect_region(tex,Rect2(pad-Vector2(12,20),Vector2(24,20)),Rect2(96 if active else 64,64,32,32))
		if on:
			var fraction: float = remaining(vent)/(ACTIVE_END-CHARGE_TIME) if active else remaining(vent)/(CYCLE-ACTIVE_END+CHARGE_TIME)
			Signals.progress_bar(world,valve-Vector2(14,30),28.0,fraction,GREEN if active else GOLD)
