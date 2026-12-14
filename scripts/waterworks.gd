extends RefCounted
# The authored reservoirs use the same Rect2 as swimming, breathing and rendering.
# Water is a changing environment volume, not a decorative animation.
const RATE: float = 48.0
const AMBER := Color("efc47e")
const CYAN := Color("78d6e9")
const GREEN := Color("8be1b2")
const STEEL := Color("324654")
var world
var basins: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("waterworks",[]):
		var index: int = int(cfg["pool"])
		var original: Rect2 = world.water_rects[index]
		var mode: String = str(cfg["mode"])
		var barrier: StaticBody2D = null
		var door := Rect2()
		if cfg.has("barrier"):
			door = world.area(cfg["barrier"])
			barrier = world.body_for(door)
		var basin: Dictionary = {"pool":index,"original":original,"mode":mode,
			"bank":world.point(cfg["bank"]),"bottom":world.point(cfg["bottom"]),
			"phase":"idle","surface":original.end.y if mode=="fill" else original.position.y,
			"door":door,"barrier":barrier}
		basins.append(basin)
		apply_surface(basin,float(basin["surface"]))

func apply_surface(basin: Dictionary, value: float) -> void:
	var original: Rect2 = basin["original"]
	var y: float = clampf(value,original.position.y,original.end.y)
	basin["surface"] = y
	world.water_rects[int(basin["pool"])] = Rect2(original.position.x,y,original.size.x,original.end.y-y)

func all_done() -> bool:
	return done_count()==basins.size()

func done_count() -> int:
	var count: int = 0
	for basin in basins:
		if basin["phase"]=="done":
			count += 1
	return count

func set_barrier(basin: Dictionary, open: bool) -> void:
	var body: StaticBody2D = basin["barrier"]
	if is_instance_valid(body):
		var col: CollisionShape2D = body.get_child(0)
		col.set_deferred("disabled",open)

func activate_bank(index: int) -> void:
	var basin: Dictionary = basins[index]
	if basin["phase"]!="idle":
		return
	basin["phase"] = "filling" if basin["mode"]=="fill" else "draining"
	world.add_fx("spark",basin["bank"]-Vector2(0,12))
	world.cue("water",basin["bank"])
	world.announce("Comporta aberta: reservatório enchendo." if basin["mode"]=="fill" else "Válvula aberta: água escoando.")

func activate_bottom(index: int) -> void:
	var basin: Dictionary = basins[index]
	var phase: String = str(basin["phase"])
	# The lower emergency valve also allows recovery if the bot falls into a dry basin.
	if not ((basin["mode"]=="fill" and phase=="idle") or (basin["mode"]=="cycle" and phase=="drained")):
		return
	basin["phase"] = "filling"
	world.add_fx("spark",basin["bottom"]-Vector2(0,12))
	world.cue("mechanism",basin["bottom"])
	world.announce("Bomba do fundo ativada!")

func advance(index: int, delta: float) -> void:
	var basin: Dictionary = basins[index]
	var phase: String = str(basin["phase"])
	if phase!="filling" and phase!="draining":
		return
	var original: Rect2 = basin["original"]
	var target: float = original.position.y if phase=="filling" else original.end.y
	var y: float = move_toward(float(basin["surface"]),target,RATE*delta)
	apply_surface(basin,y)
	if not is_equal_approx(y,target):
		return
	if phase=="draining":
		basin["phase"] = "drained"
		world.announce("Reservatório vazio. Acione a bomba no fundo.")
	else:
		basin["phase"] = "done"
		set_barrier(basin,true)
		world.announce("Nível estabilizado. Caminho liberado!")
		world.update_gate()

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero):
		return
	var p = world.hero
	if p.frozen or p.dying:
		return
	for i in range(basins.size()):
		var basin: Dictionary = basins[i]
		if basin["phase"]=="idle" and p.can_hit(basin["bank"]):
			activate_bank(i)
		if (basin["mode"]=="fill" and basin["phase"]=="idle") or basin["phase"]=="drained":
			if p.can_hit(basin["bottom"]):
				activate_bottom(i)
		advance(i,delta)

func snapshot() -> Array:
	var saved: Array = []
	for basin in basins:
		saved.append({"phase":basin["phase"],"surface":basin["surface"]})
	return saved

func restore(saved: Array) -> void:
	for i in range(basins.size()):
		var basin: Dictionary = basins[i]
		var original: Rect2 = basin["original"]
		var initial: float = original.end.y if basin["mode"]=="fill" else original.position.y
		var state: Dictionary = saved[i] if i<saved.size() else {"phase":"idle","surface":initial}
		basin["phase"] = str(state["phase"])
		apply_surface(basin,float(state["surface"]))
		set_barrier(basin,basin["phase"]=="done")

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var p: Vector2 = world.hero.position
	for basin in basins:
		var bank: Vector2 = basin["bank"]
		var bottom: Vector2 = basin["bottom"]
		var phase: String = str(basin["phase"])
		if phase=="idle" and p.distance_to(bank)<100.0:
			return "X / J: abra a comporta." if basin["mode"]=="fill" else "X / J: esvazie o reservatório."
		if phase=="drained" and p.distance_to(bottom)<100.0:
			return "X / J: acione a bomba do fundo."
		if basin["mode"]=="fill" and phase=="idle" and p.distance_to(bottom)<100.0:
			return "X / J: válvula de emergência."
		var original: Rect2 = basin["original"]
		if phase=="draining" and original.grow(36.0).has_point(p):
			return "A água está escoando..."
		if phase=="filling" and original.grow(36.0).has_point(p):
			return "O nível da água está subindo!"
	return ""

