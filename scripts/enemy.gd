extends Node2D

const Art = preload("res://scripts/art.gd")
const Volcano = preload("res://scripts/volcano_art.gd")
const Mine = preload("res://scripts/mine_art.gd")
const Reef = preload("res://scripts/reef_art.gd")
const Ice = preload("res://scripts/ice_art.gd")
const Desert = preload("res://scripts/desert_art.gd")
const Medieval = preload("res://scripts/medieval_art.gd")
const Fantasy = preload("res://scripts/fantasy_art.gd")
var forest_skin: String = ""
var forest_role: String = ""
var attack_spent: bool = false
var dive_target: Vector2 = Vector2.ZERO
var dive_origin: Vector2 = Vector2.ZERO
var reward: int = 1
var death_duration: float = 0.32
# Rectangles are measured on the original sheets, not inferred from file size.
# Each entry: cell width, height, source faces right, locomotion row/count,
# speed, health, behavior. Cactus and cannon never walk.
const PROFILES: Dictionary = {
	"slime_red": [16,16,false,0,5,35.0,1,"hop"],
	"slime_blue": [16,16,false,0,5,48.0,1,"hop"],
	"snake": [32,32,false,0,3,50.0,2,"lunge"],
	"cactus": [32,32,true,0,1,0.0,2,"turret"],
	"penguin": [32,32,true,0,4,65.0,1,"lunge"],
	"fish": [32,16,true,0,3,52.0,1,"swim"],
	"shark": [64,32,false,0,4,64.0,2,"swim"],
	"bat": [32,32,true,1,4,48.0,1,"fly"],
	"bird": [32,32,false,0,4,60.0,1,"fly"],
	"cannon": [32,32,false,0,1,0.0,2,"turret"]
}
var world
var enemy_id: int = -1
var kind: String
var behavior: String
var left: float
var right: float
var dir: float = 1.0
var speed: float = 38.0
var sprite: AnimatedSprite2D
var dead: bool = false
var base_y: float
var clock: float = 0.0
var hp: int = 1
var max_hp: int = 1
var faces_right: bool = true
var state: String = "patrol"
var timer: float = 0.0
var hurt_timer: float = 0.0
var last_swing: int = -1
var body_radius: float = 10.0
var body_height: float = 16.0
var alert: float = 0.0
var dash_blocked: bool = false
var last_overlay: String = ""

func setup(info: Array, owner_world) -> void:
	world = owner_world
	position = Vector2(float(info[0]),float(info[1])) * 16.0
	base_y = position.y
	left = float(info[2]) * 16.0
	right = float(info[3]) * 16.0
	kind = str(info[4])

func add_anim(frames: SpriteFrames, path: String, name: String, cell: Vector2i, row: int, columns: Array, fps: float, loop: bool = true) -> void:
	frames.add_animation(name)
	frames.set_animation_loop(name,loop)
	frames.set_animation_speed(name,fps)
	for i in columns:
		frames.add_frame(name,Art.atlas(path,Rect2(Vector2(float(i*cell.x),float(row*cell.y)),Vector2(cell))))

