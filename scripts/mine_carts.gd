extends RefCounted
# Optional bidirectional rail transport. No teleporting or parenting the rider:
# Godot's moving-platform collision carries the hero.
const Art = preload("res://scripts/art.gd")
const TouchInput = preload("res://scripts/touch_input.gd")
const ATLAS: String = "medieval/mine_carts.svg"
const WIDTH: float = 32.0
const DECK_HEIGHT: float = 8.0
const SPEED: float = 64.0
const GOLD := Color("e6b97a")
const GREEN := Color("a5ddb1")
const DARK := Color("313542")
var world
var carts: Array[Dictionary] = []

func create_body(at: Vector2) -> AnimatableBody2D:
	var body := AnimatableBody2D.new()
	# The world already advances carts in _physics_process. Do not schedule a
	# second transform through sync_to_physics or retain its previous target.
	body.sync_to_physics = false
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 2
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(WIDTH,DECK_HEIGHT)
	collider.shape = shape
	collider.position = Vector2(WIDTH,DECK_HEIGHT)*0.5
	collider.one_way_collision = true
	collider.one_way_collision_margin = 2.0
	body.add_child(collider)
	world.add_child(body)
	return body

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("mine_carts",[]):
		var left: Vector2 = world.point(cfg["left"])
		var right: Vector2 = world.point(cfg["right"])
		var body: AnimatableBody2D = create_body(left)
		var stations: Array[Vector2] = [world.point(cfg["stations"][0]),world.point(cfg["stations"][1])]
		carts.append({"body":body,"collider":body.get_child(0),"left":left,"right":right,"stations":stations,
			"dock":0,"target":0,"moving":false,"x":left.x})

func dock_x(cart: Dictionary, dock: int) -> float:
	var p: Vector2 = cart["left"] if dock==0 else cart["right"]
	return p.x

func deck_rect(cart: Dictionary) -> Rect2:
	var left: Vector2 = cart["left"]
	return Rect2(float(cart["x"]),left.y,WIDTH,DECK_HEIGHT)

func on_deck(cart: Dictionary, feet: Vector2, grounded: bool) -> bool:
	var deck: Rect2 = deck_rect(cart)
	return grounded and absf(feet.y-deck.position.y)<3.0 and feet.x>=deck.position.x+7.0 and feet.x<=deck.end.x-7.0

func station_near(cart: Dictionary, feet: Vector2, grounded: bool) -> int:
	if not grounded:
		return -1
	var stations: Array = cart["stations"]
	for i in range(2):
		var at: Vector2 = stations[i]
		if absf(feet.x-at.x)<=12.0 and absf(feet.y-at.y)<3.0:
			return i
	return -1

func depart(index: int, target: int) -> bool:
	var cart: Dictionary = carts[index]
	if bool(cart["moving"]) or target<0 or target>1 or int(cart["dock"])==target:
		return false
	cart["moving"] = true
	cart["target"] = target
	world.cue("mechanism",deck_rect(cart).get_center(),0.4,GOLD)
	world.announce("Vagonete em movimento!")
	return true

func request(feet: Vector2, grounded: bool) -> bool:
	if world.in_bonus or not grounded:
		return false
	for i in range(carts.size()):
		var cart: Dictionary = carts[i]
		if bool(cart["moving"]):
			continue
		if on_deck(cart,feet,grounded):
			return depart(i,1-int(cart["dock"]))
		var station: int = station_near(cart,feet,grounded)
		if station>=0:
			if station!=int(cart["dock"]):
				return depart(i,station)
			world.announce("Embarque e pressione USAR.")
			return true
	return false

func advance(index: int, delta: float) -> void:
	var cart: Dictionary = carts[index]
	if not bool(cart["moving"]):
		return
	var finish: float = dock_x(cart,int(cart["target"]))
	cart["x"] = move_toward(float(cart["x"]),finish,SPEED*maxf(delta,0.0))
	var body: AnimatableBody2D = cart["body"]
	body.position.x = float(cart["x"])
	if float(cart["x"])==finish:
		cart["dock"] = int(cart["target"])
		cart["moving"] = false
		world.cue("confirm",deck_rect(cart).get_center())
		world.announce("Vagonete na estação.")

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	if TouchInput.just_pressed("interact"):
		request(world.hero.position,world.hero.is_on_floor())
	for i in range(carts.size()):
		advance(i,delta)

