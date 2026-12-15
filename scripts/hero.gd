extends CharacterBody2D

const Art = preload("res://scripts/art.gd")
const TouchInput = preload("res://scripts/touch_input.gd")
const Fantasy = preload("res://scripts/fantasy_art.gd")
const Motion = preload("res://scripts/hero_motion.gd")
const CombatArt = preload("res://scripts/combat_art.gd")
const Controls = preload("res://scripts/hero_controls.gd")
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
var jump_buffer_released: bool = false
var attack_buffer: float = 0.0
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
# The chain can pull the bot to clearly marked anchors. It is not an unlimited flight ability.
const GRAPPLE_RANGE: float = 132.0
const GRAPPLE_SPEED: float = 235.0
var hook_index: int = -1
var hook_candidate: int = -1
var hook_cooldown: float = 0.0
var hook_age: float = 0.0
var last_hook: int = -1
var air_hooks: int = 0
var dust_timer: float = 0.0
var shield_time: float = 0.0
var overclock_time: float = 0.0
var knight: bool = false
var motion_phase: String = "ground"
var visual_held: bool = false
var landing_pose_timer: float = 0.0
var combo_step: int = -1
var combo_window: float = 0.0
var guarding: bool = false
var guard_energy: float = 1.0
var guard_flash: float = 0.0
var parry_left: float = 0.0
var counter_window: float = 0.0
var counter_swing: bool = false
const PARRY_TIME: float = 0.18
const COUNTER_TIME: float = 1.0
var roll_timer: float = 0.0
var roll_fx_played: bool = false
var roll_cooldown: float = 0.0
const ATTACK_NAMES: Array[String] = ["attack1","attack2","attack3"]
const ATTACK_LENGTHS: Array[float] = [0.60,0.60,0.80]

func can_use_module(id: String) -> bool:
	if frozen or dying or hp <= 0:
		return false
	match id:
		"repair": return hp < 3
		"shield": return shield_time <= 0.0
		"overclock": return overclock_time <= 0.0
	return false

func apply_module(id: String) -> void:
	match id:
		"repair": hp = mini(3,hp+1)
		"shield": shield_time = 12.0
		"overclock": overclock_time = 12.0
	world.add_fx("spark",position-Vector2(0,12))

func recovery_rate() -> float:
	return 2.0 if overclock_time > 0.0 else 1.0

func attack_damage() -> int:
	var amount: int = world.potions.attack_damage()
	return maxi(2,amount) if counter_swing and attack_timer>0.0 else amount

func ground_speed() -> float:
	return SPEED*world.potions.speed_multiplier()

func _ready() -> void:
	collision_layer = 2
	collision_mask = 9 # Terrain + movable counterweights.
	floor_snap_length = 3.0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 24)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = Vector2(0, -12)
	add_child(collider)
	sprite = AnimatedSprite2D.new()
	knight = Fantasy.knight_ready()
	if knight:
		sprite.sprite_frames = Fantasy.knight_frames()
		sprite.scale = Vector2(0.65,0.65)
		sprite.offset = Vector2(0,-25.5)
	else:
		setup_legacy_frames()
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

func setup_legacy_frames() -> void:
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

func begin_attack(aim: float) -> void:
	attack_buffer = 0.0
	if absf(aim)>0.1:
		facing = signf(aim)
	sprite.flip_h = facing < 0.0
	swing_id += 1
	counter_swing = knight and counter_window>0.0
	counter_window = 0.0
	parry_left = 0.0
	# Starting a riposte must not restart the block animation on the next tick.
	guard_flash = 0.0
	if counter_swing:
		world.announce("Contra-ataque!")
		world.cue("confirm",position)
	if knight:
		combo_step = (combo_step+1)%3 if combo_window>0.0 else 0
		attack_timer = ATTACK_LENGTHS[combo_step]
		combo_window = 1.30
		present_animation(ATTACK_NAMES[combo_step],1.0,-1,true)
	else:
		attack_timer = WINDUP+SWING
		present_animation("transition to charge",1.0,-1,true)
	world.cue("swing" if knight else "chain",position)