func _ready() -> void:
	# The rebuilt adventure uses real creature IDs and never loads the old enemy sheets.
	if kind in ["boar","snail","bee"]:
		sprite = AnimatedSprite2D.new()
		speed = {"boar":50.0,"snail":35.0,"bee":48.0}[kind]
		hp = 1 if kind=="bee" else 2
		max_hp = hp
		apply_forest_skin()
		configure_forest_combat()
		reward = 0
		add_child(sprite)
		sprite.play("move")
		update_facing()
		return
	var cfg: Array = PROFILES.get(kind, PROFILES["slime_red"])
	var cell := Vector2i(cfg[0],cfg[1])
	faces_right = bool(cfg[2])
	speed = float(cfg[5])
	hp = int(cfg[6])
	max_hp = hp
	behavior = str(cfg[7])
	body_radius = 16.0 if kind == "shark" else (11.0 if cell.x == 32 else 7.0)
	body_height = 23.0 if cell.y >= 32 else 12.0
	var path: String = "rocky/Enemies/" + kind + ".png"
	var frames := SpriteFrames.new()
	add_anim(frames,path,"move",cell,int(cfg[3]),range(int(cfg[4])),9.0)
	if kind == "cactus":
		add_anim(frames,path,"windup",cell,0,[1,2],6.0,false)
		add_anim(frames,path,"fire",cell,0,[3,4,5],9.0,false)
	elif kind == "cannon":
		add_anim(frames,path,"windup",cell,0,[1],1.0,false)
		add_anim(frames,path,"fire",cell,0,[2],1.0,false)
	if kind.begins_with("slime"):
		add_anim(frames,path,"death",cell,1,[0,1],10.0,false)
	elif kind == "snake":
		add_anim(frames,path,"death",cell,0,[3],1.0,false)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.position.y = -float(cell.y)/2.0
	if behavior == "fly" or behavior == "swim":
		sprite.position.y = -float(cell.y)/2.0 + 4.0
	if world.fantasy_forest:
		apply_forest_skin()
	if world.medieval_props and kind=="cannon" and not world.mine_art and not world.volcano_art:
		sprite.sprite_frames = Medieval.turret_frames()
		faces_right = true
	elif world.desert_art and kind in ["snake","bird","cactus"]:
		sprite.sprite_frames = Desert.mob_frames(kind)
		faces_right = true
	elif world.ice_art and kind in ["penguin","bird"]:
		sprite.sprite_frames = Ice.mob_frames(kind)
		faces_right = true
	elif world.reef_art and kind in ["fish","shark"]:
		sprite.sprite_frames = Reef.mob_frames(kind)
		faces_right = true
	elif world.mine_art:
		sprite.sprite_frames = Mine.mob_frames(kind)
		faces_right = true
	elif world.volcano_art:
		sprite.sprite_frames = Volcano.mob_frames(kind)
		faces_right = true
	configure_forest_combat()
	add_child(sprite)
	sprite.play("move")
	update_facing()

func apply_forest_skin() -> void:
	var frames := SpriteFrames.new()
	if kind in ["snake","boar"]:
		forest_skin = "boar"
		Fantasy.add_mob(frames,"move",0,9.0)
		Fantasy.add_mob(frames,"charge",1,13.0)
		Fantasy.add_mob(frames,"death",2,12.0,false)
	elif kind=="snail" or kind.begins_with("slime"):
		forest_skin = "snail"
		behavior = "guard"
		Fantasy.add_mob(frames,"move",3,9.0)
		Fantasy.add_mob(frames,"hide",4,12.0,false)
		Fantasy.add_mob(frames,"death",5,16.0,false)
	elif kind in ["bat","bird","bee"]:
		forest_skin = "bee"
		Fantasy.add_mob(frames,"move",6,10.0)
		Fantasy.add_mob(frames,"sting",7,12.0)
	else:
		return
	sprite.sprite_frames = frames
	faces_right = false
	if forest_skin=="bee":
		sprite.scale = Vector2(0.60,0.60)
		sprite.position.y = -7.0
	else:
		sprite.scale = Vector2(0.75,0.75)
		sprite.position.y = -24.0
		body_height = 23.0 if forest_skin=="boar" else 15.0
		body_radius = 12.0 if forest_skin=="boar" else 10.0

func configure_forest_combat() -> void:
	# Game rules depend on the region, not on whether the local licensed PNGs exist.
	if str(world.data.get("theme",""))!="forest":
		return
	if kind in ["snake","boar"]:
		forest_role = "boar"
		reward = 2
	elif kind=="snail" or kind.begins_with("slime"):
		forest_role = "snail"
		reward = 2
		hp = 2
		max_hp = 2
		behavior = "guard"
	elif kind in ["bat","bird","bee"]:
		forest_role = "bee"
		behavior = "forest_bee"
	if not forest_role.is_empty():
		death_duration = 0.55

func play_combat(anim: String, hold: bool = false) -> void:
	sprite.play(anim if sprite.sprite_frames.has_animation(anim) else "move")
	if hold:
		sprite.pause()