func snapshot() -> Array:
	# A trip in progress restores to its departure station, not midair.
	var saved: Array = []
	for cart in carts:
		saved.append(int(cart["dock"]))
	return saved

func restore(saved: Array) -> void:
	for i in range(carts.size()):
		var cart: Dictionary = carts[i]
		var dock: int = clampi(int(saved[i]),0,1) if i<saved.size() else 0
		cart["dock"] = dock
		cart["target"] = dock
		cart["moving"] = false
		cart["x"] = dock_x(cart,dock)
		var previous: AnimatableBody2D = cart["body"]
		var left: Vector2 = cart["left"]
		# A checkpoint is a discontinuity, not a trip along the rail. Replace the
		# physics body so its previous transform and platform velocity cannot
		# survive the rewind. restore_checkpoint runs outside the physics flush.
		world.remove_child(previous)
		previous.queue_free()
		var body: AnimatableBody2D = create_body(Vector2(float(cart["x"]),left.y))
		cart["body"] = body
		cart["collider"] = body.get_child(0)

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var feet: Vector2 = world.hero.position
	for cart in carts:
		if on_deck(cart,feet,world.hero.is_on_floor()):
			return "VAGONETE · em movimento" if bool(cart["moving"]) else "V / LB: partir com o vagonete."
		var stations: Array = cart["stations"]
		for i in range(2):
			var at: Vector2 = stations[i]
			if feet.distance_to(at)<55.0:
				if bool(cart["moving"]):
					return "Vagonete a caminho."
				return "Embarque no vagonete." if int(cart["dock"])==i else "V / LB: chame o vagonete."
	return ""

func draw(camera: Vector2) -> void:
	if world.in_bonus or carts.is_empty():
		return
	var tex: Texture2D = Art.tex(ATLAS)
	var view := Rect2(camera-Vector2(270,165),Vector2(540,330))
	for cart in carts:
		var left: Vector2 = cart["left"]
		var right: Vector2 = cart["right"]
		var track := Rect2(left,Vector2(right.x-left.x+WIDTH,24))
		if not track.grow(48.0).intersects(view):
			continue
		# The rail sits below the rideable deck, not at player-foot height.
		var y: float = left.y+20.0
		world.draw_rect(Rect2(left.x,y,track.size.x,4),DARK)
		world.draw_rect(Rect2(left.x,y,track.size.x,1),Color("939ba0"))
		for x in range(ceili(track.size.x/12.0)):
			var xx: float = left.x+x*12.0
			world.draw_rect(Rect2(xx,y+4,minf(4.0,track.end.x-xx),3),Color("65574f"))
		var deck: Rect2 = deck_rect(cart)
		world.draw_texture_rect_region(tex,Rect2(deck.position,Vector2(WIDTH,24)),Rect2(0,0,32,24))
		if bool(cart["moving"]):
			var wheel: Vector2 = deck.position+Vector2(9,19)
			var theta: float = float(cart["x"])*0.22
			for x in [0.0,14.0]:
				var p: Vector2 = wheel+Vector2(float(x),0)
				world.draw_line(p-Vector2(cos(theta),sin(theta))*3.0,p+Vector2(cos(theta),sin(theta))*3.0,Color("a7a9a5"),1.0)
		var stations: Array = cart["stations"]
		for i in range(2):
			var at: Vector2 = stations[i]
			var docked: bool = not bool(cart["moving"]) and int(cart["dock"])==i
			world.draw_texture_rect_region(tex,Rect2(at-Vector2(12,24),Vector2(24,24)),Rect2(32,0,24,24))
			world.draw_rect(Rect2(at-Vector2(3,20),Vector2(6,4)),GREEN if docked else GOLD)
