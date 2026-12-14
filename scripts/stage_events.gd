extends RefCounted
# Data-driven set pieces, independent of coins, checkpoints and gate objectives.
const Art = preload("res://scripts/art.gd")
const HazardSignals = preload("res://scripts/hazard_signals.gd")
const T: float = 16.0
const WARNING: float = 0.95
const LEAD: float = 144.0
const GRACE: float = 1.8
var world
var chase: Dictionary = {}
var chase_state: String = "idle"
var front: float = 0.0
var grace: float = 0.0
var traps: Array[Dictionary] = []

func setup(owner) -> void:
	world = owner
	chase = world.data.get("chase",{})
	reset()

func reset() -> void:
	chase_state = "idle"
	front = 0.0
	grace = 0.0
	traps.clear()
	for a in world.data.get("falling_traps",[]):
		var landing: Vector2 = world.point(a)-Vector2(0,8)
		var origin: Vector2 = landing-Vector2(0,float(a[2])*T)
		traps.append({"landing":landing,"origin":origin,"p":origin,"kind":str(a[3]),"state":"idle","timer":0.0})

func update(delta: float) -> bool:
	# True means the chase has caught the bot; stop processing this physics tick.
	if world.in_bonus:
		return false
	var bot = world.hero
	var feet: Vector2 = bot.position
	if update_chase(delta,feet.x):
		world.respawn()
		return true
	for trap in traps:
		var landing: Vector2 = trap["landing"]
		var at: Vector2 = trap["p"]
		match str(trap["state"]):
			"idle":
				if absf(feet.x-landing.x) < 54.0 and feet.y >= float(trap["origin"].y)-20.0 and feet.y <= landing.y+22.0:
					trap["state"] = "warning"
					trap["timer"] = WARNING
					world.cue("mechanism",landing)
			"warning":
				trap["timer"] = maxf(0.0,float(trap["timer"])-delta)
				if trap["timer"] <= 0.0:
					trap["state"] = "fall"
			"fall":
				var next: Vector2 = at.move_toward(landing,190.0*delta)
				trap["p"] = next
				# Sweep the falling hazard against the bot's body, not its chain.
				var hit: Rect2 = Rect2(Vector2(at.x-9,at.y-9),Vector2(18,next.y-at.y+18))
				if hit.intersects(Rect2(feet-Vector2(7,24),Vector2(14,24))):
					bot.hurt(125.0 if feet.x >= at.x else -125.0)
					trap["state"] = "spent"
					world.burst(next,Color("9de6ff") if trap["kind"] == "ice" else Color("ffbc73"))
				elif next.distance_squared_to(landing) < 0.01:
					trap["state"] = "spent"
					var tint: Color = Color("9de6ff") if trap["kind"] == "ice" else Color("ffbc73")
					world.burst(landing,tint)
					world.cue("impact",landing,1.5,tint)
	return false

func update_chase(delta: float, x: float) -> bool:
	if chase.is_empty() or chase_state == "done":
		return false
	var start: float = float(chase["start"])*T
	var finish: float = float(chase["end"])*T
	if x >= finish:
		if chase_state != "idle":
			world.announce("Área segura!")
		chase_state = "done"
		return false
	if chase_state == "idle" and x >= start:
		# On checkpoint retry, the hazard starts behind the checkpoint, not the old front.
		front = maxf(-32.0,x-LEAD)
		grace = GRACE
		chase_state = "warning"
		world.announce(str(chase["warning"]))
	if chase_state == "warning":
		grace = maxf(0.0,grace-delta)
		if grace <= 0.0:
			chase_state = "running"
	elif chase_state == "running":
		front += float(chase["speed"])*delta
		return x-7.0 <= front
	return false

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	if chase_state == "warning":
		return "FUJA! · %.1fs" % grace
	if chase_state == "running":
		var remaining: float = maxf(0.0,float(chase["end"])*T-world.hero.position.x)
		return "CORRA · %d blocos até a saída" % ceili(remaining/T)
	var feet: Vector2 = world.hero.position
	var nearest: float = 85.0
	var message: String = ""
	for trap in traps:
		if trap["state"] not in ["warning","fall"]:
			continue
		var landing: Vector2 = trap["landing"]
		var d: float = absf(feet.x-landing.x)
		if d<nearest and feet.y>=float(trap["origin"].y)-20.0 and feet.y<=landing.y+22.0:
			nearest = d
			message = ("QUEDA EM %.1fs" % float(trap["timer"])) if trap["state"]=="warning" else "CUIDADO · QUEDA"
	return message

func draw(center: Vector2) -> void:
	if world.in_bonus:
		return
	if chase_state in ["warning","running"]:
		draw_chase(center)
		HazardSignals.safe_boundary(world,float(chase["end"])*T,center)
	for trap in traps:
		if trap["state"]=="spent":
			continue
		var landing: Vector2 = trap["landing"]
		var at: Vector2 = trap["p"]
		var ice: bool = trap["kind"] == "ice"
		if absf(landing.x-center.x) > 270.0:
			continue
		if trap["state"]=="idle" and not ice:
			# A glowing crack indicates the source without a floating fireball.
			world.draw_polyline(PackedVector2Array([at+Vector2(-8,-4),at+Vector2(-3,0),at+Vector2(2,-4),at+Vector2(7,1)]),Color(0.85,0.48,0.30,0.72),2.0)
			continue
		if trap["state"]=="warning":
			HazardSignals.trap_warning(world,at,landing,float(trap["timer"]),WARNING)
		if ice:
			world.draw_texture_rect_region(Art.tex("rocky/Enemies/icicle.png"),Rect2(at-Vector2(16,12),Vector2(32,24)),Rect2(192,24,32,24))
		else:
			world.draw_set_transform(at,PI/2.0)
			world.draw_frame("rocky/Enemies/fireball.png",Vector2(-8,-8),Vector2(16,16),int(world.clock*14.0)%4)
			world.draw_set_transform(Vector2.ZERO)

func draw_chase(center: Vector2) -> void:
	var sand: bool = chase["kind"] == "sand"
	var left: float = center.x-250.0
	var top: float = center.y-140.0
	if front < left-48.0 or front > center.x+300.0:
		return
	var tint: Color = Color(0.83,0.50,0.20,0.40) if sand else Color(0.77,0.22,0.28,0.38)
	if front > left:
		world.draw_rect(Rect2(left,top,front-left,280),tint)
	var edge: Color = Color("ffda94") if sand else Color("ff9475")
	world.draw_line(Vector2(front,top),Vector2(front,top+280),edge,3.0)
	for i in range(6):
		var y: float = top+i*48.0
		if sand:
			world.draw_frame("rocky/Enemies/tornado_sand.png",Vector2(front-48,y),Vector2(48,48),(int(world.clock*12.0)+i)%8,Color(1,1,1,0.85))
		else:
			world.draw_polyline(PackedVector2Array([Vector2(front-15,y),Vector2(front-4,y+13),Vector2(front-12,y+25),Vector2(front,y+48)]),edge,2.0)