func face_player(p) -> void:
	dir = 1.0 if p.position.x>=position.x else -1.0
	update_facing()

func forest_recover(seconds: float = 1.0) -> void:
	state = "recover"
	timer = seconds
	attack_spent = true
	dash_blocked = false
	play_combat("move",true)

func start_forest_attack(next_state: String, duration: float, animation: String) -> void:
	state = next_state
	timer = duration
	attack_spent = false
	play_combat(animation)

func begin_bee_aim(p) -> void:
	face_player(p)
	dive_origin = position
	# Target is locked for the entire warning/dive; it never follows the player.
	dive_target = Vector2(clampf(p.position.x,left,right),clampf(p.position.y,base_y-36.0,base_y+52.0))
	state = "aim"
	timer = 0.46
	play_combat("move",true)

func try_forest_hit(p, before: Vector2, after: Vector2) -> bool:
	if attack_spent or hurt_timer>0.0 or dead or state not in ["dash","counter","dive"]:
		return false
	var center_offset := Vector2(0,body_height*0.5)
	var a: Vector2 = before-center_offset
	var b: Vector2 = after-center_offset
	var target: Vector2 = p.position-Vector2(0,12)
	var near: Vector2 = a
	if a.distance_squared_to(b)>0.0001:
		near = Geometry2D.get_closest_point_to_segment(target,a,b)
	if near.distance_to(target)>body_radius+8.0 or not world.chain_clear(near,target):
		return false
	attack_spent = true
	var push_dir: float = signf(p.position.x-before.x)
	if absf(push_dir)<0.01:
		push_dir = dir
	var result: String = p.hurt(push_dir*135.0,true)
	if result=="parry":
		forest_recover(1.6)
		world.add_fx("spark",position-Vector2(0,body_height))
	elif result=="blocked":
		forest_recover(1.05)
	return true

func move_bee_toward(target: Vector2, step: float) -> bool:
	var candidate: Vector2 = position.move_toward(target,maxf(step,0.0))
	var offset := Vector2(0,body_height*0.5)
	if not world.chain_clear(position-offset,candidate-offset):
		return false
	position = candidate
	return true

func forest_step(p, delta: float) -> void:
	# Warning, committed attack and recovery are independent of ordinary touch.
	if forest_role=="boar":
		if state=="patrol":
			patrol(delta)
			if timer<=0.0 and sees_hero(p,90.0,28.0):
				face_player(p)
				state = "aim"
				timer = 0.48
				play_combat("charge",true)
		elif state=="aim" and timer<=0.0:
			start_forest_attack("dash",0.48,"charge")
		elif state=="dash":
			var before: Vector2 = position
			dash_step(delta)
			try_forest_hit(p,before,position)
			if state=="dash" and (timer<=0.0 or dash_blocked):
				forest_recover(1.0)
		elif state=="recover" and timer<=0.0:
			state = "patrol"
			timer = 0.50
			play_combat("move")
	elif forest_role=="snail":
		if state=="patrol":
			patrol(delta,0.72)
			if timer<=0.0 and sees_hero(p,52.0,25.0):
				face_player(p)
				state = "guard"
				timer = 0.90
				play_combat("hide")
		elif state=="guard" and timer<=0.0:
			forest_recover(1.25)
		elif state=="counter_aim" and timer<=0.0:
			start_forest_attack("counter",0.36,"move")
		elif state=="counter":
			var before: Vector2 = position
			dash_step(delta)
			try_forest_hit(p,before,position)
			if state=="counter" and (timer<=0.0 or dash_blocked):
				forest_recover(1.25)
		elif state=="recover" and timer<=0.0:
			state = "patrol"
			timer = 0.45
			play_combat("move")
	elif forest_role=="bee":
		if state=="patrol":
			var candidate := Vector2(clampf(position.x+dir*speed*delta,left,right),move_toward(position.y,base_y+sin(clock*3.0)*10.0,40.0*delta))
			if not move_bee_toward(candidate,speed*delta+40.0*delta) or (dir<0.0 and position.x<=left) or (dir>0.0 and position.x>=right):
				dir = -dir
				update_facing()
			if timer<=0.0 and sees_hero(p,110.0,66.0):
				begin_bee_aim(p)
		elif state=="aim" and timer<=0.0:
			start_forest_attack("dive",0.60,"sting")
		elif state=="dive":
			var before: Vector2 = position
			var clear: bool = move_bee_toward(dive_target,150.0*delta)
			if absf(position.x-before.x)>0.01:
				dir = signf(position.x-before.x)
				update_facing()
			try_forest_hit(p,before,position)
			if state=="dive" and (not clear or timer<=0.0 or position.distance_to(dive_target)<1.0):
				forest_recover(0.85)
		elif state=="recover" and timer<=0.0:
			state = "return"
			timer = 1.8
			play_combat("move")
		elif state=="return":
			var clear: bool = move_bee_toward(dive_origin,95.0*delta)
			if not clear or timer<=0.0 or position.distance_to(dive_origin)<1.0:
				state = "patrol"
				timer = 0.65

