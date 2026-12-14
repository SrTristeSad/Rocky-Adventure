extends AnimatableBody2D

const Art = preload("res://scripts/art.gd")
var bounds: Vector2
var theme: String
var origin: Vector2
var travel: Vector2 = Vector2.ZERO
var period: float = 3.0
var age: float = 0.0
var powered: bool = true
var fragile: bool = false
var broken: bool = false
var crack: float = 0.0
var down: float = 0.0
var player
var collider: CollisionShape2D

func setup(rect: Rect2, biome: String, hero, weak: bool = false, shift: Vector2 = Vector2.ZERO, seconds: float = 3.0) -> void:
	position = rect.position
	origin = position
	bounds = rect.size
	theme = biome
	player = hero
	fragile = weak
	travel = shift
	period = seconds
	collision_layer = 1
	collision_mask = 2
	var s := RectangleShape2D.new()
	s.size = bounds
	collider = CollisionShape2D.new()
	collider.shape = s
	collider.position = bounds * 0.5
	# These platforms are one-way so the hero can jump through them from below.
	collider.one_way_collision = true
	collider.one_way_collision_margin = 2.0
	add_child(collider)

func _physics_process(delta: float) -> void:
	if powered:
		age += delta
	if travel != Vector2.ZERO and powered:
		position = origin + travel * (0.5 - 0.5 * cos(age * TAU / period))
	if fragile:
		if broken:
			down += delta
			if down >= 2.8:
				broken = false
				crack = 0.0
				visible = true
				collider.set_deferred("disabled", false)
		elif is_instance_valid(player) and player.is_on_floor() and absf(player.position.y - position.y) < 3.0 and player.position.x >= position.x - 4 and player.position.x <= position.x + bounds.x + 4:
			crack += delta
			if crack > 0.32:
				broken = true
				down = 0.0
				visible = false
				collider.set_deferred("disabled", true)
		queue_redraw()

func _draw() -> void:
	if broken:
		return
	var tiles: Texture2D = Art.tex("rocky/Tilesets/tileset_" + theme + ".png")
	var count: int = int(bounds.x / 16.0)
	for i in range(count):
		var src: Rect2 = Art.terrain_region(theme,i,0,count,1)
		draw_texture_rect_region(tiles, Rect2(i*16,0,16,16), src)
	if fragile:
		var color := Color(0.78,0.95,1.0,0.7)
		draw_line(Vector2(2,2), Vector2(bounds.x-2,2), color, 1.0)
		if crack > 0.05:
			draw_polyline(PackedVector2Array([Vector2(bounds.x/2,0),Vector2(bounds.x/2-3,6),Vector2(bounds.x/2+3,10),Vector2(bounds.x/2,15)]),Color("26324b"),1.0)
	else:
		draw_rect(Rect2(0,1,bounds.x,2),Color("f3c76a") if powered else Color("697680"))

func reset_platform() -> void:
	age = 0.0
	position = origin
	broken = false
	crack = 0.0
	down = 0.0
	visible = true
	collider.set_deferred("disabled",false)
	queue_redraw()
