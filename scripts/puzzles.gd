extends RefCounted
# Authored horizontal rails keep counterweights recoverable. They are solid for
# the robot, but not part of the terrain ray mask used by the chain.
const Art = preload("res://scripts/art.gd")
const Medieval = preload("res://scripts/medieval_art.gd")
const TouchInput = preload("res://scripts/touch_input.gd")
const HALF: float = 12.0
const SEPARATION: float = 20.0
const PUSH_SPEED: float = 76.0
const PULL_STEP: float = 32.0
var world
var items: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for data in world.data.get("puzzles",[]):
		var start: Vector2 = world.point(data["weight"])
		var plate: Vector2 = world.point(data["plate"])
		var door := Rect2()
		var gate: StaticBody2D = null
		if data.has("door"):
			door = world.area(data["door"])
			gate = world.body_for(door)
		var body := AnimatableBody2D.new()
		body.sync_to_physics = false
		body.collision_layer = 8
		body.collision_mask = 2
		body.position = start-Vector2(0,HALF)
		var shape := RectangleShape2D.new()
		shape.size = Vector2(HALF*2.0,HALF*2.0)
		var collider := CollisionShape2D.new()
		collider.shape = shape
		body.add_child(collider)
		world.add_child(body)
		items.append({"body":body,"gate":gate,"door":door,"start":start,
			"plate":plate,"left":float(data["rail"][0])*16.0,
			"right":float(data["rail"][1])*16.0,"mode":str(data["mode"]),
			"required":bool(data.get("required",true)),"solved":false,"last_swing":-1})

func all_solved() -> bool:
	for item in items:
		if bool(item["required"]) and not bool(item["solved"]):
			return false
	return true

func is_solved(index: int) -> bool:
	return index>=0 and index<items.size() and bool(items[index]["solved"])

func solved_count() -> int:
	var count: int = 0
	for item in items:
		if item["solved"]:
			count += 1
	return count

func set_solved(item: Dictionary, value: bool) -> void:
	item["solved"] = value
	var gate: StaticBody2D = item["gate"]
	if is_instance_valid(gate):
		var col: CollisionShape2D = gate.get_child(0)
		col.set_deferred("disabled",value)

func move_weight(index: int, target_x: float) -> void:
	var item: Dictionary = items[index]
	if item["solved"]:
		return
	var body: AnimatableBody2D = item["body"]
	var plate: Vector2 = item["plate"]
	body.position.x = clampf(target_x,float(item["left"]),float(item["right"]))
	if absf(body.position.x-plate.x) <= 5.0:
		body.position.x = plate.x
		set_solved(item,true)
		world.add_fx("spark",plate-Vector2(0,8))
		world.cue("mechanism",plate,0.5,Color("80e1ab"))
		world.announce("Contrapeso ativado! Mecanismo ligado." if not is_instance_valid(item["gate"]) else "Contrapeso ativado! Passagem aberta.")
		world.update_gate()

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero):
		return
	var p = world.hero
	if p.dying or p.frozen:
		return
	var axis: float = TouchInput.axis("left","right")
	for i in range(items.size()):
		var item: Dictionary = items[i]
		if item["solved"]:
			continue
		var body: AnimatableBody2D = item["body"]
		var feet: Vector2 = body.position+Vector2(0,HALF)
		var dx: float = feet.x-p.position.x
		if absf(feet.y-p.position.y)>5.0:
			continue
		if item["mode"] == "push":
			# Hold the direction while touching the box; never move it into the player.
			if p.is_on_floor() and p.hurt_timer <= 0.0 and p.hook_index < 0 and absf(dx)>=16.0 and absf(dx)<=24.0 and axis*signf(dx)>0.5:
				move_weight(i,feet.x+signf(dx)*PUSH_SPEED*delta)
		elif item["mode"] == "pull":
			# One pull per chain swing, no extra key and no overlap with the bot.
			if absf(dx)>SEPARATION and p.swing_id!=int(item["last_swing"]) and p.can_hit(feet):
				item["last_swing"] = p.swing_id
				var distance: float = minf(PULL_STEP,absf(dx)-SEPARATION)
				move_weight(i,feet.x-signf(dx)*distance)

func snapshot() -> Array:
	var result: Array = []
	for item in items:
		result.append({"x":item["body"].position.x,"solved":item["solved"]})
	return result

func restore(saved: Array) -> void:
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var start: Vector2 = item["start"]
		var state: Dictionary = saved[i] if i<saved.size() else {"x":start.x,"solved":false}
		item["body"].position = Vector2(clampf(float(state["x"]),float(item["left"]),float(item["right"])),start.y-HALF)
		item["last_swing"] = -1
		set_solved(item,bool(state["solved"]))

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	for item in items:
		if item["solved"]:
			continue
		var start: Vector2 = item["start"]
		if absf(world.hero.position.x-item["body"].position.x)<112.0 and absf(world.hero.position.y-start.y)<64.0:
			return "Empurre a caixa ate a placa." if item["mode"]=="push" else "X / J: puxe o contrapeso ate a placa."
	return ""

func draw() -> void:
	if world.in_bonus:
		return
	for item in items:
		var body: AnimatableBody2D = item["body"]
		var feet: Vector2 = body.position+Vector2(0,HALF)
		var plate: Vector2 = item["plate"]
		var tint: Color = Color("80e1ab") if item["solved"] else (Color("7dd9f3") if item["mode"]=="pull" else Color("f2bc63"))
		world.draw_line(Vector2(float(item["left"]),feet.y-2),Vector2(float(item["right"]),feet.y-2),Color("a7adb2"),2.0)
		world.draw_rect(Rect2(plate-Vector2(10,3),Vector2(20,3)),tint)
		world.draw_rect(Rect2(plate-Vector2(11,6),Vector2(22,3)),Color("293943"))
		var dest := Rect2(feet-Vector2(HALF,HALF*2.0),Vector2(HALF*2.0,HALF*2.0))
		if world.medieval_props:
			Medieval.object_rect(world,"weight",dest)
		else:
			world.draw_texture_rect_region(Art.tex("rocky/Objects/crate.png"),dest,Rect2(0,0,32,32))
		world.draw_rect(Rect2(feet-Vector2(8,15),Vector2(16,5)),tint)
		if is_instance_valid(item["gate"]) and not item["solved"]:
			var door: Rect2 = item["door"]
			if world.medieval_props:
				Medieval.gate(world,door)
			else:
				world.draw_rect(door,Color("263744"))
				for y in range(int(door.size.y/16.0)):
					world.draw_rect(Rect2(door.position+Vector2(2,y*16+2),Vector2(maxf(door.size.x-4,2),11)),tint.darkened(0.2))
			world.draw_rect(Rect2(door.position+Vector2(0,door.size.y-20),Vector2(door.size.x,4)),tint)
