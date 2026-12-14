extends Node2D

const World = preload("res://scripts/world.gd")
const SAVE: String = "user://rocky_progress.cfg"
const LEVELS: int = 6
var world
var current: int = 0
var unlocked: int = 0
var records: Dictionary = {}
var layer: CanvasLayer
var root: Control
var hud: Label
var hint: Label
var toast: Label
var chain_indicator: ColorRect
var overlay: Control
var state: String = "menu"

func _ready() -> void:
	install_input()
	load_progress()
	layer = CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	show_menu()

func bind_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var e := InputEventKey.new()
		e.physical_keycode = key
		InputMap.action_add_event(action,e)

func install_input() -> void:
	bind_key("left",[KEY_A,KEY_LEFT])
	bind_key("right",[KEY_D,KEY_RIGHT])
	bind_key("up",[KEY_W,KEY_UP])
	bind_key("down",[KEY_S,KEY_DOWN])
	bind_key("jump",[KEY_SPACE,KEY_Z])
	bind_key("restart",[KEY_R])
	bind_key("attack",[KEY_X,KEY_J])
	for a in ["left","right","up","down","jump","attack"]:
		var e := InputEventJoypadButton.new()
		match a:
			"left": e.button_index = JOY_BUTTON_DPAD_LEFT
			"right": e.button_index = JOY_BUTTON_DPAD_RIGHT
			"up": e.button_index = JOY_BUTTON_DPAD_UP
			"down": e.button_index = JOY_BUTTON_DPAD_DOWN
			"jump": e.button_index = JOY_BUTTON_A
			"attack": e.button_index = JOY_BUTTON_X
		InputMap.action_add_event(a,e)

func load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE) == OK:
		unlocked = clampi(int(config.get_value("progress","unlocked",0)),0,LEVELS-1)
		records = config.get_value("progress","records",{})

func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress","unlocked",unlocked)
	config.set_value("progress","records",records)
	config.save(SAVE)

func level_data(index: int) -> Dictionary:
	var path: String = "res://levels/%02d.json" % (index+1)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	return {}

func clear_ui() -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	overlay = null
	hud = null
	hint = null
	toast = null
	chain_indicator = null

func clear_world() -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
		world = null

