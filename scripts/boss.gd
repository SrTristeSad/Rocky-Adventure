extends Node2D

const Art = preload("res://scripts/art.gd")
var world
var sprite: AnimatedSprite2D
const MAX_HP: int = 6
var hp: int = MAX_HP
var phase: String = "idle"
var timer: float = 0.0
var direction: float = 1.0
var left: float
var right: float
var active: bool = false
var hit_flash: float = 0.0
var death_timer: float = 0.0
var last_swing: int = -1

func setup(info: Array, owner_world) -> void:
	world = owner_world
	position = Vector2(float(info[0]),float(info[1])) * 16.0
	left = float(info[2]) * 16.0
	right = float(info[3]) * 16.0

func _ready() -> void:
	sprite = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	var path := "rocky/Enemies/bear_brown.png"
	for n in ["idle", "run", "charge", "attack", "hit", "death"]:
		frames.add_animation(n)
		frames.set_animation_speed(n, 8.0)
		frames.set_animation_loop(n, n != "death" and n != "hit")
		var row: int = 1 if n == "run" or n == "attack" else 0
		var count: int = 4 if row == 1 else 2
		for i in range(count):
			frames.add_frame(n, Art.atlas(path, Rect2(i * 32, row * 32, 32, 32)))
	sprite.sprite_frames = frames
	sprite.scale = Vector2(1.6, 1.6)
	sprite.position.y = -25.6
	add_child(sprite)
	sprite.play("idle")

func set_phase(next: String, duration: float, animation: String) -> void:
	phase = next
	timer = duration
	sprite.play(animation)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(world.hero) or world.hero.frozen:
		return
	if phase == "dead":
		death_timer += delta
		sprite.modulate.a = maxf(0.0, 1.0 - death_timer / 0.65)
		if death_timer > 0.65:
			queue_free()
		return
	var p = world.hero
	if p.dying:
		return
	if not active and absf(p.position.x - position.x) < 180.0:
		active = true
		set_phase("pursue",1.1,"run")
	if not active:
		return
	timer -= delta
	hit_flash = maxf(0.0,hit_flash-delta)
	sprite.modulate = Color(0.55,1.0,0.8) if phase == "recover" else Color("ff9a64")
	if hit_flash > 0.0:
		sprite.modulate = Color(1,1,1,0.55)
	if phase == "pursue":
		direction = 1.0 if p.position.x >= position.x else -1.0
		position.x = clampf(position.x+direction*52.0*delta,left,right)
		if timer <= 0.0:
			set_phase("charge",0.72,"charge")
	elif phase == "charge" and timer <= 0.0:
		set_phase("attack",0.72,"attack")
	elif phase == "attack":
		position.x = clampf(position.x + direction * (125.0 if hp > 3 else 175.0) * delta,left,right)
		if timer <= 0.0:
			set_phase("recover",1.55,"idle")
	elif phase == "recover" and timer <= 0.0:
		set_phase("pursue",1.15,"run")
	sprite.flip_h = direction < 0.0
	var dx: float = p.position.x - position.x
	var dy: float = p.position.y - position.y
	var stomp: bool = absf(dx) < 17.0 and dy < -9.0 and dy > -31.0 and p.falling_speed > 35.0
	var chain: bool = p.swing_id != last_swing and p.can_hit(position)
	if phase == "recover" and hit_flash <= 0.0 and (stomp or chain):
		hp -= 1
		if chain:
			last_swing = p.swing_id
		if stomp:
			p.bounce()
		p.invulnerable = maxf(p.invulnerable,0.55)
		hit_flash = 0.55
		world.burst(position-Vector2(0,18),Color("7de6bc"))
		if hp <= 0:
			phase = "dead"
			sprite.play("death")
			world.boss_beaten = true
			world.update_gate()
			return
		set_phase("pursue",1.0,"run")
	elif absf(dx) < 15.0 and dy > -22.0 and dy < 8.0:
		p.hurt(signf(dx)*135.0)
	elif phase == "attack" and dx*direction > 0.0 and absf(dx) < 56.0 and dy > -22.0 and dy < 10.0:
		p.hurt(direction*165.0)
	queue_redraw()

func _draw() -> void:
	if not active or phase == "dead":
		return
	if phase == "charge":
		draw_line(Vector2(0,-2),Vector2(direction*56,-2),Color(1,0.58,0.28,0.85),2.0)
	elif phase == "attack":
		draw_rect(Rect2(minf(0,direction*56),-20,56,19),Color(1,0.3,0.15,0.15))
	for i in range(MAX_HP):
		draw_rect(Rect2(-23+i*8,-42,6,3),Color("ef6c5b") if i < hp else Color("4a3744"))
	if phase == "recover":
		draw_circle(Vector2(0,-35),3,Color("7de6bc"))
