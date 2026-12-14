extends Control

const Art = preload("res://scripts/art.gd")
const MAP_SIZE := Vector2(480,270)
# A diamond in each region: complete both branches to open its last two stages.
const LINKS: Array = [[0,1],[0,2],[1,3],[2,3],[3,4]]
const POSITIONS: Array = [
	[Vector2(55,135),Vector2(151,79),Vector2(151,191),Vector2(282,135),Vector2(415,135)],
	[Vector2(58,158),Vector2(143,82),Vector2(188,188),Vector2(300,120),Vector2(420,81)],
	[Vector2(57,187),Vector2(141,118),Vector2(169,195),Vector2(287,102),Vector2(417,69)],
	[Vector2(55,83),Vector2(146,72),Vector2(151,185),Vector2(296,163),Vector2(414,86)],
	[Vector2(57,74),Vector2(148,104),Vector2(148,191),Vector2(285,167),Vector2(418,112)],
	[Vector2(57,182),Vector2(158,79),Vector2(165,194),Vector2(286,132),Vector2(418,92)]
]
const NAMES: Array[String] = ["FLORESTA","DESERTO","GELO","COSTA","MINAS","FORTALEZA"]
const COLORS: Array[Color] = [Color("70bb78"),Color("d4a557"),Color("9fd1e2"),Color("6fb9cd"),Color("b49cc4"),Color("df7857")]
const ENTER_RECT := Rect2(371,240,98,23)
const TOP_RECT := Rect2(12,24,456,23)
const SHOP_RECT := Rect2(322,3,87,19)
var game
var region: int = 0
var selected: int = 0
var cursor: Vector2
var travel: Array[Vector2] = []
var clock: float = 0.0
var notice: float = 0.0

func setup(owner_game, index: int) -> void:
	game = owner_game
	region = clampi(int(index/5),0,5)
	selected = index%5
	cursor = points()[selected]

func points() -> Array:
	return POSITIONS[region]

func stage_index(local: int) -> int:
	return region*5+local

func route(a: int, b: int) -> Array[Vector2]:
	var p: Vector2 = points()[a]
	var q: Vector2 = points()[b]
	var middle: float = roundf((p.x+q.x)/2.0)
	return [p,Vector2(middle,p.y),Vector2(middle,q.y),q]

func change_region(next: int) -> void:
	if next < 0 or next >= 6 or next == region:
		return
	region = next
	selected = 0
	for i in range(5):
		if game.map_available(stage_index(i)) and not game.records.has(str(stage_index(i))):
			selected = i
			break
	travel.clear()
	cursor = points()[selected]
	notice = 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(delta: float) -> void:
	clock += delta
	notice = maxf(0.0,notice-delta)
	if not travel.is_empty():
		cursor = cursor.move_toward(travel[0],delta*255.0)
		if cursor.distance_squared_to(travel[0]) < 0.25:
			cursor = travel.pop_front()
	queue_redraw()

func choose(index: int) -> void:
	if index == selected or not travel.is_empty():
		return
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
		var path: Array[Vector2] = route(chain[step],chain[step+1])
		for j in range(1,path.size()):
			travel.append(path[j])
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
		var offset: Vector2 = points()[index]-points()[selected]
		var score: float = offset.normalized().dot(direction)
		if score > best_score:
			best = index
			best_score = score
	if best >= 0:
		choose(best)

func enter_level() -> void:
	if not travel.is_empty():
		return
	if game.map_available(stage_index(selected)):
		game.call_deferred("start_level",stage_index(selected))
	else:
		notice = 1.8

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("module"):
		if not event.is_echo() and travel.is_empty():
			game.call_deferred("open_workshop",stage_index(selected))
	elif event.is_action_pressed("region_prev"):
		change_region(region-1)
	elif event.is_action_pressed("region_next"):
		change_region(region+1)
	elif event.is_action_pressed("left"):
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
		if SHOP_RECT.has_point(p):
			if travel.is_empty():
				game.call_deferred("open_workshop",stage_index(selected))
		elif ENTER_RECT.has_point(p):
			enter_level()
		elif TOP_RECT.has_point(p):
			change_region(clampi(int((p.x-TOP_RECT.position.x)/76.0),0,5))
		else:
			for i in range(5):
				if p.distance_to(points()[i]) < 23.0:
					if selected == i:
						enter_level()
					else:
						choose(i)
					break
		accept_event()

func text_at(value: String, at: Vector2, font_size: int, color: Color = Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,at+Vector2(1,1),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("172737"))
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func centered(value: String, at: Vector2, font_size: int, color: Color = Color.WHITE) -> void:
	var w: float = ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	text_at(value,at-Vector2(w/2.0,0),font_size,color)

