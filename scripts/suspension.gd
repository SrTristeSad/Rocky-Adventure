extends RefCounted
# Lowering platforms use real one-way AnimatableBody2D collision.
# The cables and release handles are authored puzzle elements, not rope physics.
const LOWER_SPEED: float = 72.0
const STEEL := Color("3c505c")
const METAL := Color("879da8")
const GOLD := Color("f0c17a")
const GREEN := Color("8de4ba")

var world
var bridges: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("suspended_bridges",[]):
		var deck: Rect2 = world.area(cfg["deck"])
		var body := AnimatableBody2D.new()
		body.sync_to_physics = false
		body.collision_layer = 1
		body.collision_mask = 2
		body.position = deck.position
		var shape := RectangleShape2D.new()
		shape.size = deck.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = deck.size*0.5
		collider.one_way_collision = true
		collider.one_way_collision_margin = 2.0
		body.add_child(collider)
		world.add_child(body)
		var locks: Array[Vector2] = []
		var released: Array[bool] = []
		for at in cfg.get("locks",[]):
			locks.append(world.point(at))
			released.append(false)
		bridges.append({"body":body,"deck":deck,"landing":float(cfg["landing_y"])*16.0,
			"locks":locks,"released":released,"label":str(cfg["label"]),
			"requires_plate":int(cfg.get("requires_plate",-1)),
			"phase":"held","last_swing":-1,"y":deck.position.y})

func release_lock(index: int, lock: int, swing: int) -> bool:
	var bridge: Dictionary = bridges[index]
	if bridge["phase"]!="held" or lock<0 or lock>=bridge["released"].size() or bridge["released"][lock] or int(bridge["last_swing"])==swing:
		return false
	bridge["last_swing"] = swing
	bridge["released"][lock] = true
	var at: Vector2 = bridge["locks"][lock]
	world.add_fx("spark",at-Vector2(0,12))
	world.cue("mechanism",at)
	if not bridge["released"].has(false):
		bridge["phase"] = "lowering"
		world.announce("Cabos soltos! Ponte descendo.")
	else:
		world.announce("Trava solta. Encontre a outra.")
	return true

func place(bridge: Dictionary, y: float) -> void:
	var deck: Rect2 = bridge["deck"]
	bridge["y"] = clampf(y,deck.position.y,float(bridge["landing"]))
	var body: AnimatableBody2D = bridge["body"]
	body.position = Vector2(deck.position.x,float(bridge["y"]))

func advance(index: int, delta: float) -> void:
	var bridge: Dictionary = bridges[index]
	# The plate is latched by the weight system. No direct UI shortcut.
	if bridge["phase"]=="held" and int(bridge["requires_plate"])>=0:
		if world.puzzles.is_solved(int(bridge["requires_plate"])):
			bridge["phase"] = "lowering"
			var deck: Rect2 = bridge["deck"]
			world.add_fx("spark",deck.position-Vector2(0,8))
			world.cue("mechanism",deck.position)
			world.announce("Guincho energizado! Ponte descendo.")
	if bridge["phase"]!="lowering":
		return
	place(bridge,move_toward(float(bridge["y"]),float(bridge["landing"]),LOWER_SPEED*delta))
	if is_equal_approx(float(bridge["y"]),float(bridge["landing"])):
		bridge["phase"] = "landed"
		var deck: Rect2 = bridge["deck"]
		world.burst(Vector2(deck.position.x,float(bridge["landing"])),METAL)
		world.burst(Vector2(deck.end.x,float(bridge["landing"])),METAL)
		world.cue("impact",Vector2(deck.get_center().x,float(bridge["landing"])),2.0,METAL)
		world.announce("Ponte apoiada. Caminho disponível!")

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero):
		return
	var p = world.hero
	if p.frozen or p.dying:
		return
	for i in range(bridges.size()):
		var bridge: Dictionary = bridges[i]
		if bridge["phase"]=="held":
			for j in range(bridge["locks"].size()):
				if not bridge["released"][j] and p.can_hit(bridge["locks"][j]):
					if release_lock(i,j,p.swing_id):
						break
		advance(i,delta)

func snapshot() -> Array:
	var saved: Array = []
	for bridge in bridges:
		saved.append({"phase":bridge["phase"],"released":bridge["released"].duplicate(),"y":bridge["y"]})
	return saved

func restore(saved: Array) -> void:
	for i in range(bridges.size()):
		var bridge: Dictionary = bridges[i]
		var deck: Rect2 = bridge["deck"]
		var state: Dictionary = saved[i] if i<saved.size() else {}
		var flags: Array[bool] = []
		for j in range(bridge["locks"].size()):
			var old: Array = state.get("released",[])
			flags.append(j<old.size() and bool(old[j]))
		bridge["released"] = flags
		bridge["phase"] = str(state.get("phase","held"))
		bridge["last_swing"] = -1
		place(bridge,float(state.get("y",deck.position.y)))

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var p: Vector2 = world.hero.position
	for bridge in bridges:
		if bridge["phase"]=="lowering":
			var deck: Rect2 = bridge["deck"]
			if absf(p.x-deck.get_center().x)<deck.size.x*0.5+96.0:
				return "A ponte está descendo..."
		if bridge["phase"]!="held":
			continue
		var plate_index: int = int(bridge["requires_plate"])
		if plate_index>=0 and plate_index<world.puzzles.items.size():
			var plate: Vector2 = world.puzzles.items[plate_index]["plate"]
			if absf(p.x-plate.x)<130.0 and absf(p.y-plate.y)<96.0:
				return "A placa alimenta a ponte. Ou siga pelas pedras."
		for i in range(bridge["locks"].size()):
			var at: Vector2 = bridge["locks"][i]
			if not bridge["released"][i] and p.distance_to(at)<100.0:
				return "X / J: solte a trava do cabo."
	return ""

