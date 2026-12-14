extends RefCounted
# The trunk becomes a solid one-way surface only after its falling animation.
const FALL_TIME: float = 0.9
const HALF: float = 6.0
var world
var trees: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("tree_bridges",[]):
		var root: Vector2 = world.point(cfg["root"])
		var length: float = float(cfg["length"])*16.0
		var bridge: StaticBody2D = world.body_for(Rect2(root,Vector2(length,HALF*2.0)),true)
		var col: CollisionShape2D = bridge.get_child(0)
		col.disabled = true
		trees.append({"root":root,"length":length,"bridge":bridge,"state":"upright","age":0.0})

func enable_bridge(tree: Dictionary, enabled: bool) -> void:
	var col: CollisionShape2D = tree["bridge"].get_child(0)
	col.set_deferred("disabled",not enabled)

func activate(index: int) -> void:
	var tree: Dictionary = trees[index]
	if tree["state"] != "upright":
		return
	tree["state"] = "falling"
	tree["age"] = 0.0
	var root: Vector2 = tree["root"]
	world.burst(root-Vector2(0,9),Color("bd9877"))
	world.cue("impact",root,0.8,Color("bd9877"))
	world.announce("A raiz cedeu!")

func advance(index: int, delta: float) -> void:
	var tree: Dictionary = trees[index]
	if tree["state"] != "falling":
		return
	tree["age"] = minf(FALL_TIME,float(tree["age"])+delta)
	if float(tree["age"]) >= FALL_TIME:
		tree["state"] = "fallen"
		enable_bridge(tree,true)
		var root: Vector2 = tree["root"]
		var tip: Vector2 = root+Vector2(float(tree["length"]),0)
		world.burst(tip,Color("a58e75"))
		world.add_fx("land",tip)
		world.cue("crumble",tip,2.2,Color("a58e75"))
		world.announce("A árvore virou uma ponte!")

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero):
		return
	var p = world.hero
	if p.dying or p.frozen:
		return
	for i in range(trees.size()):
		var tree: Dictionary = trees[i]
		if tree["state"] == "upright" and p.can_hit(tree["root"]):
			activate(i)
		advance(i,delta)

func snapshot() -> Array:
	var result: Array = []
	for tree in trees:
		result.append(tree["state"]=="fallen")
	return result

func restore(saved: Array) -> void:
	for i in range(trees.size()):
		var tree: Dictionary = trees[i]
		var fallen: bool = i<saved.size() and bool(saved[i])
		tree["state"] = "fallen" if fallen else "upright"
		tree["age"] = FALL_TIME if fallen else 0.0
		enable_bridge(tree,fallen)

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	for tree in trees:
		var root: Vector2 = tree["root"]
		if tree["state"]=="upright" and absf(world.hero.position.x-root.x)<100.0 and absf(world.hero.position.y-root.y)<48.0:
			return "X / J: use a corrente na raiz rachada."
	return ""

func draw() -> void:
	if world.in_bonus:
		return
	for tree in trees:
		var root: Vector2 = tree["root"]
		var length: float = float(tree["length"])
		var t: float = clampf(float(tree["age"])/FALL_TIME,0.0,1.0)
		var angle: float = PI*0.5*t*t
		world.draw_set_transform(root+Vector2(0,HALF),angle,Vector2.ONE)
		world.draw_rect(Rect2(-HALF,-length,HALF*2.0,length),Color("4b4142"))
		world.draw_rect(Rect2(-HALF+2.0,-length,HALF*2.0-4.0,length),Color("917360"))
		world.draw_rect(Rect2(-HALF+2.0,-length,2.0,length),Color("c49b78"))
		for i in range(ceili(length/16.0)):
			var yy: float = -minf(length-1.0,float(i)*16.0+7.0)
			world.draw_line(Vector2(-3.0,yy),Vector2(2.0,yy-4.0),Color("6c5147"),1.0)
		world.draw_line(Vector2(0,-length+38),Vector2(-18,-length+22),Color("6c5147"),5.0)
		world.draw_line(Vector2(0,-length+30),Vector2(17,-length+13),Color("6c5147"),5.0)
		world.draw_rect(Rect2(-23,-length+8,46,25),Color("355650"))
		world.draw_rect(Rect2(-17,-length,34,32),Color("355650"))
		world.draw_rect(Rect2(-19,-length+6,37,19),Color("51845f"))
		world.draw_rect(Rect2(-12,-length+1,23,13),Color("73a16b"))
		world.draw_rect(Rect2(-20,-length+24,13,5),Color("41684e"))
		world.draw_rect(Rect2(9,-length+21,12,7),Color("41684e"))
		world.draw_set_transform(Vector2.ZERO)
		world.draw_rect(Rect2(root-Vector2(8,6),Vector2(16,6)),Color("685046"))
		if tree["state"]=="upright":
			var mark: Vector2 = root-Vector2(0,10)
			world.draw_polyline(PackedVector2Array([mark+Vector2(-6,-5),mark+Vector2(0,-2),mark+Vector2(-3,2),mark+Vector2(5,6)]),Color("f0c078"),2.0)