func _draw() -> void:
	if not is_instance_valid(game) or size.x < 1.0 or size.y < 1.0:
		return
	draw_set_transform(Vector2.ZERO,0.0,size/MAP_SIZE)
	draw_texture_rect(Art.tex("ui/region_%02d.png" % (region+1)),Rect2(Vector2.ZERO,MAP_SIZE),false)
	# Top strip also acts as a region selector. All six regions lead to the core.
	text_at("ROCKY / %s  ·  RECUPERE O NÚCLEO" % NAMES[region],Vector2(12,17),12,Color("f4dc9f"))
	text_at("%02d/30" % game.records.size(),Vector2(420,17),12,Color("a7e2c5"))
	draw_rect(SHOP_RECT,Color("405b66"))
	draw_rect(SHOP_RECT,Color("96b9bd"),false,1.0)
	centered("B OFICINA",SHOP_RECT.get_center()+Vector2(0,4),10,Color("ffdd96"))
	for i in range(6):
		var completed: int = 0
		for j in range(5):
			if game.records.has(str(i*5+j)):
				completed += 1
		var r := Rect2(12+i*76,24,72,22)
		var tint: Color = COLORS[i] if game.map_available(i*5) else Color("69717b")
		draw_rect(r,Color("243541"))
		draw_rect(r,tint if i == region else tint.darkened(0.4),false,2.0)
		centered("%d  %d/5" % [i+1,completed],r.get_center()+Vector2(0,4),12,tint)
	for link in LINKS:
		var path: Array[Vector2] = route(link[0],link[1])
		draw_polyline(PackedVector2Array(path),Color("29363e"),12.0)
		draw_polyline(PackedVector2Array(path),Color("a68459"),8.0)
		draw_polyline(PackedVector2Array(path),Color("e4c58c"),4.0)
	for i in range(5):
		var p: Vector2 = points()[i]
		var index: int = stage_index(i)
		var available: bool = game.map_available(index)
		var complete: bool = game.records.has(str(index))
		var tint: Color = Color("72cba2") if complete else (Color("e8b865") if available else Color("6c7783"))
		var marker := Rect2(p-Vector2(14,14),Vector2(28,28))
		if i == 4 and available and not complete:
			tint = Color("da885e")
		draw_rect(marker,Color("182c38"))
		draw_rect(marker.grow(-2),tint)
		draw_rect(Rect2(p-Vector2(10,10),Vector2(20,3)),tint.lightened(0.25))
		centered(str(i+1),p+Vector2(0,5),14,Color("162938"))
		if complete:
			for j in range(clampi(int(game.records[str(index)].get("gems",0)),0,3)):
				draw_rect(Rect2(p+Vector2(-7+j*6,16),Vector2(4,4)),Color("f4df9b"))
			if bool(game.records[str(index)].get("treasure",false)):
				draw_texture_rect_region(Art.tex("rocky/Objects/treasure_chest.png"),Rect2(p+Vector2(-23,-23),Vector2(16,16)),Rect2(96,0,32,32))
			if int(game.records[str(index)].get("medals",1)) == 3:
				draw_circle(p+Vector2(13,-13),5.0,Color("ffd77e"))
				draw_circle(p+Vector2(13,-13),2.0,Color("fff3c0"))
		elif not available:
			draw_texture_rect_region(Art.tex("rocky/Objects/lock.png"),Rect2(p+Vector2(8,-19),Vector2(12,12)),Rect2(0,0,16,16))
		if i == 4:
			centered("NÚCLEO" if region == 5 else "CHEFE",p+Vector2(0,28),10,Color("f5e1af"))
	var target: Vector2 = points()[selected]
	draw_rect(Rect2(target-Vector2(16,16),Vector2(32,32)),Color("f9ebad"),false,2.0)
	var frame: int = int(clock*7.0)%5
	# Keep the marker visible even on the highest route.
	var avatar_at: Vector2 = cursor-Vector2(13,46) if cursor.y > 99 else cursor+Vector2(-13,15)
	draw_texture_rect_region(Art.tex("bot/idle.png"),Rect2(avatar_at,Vector2(26,34)),Rect2(54,frame*39+2,26,34))
	var stage: int = stage_index(selected)
	var level: Dictionary = game.level_data(stage)
	draw_rect(Rect2(0,224,480,46),Color("182735"))
	text_at("%d-%d  %s" % [region+1,selected+1,str(level.get("name",""))],Vector2(12,239),13,Color("f4dc9f"))
	var message: String = str(level.get("objective","")) if game.map_available(stage) else game.map_requirement(stage)
	if notice > 0.0:
		message = "Bloqueada: " + game.map_requirement(stage)
	text_at(message,Vector2(12,254),11,Color("c8d9df"))
	text_at("Q/E regiões   •   Setas caminhos",Vector2(12,265),9,Color("8da9b1"))
	text_at("Baús %02d/12  |  $%d" % [game.treasures_found(),game.wallet()],Vector2(245,265),9,Color("f4dc9f"))
	draw_rect(ENTER_RECT,Color("496c65") if game.map_available(stage) else Color("3c4653"))
	draw_rect(ENTER_RECT,Color("89bfa9") if game.map_available(stage) else Color("657181"),false,1.0)
	centered("ENTRAR" if game.map_available(stage) else "BLOQUEADO",Vector2(420,255),12,Color("f5e3b9"))