func draw_lock(at: Vector2, released: bool, label: String) -> void:
	var center: Vector2 = at-Vector2(0,15)
	var tint: Color = GREEN if released else GOLD
	world.draw_rect(Rect2(at-Vector2(10,5),Vector2(20,5)),STEEL)
	world.draw_rect(Rect2(center-Vector2(8,10),Vector2(16,19)),STEEL)
	world.draw_circle(center,6.0,METAL)
	world.draw_line(center-Vector2(4,0),center+Vector2(4,0),tint,3.0)
	world.draw_circle(center,2.0,tint)
	world.draw_string(ThemeDB.fallback_font,center+Vector2(-4,-13),label,HORIZONTAL_ALIGNMENT_LEFT,-1,9,tint)

func draw() -> void:
	if world.in_bonus:
		return
	for bridge in bridges:
		var deck: Rect2 = bridge["deck"]
		var body: AnimatableBody2D = bridge["body"]
		var at: Vector2 = body.position
		var phase: String = bridge["phase"]
		var tint: Color = GREEN if phase=="landed" else GOLD
		# Suspension frame, cable guides, and landing ledges.
		var upper_y: float = deck.position.y-44.0
		for edge in [0.0,deck.size.x]:
			var xx: float = deck.position.x+float(edge)
			world.draw_line(Vector2(xx,upper_y),Vector2(xx,float(bridge["landing"])+8.0),Color(0.22,0.32,0.39,0.7),3.0)
			world.draw_rect(Rect2(Vector2(xx-4.0,float(bridge["landing"])+8.0),Vector2(8,6)),STEEL)
		world.draw_line(Vector2(deck.position.x,upper_y),Vector2(deck.end.x,upper_y),STEEL,5.0)
		for j in range(bridge["locks"].size()):
			var lock_at: Vector2 = bridge["locks"][j]
			var released: bool = bridge["released"][j]
			var attach: float = deck.position.x+deck.size.x*(0.5 if bridge["locks"].size()==1 else (0.18 if j==0 else 0.82))
			var pulley := Vector2(attach,upper_y)
			var cable_color: Color = Color("586f7b") if released else GOLD.darkened(0.3)
			world.draw_polyline(PackedVector2Array([lock_at-Vector2(0,15),Vector2(lock_at.x,upper_y),pulley]),cable_color,2.0)
			world.draw_circle(pulley,5.0,STEEL)
			world.draw_circle(pulley,2.0,METAL)
			if not released:
				world.draw_line(pulley,Vector2(attach,at.y),GOLD,2.0)
			else:
				world.draw_line(pulley,pulley+Vector2(3,10),METAL,2.0)
			draw_lock(lock_at,released,str(bridge["label"])+str(j+1))
		var plate_index: int = int(bridge["requires_plate"])
		if plate_index>=0 and plate_index<world.puzzles.items.size():
			var plate: Vector2 = world.puzzles.items[plate_index]["plate"]
			var powered: bool = world.puzzles.is_solved(plate_index)
			var cable_color: Color = GREEN if powered else GOLD.darkened(0.35)
			var motor := Vector2(deck.position.x,upper_y)
			var elbow := Vector2(plate.x,upper_y)
			world.draw_polyline(PackedVector2Array([plate-Vector2(0,5),elbow,motor]),STEEL,5.0)
			world.draw_polyline(PackedVector2Array([plate-Vector2(0,5),elbow,motor]),cable_color,2.0)
			world.draw_rect(Rect2(motor-Vector2(11,8),Vector2(22,16)),STEEL)
			world.draw_rect(Rect2(motor-Vector2(8,5),Vector2(16,10)),METAL)
			var wheel_angle: float = world.clock*5.0 if phase=="lowering" else 0.0
			var spoke := Vector2(cos(wheel_angle),sin(wheel_angle))*5.0
			world.draw_line(motor-spoke,motor+spoke,cable_color,3.0)
			for fraction in [0.12,0.88]:
				var xx: float = deck.position.x+deck.size.x*float(fraction)
				world.draw_line(Vector2(xx,upper_y),Vector2(xx,at.y),cable_color,2.0)
			world.draw_circle(motor-Vector2(0,12),3.0,cable_color)
		world.draw_rect(Rect2(at,deck.size),STEEL)
		world.draw_rect(Rect2(at+Vector2(0,1),Vector2(deck.size.x,3)),tint)
		for k in range(int(deck.size.x/16.0)):
			var x: float = at.x+float(k)*16.0
			world.draw_rect(Rect2(x+2,at.y+6,12,7),METAL.darkened(0.16))
			world.draw_rect(Rect2(x+3,at.y+7,2,2),Color("b9c6cc"))