func receive_swing(p) -> void:
	if dead or p.swing_id==last_swing:
		return
	last_swing = p.swing_id
	if forest_role=="snail" and state=="guard":
		# Blocking a blow provokes a short, clearly telegraphed countercharge.
		face_player(p)
		state = "counter_aim"
		timer = 0.40
		play_combat("hide",true)
		world.feedback.combat("block",position-Vector2(0,9),p.facing)
		return
	var previous_hp: int = hp
	damage(p.attack_damage())
	var dealt: int = previous_hp-hp
	if dealt>0:
		world.feedback.combat("heavy" if p.attack_damage()>1 else "hit",position-Vector2(0,body_height*0.5),p.facing,dealt)
	if not dead and not forest_role.is_empty():
		if forest_role=="bee" and state=="patrol":
			dive_origin = position
		forest_recover(1.0)

func _draw() -> void:
	if forest_role.is_empty():
		return
	if dead:
		if reward<=0:
			return
		var tint := Color("f6d58b")
		tint.a = clampf(timer/death_duration,0.0,1.0)
		draw_string(ThemeDB.fallback_font,Vector2(-10,-body_height-9)-(Vector2(0,12)*(1.0-tint.a)),"+%d" % reward,HORIZONTAL_ALIGNMENT_LEFT,-1,11,tint)
		return
	if state in ["aim","counter_aim"]:
		var at := Vector2(0,-body_height-10)
		draw_rect(Rect2(at-Vector2(4,9),Vector2(8,14)),Color("29343d"))
		draw_rect(Rect2(at-Vector2(1,7),Vector2(2,6)),Color("ffce73"))
		draw_rect(Rect2(at-Vector2(1,-1),Vector2(2,2)),Color("ffce73"))
		if forest_role=="bee":
			var offset := Vector2(0,body_height*0.5)
			var endpoint: Vector2 = dive_target-position-offset
			draw_dashed_line(-offset,endpoint,Color(1.0,0.72,0.38,0.72),1.0,4.0)
			draw_circle(endpoint,5.0,Color("efbd76"),false,1.0)
	elif state=="guard":
		draw_arc(Vector2(0,-body_height*0.5),body_radius+4.0,0.0,TAU,20,Color("a0d4e9"),1.5)
	elif state=="recover":
		var at := Vector2(0,-body_height-6)
		draw_rect(Rect2(at-Vector2(5,1),Vector2(10,2)),Color("94d8b4"))

func update_facing() -> void:
	sprite.flip_h = (dir < 0.0) == faces_right

func defeat() -> void:
	if dead:
		return
	dead = true
	timer = death_duration
	world.mark_defeated(enemy_id)
	world.add_score(reward)
	world.burst(position - Vector2(0,8),Color("ffe184"))
	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")

func damage(amount: int) -> void:
	if dead:
		return
	hp = maxi(0,hp-amount)
	if hp <= 0:
		defeat()
	else:
		hurt_timer = 0.3
		world.burst(position-Vector2(0,8),Color("f8c88e"))

