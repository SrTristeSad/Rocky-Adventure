extends RefCounted
# Deterministic, authored machinery: the chain starts a sequence, and each
# visible consequence is connected to the next. No animation cutscene locks the bot.
const CART_HALF: float = 12.0
const GEAR_TIME: float = 0.75
const CART_SPEED: float = 100.0
const COLLAPSE_TIME: float = 0.45
const OFF_COLOR := Color("79e0b3")
const AMBER := Color("e8b45f")
const BLUE := Color("81c8ed")

var world
var systems: Array[Dictionary] = []
var relays: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("machines",[]):
		var lever: Vector2 = world.point(cfg["lever"])
		var start: Vector2 = world.point(cfg["cart_start"])
		var finish: Vector2 = world.point(cfg["cart_end"])
		var door: Rect2 = world.area(cfg["barricade"])
		var gate: StaticBody2D = world.body_for(door)
		var lift = world.moving_platforms[int(cfg["lift"])]
		lift.powered = false
		systems.append({"lever":lever,"start":start,"finish":finish,"door":door,
			"gate":gate,"lift":lift,"state":"idle","time":0.0,"x":start.x})
	for cfg in world.data.get("relays",[]):
		# JSON numbers arrive as floats in Godot; Array.has uses typed equality.
		var indices: Array[int] = []
		for value in cfg["pulses"]:
			indices.append(int(value))
		relays.append({"lever":world.point(cfg["lever"]),"pulses":indices,
			"label":str(cfg["label"]),"done":false})

func all_done() -> bool:
	for machine in systems:
		if machine["state"] != "done":
			return false
	for relay in relays:
		if not relay["done"]:
			return false
	return true

func relay_index(pulse: int) -> int:
	for i in range(relays.size()):
		if relays[i]["pulses"].has(pulse):
			return i
	return -1

func pulse_disabled(pulse: int) -> bool:
	var i: int = relay_index(pulse)
	return i >= 0 and bool(relays[i]["done"])

func set_barrier(machine: Dictionary, opened: bool) -> void:
	var col: CollisionShape2D = machine["gate"].get_child(0)
	col.set_deferred("disabled",opened)

func activate(index: int) -> void:
	var machine: Dictionary = systems[index]
	if machine["state"] != "idle":
		return
	machine["state"] = "gear"
	machine["time"] = 0.0
	world.add_fx("spark",machine["lever"]-Vector2(0,12))
	world.cue("mechanism",machine["lever"])
	world.announce("Engrenagem acionada!")

func activate_relay(index: int) -> void:
	var relay: Dictionary = relays[index]
	if relay["done"]:
		return
	relay["done"] = true
	world.add_fx("spark",relay["lever"]-Vector2(0,12))
	world.cue("confirm",relay["lever"])
	world.announce("Circuito %s desligado!" % relay["label"])
	world.update_gate()

func advance(index: int, delta: float) -> void:
	var machine: Dictionary = systems[index]
	var start: Vector2 = machine["start"]
	var finish: Vector2 = machine["finish"]
	match str(machine["state"]):
		"gear":
			machine["time"] = float(machine["time"])+delta
			if float(machine["time"]) >= GEAR_TIME:
				machine["state"] = "cart"
				machine["time"] = 0.0
		"cart":
			machine["x"] = move_toward(float(machine["x"]),finish.x,CART_SPEED*delta)
			if is_equal_approx(float(machine["x"]),finish.x):
				machine["state"] = "collapse"
				machine["time"] = 0.0
				var hit: Vector2 = Vector2(finish.x+CART_HALF,start.y-8)
				world.burst(hit,Color("d7a66b"))
				world.burst(hit+Vector2(0,16),Color("b78d63"))
				world.cue("crumble",hit,2.5,Color("b78d63"))
				world.announce("O carrinho rompeu a barricada!")
		"collapse":
			machine["time"] = minf(COLLAPSE_TIME,float(machine["time"])+delta)
			if float(machine["time"]) >= COLLAPSE_TIME:
				machine["state"] = "done"
				set_barrier(machine,true)
				machine["lift"].powered = true
				world.announce("Elevatoria ligada. Atravesse!")
				world.update_gate()

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero):
		return
	var p = world.hero
	if p.dying or p.frozen:
		return
	for i in range(systems.size()):
		var machine: Dictionary = systems[i]
		if machine["state"] == "idle" and p.can_hit(machine["lever"]):
			activate(i)
		advance(i,delta)
	for i in range(relays.size()):
		if not relays[i]["done"] and p.can_hit(relays[i]["lever"]):
			activate_relay(i)

func snapshot() -> Dictionary:
	var finished: Array = []
	var switched: Array = []
	for machine in systems:
		finished.append(machine["state"]=="done")
	for relay in relays:
		switched.append(bool(relay["done"]))
	return {"finished":finished,"relays":switched}

func restore(saved: Dictionary) -> void:
	var finished: Array = saved.get("finished",[])
	var switched: Array = saved.get("relays",[])
	for i in range(systems.size()):
		var machine: Dictionary = systems[i]
		var done: bool = i<finished.size() and bool(finished[i])
		var start: Vector2 = machine["start"]
		var finish: Vector2 = machine["finish"]
		machine["state"] = "done" if done else "idle"
		machine["time"] = 0.0
		machine["x"] = finish.x if done else start.x
		set_barrier(machine,done)
		machine["lift"].powered = done
	for i in range(relays.size()):
		relays[i]["done"] = i<switched.size() and bool(switched[i])

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var p: Vector2 = world.hero.position
	for machine in systems:
		var at: Vector2 = machine["lever"]
		if machine["state"] == "idle" and absf(p.x-at.x)<100.0 and absf(p.y-at.y)<48.0:
			return "X / J: acione a alavanca."
	for relay in relays:
		var at: Vector2 = relay["lever"]
		if not relay["done"] and absf(p.x-at.x)<96.0 and absf(p.y-at.y)<48.0:
			return "X / J: desligue o circuito "+str(relay["label"])+"."
	return ""

