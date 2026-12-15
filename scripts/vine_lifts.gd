extends RefCounted
# Cut a rooted vine knot to lower a bundled wooden deck into an optional crossing.
# The existing path stays intact; only a settled deck is a one-way surface.
const Art = preload("res://scripts/art.gd")
const Mechanism = preload("res://scripts/mechanism_art.gd")
const HazardSignals = preload("res://scripts/hazard_signals.gd")
const KNOTS: String = "medieval/vine_knots.svg"
const LOWER_TIME: float = 1.15
const VINE := Color("4c7253")
const READY := Color("8bd8a7")
const AMBER := Color("edc27b")
var world
var lifts: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("vine_lifts",[]):
		var deck: Rect2 = world.area(cfg["deck"])
		var landing: Rect2 = Rect2(Vector2(deck.position.x,float(cfg["landing_y"])*16.0),deck.size)
		var body: StaticBody2D = world.body_for(landing,true)
		var collider: CollisionShape2D = body.get_child(0)
		collider.disabled = true
		lifts.append({"knot":world.point(cfg["knot"]),"deck":deck,"landing":landing,"body":body,"collider":collider,"state":"tied","age":0.0})

func activate(index: int) -> bool:
	var lift: Dictionary = lifts[index]
	if lift["state"]!="tied":
		return false
	lift["state"] = "lowering"
	lift["age"] = 0.0
	var knot: Vector2 = lift["knot"]
	world.burst(knot-Vector2(0,10),READY)
	world.cue("mechanism",knot,0.4,AMBER)
	world.announce("Cipó cortado! A ponte está descendo.")
	return true

func advance(index: int, delta: float) -> void:
	var lift: Dictionary = lifts[index]
	if lift["state"]!="lowering":
		return
	lift["age"] = minf(LOWER_TIME,float(lift["age"])+maxf(delta,0.0))
	if float(lift["age"])>=LOWER_TIME:
		lift["state"] = "ready"
		var collider: CollisionShape2D = lift["collider"]
		collider.set_deferred("disabled",false)
		var landing: Rect2 = lift["landing"]
		world.add_fx("land",landing.get_center())
		world.cue("confirm",landing.get_center())
		world.announce("Ponte de cipós pronta!")

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	for i in range(lifts.size()):
		var lift: Dictionary = lifts[i]
		if lift["state"]=="tied" and world.hero.can_hit(lift["knot"]):
			activate(i)
		advance(i,delta)

func snapshot() -> Array:
	# An in-flight deck is restored tied rather than keeping a partial animation.
	var saved: Array = []
	for lift in lifts:
		saved.append(lift["state"]=="ready")
	return saved

func restore(saved: Array) -> void:
	for i in range(lifts.size()):
		var lift: Dictionary = lifts[i]
		var ready: bool = i<saved.size() and bool(saved[i])
		lift["state"] = "ready" if ready else "tied"
		lift["age"] = LOWER_TIME if ready else 0.0
		var collider: CollisionShape2D = lift["collider"]
		collider.set_deferred("disabled",not ready)

func deck_rect(lift: Dictionary) -> Rect2:
	var start: Rect2 = lift["deck"]
	var end: Rect2 = lift["landing"]
	var t: float = clampf(float(lift["age"])/LOWER_TIME,0.0,1.0)
	# Expand the bundled boards while lowering. Before settling it is not walkable.
	var width: float = lerpf(start.size.x*0.35,end.size.x,t)
	return Rect2(start.get_center().x-width*0.5,lerpf(start.position.y,end.position.y,t),width,end.size.y)

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var feet: Vector2 = world.hero.position
	for lift in lifts:
		var knot: Vector2 = lift["knot"]
		if feet.distance_to(knot)<100.0:
			if lift["state"]=="tied":
				return "X / J: corte a amarra de cipó."
			if lift["state"]=="lowering":
				return "Aguarde a ponte descer."
	return ""

func draw(camera: Vector2) -> void:
	if world.in_bonus:
		return
	for lift in lifts:
		var start: Rect2 = lift["deck"]
		var landing: Rect2 = lift["landing"]
		var knot: Vector2 = lift["knot"]
		if absf(landing.get_center().x-camera.x)>320.0 and absf(knot.x-camera.x)>280.0:
			continue
		var ready: bool = lift["state"]=="ready"
		var tied: bool = lift["state"]=="tied"
		var deck: Rect2 = deck_rect(lift)
		var anchor: Vector2 = Vector2(start.get_center().x,start.position.y-12.0)
		var top: Vector2 = deck.get_center()-Vector2(0,deck.size.y*0.5)
		var tint: Color = READY if ready else VINE
		for sign_value in [-1.0,1.0]:
			var side: float = float(sign_value)
			var tip: Vector2 = top+Vector2(side*maxf(2.0,deck.size.x*0.5-3.0),0)
			world.draw_line(anchor+Vector2(side*5,-5),tip,Color("344c3b"),3.0)
			world.draw_line(anchor+Vector2(side*5,-5),tip,tint,1.0)
		if tied:
			world.draw_polyline(PackedVector2Array([knot-Vector2(0,17),knot-Vector2(0,32),anchor]),VINE,2.0)
		Mechanism.draw_deck(world,deck,"forest",false)
		if tied:
			world.draw_rect(Rect2(top-Vector2(2,0),Vector2(4,deck.size.y)),Color("8dba76"))
		elif not ready:
			HazardSignals.progress_bar(world,Vector2(top.x-16,top.y-9),32.0,float(lift["age"])/LOWER_TIME,AMBER)
		else:
			world.draw_rect(Rect2(top-Vector2(3,-3),Vector2(6,2)),READY)
		world.draw_texture_rect_region(Art.tex(KNOTS),Rect2(knot-Vector2(12,24),Vector2(24,24)),Rect2(0 if tied else 24,0,24,24))
