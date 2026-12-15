extends Node2D

const Art = preload("res://scripts/art.gd")
const Volcano = preload("res://scripts/volcano_art.gd")
const Mine = preload("res://scripts/mine_art.gd")
const Reef = preload("res://scripts/reef_art.gd")
const Ice = preload("res://scripts/ice_art.gd")
const Desert = preload("res://scripts/desert_art.gd")
const Medieval = preload("res://scripts/medieval_art.gd")
# Sprite profiles use only occupied cells from the supplied atlases.
# sheet, cell width, cell height, scale, faces right, HP, body radius, body height
const PROFILES: Dictionary = {
	"forest_bear": ["bear_brown",32,32,1.65,true,4,20.0,27.0],
	"desert_cactus": ["cactus",32,32,1.65,true,4,13.0,35.0],
	"ice_bear": ["bear_polar",32,32,1.75,true,5,21.0,29.0],
	"reef_shark": ["shark",64,32,1.15,false,5,24.0,30.0],
	"mine_cannon": ["cannon",32,32,1.9,false,5,15.0,29.0],
	"flame": ["fire_big",32,32,1.75,true,6,18.0,33.0]
}
var world
var sprite: AnimatedSprite2D
var kind: String
var display_name: String
var max_hp: int
var hp: int
var phase: String = "idle"
var timer: float = 0.0
var duration: float = 0.0
var direction: float = 1.0
var left: float
var right: float
var arena_left: float
var arena_right: float
var origin: Vector2
var attack_origin: Vector2
var aim_x: float
var active: bool = false
var hit_flash: float = 0.0
var death_timer: float = 0.0
var last_swing: int = -1
var last_block_visual: int = -1
var round_index: int = 0
var shots_fired: int = 0
var attack_style: String = ""
var body_radius: float
var body_height: float
var faces_right: bool
var phase_color: Color = Color.WHITE

# Normal warning, enraged warning, vulnerable recovery. The underwater fight
# has a longer window to compensate for swimming and oxygen management.
const TIMINGS: Dictionary = {
	"forest_bear": [1.10,0.90,2.80],
	"desert_cactus": [1.05,0.85,2.60],
	"ice_bear": [1.00,0.80,2.45],
	"reef_shark": [1.10,0.90,2.55],
	"mine_cannon": [0.95,0.76,2.35],
	"flame": [0.88,0.70,2.10]
}

func enraged() -> bool:
	return hp*2<=max_hp

func warning_time() -> float:
	return float(TIMINGS[kind][1 if enraged() else 0])

func recovery_time() -> float:
	return float(TIMINGS[kind][2])

func phase_fraction() -> float:
	if duration<=0.0:
		return 0.0
	return clampf(timer/duration,0.0,1.0)

func vulnerable() -> bool:
	return phase=="recover" and hit_flash<=0.0

func body_dangerous() -> bool:
	# A cooling guardian cannot punish the player for approaching its weak spot.
	# Already-fired projectiles are still handled by the world.
	return phase in ["approach","charge","attack"]

func setup(info: Array, owner_world) -> void:
	world = owner_world
	position = Vector2(float(info[0]),float(info[1]))*16.0
	origin = position
	left = float(info[2])*16.0
	right = float(info[3])*16.0
	kind = str(info[4])
	arena_left = float(info[5])*16.0
	arena_right = float(info[6])*16.0
	display_name = str(world.data.get("boss_name","Guardião"))

func add_anim(frames: SpriteFrames, name: String, path: String, cell: Vector2i, row: int, cols: Array, fps: float, loop: bool = true) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name,fps)
	frames.set_animation_loop(name,loop)
	for i in cols:
		frames.add_frame(name,Art.atlas(path,Rect2(Vector2(float(i*cell.x),float(row*cell.y)),Vector2(cell))))

