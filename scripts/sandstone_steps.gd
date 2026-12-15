extends RefCounted
# Ancient pressure plates release stepped sandstone decks above quicksand.
# Only settled decks have one-way collisions. The original route remains open.
const Art = preload("res://scripts/art.gd")
const Signals = preload("res://scripts/hazard_signals.gd")
const ATLAS: String = "medieval/sandstone_steps.svg"
const PRESS_TIME: float = 0.60
const RISE_TIME: float = 0.65
const STAGGER: float = 0.30
const GOLD := Color("eac28a")
const READY := Color("9bd3ad")
var world
var groups: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("sandstone_steps",[]):
		var steps: Array[Dictionary] = []
		for a in cfg["steps"]:
			var rect: Rect2 = world.area(a)
			var body: StaticBody2D = world.body_for(rect,true)
			var collider: CollisionShape2D = body.get_child(0)
			collider.disabled = true
			steps.append({"rect":rect,"collider":collider,"ready":false})
		groups.append({"plate":world.point(cfg["plate"]),"sand_y":float(cfg["sand_y"])*16.0,"steps":steps,"state":"buried","charge":0.0,"age":0.0})

func press(index: int, delta: float, feet: Vector2, grounded: bool) -> void:
	var group: Dictionary = groups[index]
	if group["state"]!="buried":
		return
	var plate: Vector2 = group["plate"]
	var occupied: bool = grounded and absf(feet.x-plate.x)<=12.0 and absf(feet.y-plate.y)<=3.0
	var dt: float = maxf(delta,0.0)
	var charge: float = float(group["charge"])
	group["charge"] = clampf(charge+(dt if occupied else -dt*2.0),0.0,PRESS_TIME)
	if float(group["charge"])>=PRESS_TIME:
		group["state"] = "rising"
		group["age"] = 0.0
		world.cue("mechanism",plate,0.5,GOLD)
		world.announce("Contrapeso liberado! As pedras estão subindo.")

func settle_time(index: int) -> float:
	return RISE_TIME+STAGGER*index

func rise_fraction(group: Dictionary, index: int) -> float:
	var age: float = float(group["age"])
	# Compare against the same endpoint used by advance/restore. Normalized
	# subtraction and division can otherwise return 0.9999999999999999.
	if age>=settle_time(index):
		return 1.0
	return clampf((age-index*STAGGER)/RISE_TIME,0.0,1.0)

func advance(index: int, delta: float) -> void:
	var group: Dictionary = groups[index]
	if group["state"]!="rising":
		return
	var steps: Array = group["steps"]
	var duration: float = settle_time(maxi(0,steps.size()-1))
	group["age"] = minf(duration,float(group["age"])+maxf(0.0,delta))
	var complete: bool = true
	for j in range(steps.size()):
		var step: Dictionary = steps[j]
		if not bool(step["ready"]) and float(group["age"])>=settle_time(j):
			step["ready"] = true
			var collider: CollisionShape2D = step["collider"]
			collider.set_deferred("disabled",false)
			var rect: Rect2 = step["rect"]
			world.burst(rect.get_center(),GOLD)
			world.cue("mechanism",rect.get_center(),0.4,GOLD)
		complete = complete and bool(step["ready"])
	if complete:
		group["state"] = "ready"
		world.announce("Travessia de arenito aberta!")
		world.cue("confirm",group["plate"])

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	for i in range(groups.size()):
		if groups[i]["state"]=="buried":
			press(i,delta,world.hero.position,world.hero.is_on_floor())
		else:
			advance(i,delta)

func snapshot() -> Array:
	var saved: Array = []
	for group in groups:
		saved.append(group["state"]=="ready")
	return saved

func restore(saved: Array) -> void:
	for i in range(groups.size()):
		var group: Dictionary = groups[i]
		var ready: bool = i<saved.size() and bool(saved[i])
		group["state"] = "ready" if ready else "buried"
		group["charge"] = PRESS_TIME if ready else 0.0
		group["age"] = settle_time(maxi(0,group["steps"].size()-1)) if ready else 0.0
		for step_data in group["steps"]:
			step_data["ready"] = ready
			var collider: CollisionShape2D = step_data["collider"]
			collider.set_deferred("disabled",not ready)

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	for group in groups:
		var plate: Vector2 = group["plate"]
		if world.hero.position.distance_to(plate)>100.0:
			continue
		match str(group["state"]):
			"buried": return "Fique sobre a placa para erguer as pedras."
			"rising": return "As pedras estão emergindo."
	return ""

func draw(camera: Vector2) -> void:
	if world.in_bonus:
		return
	var tex: Texture2D = Art.tex(ATLAS)
	for group in groups:
		var plate: Vector2 = group["plate"]
		var ready: bool = group["state"]=="ready"
		if absf(plate.x-camera.x)<290.0:
			canvas_plate(tex,plate,group)
		var sand_y: float = float(group["sand_y"])
		for i in range(group["steps"].size()):
			var step_data: Dictionary = group["steps"][i]
			var rect: Rect2 = step_data["rect"]
			if absf(rect.get_center().x-camera.x)>290.0:
				continue
			var t: float = rise_fraction(group,i)
			if t<=0.0:
				continue
			var y: float = lerpf(sand_y+rect.size.y,rect.position.y,t)
			if y>=sand_y:
				continue
			# The visible column ends in the sand; only the top deck is collidable.
			var support_height: float = maxf(0.0,sand_y-y-rect.size.y)
			if support_height>0.0:
				world.draw_texture_rect_region(tex,Rect2(rect.position.x+rect.size.x*0.2,y+rect.size.y,rect.size.x*0.6,support_height),Rect2(48,8,16,16))
			var visible_height: float = minf(rect.size.y,sand_y-y+2.0)
			world.draw_texture_rect_region(tex,Rect2(rect.position.x,y,rect.size.x,visible_height),Rect2(16,24,32,24*visible_height/rect.size.y))
			if bool(step_data["ready"]):
				world.draw_rect(Rect2(rect.get_center().x-2,y+3,4,2),READY)

func canvas_plate(tex: Texture2D, plate: Vector2, group: Dictionary) -> void:
	var on: bool = group["state"]!="buried" or float(group["charge"])>0.0
	world.draw_texture_rect_region(tex,Rect2(plate-Vector2(16,8),Vector2(32,8)),Rect2(32 if on else 0,0,32,8))
	if group["state"]=="buried":
		Signals.progress_bar(world,plate-Vector2(14,35),28.0,float(group["charge"])/PRESS_TIME,GOLD)
