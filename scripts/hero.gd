extends CharacterBody2D

const Art = preload("res://scripts/art.gd")
const SPEED: float = 115.0
const JUMP: float = -258.0
const GRAVITY: float = 540.0
var world
var sprite: AnimatedSprite2D
var camera: Camera2D
var hp: int = 3
var air: float = 12.0
var invulnerable: float = 0.0
var coyote: float = 0.0
var jump_buffer: float = 0.0
var swim: bool = false
var falling_speed: float = 0.0
var frozen: bool = false
var sand_time: float = 0.0
var facing: float = 1.0
var attack_timer: float = 0.0
var swing_id: int = 0
var hurt_timer: float = 0.0
var dying: bool = false
var death_timer: float = 0.0
const WINDUP: float = 0.32
const SWING: float = 0.80
const ATTACK_RANGE: float = 57.0
const RECOVERY: float = 0.30
var recovery_timer: float = 0.0
var spring_launch_timer: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 3.0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 24)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = Vector2(0, -12)
	add_child(collider)
	sprite = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	for n in ["idle", "run", "charge", "attack", "hit", "death", "transition to charge"]:
		frames.add_animation(n)
		frames.set_animation_speed(n, 10.0)
		frames.set_animation_loop(n, n == "idle" or n == "run" or n == "charge")
		var path: String = "bot/" + n + ".png"
		var texture: Texture2D = Art.tex(path)
		for i in range(int(texture.get_height() / 39)):
			frames.add_frame(n, Art.atlas(path, Rect2(0, i * 39, 126, 39)))
	sprite.sprite_frames = frames
	# Frame pivot is the bot's feet, not the chain's farthest pixel.
	sprite.offset = Vector2(-2, -13.5)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	sprite.play("idle")
	camera = Camera2D.new()
	camera.position = Vector2(0,-34)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.limit_smoothed = true
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world.data["width"]) * 16
	camera.limit_bottom = int(world.data["height"]) * 16
	add_child(camera)
	camera.make_current()

func _physics_process(delta: float) -> void:
	if frozen:
		return
	if dying:
		death_timer -= delta
		if death_timer <= 0.0:
			world.respawn()
		return
	hurt_timer = maxf(0.0, hurt_timer - delta)
	spring_launch_timer = maxf(0.0,spring_launch_timer-delta)
	var was_attacking: bool = attack_timer > 0.0
	attack_timer = maxf(0.0, attack_timer - delta)
	recovery_timer = maxf(0.0, recovery_timer - delta)
	if was_attacking and attack_timer <= 0.0:
		recovery_timer = RECOVERY
	if Input.is_action_just_pressed("attack") and attack_timer <= 0.0 and recovery_timer <= 0.0 and hurt_timer <= 0.0:
		attack_timer = WINDUP + SWING
		swing_id += 1
		var aim: float = Input.get_axis("left", "right")
		if absf(aim) > 0.1:
			facing = signf(aim)
	var move: float = Input.get_axis("left", "right")
	var submerged: bool = world.is_water(position + Vector2(0,-1))
	swim = submerged
	var in_sand: bool = world.is_sand(position + Vector2(0,-2))
	invulnerable = maxf(0.0, invulnerable - delta)
	if Input.is_action_just_pressed("jump"):
		jump_buffer = 0.13
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)
	if is_on_floor():
		coyote = 0.11
	else:
		coyote = maxf(0.0, coyote - delta)
	if submerged:
		air = minf(12.0,air+delta*9.0) if world.has_air(position-Vector2(0,12)) else maxf(0.0, air - delta)
		var vertical: float = Input.get_axis("up", "down")
		if Input.is_action_pressed("jump"):
			vertical = -1.0
		velocity.x = move_toward(velocity.x, move * 92.0, 420.0 * delta)
		velocity.y = move_toward(velocity.y, vertical * 93.0 + 8.0, 400.0 * delta)
		if vertical < -0.5 and position.y - world.surface_y(position + Vector2(0,-1)) < 12.0:
			velocity.y = -220.0
		if air <= 0.0:
			if invulnerable <= 0.0:
				hurt(0.0)
	else:
		air = minf(12.0, air + 6.0 * delta)
		var accel: float = 1000.0
		if world.data["theme"] == "snow":
			accel = 210.0 if absf(move) > 0.01 else 80.0
		var target: float = move * SPEED + world.wind_at(position)
		if attack_timer > 0.0 and is_on_floor():
			target *= 0.42
		if in_sand:
			sand_time += delta
			target *= 0.45
			velocity.y = minf(velocity.y + 120.0 * delta, 32.0)
			if jump_buffer > 0.0:
				velocity.y = -235.0
				jump_buffer = 0.0
			if sand_time > 1.3:
				world.respawn()
				return
		else:
			sand_time = 0.0
			velocity.y = minf(velocity.y + GRAVITY * delta, 300.0)
			if jump_buffer > 0.0 and coyote > 0.0 and spring_launch_timer <= 0.0:
				velocity.y = JUMP
				jump_buffer = 0.0
				coyote = 0.0
		velocity.x = move_toward(velocity.x, target, accel * delta)
		if Input.is_action_just_released("jump") and velocity.y < -95.0 and spring_launch_timer <= 0.0:
			velocity.y = -95.0
	falling_speed = velocity.y
	move_and_slide()
	position.x = clampf(position.x, 7.0, float(world.data["width"]) * 16.0 - 7.0)
	if absf(move) > 0.1 and attack_timer <= 0.0:
		facing = signf(move)
	sprite.flip_h = facing < 0.0
	sprite.speed_scale = 1.0
	if hurt_timer > 0.0:
		sprite.play("hit")
	elif attack_timer > SWING + 0.12:
		sprite.play("transition to charge")
	elif attack_timer > SWING:
		sprite.play("charge")
	elif attack_timer > 0.0:
		sprite.play("attack")
	elif swim or absf(velocity.x) > 10.0:
		sprite.play("run")
	else:
		sprite.play("idle")
	# No jump or swim animation was supplied: use the closest original pose.
	if not is_on_floor() and not swim and attack_timer <= 0.0 and hurt_timer <= 0.0:
		sprite.play("run")
		sprite.pause()
		sprite.frame = 2
	sprite.modulate.a = 0.55 if invulnerable > 0.0 and int(invulnerable * 12.0) % 2 == 0 else 1.0