func draw_lever(at: Vector2, on: bool, tint: Color) -> void:
	world.draw_rect(Rect2(at-Vector2(11,5),Vector2(22,5)),Color("33404e"))
	world.draw_rect(Rect2(at-Vector2(8,12),Vector2(16,8)),Color("677984"))
	var pivot: Vector2 = at-Vector2(0,10)
	var grip: Vector2 = at+Vector2(8 if on else -8,-26)
	world.draw_line(pivot,grip,Color("202b38"),5.0)
	world.draw_line(pivot,grip,Color("aab8bf"),2.0)
	world.draw_rect(Rect2(grip-Vector2(4,3),Vector2(8,6)),OFF_COLOR if on else tint)
	world.draw_rect(Rect2(at-Vector2(3,8),Vector2(6,2)),OFF_COLOR if on else tint)

func draw_gear(at: Vector2, angle: float, tint: Color) -> void:
	world.draw_circle(at,13.0,Color("273441"))
	world.draw_circle(at,10.0,tint.darkened(0.35))
	for tooth in range(8):
		var a: float = angle+float(tooth)*TAU/8.0
		var radial: Vector2 = Vector2(cos(a),sin(a))
		world.draw_line(at+radial*9.0,at+radial*14.0,tint,4.0)
	world.draw_circle(at,4.0,Color("344654"))
	world.draw_circle(at,2.0,tint)

func draw() -> void:
	if world.in_bonus:
		return
	for machine in systems:
		var lever: Vector2 = machine["lever"]
		var start: Vector2 = machine["start"]
		var finish: Vector2 = machine["finish"]
		var door: Rect2 = machine["door"]
		var state: String = str(machine["state"])
		var running: bool = state != "idle"
		var gear: Vector2 = Vector2(lever.x,start.y-12.0)
		var tint: Color = OFF_COLOR if state=="done" else AMBER
		world.draw_line(lever-Vector2(0,29),gear+Vector2(0,13),Color("5c6570"),3.0)
		world.draw_line(gear+Vector2(12,0),Vector2(start.x,gear.y),Color("71808a"),3.0)
		draw_lever(lever,running,tint)
		draw_gear(gear,world.clock*5.0 if state in ["gear","cart"] else 0.0,tint)
		world.draw_line(start-Vector2(16,0),finish+Vector2(CART_HALF,0),Color("283744"),5.0)
		world.draw_line(start-Vector2(16,1),finish+Vector2(CART_HALF,-1),Color("a0a9ae"),2.0)
		var cart: Vector2 = Vector2(float(machine["x"]),start.y)
		# The overhead freight cart is a moving scene element, not a rideable platform.
		world.draw_rect(Rect2(cart-Vector2(12,19),Vector2(24,15)),Color("263744"))
		world.draw_rect(Rect2(cart-Vector2(10,17),Vector2(20,10)),Color("8c6449"))
		world.draw_rect(Rect2(cart-Vector2(10,17),Vector2(20,3)),Color("c69b70"))
		for x in [-7,7]:
			world.draw_circle(cart+Vector2(x,-3),4.0,Color("293844"))
			world.draw_circle(cart+Vector2(x,-3),2.0,Color("9faeb1"))
		if state!="done":
			var collapse: float = float(machine["time"])/COLLAPSE_TIME if state=="collapse" else 0.0
			for row in range(ceili(door.size.y/16.0)):
				var yy: float = row*16.0
				var h: float = minf(15.0,door.size.y-yy)
				var shift: Vector2 = Vector2(collapse*(6.0+float(row%3)*5.0),collapse*collapse*(18.0+float(row%4)*7.0))
				var alpha: float = 1.0-collapse
				var at: Vector2 = door.position+Vector2(0,yy)+shift
				world.draw_rect(Rect2(at,Vector2(door.size.x,h)),Color(0.27,0.20,0.19,alpha))
				world.draw_rect(Rect2(at+Vector2(1,2),Vector2(maxf(door.size.x-2.0,1.0),minf(3.0,h))),Color(0.76,0.53,0.31,alpha))
	for i in range(relays.size()):
		var relay: Dictionary = relays[i]
		var lever: Vector2 = relay["lever"]
		var tint: Color = AMBER if i%2==0 else BLUE
		draw_lever(lever,bool(relay["done"]),tint)
		var lamp: Vector2 = lever-Vector2(0,40)
		world.draw_rect(Rect2(lamp-Vector2(9,8),Vector2(18,15)),Color("263744"))
		world.draw_string(ThemeDB.fallback_font,lamp+Vector2(-4,3),str(relay["label"]),HORIZONTAL_ALIGNMENT_LEFT,-1,10,OFF_COLOR if relay["done"] else tint)
	for i in range(world.data.get("pulse",[]).size()):
		var index: int = relay_index(i)
		if index<0:
			continue
		var r: Rect2 = world.area(world.data["pulse"][i])
		var label: String = str(relays[index]["label"])
		var tint: Color = OFF_COLOR if pulse_disabled(i) else (AMBER if index%2==0 else BLUE)
		world.draw_rect(Rect2(r.position+Vector2(2,r.size.y-6),Vector2(r.size.x-4,4)),tint)
		world.draw_string(ThemeDB.fallback_font,r.position+Vector2(3,r.size.y-9),label,HORIZONTAL_ALIGNMENT_LEFT,-1,9,tint)