func _ready() -> void:
	var cfg: Array = PROFILES[kind]
	var cell := Vector2i(cfg[1],cfg[2])
	var path: String = "rocky/Enemies/"+str(cfg[0])+".png"
	var scale_factor: float = float(cfg[3])
	faces_right = bool(cfg[4])
	max_hp = int(cfg[5])
	hp = max_hp
	body_radius = float(cfg[6])
	body_height = float(cfg[7])
	var frames := SpriteFrames.new()
	match kind:
		"forest_bear", "ice_bear":
			add_anim(frames,"idle",path,cell,0,[0,1],5.0)
			add_anim(frames,"move",path,cell,1,[0,1,2,3],10.0)
			add_anim(frames,"charge",path,cell,0,[0,1],8.0)
			add_anim(frames,"attack",path,cell,1,[0,1,2,3],14.0)
		"desert_cactus":
			add_anim(frames,"idle",path,cell,0,[0,1],3.0)
			add_anim(frames,"move",path,cell,0,[0,1],3.0)
			add_anim(frames,"charge",path,cell,0,[1,2],4.0,false)
			add_anim(frames,"attack",path,cell,0,[3,4,5],8.0,false)
		"reef_shark":
			add_anim(frames,"idle",path,cell,0,[0,1,2,3],5.0)
			add_anim(frames,"move",path,cell,0,[0,1,2,3],8.0)
			add_anim(frames,"charge",path,cell,0,[0],1.0)
			add_anim(frames,"attack",path,cell,0,[0,1,2,3],14.0)
		"mine_cannon":
			add_anim(frames,"idle",path,cell,0,[0],1.0)
			add_anim(frames,"move",path,cell,0,[0],1.0)
			add_anim(frames,"charge",path,cell,0,[1],1.0)
			add_anim(frames,"attack",path,cell,0,[2,0],12.0)
		"flame":
			add_anim(frames,"idle",path,cell,0,[0,1,2,3,4,5],5.0)
			add_anim(frames,"move",path,cell,0,[0,1,2,3,4,5],9.0)
			add_anim(frames,"charge",path,cell,0,[1,3,4],9.0)
			add_anim(frames,"attack",path,cell,0,[0,1,2,3,4,5],14.0)
	if kind=="forest_bear":
		frames = Medieval.guardian_frames()
		cell = Vector2i(64,48)
		scale_factor = 1.0
		faces_right = true
	elif kind=="desert_cactus":
		frames = Desert.guardian_frames()
		cell = Vector2i(48,48)
		scale_factor = 1.0
		faces_right = true
	elif kind=="ice_bear":
		frames = Ice.guardian_frames()
		cell = Vector2i(48,48)
		scale_factor = 1.15
		faces_right = true
	elif kind=="reef_shark":
		frames = Reef.guardian_frames()
		cell = Vector2i(64,32)
		scale_factor = 1.15
		faces_right = true
	elif kind=="mine_cannon":
		frames = Mine.guardian_frames()
		cell = Vector2i(48,48)
		scale_factor = 1.25
		faces_right = true
	elif kind=="flame":
		frames = Volcano.guardian_frames()
		cell = Vector2i(48,48)
		scale_factor = 1.15
		faces_right = true
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE*scale_factor
	sprite.position.y = -float(cell.y)*scale_factor*0.5
	add_child(sprite)
	sprite.play("idle")

func contains_x(x: float) -> bool:
	return x >= arena_left and x <= arena_right

func set_phase(next: String, seconds: float, animation: String) -> void:
	phase = next
	timer = seconds
	duration = seconds
	sprite.play(animation)

func begin_charge(p) -> void:
	direction = 1.0 if p.position.x >= position.x else -1.0
	aim_x = clampf(p.position.x,left,right)
	attack_origin = position
	shots_fired = 0
	attack_style = kind
	if kind == "flame":
		attack_style = "fire_wave" if round_index%2 == 0 else "fire_volley"
	set_phase("charge",warning_time(),"charge")

func begin_attack() -> void:
	attack_origin = position
	var length: float = 0.85
	match attack_style:
		"desert_cactus": length = 0.66
		"ice_bear": length = 0.95
		"reef_shark": length = 0.95
		"mine_cannon": length = 1.18 if hp*2 > max_hp else 1.34
		"fire_wave": length = 0.82
		"fire_volley": length = 1.20
	set_phase("attack",length,"attack")

func fire(v: Vector2, style: String, offset: Vector2 = Vector2(0,-15)) -> void:
	world.fire_enemy_shot(position+offset,v,style,true)

