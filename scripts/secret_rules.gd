extends RefCounted
# Each room retains its original entrance, reward and traversal. Only the
# discovery condition changes. No secret is consulted by the stage exit.
const GOLD := Color("e9bd7b")
const GREEN := Color("8be0b4")
const STONE := Color("263641")
var world
var mode: String = "panel"
var index: int = -1
var nodes: Array[Vector2] = []
var order: Array[int] = []
var progress: int = 0
var last_swing: int = -1

func setup(owner_world) -> void:
	world = owner_world
	var cfg: Dictionary = world.bonus.get("unlock",{})
	mode = str(cfg.get("mode","panel"))
	index = int(cfg.get("index",-1))
	nodes.clear()
	order.clear()
	for at in cfg.get("nodes",[]):
		nodes.append(world.point(at))
	for value in cfg.get("order",[]):
		order.append(int(value))
	progress = 0
	last_swing = -1

func ready() -> bool:
	match mode:
		"panel":
			return true
		"symbols":
			return not order.is_empty() and progress==order.size()
		"bridge":
			return index>=0 and index<world.suspension.bridges.size() and world.suspension.bridges[index]["phase"]=="landed"
		"plate":
			return world.puzzles.is_solved(index)
	return false

func strike(symbol: int, swing: int) -> bool:
	if mode!="symbols" or ready() or symbol<0 or symbol>=nodes.size() or swing==last_swing:
		return false
	last_swing = swing
	if symbol==order[progress]:
		progress += 1
		world.add_fx("spark",nodes[symbol]-Vector2(0,12))
		world.cue("confirm",nodes[symbol])
		if not ready():
			world.announce("Símbolo %d/%d" % [progress,order.size()])
	else:
		# Repeating the first correct symbol starts a fresh attempt.
		progress = 1 if symbol==order[0] else 0
		world.cue("mechanism",nodes[symbol])
		world.announce("A sequência reiniciou.")
	return true

func step() -> void:
	if world.bonus.is_empty() or world.in_bonus or world.bonus_unlocked or mode=="panel":
		return
	var hero = world.hero
	if hero.frozen or hero.dying:
		return
	if mode=="symbols" and not ready() and hero.swing_id!=last_swing:
		for i in range(nodes.size()):
			if hero.can_hit(nodes[i]):
				strike(i,hero.swing_id)
				break
	if ready():
		world.reveal_bonus()

func snapshot() -> Dictionary:
	return {"progress":progress}

func restore(saved: Dictionary) -> void:
	progress = clampi(int(saved.get("progress",0)),0,order.size())
	last_swing = -1

func hint() -> String:
	if world.bonus.is_empty() or world.in_bonus or world.bonus_unlocked:
		return ""
	var entrance: Vector2 = world.point(world.bonus["entry"])
	if world.hero.position.distance_to(entrance)>80.0:
		return ""
	match mode:
		"symbols":
			return "Os símbolos da porta indicam a ordem."
		"bridge":
			return "O cabo da porta segue até a ponte B."
		"plate":
			return "O mecanismo da porta depende da placa."
	return ""

func glyph(at: Vector2, id: int, tint: Color, scale_factor: float = 1.0) -> void:
	var r: float = 5.0*scale_factor
	match id:
		0:
			world.draw_polyline(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r,r),at+Vector2(-r,r),at+Vector2(0,-r)]),tint,2.0)
		1:
			world.draw_arc(at,r,0.0,TAU,16,tint,2.0)
		2:
			world.draw_polyline(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r,0),at+Vector2(0,r),at+Vector2(-r,0),at+Vector2(0,-r)]),tint,2.0)

func draw() -> void:
	if world.bonus.is_empty() or world.in_bonus or mode=="panel":
		return
	var entrance: Vector2 = world.point(world.bonus["entry"])
	if mode=="symbols":
		for i in range(nodes.size()):
			var at: Vector2 = nodes[i]-Vector2(0,13)
			var active: bool = order.find(i)<progress or world.bonus_unlocked
			world.draw_rect(Rect2(at-Vector2(8,10),Vector2(16,23)),STONE)
			world.draw_rect(Rect2(at-Vector2(7,9),Vector2(14,15)),Color("68757a"))
			glyph(at,i,GREEN if active else GOLD)
		# The clue is visible above the doorway, without spelling out the answer.
		var plate: Vector2 = entrance-Vector2(21,48)
		world.draw_rect(Rect2(plate,Vector2(42,15)),STONE)
		for i in range(order.size()):
			glyph(plate+Vector2(8+i*13,7),order[i],GREEN if i<progress or world.bonus_unlocked else GOLD,0.8)
	else:
		var source: Vector2
		if mode=="bridge":
			var bridge: Dictionary = world.suspension.bridges[index]
			var deck: Rect2 = bridge["deck"]
			source = deck.position-Vector2(0,44)
		else:
			source = world.puzzles.items[index]["plate"]-Vector2(0,5)
		var port: Vector2 = entrance-Vector2(0,31)
		var elbow: Vector2 = Vector2(source.x,port.y)
		var tint: Color = GREEN if world.bonus_unlocked or ready() else GOLD.darkened(0.32)
		world.draw_polyline(PackedVector2Array([source,elbow,port]),STONE,5.0)
		world.draw_polyline(PackedVector2Array([source,elbow,port]),tint,2.0)
		world.draw_rect(Rect2(port-Vector2(6,5),Vector2(12,10)),STONE)
		world.draw_circle(port,3.0,tint)