# Patrol boundaries remain authored in the level data. Do not turn twice at an edge.
func patrol(delta: float, multiplier: float = 1.0) -> void:
	if right <= left:
		return
	position.x = clampf(position.x + speed * multiplier * dir * delta,left,right)
	if position.x >= right and dir > 0.0:
		dir = -1.0
	elif position.x <= left and dir < 0.0:
		dir = 1.0
	update_facing()

func sees_hero(p, reach: float, vertical: float) -> bool:
	if absf(p.position.x-position.x) > reach or absf(p.position.y-position.y) > vertical:
		return false
	return world.chain_clear(position-Vector2(0,body_height*0.6),p.position-Vector2(0,12))

func pursue(p, delta: float) -> void:
	var target_x: float = clampf(p.position.x,left,right)
	var target_y: float = clampf(p.position.y,base_y-18.0,base_y+14.0)
	var step: float = move_toward(position.x,target_x,speed*1.15*delta)-position.x
	var next_y: float = move_toward(position.y,target_y,32.0*delta)
	var origin: Vector2 = position-Vector2(0,body_height*0.5)
	var candidate: Vector2 = Vector2(position.x+step,next_y)
	var clear: bool = world.chain_clear(origin,candidate-Vector2(0,body_height*0.5))
	if behavior == "swim" and not world.is_water(candidate-Vector2(0,2)):
		clear = false
	if clear:
		position = candidate
		if absf(step)>0.01:
			dir = signf(step)
			update_facing()

func dash_step(delta: float) -> void:
	var next_x: float = clampf(position.x+speed*2.0*dir*delta,left,right)
	var origin: Vector2 = position-Vector2(0,body_height*0.5)
	dash_blocked = is_equal_approx(next_x,position.x) or not world.chain_clear(origin,Vector2(next_x,origin.y))
	if not dash_blocked:
		position.x = next_x
	update_facing()

func recover_dash() -> void:
	state = "recover"
	timer = 0.85
	dash_blocked = false
	sprite.pause()

func puzzle_cannon_step(p) -> void:
	if world.in_bonus:
		return
	if not world.breaches.active(enemy_id):
		state = "disabled"
		sprite.modulate = Color("95b5ad")
		if sprite.animation != "move":
			sprite.play("move")
		return
	dir = world.breaches.direction(enemy_id)
	update_facing()
	if state=="patrol" and timer<=0.0 and world.breaches.can_aim(enemy_id,p.position) and sees_hero(p,160.0,40.0):
		state = "aim"
		timer = 0.72
		sprite.play("windup")
	elif state=="aim" and timer<=0.0:
		# Unlike normal turrets, this attack commits after the warning. Dodging
		# does not cancel the projectile intended to hit the scenery.
		world.fire_enemy_shot(position+Vector2(dir*10,-14),Vector2(dir*150.0,0),kind,false,enemy_id)
		state = "cooldown"
		timer = 1.35
		sprite.play("fire")
	elif state=="cooldown" and timer<=0.0:
		state = "patrol"
		sprite.play("move")
	sprite.modulate = Color("ffd079") if state=="aim" else Color("b8c7d3")
	if p.swing_id!=last_swing and p.can_hit(position):
		last_swing = p.swing_id
		world.feedback.combat("block",position-Vector2(0,10),p.facing)
		world.announce("Blindado! Use o disparo contra a barricada.")
	var dx: float = p.position.x-position.x
	var dy: float = p.position.y-position.y
	if absf(dx)<body_radius+6.0 and dy>-body_height-8.0 and dy<9.0:
		p.hurt((1.0 if dx>=0.0 else -1.0)*135.0,true)

func refresh_overlay() -> bool:
	# Regional non-forest enemies have no custom draw commands at all.
	if forest_role.is_empty():
		return false
	# The death reward fades each tick; the bee warning line can move with
	# the enemy. Other overlays depend only on their state.
	if not dead and last_overlay==state and not (forest_role=="bee" and state in ["aim","counter_aim"]):
		return false
	last_overlay = state
	queue_redraw()
	return true