func attack_step(delta: float) -> void:
	var progress: float = clampf(1.0-timer/duration,0.0,1.0)
	var enraged: bool = hp*2 <= max_hp
	match attack_style:
		"forest_bear", "reef_shark":
			var speed: float = 165.0 if kind == "forest_bear" else 188.0
			position.x = clampf(position.x+direction*speed*(1.20 if enraged else 1.0)*delta,left,right)
		"ice_bear":
			position.x = lerpf(attack_origin.x,aim_x,progress)
			position.y = origin.y-sin(progress*PI)*52.0
		"desert_cactus":
			if shots_fired == 0 and progress >= 0.20:
				shots_fired = 1
				for y_speed in [-58.0,0.0,58.0]:
					fire(Vector2(direction*145.0,float(y_speed)),"cactus")
		"mine_cannon":
			var count: int = 4 if enraged else 3
			if shots_fired < count and progress >= float(shots_fired+1)/float(count+1):
				var height: float = -9.0 if shots_fired%2 == 0 else -38.0
				fire(Vector2(direction*180.0,0),"cannon",Vector2(direction*14.0,height))
				shots_fired += 1
		"fire_wave":
			if shots_fired == 0 and progress >= 0.32:
				shots_fired = 1
				for side in [-1.0,1.0]:
					fire(Vector2(float(side)*165.0,0),"fire",Vector2(0,-8))
					if enraged:
						fire(Vector2(float(side)*125.0,-75.0),"fire")
		"fire_volley":
			var count: int = 4 if enraged else 3
			if shots_fired < count and progress >= float(shots_fired+1)/float(count+1):
				var height: float = -12.0 if shots_fired%2 == 0 else -44.0
				fire(Vector2(direction*155.0,0),"fire",Vector2(0,height))
				shots_fired += 1
	if timer <= 0.0:
		if attack_style == "ice_bear":
			position.y = origin.y
			for side in [-1.0,1.0]:
				fire(Vector2(float(side)*150.0,0),"ice",Vector2(0,-8))
			world.add_fx("land",position)
			world.burst(position-Vector2(0,6),Color("a7e4fc"))
		round_index += 1
		# Each region has a distinct window, still closed by a successful hit.
		set_phase("recover",recovery_time(),"idle")

func approach(p, delta: float) -> void:
	direction = 1.0 if p.position.x >= position.x else -1.0
	if kind in ["forest_bear","ice_bear","reef_shark","flame"]:
		var dx: float = p.position.x-position.x
		if absf(dx) > 54.0:
			position.x = clampf(position.x+direction*48.0*delta,left,right)
	if kind == "reef_shark":
		# The shark stays in the central depth band, with room to dodge above and below.
		position.y = move_toward(position.y,clampf(p.position.y,origin.y-32.0,origin.y+32.0),48.0*delta)
	if timer <= 0.0:
		begin_charge(p)

func finish_guardian() -> void:
	phase = "dead"
	death_timer = 0.0
	active = false
	sprite.play("idle")
	world.boss_beaten = true
	world.clear_guardian_shots()
	world.burst(position-Vector2(0,16),Color("ffe184"))
	world.announce("Guardião derrotado!")
	world.update_gate()

func receive_damage(p) -> void:
	var previous_hp: int = hp
	hp = maxi(0,hp-p.attack_damage())
	last_swing = p.swing_id
	p.invulnerable = maxf(p.invulnerable,0.55)
	hit_flash = 0.5
	world.burst(position-Vector2(0,18),Color("7de6bc"))
	world.feedback.combat("heavy",position-Vector2(0,18),p.facing,previous_hp-hp)
	if hp <= 0:
		finish_guardian()
	else:
		# A successful strike closes the opening; the next attack is always telegraphed.
		set_phase("approach",1.1,"move")