func begin_roll(aim: float = 0.0) -> bool:
	if not knight or frozen or dying or swim or not is_on_floor() or guarding or attack_timer>0.0 or hurt_timer>0.0 or roll_cooldown>0.0 or hook_index>=0:
		return false
	if absf(aim)>0.1:
		facing = signf(aim)
	clear_control_buffers()
	roll_timer = 0.34
	roll_fx_played = false
	roll_cooldown = 0.90
	sprite.flip_h = facing < 0.0
	present_animation("roll",1.0,-1,true)
	world.add_fx("step",position)
	return true

func active_swing() -> bool:
	if dying or frozen or hook_index>=0 or attack_timer<=0.0 or guarding or roll_timer>0.0:
		return false
	if knight:
		if combo_step<0 or sprite.animation!=ATTACK_NAMES[combo_step]:
			return false
		return sprite.frame in ([3,4,5] if combo_step==2 else [2,3,4])
	return sprite.animation=="attack" and sprite.frame in [0,1,4,5]

func clear_jump_intent() -> void:
	jump_buffer = 0.0
	jump_buffer_released = false

func clear_control_buffers() -> void:
	clear_jump_intent()
	attack_buffer = 0.0

func step_jump_intent(delta: float, requested: bool, released: bool, allowed: bool) -> void:
	jump_buffer = Controls.buffer_time(jump_buffer,delta,requested,allowed,Controls.JUMP_BUFFER_TIME)
	if jump_buffer<=0.0:
		jump_buffer_released = false
		return
	if requested:
		jump_buffer_released = false
	if released:
		jump_buffer_released = true

func try_buffered_jump(speed: float, grounded_or_coyote: bool) -> bool:
	if jump_buffer<=0.0 or not grounded_or_coyote:
		return false
	velocity.y = Controls.SHORT_JUMP if jump_buffer_released else speed
	clear_jump_intent()
	coyote = 0.0
	return true

func step_attack_intent(delta: float, requested: bool, aim: float) -> bool:
	var allowed: bool = not frozen and not dying and hurt_timer<=0.0 and not guarding and roll_timer<=0.0 and hook_index<0
	attack_buffer = Controls.buffer_time(attack_buffer,delta,requested,allowed,Controls.ATTACK_BUFFER_TIME)
	if attack_buffer>0.0 and attack_timer<=0.0 and recovery_timer<=0.0:
		begin_attack(aim)
		return true
	return false

func oxygen_state() -> String:
	if not world.is_water(position+Vector2(0,-1)):
		return "land"
	var breathing_point: Vector2 = position-Vector2(0,12)
	if not world.is_water(breathing_point):
		return "surface"
	if world.has_air(breathing_point):
		return "pocket"
	return "submerged"

func step_air(delta: float, submerged: bool) -> void:
	if not submerged:
		air = minf(12.0,air+delta*6.0)
		return
	var can_breathe: bool = oxygen_state()!="submerged"
	air = minf(12.0,air+delta*9.0) if can_breathe else maxf(0.0,air-delta)

func oxygen_hint() -> String:
	var state: String = oxygen_state()
	if state=="submerged":
		if air<=3.0:
			return "SEM AR EM BREVE · procure uma bolsa!" if air>0.0 else "SEM OXIGÊNIO · procure ar!"
		if air<=6.0:
			return "OXIGÊNIO BAIXO · procure ar."
	elif state in ["pocket","surface"] and air<11.95:
		return "RECUPERANDO OXIGÊNIO"
	return ""

func swim_target(horizontal: float, vertical: float) -> Vector2:
	# Current assists the swim target rather than applying an unbounded impulse.
	return Vector2(horizontal*92.0,vertical*93.0+8.0)+world.water_current_at(position+Vector2(0,-1))

