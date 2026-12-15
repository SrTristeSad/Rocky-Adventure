extends Control
const TouchInput = preload("res://scripts/touch_input.gd")
const DESIGN := Vector2(480,270)
const PAD := Rect2(6,142,128,116)
const PAD_CENTER := Vector2(70,200)
const MOUSE_FINGER: int = -100
const BUTTONS: Dictionary = {
	"interact":Rect2(316,160,46,44),
	"defend":Rect2(366,160,50,44),
	"roll":Rect2(420,160,52,44),
	"grapple":Rect2(316,208,46,44),
	"attack":Rect2(366,208,50,44),
	"jump":Rect2(420,208,52,44),
	"module":Rect2(374,76,48,34),
	"pause":Rect2(426,76,46,34)
}
const LABELS: Dictionary = {"interact":"USAR","defend":"DEFESA","roll":"ESQUIVA","grapple":"GANCHO","attack":"ATAQUE","jump":"PULO","module":"ITEM","pause":"PAUSA"}
const TINTS: Dictionary = {"interact":Color("acd9bc"),"defend":Color("93c7e6"),"roll":Color("c6b5dd"),"grapple":Color("c4d9d9"),"attack":Color("e5ad82"),"jump":Color("e5d18d"),"module":Color("b9d0aa"),"pause":Color("d5dfdd")}
const PAD_RECTS: Dictionary = {"up":Rect2(52,146,36,36),"left":Rect2(16,182,36,36),"right":Rect2(88,182,36,36),"down":Rect2(52,218,36,36)}
const PAD_ARROWS: Dictionary = {"up":Vector2.UP,"left":Vector2.LEFT,"right":Vector2.RIGHT,"down":Vector2.DOWN}
var game
var enabled: bool = false
# Each finger owns one button or the direction pad until released.
# Two fingers on the same action are reference-counted by the union below.
var fingers: Dictionary = {}
var held: Dictionary = {}

func setup(owner_game) -> void:
	game = owner_game

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(false)
	hide()

func configure(value: bool) -> void:
	if not value:
		release_all()
	enabled = value
	visible = value
	set_process_input(value)
	queue_redraw()

func accepting() -> bool:
	return enabled and is_instance_valid(game) and game.state=="play" and is_instance_valid(game.world) and is_instance_valid(game.world.hero) and not game.world.hero.frozen and not game.world.hero.dying and not game.world.won

func available(action: String) -> bool:
	if not is_instance_valid(game) or not is_instance_valid(game.world) or not is_instance_valid(game.world.hero):
		return false
	var w = game.world
	match action:
		"defend","roll": return w.hero.knight
		"grapple": return not w.in_bonus and not w.anchors.is_empty()
		"interact": return w.interaction_available() if bool(w.data.get("adventure",false)) else (not w.bonus.is_empty() or (not w.in_bonus and (not w.mine_carts.carts.is_empty() or not w.steam_vents.vents.is_empty())))
		"module": return w.module_id!="none" and not w.module_used
	return true

func design_position(viewport_position: Vector2) -> Vector2:
	if size.x<=0.0 or size.y<=0.0:
		return viewport_position
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse()*viewport_position
	return local*DESIGN/size

func action_at(at: Vector2) -> String:
	for key in BUTTONS:
		var action: String = str(key)
		var rect: Rect2 = BUTTONS[action]
		if rect.has_point(at) and available(action):
			return action
	return ""

func direction_actions(at: Vector2) -> Array[String]:
	var result: Array[String] = []
	if not PAD.grow(16.0).has_point(at):
		return result
	var offset: Vector2 = at-PAD_CENTER
	if offset.length()<11.0:
		return result
	var normal: Vector2 = offset.normalized()
	if absf(normal.x)>=0.45:
		result.append("right" if normal.x>0.0 else "left")
	if absf(normal.y)>=0.45:
		result.append("down" if normal.y>0.0 else "up")
	return result

func update_actions() -> void:
	var next: Dictionary = {}
	for finger in fingers.values():
		for action in finger["actions"]:
			next[action] = true
	for action in TouchInput.ACTIONS:
		var id: StringName = TouchInput.virtual_action(action)
		if next.has(action) and not held.has(action):
			Input.action_press(id)
		elif held.has(action) and not next.has(action):
			Input.action_release(id)
	held = next
	queue_redraw()

func release_all() -> void:
	for action in held:
		Input.action_release(TouchInput.virtual_action(str(action)))
	fingers.clear()
	held.clear()
	queue_redraw()

func finger_down(index: int, at: Vector2) -> void:
	if not accepting() or fingers.has(index):
		return
	if PAD.has_point(at):
		fingers[index] = {"owner":"pad","actions":direction_actions(at),"inside":true}
	else:
		var action: String = action_at(at)
		if action.is_empty():
			return
		var actions: Array[String] = []
		if TouchInput.ACTIONS.has(action):
			actions.append(action)
		fingers[index] = {"owner":action,"actions":actions,"inside":true}
	update_actions()

func finger_drag(index: int, at: Vector2) -> void:
	if not accepting() or not fingers.has(index):
		return
	var finger: Dictionary = fingers[index]
	var owner: String = finger["owner"]
	if owner=="pad":
		finger["actions"] = direction_actions(at)
	else:
		var rect: Rect2 = BUTTONS[owner]
		var inside: bool = rect.grow(8.0).has_point(at) and available(owner)
		var actions: Array[String] = []
		if inside and TouchInput.ACTIONS.has(owner):
			actions.append(owner)
		finger["inside"] = inside
		finger["actions"] = actions
	update_actions()

