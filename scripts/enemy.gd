extends Node2D

const Art = preload("res://scripts/art.gd")
var world
var kind: String
var left: float
var right: float
var dir: float = 1.0
var speed: float = 38.0
var sprite: AnimatedSprite2D
var dead: bool = false
var base_y: float
var clock: float = 0.0

func setup(info: Array, owner_world) -> void:
	world = owner_world
	position = Vector2(float(info[0]),float(info[1])) * 16.0
	base_y = position.y
	left = float(info[2]) * 16.0
	right = float(info[3]) * 16.0
	kind = str(info[4])

func _ready() -> void:
	sprite = AnimatedSprite2D.new()
	var path: String = "rocky/Enemies/" + kind + ".png"
	var cell := Vector2i(16,16)
	var count: int = 5
	if kind == "snake":
		cell = Vector2i(32,32)
		count = 4
	elif kind == "cactus":
		cell = Vector2i(32,32)
		count = 6
	elif kind == "penguin":
		cell = Vector2i(32,32)
		count = 4
	elif kind == "fish":
		cell = Vector2i(32,16)
		count = 3
		speed = 45.0
	var t: Texture2D = Art.tex(path)
	cell.x = mini(cell.x,t.get_width())
	cell.y = mini(cell.y,t.get_height())
	count = mini(count,int(t.get_width()/cell.x))
	sprite.sprite_frames = Art.frames(path,cell,count)
	sprite.position.y = -float(cell.y)/2.0
	add_child(sprite)
	sprite.play("default")

func _physics_process(delta: float) -> void:
	if dead or not is_instance_valid(world.hero) or world.hero.frozen:
		return
	clock += delta
	position.x += speed * dir * delta
	if position.x >= right or position.x <= left:
		position.x = clampf(position.x,left,right)
		dir = -dir
	sprite.flip_h = dir < 0.0
	if kind == "fish":
		position.y = base_y + sin(clock * 2.0) * 12.0
	var p = world.hero
	if p.dying:
		return
	if p.can_hit(position):
		dead = true
		world.add_score(1)
		world.burst(position - Vector2(0,8),Color("ffe184"))
		queue_free()
		return
	if absf(p.position.x - position.x) < 13.0 and p.position.y > position.y - 21.0 and p.position.y < position.y + 11.0:
		if p.falling_speed > 35.0 and p.position.y <= position.y - 5.0 and not p.swim:
			dead = true
			p.bounce()
			world.add_score(1)
			world.burst(position - Vector2(0,8),Color("ffe184"))
			queue_free()
		else:
			p.hurt(signf(p.position.x - position.x) * 115.0)
