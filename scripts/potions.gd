extends RefCounted
# One item per authored location. Timers use active gameplay time, not wall time.
# Only the collected flags are checkpointed; active effects never refill on death.
const TYPES: Array[String] = ["strength","ward","haste","heal"]
const TIMED: Array[String] = ["strength","ward","haste"]
const DURATIONS: Dictionary = {"strength":12.0,"ward":14.0,"haste":8.0}
const LABELS: Dictionary = {"strength":"Força","ward":"Proteção","haste":"Agilidade","heal":"Cura"}
const COLORS: Dictionary = {"strength":Color("ef8958"),"ward":Color("7fc4ef"),"haste":Color("f2d575"),"heal":Color("85d797")}
var world
var items: Array[Dictionary] = []
var remaining: Dictionary = {"strength":0.0,"ward":0.0,"haste":0.0}

func setup(owner_world) -> void:
	world = owner_world
	for a in world.data.get("potions",[]):
		var kind: String = str(a[2])
		if TYPES.has(kind):
			items.append({"p":world.point(a)-Vector2(0,9),"kind":kind,"taken":false})

func time_left(kind: String) -> float:
	return float(remaining.get(kind,0.0))

func active(kind: String) -> bool:
	return time_left(kind)>0.0

func attack_damage() -> int:
	return 2 if active("strength") else 1

func speed_multiplier() -> float:
	return 1.25 if active("haste") else 1.0

func clear_effects() -> void:
	for kind in TIMED:
		remaining[kind] = 0.0

func tick(delta: float) -> void:
	for kind in TIMED:
		remaining[kind] = maxf(0.0,time_left(kind)-maxf(delta,0.0))

func apply(kind: String) -> bool:
	var hero = world.hero
	if not TYPES.has(kind) or hero.dying or hero.frozen:
		return false
	if kind=="heal":
		if hero.hp>=3:
			return false
		hero.hp = mini(3,hero.hp+1)
		world.announce("Poção de cura: +1 vida")
	else:
		# A second potion refreshes the timer, not the magnitude or total time.
		remaining[kind] = float(DURATIONS[kind])
		world.announce("%s: %ds" % [LABELS[kind],int(DURATIONS[kind])])
	return true

func collect(index: int) -> bool:
	if index<0 or index>=items.size() or world.in_bonus:
		return false
	var hero = world.hero
	if not is_instance_valid(hero) or hero.frozen or hero.dying:
		return false
	var item: Dictionary = items[index]
	var at: Vector2 = item["p"]
	if item["taken"] or (hero.position-Vector2(0,9)).distance_to(at)>=13.0:
		return false
	var kind: String = item["kind"]
	if not apply(kind):
		return false
	item["taken"] = true
	world.burst(at,COLORS[kind])
	world.add_fx("spark",at)
	world.cue("confirm",at)
	return true

func collect_nearby() -> void:
	for i in range(items.size()):
		collect(i)

func absorb_hit() -> bool:
	if not active("ward"):
		return false
	remaining["ward"] = 0.0
	var at: Vector2 = world.hero.position-Vector2(0,12)
	world.burst(at,COLORS["ward"])
	world.add_fx("spark",at)
	world.cue("impact",at,0.6,COLORS["ward"])
	world.announce("Proteção da poção absorveu o golpe!")
	return true

func snapshot() -> Array:
	var saved: Array = []
	for item in items:
		saved.append(bool(item["taken"]))
	return saved

func restore(saved: Array) -> void:
	for i in range(items.size()):
		items[i]["taken"] = i<saved.size() and bool(saved[i])
	clear_effects()

# Original 16-pixel bottle art; symbols distinguish buffs even without color.
static func draw_icon(canvas: CanvasItem, at: Vector2, kind: String) -> void:
	var tint: Color = COLORS.get(kind,Color.WHITE)
	var outline := Color("27303e")
	canvas.draw_rect(Rect2(at+Vector2(5,0),Vector2(6,3)),outline)
	canvas.draw_rect(Rect2(at+Vector2(6,0),Vector2(4,2)),Color("bc8b5f"))
	canvas.draw_rect(Rect2(at+Vector2(5,3),Vector2(6,4)),outline)
	canvas.draw_rect(Rect2(at+Vector2(6,3),Vector2(4,4)),Color("c5dedb"))
	canvas.draw_rect(Rect2(at+Vector2(3,6),Vector2(10,9)),outline)
	canvas.draw_rect(Rect2(at+Vector2(2,8),Vector2(12,6)),outline)
	canvas.draw_rect(Rect2(at+Vector2(4,7),Vector2(8,7)),tint.darkened(0.28))
	canvas.draw_rect(Rect2(at+Vector2(3,9),Vector2(10,4)),tint)
	canvas.draw_rect(Rect2(at+Vector2(4,7),Vector2(2,4)),Color("e8efdb"))
	var ink := Color("fff4d3")
	match kind:
		"strength":
			canvas.draw_line(at+Vector2(7,12),at+Vector2(10,8),ink,2.0)
			canvas.draw_rect(Rect2(at+Vector2(6,11),Vector2(4,1)),outline)
		"ward":
			canvas.draw_polyline(PackedVector2Array([at+Vector2(6,8),at+Vector2(11,8),at+Vector2(10,11),at+Vector2(8,13),at+Vector2(6,11),at+Vector2(6,8)]),ink,1.0)
		"haste":
			canvas.draw_polyline(PackedVector2Array([at+Vector2(6,8),at+Vector2(10,10),at+Vector2(6,12)]),outline,1.0)
		"heal":
			canvas.draw_rect(Rect2(at+Vector2(8,8),Vector2(1,5)),ink)
			canvas.draw_rect(Rect2(at+Vector2(6,10),Vector2(5,1)),ink)

func draw_items(camera: Vector2) -> void:
	if world.in_bonus:
		return
	for item in items:
		if item["taken"]:
			continue
		var at: Vector2 = item["p"]
		if absf(at.x-camera.x)>275.0 or absf(at.y-camera.y)>160.0:
			continue
		var kind: String = item["kind"]
		var bob: float = roundf(sin(world.clock*3.0+at.x*0.017))
		world.draw_circle(at,11.0,Color(COLORS[kind],0.12))
		draw_icon(world,at+Vector2(-8,-8+bob),kind)
