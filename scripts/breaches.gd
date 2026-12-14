extends RefCounted
# Puzzle cannons are protected until their own wall is broken. Projectiles use
# the real first ray collision, so a shot cannot destroy a wall through terrain.
const STONE := Color("4b4147")
const EDGE := Color("8d7370")
const GOLD := Color("f0be75")
const GREEN := Color("86d9b1")
const ARMOR := Color("829fae")
var world
var walls: Array[Dictionary] = []
var sources: Dictionary = {}

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("breach_walls",[]):
		var rect: Rect2 = world.area(cfg["rect"])
		var source: int = int(cfg["cannon"])
		var cannon: Vector2 = world.point(world.data["enemies"][source])
		var body: StaticBody2D = world.body_for(rect)
		var bait: Vector2 = Vector2(float(cfg["bait"][0]),float(cfg["bait"][1]))*16.0
		sources[source] = walls.size()
		walls.append({"rect":rect,"body":body,"source":source,"cannon":cannon,
			"bait":bait,"label":str(cfg["label"]),"broken":false})

func has_cannon(id: int) -> bool:
	return sources.has(id)

func active(id: int) -> bool:
	return has_cannon(id) and not bool(walls[int(sources[id])]["broken"])

func direction(id: int) -> float:
	if not has_cannon(id):
		return 1.0
	var wall: Dictionary = walls[int(sources[id])]
	var rect: Rect2 = wall["rect"]
	var cannon: Vector2 = wall["cannon"]
	return 1.0 if rect.get_center().x>cannon.x else -1.0

func can_aim(id: int, at: Vector2) -> bool:
	if not active(id):
		return false
	var wall: Dictionary = walls[int(sources[id])]
	var bait: Vector2 = wall["bait"]
	var cannon: Vector2 = wall["cannon"]
	return at.x>=bait.x and at.x<=bait.y and absf(at.y-cannon.y)<=14.0

func all_open() -> bool:
	for wall in walls:
		if not wall["broken"]:
			return false
	return true

func set_broken(wall: Dictionary, value: bool) -> void:
	wall["broken"] = value
	var col: CollisionShape2D = wall["body"].get_child(0)
	col.set_deferred("disabled",value)

func impact(hit: Dictionary, shot: Dictionary) -> bool:
	if world.in_bonus or str(shot.get("kind",""))!="cannon" or bool(shot.get("guardian",false)):
		return false
	var source: int = int(shot.get("source_id",-1))
	if not active(source):
		return false
	var wall: Dictionary = walls[int(sources[source])]
	if hit.get("collider") != wall["body"]:
		return false
	set_broken(wall,true)
	var at: Vector2 = hit.get("position",wall["rect"].get_center())
	world.burst(at,EDGE)
	world.burst(at+Vector2(0,-14),GOLD)
	world.add_fx("land",at)
	world.cue("crumble",at,2.8,EDGE)
	world.announce("Barricada %s destruída! Canhão desligado." % wall["label"])
	world.update_gate()
	return true

func snapshot() -> Array:
	var saved: Array = []
	for wall in walls:
		saved.append(bool(wall["broken"]))
	return saved

func restore(saved: Array) -> void:
	for i in range(walls.size()):
		set_broken(walls[i],i<saved.size() and bool(saved[i]))

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var p: Vector2 = world.hero.position
	for wall in walls:
		if wall["broken"]:
			continue
		var rect: Rect2 = wall["rect"]
		var cannon: Vector2 = wall["cannon"]
		var bait: Vector2 = wall["bait"]
		if p.x>=cannon.x-64.0 and p.x<=rect.end.x+32.0 and absf(p.y-cannon.y)<96.0:
			if p.x>=bait.x and p.x<=bait.y:
				return "Espere o canhão mirar. Salte para desviar!"
			return "Atraia o canhão para a marca no chão."
	return ""

func draw() -> void:
	if world.in_bonus:
		return
	for wall in walls:
		var rect: Rect2 = wall["rect"]
		var cannon: Vector2 = wall["cannon"]
		var bait: Vector2 = wall["bait"]
		var shot_y: float = cannon.y-14.0
		if wall["broken"]:
			world.draw_rect(Rect2(rect.position.x,cannon.y-3.0,rect.size.x,3.0),EDGE)
			world.draw_circle(cannon-Vector2(0,37),3.0,GREEN)
			continue
		world.draw_rect(rect,STONE)
		for j in range(ceili(rect.size.y/16.0)):
			var yy: float = rect.position.y+j*16.0
			world.draw_rect(Rect2(rect.position.x+1.0,yy+1.0,rect.size.x-2.0,minf(13.0,rect.end.y-yy-1.0)),EDGE.darkened(0.18))
		# Cracks converge around the actual projectile impact height.
		var crack: Vector2 = Vector2(rect.get_center().x,shot_y)
		world.draw_rect(Rect2(crack-Vector2(rect.size.x*0.5,15),Vector2(rect.size.x,22)),STONE)
		world.draw_polyline(PackedVector2Array([crack+Vector2(-5,-14),crack+Vector2(1,-7),crack+Vector2(-3,-1),crack+Vector2(5,8)]),GOLD,2.0)
		world.draw_rect(Rect2(bait.x,cannon.y-3.0,bait.y-bait.x,3.0),GOLD.darkened(0.25))
		for x in range(int(bait.x),int(bait.y),16):
			world.draw_line(Vector2(x,cannon.y-4),Vector2(x+5,cannon.y-9),GOLD,2.0)
		world.draw_arc(cannon-Vector2(0,13),18.0,0.0,TAU,24,ARMOR,1.5)
		world.draw_circle(cannon-Vector2(0,37),3.0,GOLD)
		for enemy in world.enemy_nodes:
			if not is_instance_valid(enemy) or enemy.enemy_id!=int(wall["source"]) or enemy.dead:
				continue
			if enemy.state=="aim":
				var muzzle: Vector2 = cannon+Vector2(direction(int(wall["source"]))*10,-14)
				var hit_x: float = rect.position.x if direction(int(wall["source"]))>0.0 else rect.end.x
				var tint := Color(1.0,0.63,0.24,0.42+0.28*sin(world.clock*22.0))
				world.draw_line(muzzle,Vector2(hit_x,shot_y),tint,2.0)