func draw_valve(at: Vector2, enabled: bool, used: bool, label: String) -> void:
	var tint: Color = GREEN if used else (AMBER if enabled else Color("778894"))
	var center: Vector2 = at-Vector2(0,17)
	world.draw_rect(Rect2(at-Vector2(10,6),Vector2(20,6)),STEEL)
	world.draw_rect(Rect2(center-Vector2(3,0),Vector2(6,13)),Color("6f8791"))
	world.draw_circle(center,9.0,STEEL)
	world.draw_arc(center,6.0,0.0,TAU,16,tint,2.0)
	world.draw_line(center-Vector2(5,0),center+Vector2(5,0),tint,2.0)
	world.draw_line(center-Vector2(0,5),center+Vector2(0,5),tint,2.0)
	var width: float = ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x
	world.draw_rect(Rect2(center+Vector2(-width*0.5-3,-22),Vector2(width+6,12)),STEEL)
	world.draw_string(ThemeDB.fallback_font,center+Vector2(-width*0.5,-13),label,HORIZONTAL_ALIGNMENT_LEFT,-1,8,tint)

func draw() -> void:
	if world.in_bonus:
		return
	for basin in basins:
		var original: Rect2 = basin["original"]
		var phase: String = str(basin["phase"])
		var bank: Vector2 = basin["bank"]
		var bottom: Vector2 = basin["bottom"]
		var y: float = float(basin["surface"])
		var fill: float = (original.end.y-y)/original.size.y
		var inlet: Vector2 = original.position+Vector2(5,3)
		var pipe_color := Color("697e88")
		# Pipe from the bank control to the reservoir wall.
		world.draw_polyline(PackedVector2Array([bank-Vector2(0,5),Vector2(inlet.x,inlet.y-5),inlet]),STEEL,7.0)
		world.draw_polyline(PackedVector2Array([bank-Vector2(0,5),Vector2(inlet.x,inlet.y-5),inlet]),pipe_color,3.0)
		if phase=="filling" and y>inlet.y:
			world.draw_rect(Rect2(inlet,Vector2(5,y-inlet.y)),Color(0.48,0.85,0.94,0.52))
			for i in range(4):
				var dy: float = fposmod(world.clock*90.0+i*14.0,maxf(y-inlet.y,1.0))
				world.draw_rect(Rect2(inlet+Vector2(1,dy),Vector2(2,4)),CYAN)
		if phase=="draining":
			var outlet: Vector2 = Vector2(original.end.x-7,original.end.y-5)
			for i in range(5):
				var angle: float = world.clock*3.0+float(i)*TAU/5.0
				world.draw_line(outlet+Vector2(cos(angle),sin(angle))*3.0,outlet+Vector2(cos(angle+0.6),sin(angle+0.6))*9.0,CYAN,1.5)
		var gauge: Vector2 = original.position+Vector2(-13,12)
		world.draw_rect(Rect2(gauge,Vector2(9,60)),STEEL)
		world.draw_rect(Rect2(gauge+Vector2(2,2),Vector2(5,56)),Color("182f40"))
		if fill>0.0:
			world.draw_rect(Rect2(gauge+Vector2(2,58.0-56.0*fill),Vector2(5,56.0*fill)),CYAN)
		for j in range(5):
			world.draw_line(gauge+Vector2(0,2+j*14),gauge+Vector2(2,2+j*14),Color("b7c8ce"),1.0)
		draw_valve(bank,phase=="idle",phase!="idle","ENCHER" if basin["mode"]=="fill" else "DRENAR")
		draw_valve(bottom,(basin["mode"]=="fill" and phase=="idle") or phase=="drained",phase in ["filling","done"],"BOMBA" if basin["mode"]=="cycle" else "RESERVA")
		if is_instance_valid(basin["barrier"]):
			var door: Rect2 = basin["door"]
			if phase!="done":
				world.draw_rect(door,STEEL)
				for row in range(ceili(door.size.y/16.0)):
					var yy: float = row*16.0
					world.draw_rect(Rect2(door.position+Vector2(2,yy+2),Vector2(door.size.x-4,minf(11.0,door.size.y-yy-2))),Color("697e88"))
				world.draw_rect(Rect2(door.position+Vector2(2,door.size.y-24),Vector2(door.size.x-4,5)),AMBER)
			else:
				world.draw_rect(Rect2(door.position+Vector2(0,door.size.y-3),Vector2(door.size.x,3)),GREEN)
