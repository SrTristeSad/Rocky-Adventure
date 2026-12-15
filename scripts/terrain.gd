extends AnimatableBody2D

const Art = preload("res://scripts/art.gd")
const Mechanism = preload("res://scripts/mechanism_art.gd")
const Volcano = preload("res://scripts/volcano_art.gd")
const Mine = preload("res://scripts/mine_art.gd")
const Reef = preload("res://scripts/reef_art.gd")
const Ice = preload("res://scripts/ice_art.gd")
const Desert = preload("res://scripts/desert_art.gd")
const Fantasy = preload("res://scripts/fantasy_art.gd")
var bounds: Vector2
var theme: String
var volcanic: bool = false
var volcanic_masonry: bool = false
var mine: bool = false
var mine_masonry: bool = false
var reef: bool = false
var reef_masonry: bool = false
var frozen: bool = false
var ice_masonry: bool = false
var sandstone: bool = false
var temple: bool = false
var origin: Vector2
var travel: Vector2 = Vector2.ZERO
var period: float = 3.0
var age: float = 0.0
var powered: bool = true
var fragile: bool = false
var permanent_collapse: bool = false
var cascade_controlled: bool = false
const COLLAPSE_LOAD: float = 0.52
const DEBRIS_TIME: float = 0.95
var broken: bool = false
var crack: float = 0.0
var down: float = 0.0
var player
var collider: CollisionShape2D
var last_deck_visual: int = -1

func setup(rect: Rect2, biome: String, hero, weak: bool = false, shift: Vector2 = Vector2.ZERO, seconds: float = 3.0) -> void:
	position = rect.position
	origin = position
	bounds = rect.size
	theme = biome
	volcanic = biome=="lava"
	volcanic_masonry = volcanic and Volcano.masonry(hero.world.data)
	mine = biome=="dirt"
	mine_masonry = mine and Mine.masonry(hero.world.data)
	reef = biome=="water"
	reef_masonry = reef and Reef.masonry(hero.world.data)
	frozen = biome=="snow"
	ice_masonry = frozen and Ice.masonry(hero.world.data)
	sandstone = biome=="desert"
	temple = sandstone and Desert.masonry(hero.world.data)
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
		if permanent_collapse and is_instance_valid(player) and (player.frozen or player.dying or player.world.in_bonus):
			return
		if broken:
			advance_broken(delta)
		elif not cascade_controlled and is_loaded():
			crack += delta
			if crack >= (COLLAPSE_LOAD if permanent_collapse else 0.32):
				break_platform()
	refresh_deck()

func deck_visual() -> int:
	# Local geometry is unchanged by movement. Only these thresholds affect
	# the cached CanvasItem commands; moving the node updates its transform.
	var key: int = 1 if broken else 0
	if fragile:
		key |= 2
		if permanent_collapse:
			key |= 4
		if crack>0.05:
			key |= 8
		if permanent_collapse and crack>0.2:
			key |= 16
			if crack>0.4:
				key |= 32
	elif powered:
		key |= 64
	return key

func refresh_deck() -> bool:
	var key: int = deck_visual()
	if key==last_deck_visual and not (broken and permanent_collapse and visible):
		return false
	last_deck_visual = key
	queue_redraw()
	return true

func is_loaded() -> bool:
	if not is_instance_valid(player) or not player.is_on_floor():
		return false
	if permanent_collapse:
		for i in range(player.get_slide_collision_count()):
			var hit: KinematicCollision2D = player.get_slide_collision(i)
			if hit.get_collider() == self and hit.get_normal().y < -0.7:
				return true
		return false
	return absf(player.position.y-position.y)<3.0 and player.position.x>=position.x-4.0 and player.position.x<=position.x+bounds.x+4.0

func break_platform() -> void:
	if broken:
		return
	broken = true
	down = 0.0
	visible = permanent_collapse
	collider.set_deferred("disabled",true)
	refresh_deck()
	if permanent_collapse and is_instance_valid(player):
		var at: Vector2 = position+Vector2(bounds.x*0.5,4)
		var tint: Color = Color("e7aa71") if theme=="lava" else Color("b8e6f1")
		player.world.burst(at,tint)
		player.world.cue("crumble",at,2.2,tint)

func advance_broken(delta: float) -> void:
	down += delta
	if permanent_collapse:
		if down >= DEBRIS_TIME:
			visible = false
	elif down >= 2.8:
		broken = false
		crack = 0.0
		visible = true
		collider.set_deferred("disabled",false)

func draw_debris() -> void:
	var count: int = ceili(bounds.x/16.0)
	var alpha: float = clampf(1.0-maxf(0.0,down-0.55)/0.4,0.0,1.0)
	for i in range(count):
		var t: float = maxf(0.0,down-float(i%3)*0.04)
		var shift: Vector2 = Vector2(float(i%3-1)*12.0*t,200.0*t*t)
		var src: Rect2 = Mechanism.deck_region(theme,true,i,count)
		src.size.x = minf(16.0,bounds.x-i*16.0)
		draw_texture_rect_region(Art.tex(Mechanism.DECKS),Rect2(Vector2(i*16,0)+shift,Vector2(src.size.x,minf(16.0,bounds.y))),src,Color(1,1,1,alpha))

func _draw() -> void:
	if broken:
		if permanent_collapse and down<DEBRIS_TIME:
			draw_debris()
		return
	Mechanism.draw_deck(self,Rect2(Vector2.ZERO,bounds),theme,fragile)
	if fragile:
		var color := Color(0.93,0.62,0.36,0.8) if theme=="lava" else Color(0.78,0.95,1.0,0.7)
		draw_line(Vector2(2,2), Vector2(bounds.x-2,2), color, 1.0)
		if crack > 0.05:
			draw_polyline(PackedVector2Array([Vector2(bounds.x/2,0),Vector2(bounds.x/2-3,6),Vector2(bounds.x/2+3,10),Vector2(bounds.x/2,15)]),Color("26324b"),1.0)
		if permanent_collapse and crack>0.2:
			for i in range(int(bounds.x/16.0)):
				var xx: float = i*16.0+5.0
				draw_polyline(PackedVector2Array([Vector2(xx,1),Vector2(xx+3,5),Vector2(xx-2,10),Vector2(xx+2,15)]),Color("26324b"),1.0)
			if crack>0.4:
				draw_rect(Rect2(0,0,bounds.x,2),Color("f3bb74"))
	else:
		# Powered lifts show a lit inset; inactive ones keep their distinct metal rim.
		var lamp_width: float = minf(6.0,bounds.x)
		draw_rect(Rect2((bounds.x-lamp_width)*0.5,5,lamp_width,2),Color("f3c76a") if powered else Color("697680"))

func reset_platform() -> void:
	age = 0.0
	position = origin
	broken = false
	crack = 0.0
	down = 0.0
	visible = true
	collider.set_deferred("disabled",false)
	last_deck_visual = -1
	refresh_deck()