func finger_up(index: int, at: Vector2, canceled: bool = false) -> void:
	if not fingers.has(index):
		return
	var owner: String = fingers[index]["owner"]
	fingers.erase(index)
	update_actions()
	if canceled or not accepting() or owner not in ["module","pause"]:
		return
	var rect: Rect2 = BUTTONS[owner]
	if not rect.grow(8.0).has_point(at) or not available(owner):
		return
	# Invoke menus only on release so this same touch cannot click a new menu.
	if owner=="pause":
		game.pause_game.call_deferred()
	else:
		game.activate_module.call_deferred()

func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		var at: Vector2 = design_position(event.position)
		if event.canceled or not event.pressed:
			finger_up(event.index,at,event.canceled)
		else:
			finger_down(event.index,at)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		finger_drag(event.index,design_position(event.position))
		get_viewport().set_input_as_handled()
	# Desktop preview supports a real mouse without processing its touch emulation.
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=-1:
		var at: Vector2 = design_position(event.position)
		if event.pressed:
			finger_down(MOUSE_FINGER,at)
		else:
			finger_up(MOUSE_FINGER,at)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device!=-1 and fingers.has(MOUSE_FINGER):
		if event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			finger_drag(MOUSE_FINGER,design_position(event.position))
		else:
			finger_up(MOUSE_FINGER,design_position(event.position),true)
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if not enabled:
		return
	if not accepting() and not fingers.is_empty():
		release_all()
	elif accepting():
		var changed: bool = false
		for index in fingers.keys():
			var owner: String = fingers[index]["owner"]
			if owner!="pad" and not available(owner):
				fingers.erase(index)
				changed = true
		if changed:
			update_actions()
	# Contextual actions can appear after entering/leaving a bonus room.
	queue_redraw()

func _exit_tree() -> void:
	release_all()

func button_pressed(action: String) -> bool:
	if held.has(action):
		return true
	for finger in fingers.values():
		if finger["owner"]==action and bool(finger["inside"]):
			return true
	return false

func face(rect: Rect2, tint: Color, down: bool, usable: bool = true) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(tint.darkened(0.60),0.82) if down else Color(0.09,0.15,0.19,0.60 if usable else 0.30)
	box.border_color = Color(tint,0.96 if down else (0.64 if usable else 0.30))
	box.set_border_width_all(2 if down else 1)
	box.set_corner_radius_all(6)
	draw_style_box(box,rect)

func centered(value: String, at: Vector2, font_size: int, tint: Color) -> void:
	var width: float = ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(ThemeDB.fallback_font,at-Vector2(width*0.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)

func glyph(action: String, center: Vector2, tint: Color) -> void:
	match action:
		"attack":
			draw_line(center+Vector2(-5,5),center+Vector2(5,-6),tint,3.0)
			draw_line(center+Vector2(-7,0),center+Vector2(0,7),tint,2.0)
		"jump":
			draw_polyline(PackedVector2Array([center+Vector2(-6,1),center+Vector2(0,-5),center+Vector2(6,1)]),tint,2.0)
			draw_line(center+Vector2(0,-5),center+Vector2(0,7),tint,2.0)
		"defend":
			draw_polyline(PackedVector2Array([center+Vector2(-6,-6),center+Vector2(6,-6),center+Vector2(5,2),center+Vector2(0,7),center+Vector2(-5,2),center+Vector2(-6,-6)]),tint,2.0)
		"roll":
			draw_arc(center,6.0,-2.5,2.2,18,tint,2.0)
			draw_colored_polygon(PackedVector2Array([center+Vector2(-7,-4),center+Vector2(-1,-7),center+Vector2(-2,-1)]),tint)
		"grapple":
			draw_arc(center+Vector2(2,-2),5.0,0.0,TAU,16,tint,2.0)
			draw_line(center+Vector2(-1,2),center+Vector2(-7,8),tint,2.0)
		"interact":
			draw_rect(Rect2(center-Vector2(5,7),Vector2(10,14)),tint,false,2.0)
			draw_circle(center+Vector2(2,0),1.5,tint)
		"module":
			draw_rect(Rect2(center-Vector2(6,5),Vector2(12,10)),tint,false,2.0)
			draw_line(center-Vector2(3,0),center+Vector2(3,0),tint,2.0)
		"pause":
			draw_rect(Rect2(center+Vector2(-5,-6),Vector2(3,12)),tint)
			draw_rect(Rect2(center+Vector2(2,-6),Vector2(3,12)),tint)

func _draw() -> void:
	if not enabled or size.x<1.0 or size.y<1.0:
		return
	draw_set_transform(Vector2.ZERO,0.0,size/DESIGN)
	var pad_tint := Color("d0dedb")
	draw_circle(PAD_CENTER,19.0,Color(0.09,0.15,0.19,0.42))
	for action in PAD_RECTS:
		var rect: Rect2 = PAD_RECTS[action]
		var arrow: Vector2 = PAD_ARROWS[action]
		face(rect,pad_tint,held.has(action))
		var c: Vector2 = rect.get_center()
		var side: Vector2 = arrow.orthogonal()
		draw_colored_polygon(PackedVector2Array([c+arrow*8,c-arrow*5+side*6,c-arrow*5-side*6]),pad_tint)
	for key in BUTTONS:
		var action: String = str(key)
		if not available(action):
			continue
		var rect: Rect2 = BUTTONS[action]
		var tint: Color = TINTS[action]
		face(rect,tint,button_pressed(action))
		glyph(action,rect.get_center()-Vector2(0,7),tint)
		centered(LABELS[action],Vector2(rect.get_center().x,rect.end.y-6),9,tint)
