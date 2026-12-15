extends "res://scripts/world.gd"

signal back_requested
signal rested
const HABITAT = preload("res://assets/fantasy/forest_habitat.png")
var back_enabled: bool = false

func interaction_available() -> bool:
	if not is_instance_valid(hero) or data.get("shelters",[]).is_empty():
		return false
	return hero.position.distance_to(point(data["rest"])) < 32.0

func _ready() -> void:
	super._ready()
	# No legacy scenery landmarks, even though the old renderer is still archived.
	scenery.placements.clear()

func respawn() -> void:
	# Exploration does not consume a finite stock of lives.
	attempts = maxi(attempts,2)
	super.respawn()

func restore_checkpoint() -> void:
	super.restore_checkpoint()
	announce("De volta ao local de descanso.")

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if won or respawning or not is_instance_valid(hero) or hero.frozen or hero.dying:
		return
	if interaction_available() and TouchInput.just_pressed("interact"):
		hero.hp = 3
		hero.guard_energy = 1.0
		checkpoint = point(data["rest"])
		capture_checkpoint()
		announce("Você descansou no abrigo.")
		rested.emit()
	if back_enabled and hero.position.x < 20.0 and hero.is_on_floor():
		won = true
		hero.frozen = true
		back_requested.emit()

func _draw() -> void:
	if data.is_empty() or not fantasy_forest:
		return
	var center: Vector2 = hero.camera.get_screen_center_position() if is_instance_valid(hero) else Vector2(240,135)
	var view := Rect2(center-Vector2(264,159),Vector2(528,318))
	draw_rect(view,Color("a6dbd9"))
	Fantasy.background(self,center)
	# A sparse background tree line is tied to the authored forest placements.
	for item in data.get("decor",[]):
		var at: Vector2 = point(item)
		if not view.grow(150.0).has_point(at) or int(item[2])>2:
			continue
		Fantasy.prop(self,at+Vector2(-18,-8),2,float(item[3])*0.8,Color(0.66,0.78,0.68,0.62))
	for item in data.get("decor",[]):
		var at: Vector2 = point(item)
		if view.grow(150.0).has_point(at):
			Fantasy.prop(self,at,int(item[2]),float(item[3]))
	for item in data.get("shelters",[]):
		var at: Vector2 = point(item)
		if view.grow(112.0).has_point(at):
			draw_texture_rect_region(HABITAT,Rect2(at-Vector2(56,80),Vector2(112,80)),Rect2(0,16,112,80))
	for item in data.get("hives",[]):
		var at: Vector2 = point(item)
		if view.grow(48.0).has_point(at):
			draw_texture_rect_region(HABITAT,Rect2(at-Vector2(16,24),Vector2(32,48)),Rect2(128,32,32,48))
	var tiles: Texture2D = Fantasy.texture("forest_tiles")
	for r in ground_rects:
		if not r.intersects(view):
			continue
		var cols: int = int(r.size.x/T)
		var rows: int = int(r.size.y/T)
		draw_rect(Rect2(r.position+Vector2(0,7),r.size-Vector2(0,7)).intersection(view),Color("302e24"))
		var xs: Vector2i = RenderWindow.columns(r,view)
		var ys: Vector2i = RenderWindow.rows(r,view,rows)
		for x in range(xs.x,xs.y):
			for y in range(ys.x,ys.y):
				draw_texture_rect_region(tiles,Rect2(r.position+Vector2(x*T,y*T),Vector2(T,T)),Fantasy.tile(x,y,cols,rows))
	for particle in particles:
		draw_circle(particle["p"],1.0,particle["c"])
