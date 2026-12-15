extends "res://scripts/world.gd"

signal back_requested
signal rested
signal dungeon_progress_changed
const DungeonArt = preload("res://scripts/adventure/dungeon_art.gd")
const Skeleton = preload("res://scripts/adventure/skeleton.gd")
const HABITAT = preload("res://assets/fantasy/forest_habitat.png")
var back_enabled: bool = false
var door_requested: bool = false

func is_dungeon() -> bool:
	return str(data.get("theme",""))=="dungeon"

func art_ready() -> bool:
	return DungeonArt.ready() if is_dungeon() else fantasy_forest

func interaction_hint() -> String:
	if not is_instance_valid(hero):
		return ""
	if is_dungeon():
		if data.has("chest") and not has_key and hero.position.distance_to(point(data["chest"]))<30.0:
			return "Abrir baú: V / USAR"
		if data.has("gate") and not gate_open and absf(hero.position.x-area(data["gate"]).get_center().x)<36.0:
			return "Usar chave: V / USAR" if has_key else "Portão trancado: V / USAR"
	if (bool(data.get("rest_enabled",false)) or not data.get("shelters",[]).is_empty()) and hero.position.distance_to(point(data["rest"]))<32.0:
		return "Descanse: V / USAR"
	return ""

func interaction_available() -> bool:
	return not interaction_hint().is_empty()

func try_interact() -> bool:
	if not interaction_available() or won or respawning or hero.frozen or hero.dying:
		return false
	if is_dungeon() and data.has("gate"):
		if data.has("chest") and not has_key and hero.position.distance_to(point(data["chest"]))<30.0:
			has_key = true
			capture_checkpoint()
			announce("Você encontrou a chave no baú.")
			cue("confirm",point(data["chest"]))
			dungeon_progress_changed.emit()
		elif has_key:
			door_requested = true
			update_gate()
			capture_checkpoint()
			dungeon_progress_changed.emit()
		else:
			announce("A fechadura precisa de uma chave.")
		return true
	hero.hp = 3
	hero.guard_energy = 1.0
	checkpoint = point(data["rest"])
	capture_checkpoint()
	announce("Você descansou na galeria." if is_dungeon() else "Você descansou no abrigo.")
	rested.emit()
	return true

func spawn_enemies() -> void:
	if not is_dungeon():
		super.spawn_enemies()
		return
	var list: Array = data.get("enemies",[])
	for i in range(list.size()):
		if defeated.has(i):
			continue
		var enemy = Skeleton.new()
		enemy.setup(list[i],self)
		enemy.enemy_id = i
		enemy.z_index = 2
		add_child(enemy)
		enemy_nodes.append(enemy)

func update_gate() -> void:
	if is_dungeon() and (not has_key or not door_requested):
		return
	super.update_gate()

func _ready() -> void:
	super._ready()
	# No legacy scenery landmarks, even though the old renderer is still archived.
	scenery.placements.clear()
	if is_dungeon():
		body_for(area(data["ceiling"]))
		for deck in data.get("gallery",[]):
			var rect: Rect2 = area(deck)
			ground_rects.append(rect)
			body_for(rect,true)
		if data.has("gate"):
			has_key = bool(data.get("saved_key",false))
			door_requested = has_key and bool(data.get("saved_gate",false))
			update_gate()
		capture_checkpoint()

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
	if TouchInput.just_pressed("interact"):
		try_interact()
	if back_enabled and hero.position.x < 20.0 and hero.is_on_floor():
		won = true
		hero.frozen = true
		back_requested.emit()

func _draw() -> void:
	if data.is_empty() or not art_ready():
		return
	var center: Vector2 = hero.camera.get_screen_center_position() if is_instance_valid(hero) else Vector2(240,135)
	var view := Rect2(center-Vector2(264,159),Vector2(528,318))
	if is_dungeon():
		DungeonArt.draw_world(self,view)
		return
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
	if bool(data.get("dungeon_entrance",false)):
		DungeonArt.entrance(self,point(data["goal"]))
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
