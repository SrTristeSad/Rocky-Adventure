extends Node2D

const Art = preload("res://scripts/art.gd")
const Fantasy = preload("res://scripts/fantasy_art.gd")
var forest_skin: String = ""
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
	add_child(sprite)
	sprite.play("move")
	update_facing()

func apply_forest_skin() -> void:
	var frames := SpriteFrames.new()
	if kind=="snake":
		forest_skin = "boar"
		Fantasy.add_mob(frames,"move",0,9.0)
		Fantasy.add_mob(frames,"charge",1,13.0)
		Fantasy.add_mob(frames,"death",2,12.0,false)
	elif kind.begins_with("slime"):
		forest_skin = "snail"
		behavior = "guard"
		Fantasy.add_mob(frames,"move",3,9.0)
		Fantasy.add_mob(frames,"hide",4,12.0,false)
		Fantasy.add_mob(frames,"death",5,16.0,false)
	elif kind in ["bat","bird"]:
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

func update_facing() -> void:
	sprite.flip_h = (dir < 0.0) == faces_right

func defeat() -> void:
	dead = true
	timer = 0.32
	world.mark_defeated(enemy_id)
	world.add_score(1)
	world.burst(position - Vector2(0,8),Color("ffe184"))
	world.cue("impact",position-Vector2(0,8),0.6,Color("ffe184"))
	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")

func damage(amount: int) -> void:
	hp -= amount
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
		world.burst(position-Vector2(0,10),Color("94bdd0"))
		world.announce("Blindado! Use o disparo contra a barricada.")
	var dx: float = p.position.x-position.x
	var dy: float = p.position.y-position.y
	if absf(dx)<body_radius+6.0 and dy>-body_height-8.0 and dy<9.0:
		p.hurt((1.0 if dx>=0.0 else -1.0)*135.0,true)

func _physics_process(delta: float) -> void:
	if dead:
		timer -= delta
		sprite.modulate.a = clampf(timer/0.32,0.0,1.0)
		if timer <= 0.0:
			queue_free()
		return
	if not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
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
	if behavior == "turret":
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
	elif behavior=="guard":
		if state=="patrol":
			patrol(delta,0.72)
			if timer<=0.0 and sees_hero(p,54.0,24.0):
				state = "guard"
				timer = 0.90
				sprite.play("hide")
		elif state=="guard" and timer<=0.0:
			state = "recover"
			timer = 1.30
			sprite.play("move")
		elif state=="recover" and timer<=0.0:
			state = "patrol"
			timer = 0.40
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
		if forest_skin=="bee":
			sprite.play("sting" if state=="pursuit" and absf(dx)<40.0 else "move")
	else:
		patrol(delta)
		if behavior == "hop":
			position.y = base_y - maxf(0.0,sin(clock*3.5))*8.0
	sprite.modulate = Color("ffd079") if state == "aim" or (state == "patrol" and alert > 0.5) else Color.WHITE
	if state == "recover":
		sprite.modulate = Color("b7d8f0")
	if hurt_timer > 0.0:
		sprite.modulate.a = 0.45 if int(hurt_timer*30.0)%2 == 0 else 1.0
	if p.swing_id != last_swing and p.can_hit(position):
		last_swing = p.swing_id
		if forest_skin=="snail" and state=="guard":
			world.cue("impact",position-Vector2(0,9),0.4,Color("a6b9c7"))
			world.add_fx("spark",position-Vector2(0,9))
		else:
			damage(p.attack_damage())
		if dead:
			return
	# Jumping is for traversal. Contact from above does not damage enemies.
	dx = p.position.x - position.x
	dy = p.position.y - position.y
	if absf(dx) < body_radius + 6.0 and dy > -body_height - 8.0 and dy < 9.0:
		if hurt_timer <= 0.0:
			p.hurt((1.0 if dx >= 0.0 else -1.0)*135.0,true)
