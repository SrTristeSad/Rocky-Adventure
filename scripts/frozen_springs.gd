extends RefCounted
# Ice encases an optional jump mechanism, without adding a blocking collider.
# Each real swing removes only one layer. The normal spring impulse is reused.
const Art = preload("res://scripts/art.gd")
const ATLAS: String = "medieval/frozen_springs.svg"
const LAYERS: int = 2
const ICE := Color("b6e6f5")
var world
var pads: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("frozen_springs",[]):
		pads.append({"p":world.point(cfg),"layers":LAYERS,"last_swing":-1})

func hit(index: int, swing: int) -> bool:
	var pad: Dictionary = pads[index]
	if int(pad["layers"])<=0 or int(pad["last_swing"])==swing:
		return false
	pad["last_swing"] = swing
	pad["layers"] = int(pad["layers"])-1
	var at: Vector2 = pad["p"]
	world.burst(at-Vector2(0,12),ICE)
	world.cue("crumble",at,0.65,ICE)
	if int(pad["layers"])==0:
		world.cue("confirm",at)
		world.announce("Mola descongelada! Suba sobre ela.")
	else:
		world.announce("O gelo rachou. Mais um golpe!")
	return true

func step() -> void:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	for i in range(pads.size()):
		var pad: Dictionary = pads[i]
		if int(pad["layers"])>0 and int(pad["last_swing"])!=world.hero.swing_id and world.hero.can_hit(pad["p"]):
			hit(i,world.hero.swing_id)

func launch_near(feet: Vector2, grounded: bool) -> bool:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return false
	for pad in pads:
		if int(pad["layers"])==0 and world.try_spring_at(pad["p"],feet,grounded,ICE):
			return true
	return false

func snapshot() -> Array:
	var saved: Array = []
	for pad in pads:
		saved.append(int(pad["layers"]))
	return saved

func restore(saved: Array) -> void:
	for i in range(pads.size()):
		pads[i]["layers"] = clampi(int(saved[i]),0,LAYERS) if i<saved.size() else LAYERS
		pads[i]["last_swing"] = -1

func region(layers: int) -> Rect2:
	return Rect2((LAYERS-clampi(layers,0,LAYERS))*24,0,24,24)

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	for pad in pads:
		var at: Vector2 = pad["p"]
		if world.hero.position.distance_to(at)>85.0:
			continue
		match int(pad["layers"]):
			2: return "X / J: quebre o gelo sobre a mola."
			1: return "X / J: mais um golpe para liberar a mola."
	return ""

func draw(camera: Vector2) -> void:
	if world.in_bonus or pads.is_empty():
		return
	var tex: Texture2D = Art.tex(ATLAS)
	for pad in pads:
		var at: Vector2 = pad["p"]
		if absf(at.x-camera.x)>270.0 or absf(at.y-camera.y)>165.0:
			continue
		var layers: int = int(pad["layers"])
		world.draw_texture_rect_region(tex,Rect2(at-Vector2(12,24),Vector2(24,24)),region(layers))
		if layers==0:
			var bob: float = sin(world.clock*4.0)*2.0
			var p: Vector2 = at-Vector2(0,29+bob)
			world.draw_polyline(PackedVector2Array([p+Vector2(-4,4),p,p+Vector2(4,4)]),Color("a5e0c1"),1.5)