func _physics_process(delta: float) -> void:
	queue_redraw()
	if frozen:
		return
	if dying:
		death_timer -= delta
		if death_timer <= 0.0:
			world.respawn()
		return
	shield_time = maxf(0.0,shield_time-delta)
	overclock_time = maxf(0.0,overclock_time-delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	landing_pose_timer = maxf(0.0,landing_pose_timer-delta)
	spring_launch_timer = maxf(0.0,spring_launch_timer-delta)
	var move: float = TouchInput.axis("left", "right")
	var submerged: bool = world.is_water(position + Vector2(0,-1))
	var was_on_floor: bool = is_on_floor()
	var old_swim: bool = swim
	swim = submerged
	combo_window = maxf(0.0,combo_window-delta)
	guard_flash = maxf(0.0,guard_flash-delta)
	parry_left = maxf(0.0,parry_left-delta)
	counter_window = maxf(0.0,counter_window-delta)
	roll_timer = maxf(0.0,roll_timer-delta)
	roll_cooldown = maxf(0.0,roll_cooldown-delta)
	guarding = knight and TouchInput.pressed("defend") and not submerged and attack_timer<=0.0 and roll_timer<=0.0 and hook_index<0 and hurt_timer<=0.0 and guard_energy>=0.25
	if guarding and TouchInput.just_pressed("defend"):
		parry_left = PARRY_TIME
	if not guarding:
		parry_left = 0.0
	if guarding and absf(move)>0.1:
		facing = signf(move)
	if not guarding and guard_flash<=0.0 and not TouchInput.pressed("defend"):
		guard_energy = minf(1.0,guard_energy+0.48*delta)
	if knight and TouchInput.just_pressed("roll"):
		begin_roll(move)
	invulnerable = maxf(0.0, invulnerable - delta)
	hook_cooldown = maxf(0.0,hook_cooldown-delta*recovery_rate())
	dust_timer = maxf(0.0,dust_timer-delta)
	if was_on_floor and hook_index < 0:
		last_hook = -1
		air_hooks = 0
	# Look into the upcoming terrain, while keeping the original camera bounds.
	camera.position.x = move_toward(camera.position.x, move*38.0, 120.0*delta)
	if old_swim != submerged:
		world.add_fx("splash",position)
		world.cue("water",position)
	if hook_index >= 0:
		grapple_step(delta)
		return
	hook_candidate = -1
	if not submerged and not guarding and roll_timer<=0.0 and hurt_timer <= 0.0 and hook_cooldown <= 0.0 and air_hooks < 2 and attack_timer <= 0.0 and recovery_timer <= 0.0:
		var aim: float = signf(move) if absf(move) > 0.1 else facing
		hook_candidate = world.find_anchor(position-Vector2(0,12),aim,last_hook,GRAPPLE_RANGE)
	if TouchInput.just_pressed("grapple") and hook_candidate >= 0:
		start_grapple(hook_candidate)
		grapple_step(delta)
		return
	var was_attacking: bool = attack_timer > 0.0
	attack_timer = maxf(0.0, attack_timer - delta)
	recovery_timer = maxf(0.0, recovery_timer - delta*recovery_rate())
	if was_attacking and attack_timer <= 0.0:
		counter_swing = false
		recovery_timer = 0.16 if knight else RECOVERY
	step_attack_intent(delta,TouchInput.just_pressed("attack"),move)
	var in_sand: bool = world.is_sand(position + Vector2(0,-2))
	step_jump_intent(delta,TouchInput.just_pressed("jump"),TouchInput.just_released("jump"),not submerged and roll_timer<=0.0 and not guarding and hurt_timer<=0.0)
	if submerged:
		coyote = 0.0
	elif is_on_floor():
		coyote = 0.11
	else:
		coyote = maxf(0.0, coyote - delta)
	if submerged:
		step_air(delta,true)
		var vertical: float = TouchInput.axis("up", "down")
		if TouchInput.pressed("jump"):
			vertical = -1.0
		var target_swim: Vector2 = swim_target(move,vertical)
		velocity.x = move_toward(velocity.x,target_swim.x,420.0*delta)
		velocity.y = move_toward(velocity.y,target_swim.y,400.0*delta)
		if vertical < -0.5 and position.y - world.surface_y(position + Vector2(0,-1)) < 12.0:
			velocity.y = -220.0
		if air <= 0.0:
			if invulnerable <= 0.0:
				hurt(0.0)
	else:
		step_air(delta,false)
		var target: float = move * ground_speed() + world.wind_at(position)
		if attack_timer > 0.0 and is_on_floor():
			target *= 0.42
		if guarding:
			target *= 0.30
		if roll_timer>0.0:
			target = facing*175.0
			clear_jump_intent()
		if in_sand:
			sand_time += delta
			target *= 0.45
			velocity.y = minf(velocity.y + 120.0 * delta, 32.0)
			# Escape the sand with the original impulse, regardless of tap duration.
			if jump_buffer>0.0:
				velocity.y = -235.0
				clear_jump_intent()
				coyote = 0.0
			if sand_time > 1.3:
				world.respawn()
				return
		else:
			sand_time = 0.0
			velocity.y = minf(velocity.y + GRAVITY * delta, 300.0)
			if spring_launch_timer<=0.0 and try_buffered_jump(JUMP,coyote>0.0):
				world.cue("jump",position)
		var accel: float = Controls.acceleration(str(world.data["theme"]),was_on_floor,move,velocity.x,target)
		# Keep sand movement and the committed dodge at their original acceleration.
		if (in_sand or roll_timer>0.0) and str(world.data["theme"])!="snow":
			accel = 1000.0
		velocity.x = move_toward(velocity.x, target, accel * delta)
		if TouchInput.just_released("jump") and velocity.y < Controls.SHORT_JUMP and spring_launch_timer <= 0.0:
			velocity.y = Controls.SHORT_JUMP
	falling_speed = velocity.y
	move_and_slide()
	var bounds: Vector2 = world.stage_bounds()
	position.x = clampf(position.x,bounds.x+7.0,bounds.y-7.0)
	if not submerged and is_on_floor():
		if not was_on_floor and falling_speed > 115.0:
			world.add_fx("land",position)
			world.cue("impact",position,0.65 if falling_speed>230.0 else 0.0)
			dust_timer = 0.18
			landing_pose_timer = 0.10
		elif absf(velocity.x) > 65.0 and dust_timer <= 0.0:
			world.add_fx("step",position-Vector2(facing*6,0))
			dust_timer = 0.16
	if absf(move) > 0.1 and attack_timer <= 0.0 and roll_timer<=0.0:
		facing = signf(move)
	sprite.flip_h = facing < 0.0
	update_motion_animation(is_on_floor())
	sprite.modulate.a = 0.55 if invulnerable > 0.0 and int(invulnerable * 12.0) % 2 == 0 else 1.0

func present_animation(name: String, rate: float = 1.0, hold_frame: int = -1, restart: bool = false) -> void:
	# A finished non-looping animation stays on its last frame until the state changes.
	# A previously held pose can resume even if the next state uses the same atlas row.
	sprite.speed_scale = rate
	var changed: bool = sprite.animation!=StringName(name)
	if changed or restart:
		sprite.play(name)
		if restart:
			sprite.set_frame_and_progress(0,0.0)
	elif visual_held and hold_frame<0:
		sprite.play(name)
	if hold_frame>=0:
		var index: int = clampi(hold_frame,0,sprite.sprite_frames.get_frame_count(name)-1)
		sprite.pause()
		if changed or sprite.frame!=index:
			sprite.set_frame_and_progress(index,0.0)
	visual_held = hold_frame>=0

func hold_motion_pose(name: String, fraction: float) -> void:
	var count: int = sprite.sprite_frames.get_frame_count(name)
	present_animation(name,1.0,Motion.pose_frame(count,fraction))

func update_knight_animation() -> void:
	update_motion_animation(is_on_floor())

func update_motion_animation(grounded: bool) -> void:
	if dying:
		return
	# Track locomotion independently of the combat animation so leaving an attack
	# in midair selects the correct pose without replaying the windup.
	if swim:
		motion_phase = "swim"
	elif grounded:
		motion_phase = "ground"
	else:
		motion_phase = Motion.air_phase(velocity.y,motion_phase)
	if hurt_timer>0.0:
		present_animation("hit")
	elif knight and roll_timer>0.0:
		present_animation("roll")
	elif knight and guard_flash>0.0:
		present_animation("block")
	elif knight and guarding:
		present_animation("block_idle")
	elif attack_timer>0.0:
		if knight and combo_step>=0:
			present_animation(ATTACK_NAMES[combo_step])
		elif not knight:
			if attack_timer>SWING+0.12:
				present_animation("transition to charge")
			elif attack_timer>SWING:
				present_animation("charge")
			else:
				present_animation("attack")
	elif hook_index>=0:
		update_grapple_animation()
	elif swim:
		# Neither supplied sheet has dedicated swimming frames: use distinct held
		# ascent/descent poses instead of playing a land-running cycle underwater.
		hold_motion_pose("fall" if knight else "run",Motion.swim_fraction(velocity.y))
	elif motion_phase=="rise":
		if knight:
			present_animation("jump")
		else:
			hold_motion_pose("run",0.25)
	elif motion_phase=="apex":
		hold_motion_pose("jump" if knight else "run",1.0 if knight else 0.50)
	elif motion_phase=="fall":
		if knight:
			present_animation("fall")
		else:
			hold_motion_pose("run",0.75)
	elif absf(velocity.x)>10.0:
		present_animation("run",Motion.run_rate(velocity.x,SPEED))
	elif landing_pose_timer>0.0:
		hold_motion_pose("fall" if knight else "run",1.0)
	else:
		present_animation("idle")

func update_grapple_animation() -> void:
	motion_phase = "hook"
	sprite.flip_h = facing < 0.0
	if knight:
		present_animation("ledge")
	else:
		hold_motion_pose("run",0.25)

func _draw() -> void:
	if knight and active_swing():
		CombatArt.sweep(self,combo_step,sprite.frame,facing,counter_swing)

func start_grapple(index: int) -> void:
	hook_index = index
	last_hook = index
	hook_candidate = -1
	hook_age = 0.0
	air_hooks += 1
	clear_control_buffers()
	coyote = 0.0
	spring_launch_timer = 0.0
	attack_timer = 0.0
	counter_swing = false
	counter_window = 0.0
	parry_left = 0.0
	recovery_timer = 0.0
	landing_pose_timer = 0.0
	update_grapple_animation()
	world.add_fx("spark",world.anchor_at(index))
	world.cue("chain",world.anchor_at(index))

func end_grapple(launch_forward: bool) -> void:
	if hook_index < 0:
		return
	hook_index = -1
	hook_candidate = -1
	hook_cooldown = 0.55
	hook_age = 0.0
	if launch_forward:
		var steer: float = TouchInput.axis("left","right")
		if absf(steer) > 0.1:
			facing = signf(steer)
		velocity = Vector2(facing*145.0,-155.0)
	else:
		velocity = velocity.limit_length(SPEED)
	update_motion_animation(is_on_floor() and not launch_forward)

func grapple_step(delta: float) -> void:
	var anchor: Vector2 = world.anchor_at(hook_index)
	var origin: Vector2 = position-Vector2(0,12)
	var offset: Vector2 = anchor-origin
	hook_age += delta
	if TouchInput.just_pressed("jump") or (hook_age > 0.1 and TouchInput.just_pressed("grapple")):
		end_grapple(true)
		return
	if swim or hook_age > 0.8 or not world.grapple_clear(origin,anchor):
		end_grapple(false)
		return
	if offset.length() <= 11.0:
		world.add_fx("spark",anchor)
		end_grapple(true)
		return
	if absf(offset.x) > 3.0:
		facing = signf(offset.x)
	velocity = offset.normalized()*GRAPPLE_SPEED
	falling_speed = velocity.y
	var before: Vector2 = position
	move_and_slide()
	var bounds: Vector2 = world.stage_bounds()
	position.x = clampf(position.x,bounds.x+7.0,bounds.y-7.0)
	# Abort instead of dragging the player against a wall or ceiling.
	if before.distance_to(position) < 0.5 and hook_age > 0.12:
		end_grapple(false)
	if hook_index>=0:
		update_grapple_animation()
	sprite.modulate.a = 0.55 if invulnerable > 0.0 and int(invulnerable*12.0)%2 == 0 else 1.0

func can_hit(target: Vector2) -> bool:
	if not active_swing():
		return false
	var dx: float = (target.x - position.x) * facing
	if dx < -7.0 or dx > ATTACK_RANGE or absf(target.y - position.y) > 22.0:
		return false
	return world.chain_clear(position - Vector2(0,12), target - Vector2(0,12))

func chain_ready() -> bool:
	return not dying and not frozen and hook_index < 0 and attack_timer <= 0.0 and recovery_timer <= 0.0 and hurt_timer <= 0.0

func hurt(push: float, blockable: bool = false) -> String:
	if invulnerable > 0.0 or frozen or dying:
		return "ignored"
	if knight and blockable:
		if roll_timer>0.12:
			if not roll_fx_played:
				world.feedback.combat("dodge",position-Vector2(0,12),facing)
				roll_fx_played = true
			return "dodged"
		if guarding and guard_energy>=0.25 and push*facing<0.0:
			var precise: bool = parry_left>0.0
			parry_left = 0.0
			if precise:
				guard_energy = maxf(0.0,guard_energy-0.12)
				counter_window = COUNTER_TIME
				world.announce("Defesa perfeita! Ataque agora.")
			else:
				guard_energy = maxf(0.0,guard_energy-0.34)
			guard_flash = 0.20
			invulnerable = 0.35 if precise else 0.27
			present_animation("block",1.0,-1,true)
			world.feedback.combat("parry" if precise else "block",position+Vector2(facing*10,-12),facing)
			return "parry" if precise else "blocked"
	if blockable and world.potions.absorb_hit():
		invulnerable = 0.35
		world.feedback.combat("block",position-Vector2(0,12),facing)
		return "ward"
	if shield_time > 0.0:
		shield_time = 0.0
		invulnerable = 0.55
		world.add_fx("spark",position-Vector2(0,12))
		world.announce("Escudo absorveu o golpe!")
		world.feedback.combat("block",position-Vector2(0,12),facing)
		return "shield"
	end_grapple(false)
	clear_control_buffers()
	hp -= 1
	guarding = false
	guard_flash = 0.0
	parry_left = 0.0
	counter_window = 0.0
	counter_swing = false
	roll_timer = 0.0
	combo_window = 0.0
	world.feedback.combat("hurt",position-Vector2(0,12),facing)
	attack_timer = 0.0
	recovery_timer = RECOVERY
	if hp <= 0:
		dying = true
		death_timer = 0.5
		velocity = Vector2.ZERO
		sprite.modulate.a = 1.0
		present_animation("death",1.0,-1,true)
		return "hit"
	hurt_timer = 0.2
	invulnerable = 1.15
	velocity = Vector2(push,-135)
	present_animation("hit",1.0,-1,true)
	return "hit"

func launch() -> void:
	spring_launch_timer = 0.35
	velocity.y = -370.0
	coyote = 0.0
	clear_jump_intent()
	falling_speed = 0.0

func bounce() -> void:
	velocity.y = -215.0
	falling_speed = 0.0

func reset_at(p: Vector2, keep_module: bool = false) -> void:
	if not keep_module:
		shield_time = 0.0
		overclock_time = 0.0
		guard_energy = 1.0
	guarding = false
	guard_flash = 0.0
	roll_timer = 0.0
	roll_cooldown = 0.0
	combo_step = -1
	combo_window = 0.0
	guarding = false
	guard_flash = 0.0
	roll_timer = 0.0
	parry_left = 0.0
	counter_window = 0.0
	counter_swing = false
	spring_launch_timer = 0.0
	position = p
	hook_index = -1
	hook_candidate = -1
	hook_cooldown = 0.0
	hook_age = 0.0
	last_hook = -1
	air_hooks = 0
	dust_timer = 0.0
	camera.position.x = 0.0
	swim = false
	dying = false
	death_timer = 0.0
	attack_timer = 0.0
	recovery_timer = 0.0
	hurt_timer = 0.0
	facing = 1.0
	sprite.flip_h = false
	sprite.modulate.a = 1.0
	motion_phase = "ground"
	landing_pose_timer = 0.0
	roll_fx_played = false
	present_animation("idle",1.0,-1,true)
	velocity = Vector2.ZERO
	hp = 3
	air = 12.0
	invulnerable = 1.2
	sand_time = 0.0
	coyote = 0.0
	clear_control_buffers()
	camera.reset_smoothing()