func label(parent: Control, value: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_constant_override("outline_size",3)
	l.add_theme_color_override("font_outline_color",Color("1a2536"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func panel(title: String, subtitle: String) -> VBoxContainer:
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)
	var bg := ColorRect.new()
	bg.color = Color(0.055,0.09,0.15,0.93)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 335
	box.add_theme_constant_override("separation",4)
	center.add_child(box)
	label(box,title,21,Color("f8dd96"))
	if not subtitle.is_empty():
		label(box,subtitle,11,Color("bacfdd"))
	return box

func button(parent: Control, title: String, callback: Callable, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = title
	b.add_theme_font_size_override("font_size",12)
	b.custom_minimum_size.y = 22
	b.disabled = disabled
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func show_menu() -> void:
	state = "menu"
	clear_world()
	clear_ui()
	var box: VBoxContainer = panel("ROCKY ADVENTURE","Seis desafios, seis maneiras de jogar")
	for i in range(LEVELS):
		var d: Dictionary = level_data(i)
		var locked: bool = i > unlocked
		var text: String = "%02d  %s" % [i+1,str(d.get("name","Fase"))]
		if locked:
			text += "  [bloqueada]"
		elif records.has(str(i)):
			text += "  %d/3 cristais" % int(records[str(i)]["gems"])
		button(box,text,start_level.bind(i),locked)
	label(box,"A/D: mover  |  Espaço: pular  |  X/J: atacar",10,Color("a7bfcb"))
	label(box,"W/S: nadar  |  R: reiniciar  |  Esc: pausa",10,Color("a7bfcb"))

func start_level(index: int) -> void:
	if index < 0 or index >= LEVELS:
		return
	current = index
	clear_world()
	clear_ui()
	var d: Dictionary = level_data(index)
	if d.is_empty():
		show_menu()
		return
	state = "play"
	world = World.new()
	world.data = d
	world.finished.connect(on_finish)
	add_child(world)
	make_hud()

func make_hud() -> void:
	var top := ColorRect.new()
	top.color = Color(0.05,0.08,0.14,0.79)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 22
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	hud = label(top,"",11)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chain_indicator = ColorRect.new()
	chain_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chain_indicator.position = Vector2(0,22)
	chain_indicator.size = Vector2(480,2)
	top.add_child(chain_indicator)
	var bottom := ColorRect.new()
	bottom.color = Color(0.05,0.08,0.14,0.80)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -24
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	hint = label(bottom,str(world.data["hint"]),10,Color("d2e1ec"))
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast = label(root,"",13,Color("f9df8d"))
	toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast.offset_top = 27
	toast.offset_bottom = 45

func _process(_delta: float) -> void:
	if state != "play" or not is_instance_valid(world) or not is_instance_valid(hud):
		return
	var hp: String = "%d/3" % int(world.hero.hp)
	var extra: String = ""
	if world.data["theme"] == "water":
		extra = "  Ar:%02d" % ceili(world.hero.air)
	elif world.data.has("switches"):
		extra = "  Botões:%d/3" % world.switch_states.count(true)
	elif world.data.has("boss") and not world.boss_beaten and is_instance_valid(world.boss_node):
		extra = "  Guardião:%d/4" % world.boss_node.hp
	hud.text = "%02d | Vida:%s   Moedas:%d   Cristais:%d/3   Quedas:%d%s" % [current+1,hp,world.coins,world.gems,world.deaths,extra]
	toast.text = world.status if world.status_time > 0.0 else ""
	chain_indicator.color = Color("81f0b7") if world.hero.chain_ready() else Color("d88e55")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if state == "play":
			pause_game()
		elif state == "pause":
			resume_game()
		elif state == "win":
			show_menu()
		get_viewport().set_input_as_handled()
	elif state == "play" and event.is_action_pressed("restart"):
		start_level.call_deferred(current)
		get_viewport().set_input_as_handled()

func pause_game() -> void:
	if not is_instance_valid(world):
		return
	state = "pause"
	world.hero.frozen = true
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var box: VBoxContainer = panel("PAUSADO",str(world.data["name"]))
	button(box,"Continuar",resume_game)
	button(box,"Reiniciar fase",start_level.bind(current))
	button(box,"Voltar ao mapa",show_menu)

func resume_game() -> void:
	if not is_instance_valid(world):
		return
	if is_instance_valid(overlay):
		root.remove_child(overlay)
		overlay.queue_free()
		overlay = null
	world.process_mode = Node.PROCESS_MODE_INHERIT
	world.hero.frozen = false
	state = "play"

func on_finish() -> void:
	state = "win"
	var key: String = str(current)
	var old: Dictionary = records.get(key,{"gems":0,"coins":0,"time":999999.0})
	records[key] = {"gems":maxi(int(old["gems"]),world.gems),"coins":maxi(int(old["coins"]),world.coins),"time":minf(float(old["time"]),world.elapsed)}
	unlocked = maxi(unlocked,mini(current+1,LEVELS-1))
	save_progress()
	var text: String = "Cristais: %d/3  |  Moedas: %d\nTempo: %.1f s  |  Quedas: %d" % [world.gems,world.coins,world.elapsed,world.deaths]
	var box: VBoxContainer = panel("AVENTURA CONCLUÍDA!" if current == LEVELS-1 else "FASE CONCLUÍDA!",text)
	if current < LEVELS-1:
		button(box,"Próxima fase",start_level.bind(current+1))
	button(box,"Jogar novamente",start_level.bind(current))
	button(box,"Voltar ao mapa",show_menu)
