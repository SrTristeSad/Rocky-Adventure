extends Node2D

signal finished
signal failed
signal reset_controls
const Art = preload("res://scripts/art.gd")
const HazardSignals = preload("res://scripts/hazard_signals.gd")
const Ground = preload("res://scripts/ground_art.gd")
const RenderWindow = preload("res://scripts/render_window.gd")
const InteractionGrid = preload("res://scripts/interaction_grid.gd")
const Volcano = preload("res://scripts/volcano_art.gd")
const Mine = preload("res://scripts/mine_art.gd")
const Reef = preload("res://scripts/reef_art.gd")
const Ice = preload("res://scripts/ice_art.gd")
const Desert = preload("res://scripts/desert_art.gd")
const Medieval = preload("res://scripts/medieval_art.gd")
const TouchInput = preload("res://scripts/touch_input.gd")
const Fantasy = preload("res://scripts/fantasy_art.gd")
var fantasy_forest: bool = false
var medieval_props: bool = false
var volcano_art: bool = false
var mine_art: bool = false
var reef_art: bool = false
var ice_art: bool = false
var desert_art: bool = false
var desert_masonry: bool = false
const Hero = preload("res://scripts/hero.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Boss = preload("res://scripts/boss.gd")
const Platform = preload("res://scripts/terrain.gd")
const StageEvents = preload("res://scripts/stage_events.gd")
const Scenery = preload("res://scripts/scenery.gd")
const Puzzles = preload("res://scripts/puzzles.gd")
const Machines = preload("res://scripts/machines.gd")
const TreeBridges = preload("res://scripts/tree_bridges.gd")
const VineLifts = preload("res://scripts/vine_lifts.gd")
const SandstoneSteps = preload("res://scripts/sandstone_steps.gd")
const FrozenSprings = preload("res://scripts/frozen_springs.gd")
const Waterworks = preload("res://scripts/waterworks.gd")
const WaterCurrents = preload("res://scripts/water_currents.gd")
const MineCarts = preload("res://scripts/mine_carts.gd")
const SteamVents = preload("res://scripts/steam_vents.gd")
const Suspension = preload("res://scripts/suspension.gd")
const Breaches = preload("res://scripts/breaches.gd")
const CollapseChain = preload("res://scripts/collapse_chain.gd")
const Feedback = preload("res://scripts/feedback.gd")
const SecretRules = preload("res://scripts/secret_rules.gd")
const Potions = preload("res://scripts/potions.gd")
var puzzles = Puzzles.new()
var machines = Machines.new()
var tree_bridges = TreeBridges.new()
var vine_lifts = VineLifts.new()
var sandstone_steps = SandstoneSteps.new()
var frozen_springs = FrozenSprings.new()
var waterworks = Waterworks.new()
var water_currents = WaterCurrents.new()
var mine_carts = MineCarts.new()
var steam_vents = SteamVents.new()
var suspension = Suspension.new()
var breaches = Breaches.new()
var collapse_chain = CollapseChain.new()
var feedback = Feedback.new()
var secrets = SecretRules.new()
var potions = Potions.new()
var sound_enabled: bool = true
var shake_enabled: bool = true
var scenery = Scenery.new()
var stage_events = StageEvents.new()
const T: float = 16.0
var data: Dictionary
var hero
var coins: int = 0
var module_id: String = "none"
# This state is deliberately outside the checkpoint snapshot.
var module_used: bool = false
var gems: int = 0
var deaths: int = 0
var elapsed: float = 0.0
var clock: float = 0.0
var checkpoint: Vector2
var active_checkpoint: int = -1
var pickups: Array = []
var crates: Array = []
var pickup_grid = InteractionGrid.new()
var crate_grid = InteractionGrid.new()
var switch_states: Array[bool] = []
var has_key: bool = false
var boss_beaten: bool = false
var boss_node
var gate_body: StaticBody2D
var gate_open: bool = false
var won: bool = false
var particles: Array = []
var status: String = ""
var status_time: float = 0.0
var ground_rects: Array[Rect2] = []
var water_rects: Array[Rect2] = []
var sand_rects: Array[Rect2] = []
var lava_rects: Array[Rect2] = []
var danger_rects: Array[Rect2] = []
var attempts: int = 3
var respawning: bool = false
var enemy_nodes: Array = []
var defeated: Dictionary = {}
var shots: Array = []
var snapshot: Dictionary = {}
var platforms: Array = []
var fragile_platforms: Array = []
var moving_platforms: Array = []
var time_left: float = -1.0
var spring_cooldown: float = 0.0
var anchors: Array[Vector2] = []
var fx_events: Array = []
# Optional annexes live beyond the main stage, with independent camera bounds.
const BONUS_WIDTH: float = 480.0
var bonus: Dictionary = {}
var bonus_origin: Vector2 = Vector2.ZERO
var bonus_unlocked: bool = false
var treasure_claimed: bool = false
var in_bonus: bool = false
var bonus_air: Array[Rect2] = []
# Original sheet cells: width, height, frames and frames per second.
const FX: Dictionary = {
	"step": ["walk_dust",16,16,8,24.0],
	"land": ["dust",48,48,8,22.0],
	"coin": ["coin_collect",16,16,10,24.0],
	"spark": ["shine",16,16,5,18.0],
	"splash": ["splash",16,16,18,30.0]
}

func point(a: Array) -> Vector2:
	return Vector2(float(a[0]),float(a[1])) * T

func area(a: Array) -> Rect2:
	return Rect2(point(a),Vector2(float(a[2]),float(a[3]))*T)

func body_for(rect: Rect2, one_way: bool = false) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = rect.position + rect.size / 2.0
	# Layer 4 contains only solid terrain and gates. Grappling through one-way platforms is intentional.
	b.collision_layer = 1 if one_way else 5
	b.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.one_way_collision = one_way
	col.one_way_collision_margin = 2.0
	b.add_child(col)
	add_child(b)
	return b

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	volcano_art = str(data.get("theme",""))=="lava"
	mine_art = str(data.get("theme",""))=="dirt"
	reef_art = str(data.get("theme",""))=="water"
	ice_art = str(data.get("theme",""))=="snow"
	desert_art = str(data.get("theme",""))=="desert"
	desert_masonry = desert_art and Desert.masonry(data)
	medieval_props = str(data.get("theme","")) in ["forest","desert","snow","water","dirt","lava"]
	fantasy_forest = str(data.get("theme",""))=="forest" and Fantasy.forest_ready()
	time_left = float(data.get("time_limit",-1.0))
	for a in data["ground"]:
		var r: Rect2 = area(a)
		ground_rects.append(r)
		body_for(r, int(a[3]) == 1)
	for a in data.get("water",[]):
		water_rects.append(area(a))
	for a in data.get("sand",[]):
		sand_rects.append(area(a))
	for a in data.get("lava",[]):
		lava_rects.append(area(a))
	for a in data.get("hazards",[]):
		danger_rects.append(area(a))
	for a in data.get("anchors",[]):
		anchors.append(point(a))
	setup_bonus()
	stage_events.setup(self)
	scenery.setup(data)
	checkpoint = point(data["spawn"])
	hero = Hero.new()
	hero.world = self
	hero.position = checkpoint
	add_child(hero)
	hero.z_index = 3
	feedback.setup(self)
	add_child(feedback)
	feedback.configure(sound_enabled,shake_enabled)
	for a in data.get("fragile",[]):
		var platform = Platform.new()
		platform.setup(area(a),str(data["theme"]),hero,true)
		platform.permanent_collapse = bool(data.get("collapse_fragile",false))
		add_child(platform)
		platforms.append(platform)
		fragile_platforms.append(platform)
	for a in data.get("moving",[]):
		var platform = Platform.new()
		platform.setup(area(a),str(data["theme"]),hero,false,Vector2(float(a[4]),float(a[5]))*T,float(a[6]))
		add_child(platform)
		platforms.append(platform)
		moving_platforms.append(platform)
	spawn_enemies()
	for a in data.get("coins",[]):
		pickups.append({"kind":"coin","p":point(a),"taken":false})
	for a in data.get("gems",[]):
		pickups.append({"kind":"gem","p":point(a),"taken":false})
	if data.has("key"):
		pickups.append({"kind":"key","p":point(data["key"]),"taken":false})
	for a in data.get("crates",[]):
		crates.append({"p":point(a),"reward":str(a[2]),"broken":false})
	pickup_grid.build(pickups)
	crate_grid.build(crates)
	for a in data.get("switches",[]):
		switch_states.append(false)
	if data.has("gate"):
		gate_body = body_for(area(data["gate"]))
	puzzles.setup(self)
	machines.setup(self)
	tree_bridges.setup(self)
	vine_lifts.setup(self)
	sandstone_steps.setup(self)
	frozen_springs.setup(self)
	waterworks.setup(self)
	water_currents.setup(self)
	mine_carts.setup(self)
	steam_vents.setup(self)
	suspension.setup(self)
	breaches.setup(self)
	collapse_chain.setup(self)
	secrets.setup(self)
	potions.setup(self)
	capture_checkpoint()

func bonus_point(a: Array) -> Vector2:
	return bonus_origin+point(a)

func bonus_area(a: Array) -> Rect2:
	return Rect2(bonus_point(a),Vector2(float(a[2]),float(a[3]))*T)

func setup_bonus() -> void:
	bonus = data.get("bonus",{})
	if bonus.is_empty():
		return
	bonus_origin = Vector2(float(data["width"])*T+640.0,0.0)
	for a in bonus["ground"]:
		var r: Rect2 = bonus_area(a)
		ground_rects.append(r)
		body_for(r,int(a[3]) == 1)
	for a in bonus.get("hazards",[]):
		danger_rects.append(bonus_area(a))
	for a in bonus.get("water",[]):
		water_rects.append(bonus_area(a))
	for a in bonus.get("air_pockets",[]):
		bonus_air.append(bonus_area(a))

func stage_bounds() -> Vector2:
	return Vector2(bonus_origin.x,bonus_origin.x+BONUS_WIDTH) if in_bonus else Vector2(0.0,float(data["width"])*T)

func set_camera_bounds() -> void:
	var bounds: Vector2 = stage_bounds()
	hero.camera.limit_left = int(bounds.x)
	hero.camera.limit_right = int(bounds.y)
	hero.camera.reset_smoothing()

func travel_bonus(enter: bool) -> void:
	if bonus.is_empty() or not bonus_unlocked or in_bonus == enter or hero.dying or hero.frozen:
		return
	# Teleporting is not healing. Only a real checkpoint resets HP/air.
	var saved_hp: int = hero.hp
	var saved_air: float = hero.air
	var saved_invulnerable: float = hero.invulnerable
	feedback.reset()
	in_bonus = enter
	var destination: Vector2 = bonus_point(bonus["spawn"]) if enter else point(bonus["entry"])
	hero.reset_at(destination,true)
	hero.hp = saved_hp
	hero.air = saved_air
	hero.invulnerable = saved_invulnerable
	set_camera_bounds()
	announce(str(bonus["name"]) if enter else "De volta ao percurso")
	queue_redraw()

func reveal_bonus() -> void:
	if bonus.is_empty() or bonus_unlocked or in_bonus or not secrets.ready():
		return
	bonus_unlocked = true
	var entrance: Vector2 = point(bonus["entry"])-Vector2(0,12)
	burst(entrance,Color("e7bd80"))
	cue("confirm",entrance)
	announce("Passagem secreta revelada!")

func claim_treasure() -> void:
	if bonus.is_empty() or not in_bonus or treasure_claimed:
		return
	treasure_claimed = true
	coins += int(bonus["reward"])
	var at: Vector2 = bonus_point(bonus["chest"])-Vector2(0,12)
	burst(at,Color("ffe184"))
	add_fx("spark",at)
	cue("confirm",at)
	announce("Tesouro secreto: +%d moedas" % int(bonus["reward"]))

func bonus_hint() -> String:
	if bonus.is_empty() or not is_instance_valid(hero):
		return ""
	if in_bonus:
		if hero.position.distance_to(bonus_point(bonus["spawn"])) < 25.0:
			return "V / LB · VOLTAR AO PERCURSO"
		if treasure_claimed:
			return "TESOURO RECUPERADO · VOLTE À ENTRADA"
		return "ENCONTRE O BAÚ E USE A CORRENTE"
	if bonus_unlocked and hero.position.distance_to(point(bonus["entry"])) < 25.0:
		return "V / LB · ENTRAR NA PASSAGEM"
	return secrets.hint()

func update_bonus() -> void:
	if bonus.is_empty():
		return
	if in_bonus:
		if not treasure_claimed and hero.can_hit(bonus_point(bonus["chest"])):
			claim_treasure()
		if hero.position.distance_to(bonus_point(bonus["spawn"])) < 25.0 and TouchInput.just_pressed("interact"):
			travel_bonus(false)
	else:
		var entrance: Vector2 = point(bonus["entry"])
		if not bonus_unlocked and secrets.mode=="panel" and hero.can_hit(entrance):
			reveal_bonus()
		if bonus_unlocked and hero.position.distance_to(entrance) < 25.0 and TouchInput.just_pressed("interact"):
			travel_bonus(true)

func spawn_enemies() -> void:
	var list: Array = data.get("enemies",[])
	for i in range(list.size()):
		if defeated.has(i):
			continue
		var enemy = Enemy.new()
		enemy.setup(list[i],self)
		enemy.enemy_id = i
		enemy.z_index = 2
		add_child(enemy)
		enemy_nodes.append(enemy)
	if data.has("boss") and not boss_beaten:
		boss_node = Boss.new()
		boss_node.setup(data["boss"],self)
		boss_node.z_index = 2
		add_child(boss_node)

func mark_defeated(id: int) -> void:
	defeated[id] = true
	update_gate()

func capture_checkpoint() -> void:
	var taken: Array = []
	var broken: Array = []
	for item in pickups:
		taken.append(item["taken"])
	for crate in crates:
		broken.append(crate["broken"])
	snapshot = {"coins":coins,"gems":gems,"key":has_key,"boss":boss_beaten,"switches":switch_states.duplicate(),"taken":taken,"broken":broken,"defeated":defeated.duplicate(),"bonus_unlocked":bonus_unlocked,"treasure_claimed":treasure_claimed,"puzzles":puzzles.snapshot(),"machines":machines.snapshot(),"trees":tree_bridges.snapshot(),"vine_lifts":vine_lifts.snapshot(),"sandstone_steps":sandstone_steps.snapshot(),"frozen_springs":frozen_springs.snapshot(),"waterworks":waterworks.snapshot(),"water_currents":water_currents.snapshot(),"mine_carts":mine_carts.snapshot(),"steam_vents":steam_vents.snapshot(),"suspension":suspension.snapshot(),"breaches":breaches.snapshot(),"secrets":secrets.snapshot(),"potions":potions.snapshot()}

func fire_enemy_shot(at: Vector2, movement: Vector2, kind: String, guardian: bool = false, source_id: int = -1) -> void:
	shots.append({"p":at,"v":movement,"life":2.0,"kind":kind,"guardian":guardian,"source_id":source_id})
	cue("shot",at)

func clear_guardian_shots() -> void:
	for i in range(shots.size()-1,-1,-1):
		if bool(shots[i].get("guardian",false)):
			shots.remove_at(i)

func update_shots(delta: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var shot: Dictionary = shots[i]
		var from: Vector2 = shot["p"]
		var to: Vector2 = from + shot["v"]*delta
		shot["life"] -= delta
		if bool(shot.get("guardian",false)):
			if not is_instance_valid(boss_node) or not boss_node.active or not boss_node.contains_x(to.x):
				shots.remove_at(i)
				continue
		if shot["life"] <= 0.0:
			shots.remove_at(i)
			continue
		if from.distance_squared_to(to)>=1.0:
			var query := PhysicsRayQueryParameters2D.create(from,to,1)
			var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
			if not hit.is_empty():
				breaches.impact(hit,shot)
				shots.remove_at(i)
				continue
		shot["p"] = to
		if hero.can_hit(to+Vector2(0,12)):
			burst(to,Color("ffe184"))
			cue("impact",to,0.4,Color("ffe184"))
			shots.remove_at(i)
		elif (hero.position-Vector2(0,12)).distance_to(to) < 12.0:
			hero.hurt((1.0 if hero.position.x >= to.x else -1.0)*140.0,true)
			shots.remove_at(i)

func chain_clear(from: Vector2, to: Vector2) -> bool:
	if from.distance_squared_to(to) < 1.0:
		return true
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func anchor_at(index: int) -> Vector2:
	return anchors[index]

func grapple_clear(from: Vector2, to: Vector2) -> bool:
	if from.distance_squared_to(to) < 1.0:
		return true
	var query := PhysicsRayQueryParameters2D.create(from,to,4)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func find_anchor(origin: Vector2, aim: float, previous: int, reach: float) -> int:
	var selected: int = -1
	var best: float = INF
	for i in range(anchors.size()):
		var offset: Vector2 = anchors[i]-origin
		var distance: float = offset.length()
		if i == previous or offset.y > -10.0 or distance > reach or distance < 14.0:
			continue
		var score: float = distance + (45.0 if offset.x*aim < -8.0 else 0.0)
		if score < best and grapple_clear(origin,anchors[i]):
			selected = i
			best = score
	return selected

func saw_at(a: Array) -> Vector2:
	var phase: float = (clock+float(a[5]))*TAU/float(a[4])
	return point(a)+Vector2(float(a[2]),float(a[3]))*T*(0.5-0.5*cos(phase))

func cue(kind: String, at: Vector2, impact: float = 0.0, tint: Color = Color("d5b9a0")) -> void:
	feedback.cue(kind,at,impact,tint)

func add_fx(kind: String, at: Vector2) -> void:
	if FX.has(kind) and fx_events.size() < 40:
		fx_events.append({"kind":kind,"p":at,"age":0.0})

func has_air(p: Vector2) -> bool:
	if in_bonus:
		for r in bonus_air:
			if r.has_point(p):
				return true
		return false
	for a in data.get("air_pockets",[]):
		if area(a).has_point(p):
			return true
	return false

func pulse_phase(index: int) -> float:
	if machines.pulse_disabled(index):
		return -1.0
	var a: Array = data["pulse"][index]
	return fposmod(clock+float(a[5]),float(a[4]))/float(a[4])

func nearby_pulse_hint() -> String:
	if in_bonus or not is_instance_valid(hero):
		return ""
	var nearest: float = 85.0
	var message: String = ""
	for i in range(data.get("pulse",[]).size()):
		var a: Array = data["pulse"][i]
		var phase: float = pulse_phase(i)
		if phase<0.0:
			continue
		var r: Rect2 = area(a)
		if not r.grow(56.0).has_point(hero.position):
			continue
		var d: float = hero.position.distance_to(r.get_center())
		if d<nearest:
			nearest = d
			message = HazardSignals.pulse_hint(phase,float(a[4]))
	return message

func is_water(p: Vector2) -> bool:
	for r in water_rects:
		if r.has_point(p):
			return true
	return false

func surface_y(p: Vector2) -> float:
	for r in water_rects:
		if r.has_point(p):
			return r.position.y
	return -1000.0

func is_sand(p: Vector2) -> bool:
	for r in sand_rects:
		if r.has_point(p):
			return true
	return false

func water_current_at(p: Vector2) -> Vector2:
	return water_currents.flow_at(p)

func wind_at(p: Vector2) -> float:
	var wind: float = 0.0
	for a in data.get("wind",[]):
		if area(a).has_point(p):
			wind += float(a[4]) * (0.45 + 0.95 * sin(clock * 1.5 + float(a[0])*0.1))
	return wind

func add_score(amount: int) -> void:
	coins += amount

func announce(message: String) -> void:
	status = message
	status_time = 2.6

func burst(at: Vector2, tint: Color) -> void:
	for i in range(9):
		var angle: float = i * TAU / 9.0
		particles.append({"p":at,"v":Vector2(cos(angle),sin(angle))*45.0,"t":0.42,"c":tint})

func update_gate() -> void:
	if gate_open or not data.has("gate"):
		return
	var should_open: bool = puzzles.all_solved() and machines.all_done() and waterworks.all_done() and breaches.all_open()
	if data.has("key"):
		should_open = should_open and has_key
	if data.has("boss"):
		should_open = should_open and boss_beaten
	if data.has("switches"):
		should_open = should_open and not switch_states.has(false)
	if bool(data.get("clear_enemies",false)):
		should_open = should_open and defeated.size() == data.get("enemies",[]).size()
	if should_open:
		gate_open = true
		if is_instance_valid(gate_body):
			gate_body.queue_free()
		announce("Passagem aberta!")
		cue("confirm",area(data["gate"]).get_center())

func respawn() -> void:
	if won or respawning:
		return
	respawning = true
	deaths += 1
	attempts -= 1
	hero.frozen = true
	reset_controls.emit()
	feedback.reset()
	if attempts <= 0:
		call_deferred("emit_signal", "failed")
		return
	restore_checkpoint.call_deferred()

func restore_checkpoint() -> void:
	reset_controls.emit()
	coins = int(snapshot["coins"])
	gems = int(snapshot["gems"])
	has_key = bool(snapshot["key"])
	boss_beaten = bool(snapshot["boss"])
	switch_states.assign(snapshot["switches"])
	defeated = snapshot["defeated"].duplicate()
	bonus_unlocked = bool(snapshot.get("bonus_unlocked",false))
	treasure_claimed = bool(snapshot.get("treasure_claimed",false))
	in_bonus = false
	for i in range(pickups.size()):
		pickups[i]["taken"] = snapshot["taken"][i]
	for i in range(crates.size()):
		crates[i]["broken"] = snapshot["broken"][i]
	for enemy in enemy_nodes:
		if is_instance_valid(enemy):
			remove_child(enemy)
			enemy.queue_free()
	enemy_nodes.clear()
	if is_instance_valid(boss_node):
		remove_child(boss_node)
		boss_node.queue_free()
	boss_node = null
	spawn_enemies()
	shots.clear()
	stage_events.reset()
	puzzles.restore(snapshot.get("puzzles",[]))
	particles.clear()
	fx_events.clear()
	for platform in platforms:
		if is_instance_valid(platform):
			platform.reset_platform()
	collapse_chain.reset()
	machines.restore(snapshot.get("machines",{}))
	tree_bridges.restore(snapshot.get("trees",[]))
	vine_lifts.restore(snapshot.get("vine_lifts",[]))
	sandstone_steps.restore(snapshot.get("sandstone_steps",[]))
	frozen_springs.restore(snapshot.get("frozen_springs",[]))
	waterworks.restore(snapshot.get("waterworks",[]))
	water_currents.restore(snapshot.get("water_currents",[]))
	mine_carts.restore(snapshot.get("mine_carts",[]))
	steam_vents.restore(snapshot.get("steam_vents",[]))
	suspension.restore(snapshot.get("suspension",[]))
	breaches.restore(snapshot.get("breaches",[]))
	secrets.restore(snapshot.get("secrets",{}))
	potions.restore(snapshot.get("potions",[]))
	if data.has("gate"):
		if is_instance_valid(gate_body) and not gate_body.is_queued_for_deletion():
			remove_child(gate_body)
			gate_body.queue_free()
		gate_body = body_for(area(data["gate"]))
		gate_open = false
		update_gate()
	feedback.reset()
	hero.reset_at(checkpoint)
	set_camera_bounds()
	time_left = float(data.get("time_limit",-1.0))
	spring_cooldown = 0.0
	hero.frozen = false
	respawning = false
	announce("Checkpoint: %d tentativas restantes" % attempts)
	queue_redraw()

func try_spring_at(pad: Vector2, feet: Vector2, grounded: bool, tint: Color = Color("ffe184")) -> bool:
	if spring_cooldown>0.0 or not grounded or absf(feet.x-pad.x)>=9.0 or absf(feet.y-pad.y)>=3.0:
		return false
	hero.launch()
	spring_cooldown = 0.35
	burst(pad-Vector2(0,4),tint)
	cue("mechanism",pad,0.5,tint)
	return true

func _physics_process(delta: float) -> void:
	if won or not is_instance_valid(hero) or hero.frozen:
		return
	feedback.step(delta)
	elapsed += delta
	clock += delta
	status_time = maxf(0.0,status_time-delta)
	if hero.dying:
		return
	potions.tick(delta)
	update_bonus()
	puzzles.step(delta)
	machines.step(delta)
	tree_bridges.step(delta)
	vine_lifts.step(delta)
	sandstone_steps.step(delta)
	frozen_springs.step()
	waterworks.step(delta)
	water_currents.step()
	mine_carts.step(delta)
	steam_vents.step(delta)
	suspension.step(delta)
	collapse_chain.step(delta)
	secrets.step()
	var p: Vector2 = hero.position
	if stage_events.update(delta):
		return
	if data.has("time_limit"):
		time_left = maxf(0.0,time_left-delta)
		if time_left <= 0.0:
			respawn()
			return
	spring_cooldown = maxf(0.0,spring_cooldown-delta)
	for a in data.get("springs",[]):
		if try_spring_at(point(a),p,hero.is_on_floor()):
			break
	if spring_cooldown<=0.0:
		frozen_springs.launch_near(p,hero.is_on_floor())
	if spring_cooldown<=0.0:
		steam_vents.launch_near(p,hero.is_on_floor())
	for i in range(data.get("pulse",[]).size()):
		var a: Array = data["pulse"][i]
		if HazardSignals.pulse_dangerous(pulse_phase(i)) and area(a).grow(-2.0).has_point(p-Vector2(0,5)):
			hero.hurt(-signf(hero.velocity.x)*120.0)
			break
	update_shots(delta)
	for a in data.get("saws",[]):
		var center: Vector2 = saw_at(a)
		# A solid wall must protect the player, even at the edge of the rail.
		if (p-Vector2(0,12)).distance_to(center) < 20.0 and grapple_clear(center,p-Vector2(0,12)):
			hero.hurt((1.0 if p.x >= center.x else -1.0)*155.0)
			break
	if p.y > float(data["height"])*T + 30.0:
		respawn()
		return
	for r in lava_rects:
		if r.has_point(p - Vector2(0,2)):
			respawn()
			return
	for r in danger_rects:
		if r.grow(-2.0).has_point(p-Vector2(0,5)):
			hero.hurt(-signf(hero.velocity.x)*110.0)
			break
	var pickup_center: Vector2 = p-Vector2(0,8)
	for index in pickup_grid.query(pickup_center,Vector2(15,15)):
		var item: Dictionary = pickups[index]
		if not item["taken"] and pickup_center.distance_squared_to(item["p"]) < 225.0:
			item["taken"] = true
			match item["kind"]:
				"coin": coins += 1
				"gem":
					gems += 1
					announce("Cristal %d/3" % gems)
				"key":
					has_key = true
					update_gate()
			add_fx("coin" if item["kind"] == "coin" else "spark",item["p"])
			cue("pickup" if item["kind"]=="coin" else "confirm",item["p"])
			if item["kind"] != "coin":
				burst(item["p"],Color("81f0b7"))
	potions.collect_nearby()
	var checks: Array = data.get("checkpoints",[])
	for i in range(checks.size()):
		var c: Vector2 = point(checks[i])
		if i > active_checkpoint and p.distance_to(c) < 21.0:
			checkpoint = c
			active_checkpoint = i
			hero.hp = mini(3,hero.hp+1)
			hero.air = 12.0
			capture_checkpoint()
			announce("Ponto de controle!")
			cue("confirm",c)
	var nearby_crates: Array[int] = []
	if hero.active_swing():
		nearby_crates = crate_grid.query(hero.position,Vector2(hero.ATTACK_RANGE,22.0))
	for index in nearby_crates:
		var crate: Dictionary = crates[index]
		if not crate["broken"] and hero.can_hit(crate["p"]):
			crate["broken"] = true
			burst(crate["p"] - Vector2(0,10),Color("d8a66b"))
			cue("impact",crate["p"]-Vector2(0,10),0.7,Color("d8a66b"))
			if crate["reward"] == "repair" and hero.hp < 3:
				hero.hp += 1
				announce("Reparo +1")
			else:
				coins += 3
				announce("Caixa: +3 moedas")
	var switches: Array = data.get("switches",[])
	for i in range(switches.size()):
		var s: Vector2 = point(switches[i])
		if not switch_states[i] and hero.active_swing() and hero.can_hit(s):
			switch_states[i] = true
			burst(s-Vector2(0,12),Color("81f0b7"))
			announce("Interruptor %d/%d" % [switch_states.count(true),switch_states.size()])
			cue("mechanism",s)
			update_gate()
	var goal: Vector2 = point(data["goal"])
	if not in_bonus and p.distance_to(goal) < 20.0 and (not data.has("gate") or gate_open) and puzzles.all_solved() and machines.all_done() and waterworks.all_done() and breaches.all_open():
		won = true
		hero.frozen = true
		feedback.reset()
		cue("confirm",goal)
		finished.emit()
	for i in range(particles.size()-1,-1,-1):
		var particle: Dictionary = particles[i]
		particle["t"] -= delta
		particle["p"] += particle["v"] * delta
		particle["v"] += Vector2(0,85)*delta
		if particle["t"] <= 0.0:
			particles.remove_at(i)
	for i in range(fx_events.size()-1,-1,-1):
		var effect: Dictionary = fx_events[i]
		effect["age"] += delta
		var cfg: Array = FX[effect["kind"]]
		if effect["age"]*float(cfg[4]) >= int(cfg[3]):
			fx_events.remove_at(i)
	queue_redraw()

func draw_frame(path: String, pos: Vector2, cell: Vector2, index: int = 0, tint: Color = Color.WHITE) -> void:
	var texture: Texture2D = Art.tex(path)
	var src := Rect2(Vector2(index*cell.x,0),cell)
	draw_texture_rect_region(texture,Rect2(pos,cell),src,tint)

func draw_anchor(index: int) -> void:
	var at: Vector2 = anchors[index]
	var selected: bool = is_instance_valid(hero) and hero.hook_candidate == index
	var attached: bool = is_instance_valid(hero) and hero.hook_index == index
	var gold: Color = Color("ffdf8d") if selected or attached else Color("a4aeb5")
	# The hook socket has a fixed silhouette; the glowing ring indicates range and visibility.
	draw_circle(at,9.0,Color(0.09,0.16,0.20,0.85))
	draw_rect(Rect2(at-Vector2(7,4),Vector2(14,8)),Color("414955"))
	draw_circle(at,6.0,gold,false,2.0)
	draw_circle(at,2.0,Color("e4eee4"))
	if selected:
		draw_circle(at,10.0+sin(clock*7.0),Color(1.0,0.87,0.48,0.65),false,1.0)
	if attached:
		var from: Vector2 = hero.position-Vector2(0,12)
		draw_line(from,at,Color("253747"),3.0)
		draw_dashed_line(from,at,Color("e0c68b"),1.0,4.0)

func draw_saw(a: Array) -> void:
	var start: Vector2 = point(a)
	var end: Vector2 = start+Vector2(float(a[2]),float(a[3]))*T
	draw_line(start,end,Color("293440"),5.0)
	draw_line(start,end,Color("b09573"),1.0)
	for terminal in [start,end]:
		draw_rect(Rect2(terminal-Vector2(3,3),Vector2(6,6)),Color("777e89"))
	var at: Vector2 = saw_at(a)
	var frame: int = int(clock*18.0)%3
	var source: Vector2 = [Vector2(0,0),Vector2(0,34),Vector2(34,34)][frame]
	draw_texture_rect_region(Art.tex("rocky/Enemies/saw.png"),Rect2(at-Vector2(13,13),Vector2(26,26)),Rect2(source,Vector2(34,34)))

func draw_atmosphere(theme: String, center: Vector2) -> void:
	# Deterministic screen-space drift. No random allocation each physics tick.
	if theme not in ["snow","desert","dirt","lava"]:
		return
	var drift: float = 25.0 if theme == "desert" else 7.0
	var fall: float = -18.0 if theme == "lava" else (17.0 if theme == "snow" else 4.0)
	var tint: Color = Color(1.0,0.89,0.64,0.35)
	if theme == "snow":
		tint = Color(0.93,0.98,1.0,0.72)
	elif theme == "lava":
		tint = Color(1.0,0.51,0.23,0.65)
	elif theme == "dirt":
		tint = Color(0.85,0.79,0.70,0.22)
	for i in range(22):
		var at: Vector2 = center-Vector2(240,135)+Vector2(fposmod(i*71.0+clock*drift-center.x*0.25,480.0),fposmod(i*43.0+clock*fall-center.y*0.18,270.0))
		draw_rect(Rect2(at,Vector2(1+(i%2),1+(i%2))),tint)

func draw_bonus_door(at: Vector2, opened: bool) -> void:
	if medieval_props:
		Medieval.prop(self,"door",at,2 if opened else 0)
		return
	if opened:
		draw_rect(Rect2(at-Vector2(12,30),Vector2(24,30)),Color("203039"))
		draw_rect(Rect2(at-Vector2(12,30),Vector2(24,30)),Color("d0b37f"),false,2.0)
		draw_rect(Rect2(at-Vector2(7,24),Vector2(14,24)),Color("304e51"))
		draw_circle(at-Vector2(0,15),3.0,Color("a4e3d3"))
	else:
		# A suspicious masonry panel, not an invisible required route.
		draw_frame("rocky/Objects/brick_box.png",at-Vector2(16,32),Vector2(32,32),5)
		draw_line(at+Vector2(-4,-19),at+Vector2(2,-12),Color("4d343f"),1.0)
		draw_line(at+Vector2(2,-12),at+Vector2(-1,-7),Color("4d343f"),1.0)

func draw_air_pocket(r: Rect2, count: int) -> void:
	if not r.has_area():
		return
	var center: Vector2 = r.get_center()
	draw_rect(r,Color(0.30,0.95,0.77,0.13))
	draw_rect(r.grow(-1.0),Color(0.62,1.0,0.87,0.35),false,1.0)
	for j in range(count):
		var at: Vector2 = r.position+Vector2(fposmod(j*13.0+clock*4.0,r.size.x),fposmod(j*17.0-clock*18.0,r.size.y))
		draw_circle(at,3.0,Color(0.62,1.0,0.87,0.85),false,1.0)
	draw_rect(Rect2(center-Vector2(10,7),Vector2(20,13)),Color(0.10,0.23,0.25,0.90))
	draw_string(ThemeDB.fallback_font,center-Vector2(6,-3),"AR",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("aff1de"))

func draw_bonus() -> void:
	if in_bonus:
		for r in bonus_air:
			draw_air_pocket(r,6)
		draw_bonus_door(bonus_point(bonus["spawn"]),true)
		var chest: Vector2 = bonus_point(bonus["chest"])
		if not treasure_claimed:
			draw_circle(chest-Vector2(0,12),16.0+sin(clock*4.0)*2.0,Color(1.0,0.8,0.35,0.20))
		if medieval_props:
			Medieval.prop(self,"chest",chest,1 if treasure_claimed else 0)
		else:
			draw_frame("rocky/Objects/treasure_chest.png",chest-Vector2(16,32),Vector2(32,32),3 if treasure_claimed else 0)
	else:
		draw_bonus_door(point(bonus["entry"]),bonus_unlocked)
		secrets.draw()

func render_profile(camera: Vector2) -> Dictionary:
	return RenderWindow.profile(self,camera)

func _draw() -> void:
	if data.is_empty():
		return
	var theme: String = str(data["theme"])
	var width: float = bonus_origin.x+BONUS_WIDTH if in_bonus else float(data["width"])*T
	var height: float = float(data["height"])*T
	var camera_pos: Vector2 = hero.camera.get_screen_center_position() if is_instance_valid(hero) else Vector2(240,135)
	var view: Rect2 = RenderWindow.view(camera_pos)
	var sky: Color = Color("93cbd0")
	match theme:
		"desert": sky = Color("f4c88f")
		"snow": sky = Color("b8d2e8")
		"water": sky = Color("78c4d3")
		"dirt": sky = Color("3b3a4d")
		"lava": sky = Color("44283e")
	draw_rect(Rect2(-64,-64,width+128,height+128),sky)
	if not in_bonus:
		if fantasy_forest:
			Fantasy.background(self,camera_pos)
		elif desert_art:
			Desert.background(self,camera_pos,desert_masonry)
		elif ice_art:
			Ice.background(self,camera_pos,Ice.masonry(data),int(data.get("stage",1)))
		elif reef_art:
			Reef.background(self,camera_pos,Reef.masonry(data),int(data.get("stage",1)))
		elif mine_art:
			Mine.background(self,camera_pos,Mine.masonry(data),int(data.get("stage",1)))
		elif volcano_art:
			Volcano.background(self,camera_pos,Volcano.masonry(data),int(data.get("stage",1)))
		else:
			scenery.draw_background(self,camera_pos)
	if not bonus.is_empty() and in_bonus:
		var backdrop := Rect2(bonus_origin,Vector2(BONUS_WIDTH,height))
		draw_rect(backdrop,Art.ground_color(theme).darkened(0.64))
		for row in range(int(height/32.0)+1):
			for col in range(16):
				var brick: Vector2 = bonus_origin+Vector2(col*32+(row%2)*16,row*32)
				draw_rect(Rect2(brick,Vector2(30,30)),Color(0.04,0.08,0.12,0.13),false,1.0)
	for r in water_rects:
		if not r.has_area() or not r.intersects(view):
			continue
		if in_bonus:
			draw_rect(r,Color("247eaf"))
			if r.size.y>9.0:
				draw_rect(Rect2(r.position+Vector2(0,9),r.size-Vector2(0,9)),Color("246797"))
		else:
			scenery.draw_water(self,r,camera_pos,clock)
			if reef_art:
				Reef.underwater(self,r,camera_pos)
		if r.size.y>=32.0:
			var surface_span: Vector2i = RenderWindow.water_surface(r,view)
			for i in range(surface_span.x,surface_span.y):
				draw_frame("rocky/Deco/water_a_8frames.png",r.position+Vector2(i*32,0),Vector2(32,32),int(clock*6.0)%8)
		else:
			var line: Rect2 = Rect2(r.position,Vector2(r.size.x,minf(r.size.y,2.0))).intersection(view)
			if line.has_area():
				draw_rect(line,Color("8cdeee"))
		var bubble_span: Vector2i = RenderWindow.water_bubbles(r,view)
		for i in range(bubble_span.x,bubble_span.y):
			var bx: float = r.position.x+i*24+10
			var by: float = r.position.y+fposmod(i*37.0-clock*12.0,r.size.y)
			if view.grow(2.0).has_point(Vector2(bx,by)):
				draw_circle(Vector2(bx,by),2,Color(0.8,0.95,1,0.45),false,1.0)
	for r in sand_rects:
		if not r.grow(32.0).intersects(view):
			continue
		if desert_art:
			Desert.sand(self,r,clock,camera_pos)
			continue
		draw_rect(r,Color("ca864d"))
		for i in range(int(r.size.x/32.0)):
			draw_frame("rocky/Enemies/quicksand_8frames.png",r.position+Vector2(i*32,0),Vector2(32,32),int(clock*7)%8)
	for r in lava_rects:
		if not r.grow(48.0).intersects(view):
			continue
		if volcano_art:
			Volcano.magma(self,r,clock,camera_pos)
			continue
		draw_rect(r,Color("e56a44"))
		for i in range(int(r.size.x/48.0)+1):
			draw_frame("rocky/Deco/lava.png",r.position+Vector2(i*48,-8),Vector2(48,48),int(clock*7)%8)
	if not in_bonus:
		if fantasy_forest:
			for a in scenery.placements:
				Fantasy.prop(self,point(a),5,112.0,Color(0.85,0.88,0.79,0.85))
		elif desert_art:
			for a in scenery.placements:
				Desert.landmark(self,point(a),int(a[2]),camera_pos)
		elif ice_art:
			for a in scenery.placements:
				Ice.landmark(self,point(a),int(a[2]),camera_pos)
		elif reef_art:
			for a in scenery.placements:
				Reef.landmark(self,point(a),int(a[2]),camera_pos,water_rects)
		elif mine_art:
			for a in scenery.placements:
				Mine.landmark(self,point(a),int(a[2]),camera_pos)
		elif volcano_art:
			for a in scenery.placements:
				Volcano.landmark(self,point(a),int(a[2]),camera_pos)
		else:
			scenery.draw_landmarks(self,camera_pos,water_rects)
	for a in data.get("decor",[]):
		var decor_at: Vector2 = point(a)
		if absf(decor_at.x-camera_pos.x)>340.0 or absf(decor_at.y-camera_pos.y)>270.0:
			continue
		if fantasy_forest:
			var kind: String = str(a[2])
			var index: int = {"tree":0,"tree_b":1,"tree_c":2,"bush":3,"rock":4}.get(kind,4)
			Fantasy.prop(self,point(a),index,128.0)
		elif desert_art:
			Desert.prop(self,point(a),str(a[2]),camera_pos)
		elif ice_art:
			Ice.prop(self,point(a),str(a[2]),camera_pos)
		elif reef_art:
			Reef.prop(self,point(a),str(a[2]),camera_pos)
		elif mine_art:
			Mine.prop(self,point(a),str(a[2]),camera_pos)
		elif volcano_art:
			Volcano.prop(self,point(a),str(a[2]),camera_pos)
		else:
			var tex: Texture2D = Art.tex("rocky/Deco/"+str(a[2])+".png")
			var s: Vector2 = tex.get_size()
			draw_texture(tex,point(a)-Vector2(s.x/2.0,s.y))
	var tiles: Texture2D = Fantasy.texture("forest_tiles") if fantasy_forest else (Art.tex(Desert.TILES) if desert_art else (Art.tex(Ice.TILES) if ice_art else (Art.tex(Reef.TILES) if reef_art else (Art.tex(Mine.TILES) if mine_art else (Art.tex(Volcano.TILES) if volcano_art else Art.tex("rocky/Tilesets/tileset_"+theme+".png"))))))
	var masonry: bool = desert_masonry or (ice_art and Ice.masonry(data)) or (reef_art and Reef.masonry(data)) or (mine_art and Mine.masonry(data)) or (volcano_art and Volcano.masonry(data))
	var ground_tint: Color = Art.ground_color(theme)
	if fantasy_forest:
		ground_tint = Color("302e24")
	elif desert_art:
		ground_tint = Desert.ground_color(masonry)
	elif ice_art:
		ground_tint = Ice.ground_color(masonry)
	elif reef_art:
		ground_tint = Reef.ground_color(masonry)
	elif mine_art:
		ground_tint = Mine.ground_color(masonry)
	elif volcano_art:
		ground_tint = Volcano.ground_color(masonry)
	for r in ground_rects:
		if not r.intersects(view):
			continue
		var cols: int = int(r.size.x/T)
		var rows: int = int(r.size.y/T)
		if rows > 1:
			var fill: Rect2 = Rect2(r.position+Vector2(0,7),r.size-Vector2(0,7)).intersection(view)
			if fill.has_area():
				draw_rect(fill,ground_tint)
		# Preserve the user-supplied forest pack intact when it is installed.
		var layered: bool = rows>1 and not fantasy_forest
		if layered:
			Ground.draw_body(self,r,camera_pos,theme,masonry)
		var xs: Vector2i = RenderWindow.columns(r,view)
		var ys: Vector2i = RenderWindow.rows(r,view,1 if layered else rows)
		for x in range(xs.x,xs.y):
			var xx: float = r.position.x+x*T
			for y in range(ys.x,ys.y):
				var region: Rect2
				if fantasy_forest:
					region = Fantasy.tile(x,y,cols,rows)
				elif desert_art:
					region = Desert.terrain(x,y,cols,rows,masonry)
				elif ice_art:
					region = Ice.terrain(x,y,cols,rows,masonry)
				elif reef_art:
					region = Reef.terrain(x,y,cols,rows,masonry)
				elif mine_art:
					region = Mine.terrain(x,y,cols,rows,masonry)
				elif volcano_art:
					region = Volcano.terrain(x,y,cols,rows,masonry)
				else:
					region = Art.terrain_region(theme,x,y,cols,rows)
				draw_texture_rect_region(tiles,Rect2(xx,r.position.y+y*T,T,T),region)
	for r in danger_rects:
		if not r.intersects(view):
			continue
		var xs: Vector2i = RenderWindow.columns(r,view)
		for i in range(xs.x,xs.y):
			if medieval_props:
				Medieval.icon(self,"spike",r.position+Vector2(i*16,0))
			else:
				draw_frame("rocky/Enemies/spikes.png",r.position+Vector2(i*16,0),Vector2(16,16))
	for a in data.get("springs",[]):
		var pad: Vector2 = point(a)
		if not view.grow(16.0).has_point(pad):
			continue
		if medieval_props:
			Medieval.icon(self,"spring",pad-Vector2(8,16))
		else:
			draw_texture_rect_region(Art.tex("rocky/Objects/bounce pad.png"),Rect2(pad-Vector2(8,16),Vector2(16,16)),Rect2(0,16,16,16))
	for i in range(data.get("pulse",[]).size()):
		var r: Rect2 = area(data["pulse"][i])
		if not r.grow(16.0).intersects(Rect2(camera_pos-Vector2(260,155),Vector2(520,310))):
			continue
		HazardSignals.draw_pulse(self,r,pulse_phase(i))
	if not in_bonus:
		for a in data.get("air_pockets",[]):
			var r: Rect2 = area(a)
			if r.intersects(Rect2(camera_pos-Vector2(260,155),Vector2(520,310))):
				draw_air_pocket(r,7)
	for a in data.get("wind",[]):
		var r: Rect2 = area(a)
		if not r.grow(12.0).intersects(view):
			continue
		var direction: float = signf(wind_at(r.get_center()))
		for i in range(12):
			var p := r.position + Vector2(fposmod(i*47.0+clock*direction*42.0,r.size.x),fposmod(i*23.0,r.size.y))
			draw_line(p,p+Vector2(10*direction,0),Color(1,0.98,0.8,0.55),1.0)
	for i in range(anchors.size()):
		# Never hide an attached rope, even when its socket is outside the view.
		if view.grow(14.0).has_point(anchors[i]) or (is_instance_valid(hero) and hero.hook_index==i):
			draw_anchor(i)
	for a in data.get("saws",[]):
		var start: Vector2 = point(a)
		var rail := Rect2(start,Vector2(float(a[2]),float(a[3]))*T).abs().grow(16.0)
		if rail.intersects(view):
			draw_saw(a)
	for item in pickups:
		if item["taken"]:
			continue
		var item_at: Vector2 = item["p"]
		if absf(item_at.x-camera_pos.x)>264.0 or absf(item_at.y-camera_pos.y)>159.0:
			continue
		var kind: String = str(item["kind"])
		var p: Vector2 = item["p"] + Vector2(-8,-8+sin(clock*4.0+float(item["p"].x)*0.03)*2.0)
		if medieval_props:
			Medieval.icon(self,kind,p,int(clock*8.0)%4)
			continue
		var path: String = "rocky/Objects/coin_gold.png"
		var count: int = 8
		if kind != "coin":
			path = "rocky/Objects/"+kind+".png"
			count = 5
		draw_frame(path,p,Vector2(16,16),int(clock*8.0)%count)
	potions.draw_items(camera_pos)
	for crate in crates:
		if not crate["broken"]:
			var at: Vector2 = crate["p"]
			if not view.grow(32.0).has_point(at):
				continue
			if medieval_props:
				Medieval.prop(self,"crate",at)
			else:
				draw_frame("rocky/Objects/crate.png",at-Vector2(16,32),Vector2(32,32))
			if crate["reward"] == "repair":
				draw_rect(Rect2(at-Vector2(3,24),Vector2(6,2)),Color("81f0b7"))
	puzzles.draw()
	machines.draw()
	tree_bridges.draw()
	vine_lifts.draw(camera_pos)
	sandstone_steps.draw(camera_pos)
	frozen_springs.draw(camera_pos)
	waterworks.draw()
	water_currents.draw(camera_pos)
	mine_carts.draw(camera_pos)
	steam_vents.draw(camera_pos)
	suspension.draw()
	breaches.draw()
	collapse_chain.draw()
	var checks: Array = data.get("checkpoints",[])
	for i in range(checks.size()):
		if not view.grow(32.0).has_point(point(checks[i])):
			continue
		var tint: Color = Color("81f0b7") if i == active_checkpoint else Color(0.8,0.8,1.0,0.78)
		if medieval_props:
			Medieval.prop(self,"banner",point(checks[i]),int(clock*5)%2+(2 if i==active_checkpoint else 0))
		else:
			draw_frame("rocky/Objects/flag.png",point(checks[i])-Vector2(8,32),Vector2(32,32),int(clock*7)%9,tint)
	var switches: Array = data.get("switches",[])
	for i in range(switches.size()):
		if not view.grow(20.0).has_point(point(switches[i])):
			continue
		if medieval_props:
			Medieval.icon(self,"switch",point(switches[i])-Vector2(8,16),1 if switch_states[i] else 0)
		else:
			draw_frame("rocky/Objects/button.png",point(switches[i])-Vector2(8,16),Vector2(16,16),3 if switch_states[i] else 0)
		if switch_states[i]:
			draw_circle(point(switches[i])-Vector2(0,18),3,Color("81f0b7"))
	if data.has("gate") and not gate_open and area(data["gate"]).grow(16.0).intersects(view):
		var gate: Rect2 = area(data["gate"])
		if medieval_props:
			Medieval.gate(self,gate)
		else:
			draw_rect(gate,Color("47394d"))
			for y in range(int(gate.size.y/16.0)):
				draw_rect(Rect2(gate.position+Vector2(2,y*16),Vector2(12,14)),Color("78788d"))
			draw_frame("rocky/Objects/lock.png",gate.get_center()-Vector2(8,8),Vector2(16,16))
	if not bonus.is_empty():
		draw_bonus()
	var flag: Vector2 = point(data["goal"])
	if bool(data.get("final_core",false)):
		draw_rect(Rect2(flag-Vector2(15,5),Vector2(30,5)),Color("b7a078"))
		draw_circle(flag-Vector2(0,26),15+sin(clock*4.0)*2.0,Color(0.32,0.9,0.75,0.18))
		draw_texture_rect_region(Art.tex("rocky/Objects/gem.png"),Rect2(flag-Vector2(12,38),Vector2(24,24)),Rect2((int(clock*8)%5)*16,0,16,16))
	elif medieval_props:
		Medieval.prop(self,"banner",flag,2+int(clock*5)%2)
	else:
		draw_frame("rocky/Objects/flag.png",flag-Vector2(8,32),Vector2(32,32),int(clock*8)%9,Color("fff3c2"))
	for shot in shots:
		if not view.grow(16.0).has_point(shot["p"]):
			continue
		if medieval_props and theme in ["forest","desert"] and str(shot["kind"]) in ["cannon","cactus"]:
			var motion: Vector2 = shot["v"]
			draw_set_transform(shot["p"],motion.angle(),Vector2.ONE)
			Medieval.icon(self,"bolt",Vector2(-8,-8))
			draw_set_transform(Vector2.ZERO)
			continue
		var path: String = "rocky/Enemies/bullet.png"
		var frame: int = 0
		var tint: Color = Color.WHITE
		var faces_right: bool = false
		match str(shot["kind"]):
			"cactus": path = "rocky/Enemies/cactus_spike.png"
			"fire":
				path = "rocky/Enemies/fireball.png"
				frame = int(clock*14.0)%4
				faces_right = true
			"ice": tint = Color("9de6ff")
		var movement: Vector2 = shot["v"]
		var flip: bool = (movement.x < 0.0) == faces_right
		# Draw around the projectile center so left/right shots face the travel direction.
		draw_set_transform(shot["p"],0.0,Vector2(-1.0 if flip else 1.0,1.0))
		draw_frame(path,Vector2(-8,-8),Vector2(16,16),frame,tint)
		draw_set_transform(Vector2.ZERO)
	for particle in particles:
		if view.grow(2.0).has_point(particle["p"]):
			draw_rect(Rect2(particle["p"],Vector2(2,2)),particle["c"])
	feedback.draw_effects()
	for effect in fx_events:
		var cfg: Array = FX[effect["kind"]]
		var cell := Vector2(float(cfg[1]),float(cfg[2]))
		var index: int = mini(int(float(effect["age"])*float(cfg[4])),int(cfg[3])-1)
		var at: Vector2 = effect["p"]-cell*0.5
		if not view.grow(cell.length()).has_point(effect["p"]):
			continue
		if effect["kind"] == "step" or effect["kind"] == "land":
			at.y -= cell.y*0.20
		draw_frame("rocky/FX/"+str(cfg[0])+".png",at,cell,index)
	if is_instance_valid(hero) and not hero.dying:
		var center: Vector2 = hero.position-Vector2(0,12)
		if hero.shield_time > 0.0:
			draw_circle(center,19.0,Color(0.30,0.85,1.0,0.15))
			draw_arc(center,19.0,0.0,TAU,24,Color("83e6ff"),2.0)
		elif hero.overclock_time > 0.0:
			var angle: float = clock*6.0
			for j in range(3):
				var orbit: float = angle+j*TAU/3.0
				draw_circle(center+Vector2(cos(orbit),sin(orbit))*16.0,2.0,Color("ffe184"))
	stage_events.draw(camera_pos)
	draw_atmosphere(theme,camera_pos)
