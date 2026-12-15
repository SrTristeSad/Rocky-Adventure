extends Node2D

const Art = preload("res://scripts/adventure/dungeon_art.gd")
const Fantasy = preload("res://scripts/fantasy_art.gd")
const NAMES: Array[String] = ["idle","move","attack","hit","death"]
const COUNTS: Array[int] = [6,10,9,5,17]
const FPS: Array[float] = [8.0,10.0,12.0,12.0,12.0]
const ACTIVE_TIME: float = 6.0/12.0
const ATTACK_TIME: float = 9.0/12.0
const RANGE: float = 30.0
var world
var kind: String = "skeleton"
var elite: bool = false
var enemy_id: int = -1
var hp: int = 3
var reward: int = 0
var dead: bool = false
var left: float
var right: float
var dir: float = 1.0
var state: String = "patrol"
var elapsed: float = 0.0
var strike_spent: bool = false
var strike_index: int = 0
var last_swing: int = -1
var sprite: AnimatedSprite2D

func setup(info: Array, owner) -> void:
	world = owner
	position = world.point(info)
	left = float(info[2])*16.0
	right = float(info[3])*16.0
	kind = str(info[4])
	elite = kind=="skeleton_guard"
	hp = 4 if elite else 3

func _ready() -> void:
	sprite = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	var atlas: Texture2D = Art.GuardAtlas if elite else Art.SkeletonAtlas
	var counts: Array[int] = []
	if elite:
		counts.assign([6,10,15,5,15])
	else:
		counts.assign(COUNTS)
	for row in range(NAMES.size()):
		var anim: String = NAMES[row]
		frames.add_animation(anim)
		frames.set_animation_speed(anim,FPS[row])
		frames.set_animation_loop(anim,row<2)
		for col in range(counts[row]):
			frames.add_frame(anim,Fantasy.frame(atlas,Rect2(col*32,row*32,32,32)))
	sprite.sprite_frames = frames
	sprite.scale = Vector2(1.5,1.5)
	sprite.position.y = -19.5
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	sprite.play("move")

func face(value: float) -> void:
	if absf(value)>0.01:
		dir = signf(value)
	sprite.flip_h = dir<0.0

func enter(next: String, anim: String) -> void:
	state = next
	elapsed = 0.0
	sprite.play(anim)

func visible_hero(p, reach: float) -> bool:
	return absf(p.position.x-position.x)<=reach and absf(p.position.y-position.y)<=24.0 and world.chain_clear(position-Vector2(0,12),p.position-Vector2(0,12))

func move_toward_x(target: float, amount: float) -> void:
	var next: float = move_toward(position.x,clampf(target,left,right),amount)
	face(next-position.x)
	if world.chain_clear(position-Vector2(0,10),Vector2(next,position.y-10)):
		position.x = next

func begin_attack(p) -> void:
	face(p.position.x-position.x)
	strike_spent = false
	strike_index = 0
	enter("attack","attack")

func attack_duration() -> float:
	return 15.0/12.0 if elite else ATTACK_TIME

func try_strike(p) -> bool:
	if strike_spent or state!="attack":
		return false
	# Frames 5 and 10 of the second original attack contain the blade sweeps.
	# Each sweep is consumed exactly once, whether it hits or misses.
	var active: float = ACTIVE_TIME
	if elite:
		active = (5.0 if strike_index==0 else 10.0)/12.0
	if elapsed<active:
		return false
	strike_index += 1
	strike_spent = not elite or strike_index>=2
	var forward: float = (p.position.x-position.x)*dir
	if forward < -3.0 or forward > RANGE or not visible_hero(p,RANGE):
		return false
	var result: String = p.hurt(dir*125.0,true)
	if result=="parry":
		strike_spent = true
		enter("recover","idle")
		elapsed = -0.45
	return true

func damage(amount: int) -> void:
	if dead:
		return
	hp = maxi(0,hp-amount)
	if hp==0:
		dead = true
		world.mark_defeated(enemy_id)
		enter("death","death")
	else:
		enter("hurt","hit")

func _physics_process(delta: float) -> void:
	if dead:
		elapsed += delta
		if elapsed>2.4:
			queue_free()
		return
	if not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying or world.won:
		return
	var p = world.hero
	if p.swing_id!=last_swing and p.can_hit(position):
		last_swing = p.swing_id
		damage(p.attack_damage())
		world.feedback.combat("hit",position-Vector2(0,11),p.facing)
		if dead:
			return
	elapsed += delta
	match state:
		"patrol":
			if visible_hero(p,96.0):
				enter("approach","move")
			else:
				move_toward_x(right if dir>0 else left,28.0*delta)
				if position.x>=right-0.1:
					face(-1.0)
				elif position.x<=left+0.1:
					face(1.0)
		"approach":
			if not visible_hero(p,112.0):
				enter("patrol","move")
			elif visible_hero(p,25.0):
				begin_attack(p)
			else:
				move_toward_x(p.position.x,(36.0 if elite else 45.0)*delta)
		"attack":
			try_strike(p)
			if state=="attack" and elapsed>=attack_duration():
				enter("recover","idle")
		"recover":
			if elapsed>=0.65:
				enter("patrol","move")
		"hurt":
			if elapsed>=5.0/12.0:
				enter("recover","idle")