func can_hit(target: Vector2) -> bool:
	if dying or frozen or sprite.animation != "attack" or attack_timer <= 0.0:
		return false
	# The original sheet has two visible sweeps, on frames 0 and 4.
	if sprite.frame not in [0, 1, 4, 5]:
		return false
	var dx: float = (target.x - position.x) * facing
	if dx < -7.0 or dx > ATTACK_RANGE or absf(target.y - position.y) > 22.0:
		return false
	return world.chain_clear(position - Vector2(0,12), target - Vector2(0,12))

func chain_ready() -> bool:
	return not dying and not frozen and attack_timer <= 0.0 and recovery_timer <= 0.0 and hurt_timer <= 0.0

func hurt(push: float) -> void:
	if invulnerable > 0.0 or frozen or dying:
		return
	hp -= 1
	attack_timer = 0.0
	recovery_timer = RECOVERY
	if hp <= 0:
		dying = true
		death_timer = 0.5
		velocity = Vector2.ZERO
		sprite.modulate.a = 1.0
		sprite.play("death")
		return
	hurt_timer = 0.2
	invulnerable = 1.15
	velocity = Vector2(push,-135)

func launch() -> void:
	spring_launch_timer = 0.35
	velocity.y = -370.0
	coyote = 0.0
	jump_buffer = 0.0
	falling_speed = 0.0

func bounce() -> void:
	velocity.y = -215.0
	falling_speed = 0.0

func reset_at(p: Vector2) -> void:
	spring_launch_timer = 0.0
	position = p
	dying = false
	death_timer = 0.0
	attack_timer = 0.0
	recovery_timer = 0.0
	hurt_timer = 0.0
	facing = 1.0
	sprite.flip_h = false
	sprite.modulate.a = 1.0
	sprite.play("idle")
	velocity = Vector2.ZERO
	hp = 3
	air = 12.0
	invulnerable = 1.2
	sand_time = 0.0
	coyote = 0.0
	jump_buffer = 0.0
	camera.reset_smoothing()