func _physics_process(delta: float) -> void:
	if phase == "dead":
		death_timer += delta
		sprite.modulate.a = maxf(0.0,1.0-death_timer/0.65)
		if death_timer > 0.65:
			queue_free()
		return
	if not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	var p = world.hero
	if not contains_x(p.position.x):
		if active:
			active = false
			position = origin
			set_phase("idle",0.0,"idle")
			sprite.modulate = Color.WHITE
			world.clear_guardian_shots()
			queue_redraw()
		return
	if not active:
		active = true
		set_phase("approach",1.0,"move")
		world.announce(display_name)
	timer -= delta
	hit_flash = maxf(0.0,hit_flash-delta)
	match phase:
		"approach": approach(p,delta)
		"charge":
			if timer <= 0.0:
				begin_attack()
		"attack": attack_step(delta)
		"recover":
			if timer <= 0.0:
				set_phase("approach",0.85,"move")
	sprite.flip_h = (direction < 0.0) == faces_right
	phase_color = Color("7de6bc") if phase == "recover" else (Color("ffd18c") if phase == "charge" else Color.WHITE)
	sprite.modulate = phase_color
	if hit_flash > 0.0:
		sprite.modulate.a = 0.55 if int(hit_flash*24.0)%2 == 0 else 1.0
	var dx: float = p.position.x-position.x
	var dy: float = p.position.y-position.y
	var contact: bool = absf(dx) < body_radius+6.0 and dy > -body_height-8.0 and dy < 9.0
	var chain: bool = p.swing_id != last_swing and p.can_hit(position)
	if vulnerable() and chain:
		receive_damage(p)
	else:
		if chain and p.swing_id!=last_block_visual:
			last_block_visual = p.swing_id
			world.feedback.combat("block",position-Vector2(0,body_height*0.5),p.facing)
		if contact and body_dangerous():
			p.hurt((1.0 if dx >= 0.0 else -1.0)*145.0,true)
	queue_redraw()

func cue() -> String:
	match phase:
		"charge":
			match attack_style:
				"forest_bear","reef_shark": return "INVESTIDA"
				"ice_bear": return "SALTO MARCADO"
				"desert_cactus": return "TRÊS DISPAROS"
				"mine_cannon","fire_volley": return "RAJADA"
				"fire_wave": return "ONDA DE FOGO"
			return "PREPARE-SE"
		"attack": return "DESVIE"
		"recover": return "ATAQUE AGORA"
	return "OBSERVE"

func phase_caption() -> String:
	if phase in ["charge","attack","recover"]:
		return "%s · %.1fs" % [cue(),maxf(0.0,timer)]
	return cue()

func warning_ray(height: float, end_x: float, tint: Color) -> void:
	draw_line(Vector2(0,height),Vector2(end_x,height),tint,2.0)
	var side: float = signf(end_x)
	draw_polyline(PackedVector2Array([Vector2(end_x-side*6.0,height-4),Vector2(end_x,height),Vector2(end_x-side*6.0,height+4)]),tint,1.5)

func _draw() -> void:
	if not active or phase == "dead":
		return
	# Ground and water warning marks are in world coordinates relative to this node.
	if phase == "charge":
		var warning := Color(1,0.53,0.25,0.78)
		if attack_style == "ice_bear":
			var target := Vector2(aim_x-position.x,origin.y-position.y-2)
			draw_line(target-Vector2(22,0),target+Vector2(22,0),warning,3.0)
			draw_line(target-Vector2(0,16),target,warning,2.0)
		elif attack_style == "fire_wave":
			warning_ray(-8.0,arena_left-position.x,warning)
			warning_ray(-8.0,arena_right-position.x,warning)
			if enraged():
				for side in [-1.0,1.0]:
					var end: float = (arena_right if side>0.0 else arena_left)-position.x
					var length: float = minf(absf(end),80.0)
					draw_line(Vector2(0,-15),Vector2(side*length,-15-length*75.0/125.0),warning,1.5)
		elif attack_style in ["mine_cannon","fire_volley"]:
			# Both actual firing heights, not a generic center line.
			var end_x: float = (arena_right if direction>0.0 else arena_left)-position.x
			warning_ray(-9.0 if attack_style=="mine_cannon" else -12.0,end_x,warning)
			warning_ray(-38.0 if attack_style=="mine_cannon" else -44.0,end_x,warning)
		elif attack_style=="desert_cactus":
			var end_x: float = (arena_right if direction>0.0 else arena_left)-position.x
			warning_ray(-15.0,end_x,warning)
			var length: float = minf(absf(end_x),88.0)
			for slope in [-58.0,58.0]:
				draw_line(Vector2(0,-15),Vector2(direction*length,-15+length*float(slope)/145.0),warning,1.5)
		else:
			var end_x: float = (right if direction > 0.0 else left)-position.x
			warning_ray(-14.0,end_x,warning)
		draw_circle(Vector2(0,-body_height-9),4.0,Color("ffd18c"))
	elif phase == "recover":
		draw_arc(Vector2(0,-body_height*0.5),body_radius+7.0,0.0,TAU,24,Color(0.49,0.90,0.73,0.85),1.5)
		for i in range(3):
			draw_circle(Vector2(-8+i*8,-body_height-7),2.0,Color("7de6bc"))
