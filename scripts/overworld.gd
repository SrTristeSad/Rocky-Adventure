extends Control

# Coordinates in the map's 480 x 270 reference viewport.
const Art = preload("res://scripts/art.gd")
const MAP_SIZE := Vector2(480,270)
const POINTS: Array[Vector2] = [Vector2(70,128),Vector2(164,190),Vector2(164,64),Vector2(302,190),Vector2(302,64),Vector2(414,128)]
const LINKS: Array = [[0,1],[0,2],[1,3],[2,4],[3,5],[4,5]]
const ROUTES: Array = [
	[Vector2(70,128),Vector2(98,128),Vector2(98,190),Vector2(164,190)],
	[Vector2(70,128),Vector2(98,128),Vector2(98,64),Vector2(164,64)],
	[Vector2(164,190),Vector2(302,190)],
	[Vector2(164,64),Vector2(302,64)],
	[Vector2(302,190),Vector2(366,190),Vector2(366,128),Vector2(414,128)],
	[Vector2(302,64),Vector2(366,64),Vector2(366,128),Vector2(414,128)]
]
const BIOMES: Array[String] = ["BOSQUE","DESERTO","GELO","RUÍNAS","MINA","FORJA"]
const DETAILS: Array[String] = ["Rotas altas e saltos","Rajadas e projéteis","Gelo e plataformas frágeis","Mergulho e tubarões","Mecanismos e armadilhas","Guardião da forja"]
const ENTER_RECT := Rect2(368,234,100,26)
var game
var selected: int = 0
var cursor: Vector2
var travel: Array[Vector2] = []
var clock: float = 0.0
var notice: float = 0.0

func setup(owner_game, index: int) -> void:
	game = owner_game
	selected = clampi(index,0,POINTS.size()-1)
	cursor = POINTS[selected]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(delta: float) -> void:
	clock += delta
	notice = maxf(0.0,notice-delta)
	if not travel.is_empty():
		cursor = cursor.move_toward(travel[0],delta*205.0)
		if cursor.distance_squared_to(travel[0]) < 0.25:
			cursor = travel.pop_front()
	queue_redraw()

func choose(index: int) -> void:
	if index == selected or not travel.is_empty():
		return
	# Find a path through the junctions, so the avatar stays on the roads.
	var queue: Array[int] = [selected]
	var parent: Dictionary = {}
	parent[selected] = -1
	while not queue.is_empty() and not parent.has(index):
		var node: int = queue.pop_front()
		for link in LINKS:
			if node not in link:
				continue
			var other: int = link[1] if node == link[0] else link[0]
			if not parent.has(other):
				parent[other] = node
				queue.append(other)
	if not parent.has(index):
		return
	var chain: Array[int] = [index]
	while chain[0] != selected:
		chain.push_front(int(parent[chain[0]]))
	for step in range(chain.size()-1):
		for i in range(LINKS.size()):
			var link: Array = LINKS[i]
			if chain[step] in link and chain[step+1] in link:
				var route: Array = ROUTES[i].duplicate()
				if link[0] != chain[step]:
					route.reverse()
				for j in range(1,route.size()):
					travel.append(route[j])
				break
	selected = index
	notice = 0.0

func move_selection(direction: Vector2) -> void:
	if not travel.is_empty():
		return
	var best: int = -1
	var best_score: float = 0.1
	for link in LINKS:
		if selected not in link:
			continue
		var index: int = link[1] if selected == link[0] else link[0]
		var offset: Vector2 = POINTS[index]-POINTS[selected]
		var score: float = offset.normalized().dot(direction)
		if score > best_score:
			best = index
			best_score = score
	if best >= 0:
		choose(best)

