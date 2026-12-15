extends RefCounted
# Optional local currents: valves release a bounded directional swim assistance.
# The water volume, collision geometry, oxygen and gate conditions are unchanged.
const Art = preload("res://scripts/art.gd")
const ATLAS: String = "medieval/current_valves.svg"
const MAX_FLOW: float = 55.0
const EDGE_FADE: float = 12.0
const CYAN := Color("a5e5ea")
const GOLD := Color("eac28a")
var world
var currents: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("water_currents",[]):
		currents.append({"valve":world.point(cfg["valve"]),"area":world.area(cfg["area"]),
			"pool":int(cfg["pool"]),"flow":Vector2(float(cfg["flow"][0]),float(cfg["flow"][1])).limit_length(MAX_FLOW),
			"enabled":false})

func activate(index: int) -> bool:
	var current: Dictionary = currents[index]
	if bool(current["enabled"]):
		return false
	current["enabled"] = true
	var valve: Vector2 = current["valve"]
	world.burst(valve-Vector2(0,12),CYAN)
	world.add_fx("spark",valve-Vector2(0,12))
	world.cue("mechanism",valve,0.5,CYAN)
	world.announce("Válvula aberta! Corrente de água ativada.")
	return true

func wet_area(current: Dictionary) -> Rect2:
	var rect: Rect2 = current["area"]
	var pool: int = int(current["pool"])
	if pool<0 or pool>=world.water_rects.size():
		return Rect2()
	return rect.intersection(world.water_rects[pool])

func step() -> void:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	if not world.is_water(world.hero.position-Vector2(0,1)):
		return
	for i in range(currents.size()):
		var current: Dictionary = currents[i]
		if not bool(current["enabled"]) and world.hero.can_hit(current["valve"]):
			activate(i)

func edge_weight(rect: Rect2, at: Vector2) -> float:
	if not rect.has_point(at):
		return 0.0
	var dx: float = minf(at.x-rect.position.x,rect.end.x-at.x)
	var dy: float = minf(at.y-rect.position.y,rect.end.y-at.y)
	return clampf(minf(dx,dy)/EDGE_FADE,0.0,1.0)

func flow_at(at: Vector2) -> Vector2:
	if world.in_bonus:
		return Vector2.ZERO
	var total: Vector2 = Vector2.ZERO
	for current in currents:
		if not bool(current["enabled"]):
			continue
		var wet: Rect2 = wet_area(current)
		if wet.has_area():
			var flow: Vector2 = current["flow"]
			total += flow*edge_weight(wet,at)
	# Even intersecting authored currents must remain possible to swim against.
	return total.limit_length(MAX_FLOW)

func snapshot() -> Array:
	var saved: Array = []
	for current in currents:
		saved.append(bool(current["enabled"]))
	return saved

func restore(saved: Array) -> void:
	for i in range(currents.size()):
		currents[i]["enabled"] = i<saved.size() and bool(saved[i])

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var feet: Vector2 = world.hero.position
	for current in currents:
		var at: Vector2 = current["valve"]
		if not bool(current["enabled"]) and feet.distance_to(at)<90.0:
			return "X / J: abra a válvula submersa."
		if bool(current["enabled"]) and wet_area(current).has_point(feet-Vector2(0,1)):
			var flow: Vector2 = current["flow"]
			return "CORRENTE · subida assistida" if flow.y<0.0 else "CORRENTE · natação assistida"
	return ""

func draw(camera: Vector2) -> void:
	if world.in_bonus or currents.is_empty():
		return
	var tex: Texture2D = Art.tex(ATLAS)
	var view := Rect2(camera-Vector2(260,155),Vector2(520,310))
	for current in currents:
		var at: Vector2 = current["valve"]
		var enabled: bool = bool(current["enabled"])
		if view.grow(24.0).has_point(at):
			var source := Rect2(32 if enabled else 0,0,32,32)
			world.draw_texture_rect_region(tex,Rect2(at-Vector2(16,32),Vector2(32,32)),source)
		var wet: Rect2 = wet_area(current)
		if not enabled or not wet.has_area() or not wet.intersects(view):
			continue
		draw_flow(wet,view,current["flow"])

func draw_flow(wet: Rect2, view: Rect2, flow: Vector2) -> void:
	var visible: Rect2 = wet.intersection(view)
	if visible.size.x<16.0 or visible.size.y<16.0 or flow.length_squared()<1.0:
		return
	var dir: Vector2 = flow.normalized()
	var side: Vector2 = dir.orthogonal()
	var safe: Rect2 = visible.grow(-7.0)
	var travel: Vector2 = dir*world.clock*24.0
	# World-aligned arrows stay inside the wet field and do not obscure terrain.
	for x in range(ceili(wet.size.x/32.0)):
		for y in range(ceili(wet.size.y/32.0)):
			var p: Vector2 = wet.position+Vector2(fposmod(x*32.0+16.0+travel.x,wet.size.x),fposmod(y*32.0+16.0+travel.y,wet.size.y))
			if not safe.has_point(p):
				continue
			var tip: Vector2 = p+dir*5.0
			var tail: Vector2 = p-dir*5.0
			var tone := Color(0.65,0.9,0.94,0.62*edge_weight(wet,p))
			world.draw_line(tail,tip,tone,1.5)
			world.draw_polyline(PackedVector2Array([p-dir+side*3.0,tip,p-dir-side*3.0]),tone,1.5)