func _physics_process(delta: float) -> void:
	if dead:
		refresh_overlay()
		timer -= delta
		sprite.modulate.a = clampf(timer/death_duration,0.0,1.0)
		if timer <= 0.0:
			queue_free()
		return
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	var p = world.hero
	clock += delta
	hurt_timer = maxf(0.0,hurt_timer-delta)
	timer -= delta
	if kind=="cannon" and world.breaches.has_cannon(enemy_id):
		puzzle_cannon_step(p)
		return
	var dx: float = p.position.x - position.x
	var dy: float = p.position.y - position.y
	if not forest_role.is_empty():
		forest_step(p,delta)
	elif behavior == "turret":
		if state == "patrol" and timer <= 0.0 and sees_hero(p,160.0,40.0):
			dir = 1.0 if dx >= 0.0 else -1.0
			update_facing()
			state = "aim"
			timer = 0.55
			sprite.play("windup")
		elif state == "aim" and timer <= 0.0:
			# Lock aim during the warning; cancel the shot if line of sight is lost.
			if sees_hero(p,180.0,45.0) and dx*dir >= 0.0:
				world.fire_enemy_shot(position+Vector2(dir*10,-14),Vector2(dir*150.0,0),kind)
			state = "cooldown"
			timer = 1.35
			sprite.play("fire")
		elif state == "cooldown" and timer <= 0.0:
			state = "patrol"
			sprite.play("move")
	elif behavior == "lunge":
		if state == "patrol":
			patrol(delta)
			if timer <= 0.0 and sees_hero(p,82.0,26.0):
				dir = 1.0 if dx >= 0.0 else -1.0
				update_facing()
				state = "aim"
				timer = 0.42
				sprite.pause()
		elif state == "aim" and timer <= 0.0:
			state = "dash"
			timer = 0.48
			sprite.play("charge" if forest_skin=="boar" else "move")
		elif state == "dash":
			dash_step(delta)
			if timer <= 0.0 or dash_blocked:
				recover_dash()
		elif state == "recover" and timer <= 0.0:
			state = "patrol"
			timer = 0.55
			sprite.play("move")
	elif behavior == "fly" or behavior == "swim":
		if sees_hero(p,110.0,56.0):
			alert = minf(1.0,alert+delta*2.5)
		else:
			alert = maxf(0.0,alert-delta*2.0)
		if state == "patrol" and alert >= 1.0 and timer <= 0.0:
			state = "pursuit"
			timer = 1.65
		if state == "pursuit":
			if timer <= 0.0 or alert <= 0.0:
				state = "patrol"
				timer = 1.25
				alert = 0.0
			else:
				pursue(p,delta)
		else:
			patrol(delta)
			var wave: float = sin(clock*2.0)*10.0 if behavior == "swim" else sin(clock*3.0)*14.0
			var next_y: float = move_toward(position.y,base_y+wave,45.0*delta)
			if behavior != "swim" or world.is_water(Vector2(position.x,next_y-2.0)):
				position.y = next_y
	else:
		patrol(delta)
		if behavior == "hop":
			position.y = base_y - maxf(0.0,sin(clock*3.5))*8.0
	sprite.modulate = Color("ffd079") if state in ["aim","counter_aim"] or (state == "patrol" and alert > 0.5) else Color.WHITE
	if state == "recover":
		sprite.modulate = Color("b7d8f0")
	if hurt_timer > 0.0:
		sprite.modulate.a = 0.45 if int(hurt_timer*30.0)%2 == 0 else 1.0
	if p.swing_id!=last_swing and p.can_hit(position):
		receive_swing(p)
		if dead:
			refresh_overlay()
			return
	refresh_overlay()
	# Forest creatures deal damage only through their committed attack windows.
	# Legacy non-forest opponents and turret contact retain their earlier rules.
	if not forest_role.is_empty():
		return
	dx = p.position.x - position.x
	dy = p.position.y - position.y
	if absf(dx) < body_radius + 6.0 and dy > -body_height - 8.0 and dy < 9.0:
		if hurt_timer <= 0.0:
			p.hurt((1.0 if dx >= 0.0 else -1.0)*135.0,true)