func enter_level() -> void:
	if not travel.is_empty():
		return
	if game.map_available(selected):
		game.call_deferred("start_level",selected)
	else:
		notice = 1.8

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("left"):
		move_selection(Vector2.LEFT)
	elif event.is_action_pressed("right"):
		move_selection(Vector2.RIGHT)
	elif event.is_action_pressed("up"):
		move_selection(Vector2.UP)
	elif event.is_action_pressed("down"):
		move_selection(Vector2.DOWN)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("jump"):
		enter_level()
	else:
		return
	get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position * MAP_SIZE / size
		if ENTER_RECT.has_point(p):
			enter_level()
		else:
			for i in range(POINTS.size()):
				if p.distance_to(POINTS[i]) < 22.0:
					if selected == i:
						enter_level()
					else:
						choose(i)
					break
		accept_event()

func text_at(value: String, at: Vector2, font_size: int, color: Color = Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,at+Vector2(1,1),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("172737"))
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func _draw() -> void:
	if not is_instance_valid(game) or size.x < 1.0 or size.y < 1.0:
		return
	draw_set_transform(Vector2.ZERO,0.0,size/MAP_SIZE)
	draw_texture_rect(Art.tex("ui/overworld.png"),Rect2(Vector2.ZERO,MAP_SIZE),false)
	text_at("ROCKY ADVENTURE  /  ILHA 01",Vector2(12,19),14,Color("f4dc9f"))
	text_at("%d / 6" % game.records.size(),Vector2(424,19),13,Color("a7e2c5"))
	for i in range(POINTS.size()):
		var p: Vector2 = POINTS[i]
		var available: bool = game.map_available(i)
		var complete: bool = game.records.has(str(i))
		var tint: Color = Color("72cba2") if complete else (Color("e8b865") if available else Color("6c7783"))
		draw_rect(Rect2(p-Vector2(12,12),Vector2(24,24)),Color("182c38"))
		draw_rect(Rect2(p-Vector2(10,10),Vector2(20,20)),tint)
		draw_rect(Rect2(p-Vector2(8,8),Vector2(16,3)),tint.lightened(0.25))
		text_at(str(i+1),p+Vector2(-4,5),14,Color("162938"))
		if complete:
			for j in range(int(game.records[str(i)].get("gems",0))):
				draw_rect(Rect2(p+Vector2(-7+j*6,14),Vector2(4,4)),Color("f4df9b"))
		elif not available:
			draw_texture_rect_region(Art.tex("rocky/Objects/lock.png"),Rect2(p+Vector2(6,-18),Vector2(12,12)),Rect2(0,0,16,16))
		var label_width: float = ThemeDB.fallback_font.get_string_size(BIOMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		text_at(BIOMES[i],p+Vector2(-label_width*0.5,27),10,Color("f5e1af"))
	var target: Vector2 = POINTS[selected]
	draw_rect(Rect2(target-Vector2(14,14),Vector2(28,28)),Color("f9ebad"),false,2.0)
	var frame: int = int(clock*7.0)%5
	var avatar_at: Vector2 = cursor-Vector2(13,45) if cursor.y >= 85.0 else cursor+Vector2(-39,-17)
	draw_texture_rect_region(Art.tex("bot/idle.png"),Rect2(avatar_at,Vector2(26,34)),Rect2(54,frame*39+2,26,34))
	text_at("%02d  %s" % [selected+1,str(game.level_data(selected)["name"])],Vector2(12,243),14,Color("f4dc9f"))
	var message: String = DETAILS[selected] if game.map_available(selected) else game.map_requirement(selected)
	if notice > 0.0:
		message = "Fase bloqueada: " + game.map_requirement(selected)
	text_at(message,Vector2(12,258),11,Color("c8d9df"))
	draw_rect(ENTER_RECT,Color("496c65") if game.map_available(selected) else Color("3c4653"))
	draw_rect(ENTER_RECT,Color("89bfa9") if game.map_available(selected) else Color("657181"),false,1.0)
	text_at("ENTRAR" if game.map_available(selected) else "BLOQUEADO",Vector2(381 if game.map_available(selected) else 373,251),12,Color("f5e3b9"))
