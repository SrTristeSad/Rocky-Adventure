extends Node2D

const World = preload("res://scripts/world.gd")
const Overworld = preload("res://scripts/overworld.gd")
const HUD = preload("res://scripts/hud.gd")
# Separate campaign save: the six-stage prototype remains intact.
const SAVE: String = "user://rocky_campaign.cfg"
const LEVELS: int = 30
const REGION_SIZE: int = 5
const REGIONS: Array[String] = ["Floresta","Deserto","Montanhas de Gelo","Costa Submersa","Minas Abandonadas","Fortaleza Vulcânica"]
var world
var current: int = 0
var records: Dictionary = {}
var level_cache: Dictionary = {}
var layer: CanvasLayer
var root: Control
var hud: Control
var overlay: Control
var state: String = "menu"

func _ready() -> void:
	install_input()
	load_progress()
	current = next_unfinished()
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
	bind_key("grapple",[KEY_C,KEY_F])
	bind_key("interact",[KEY_V])
	bind_key("region_prev",[KEY_Q])
	bind_key("region_next",[KEY_E])
	for a in ["left","right","up","down","jump","attack","grapple","interact","region_prev","region_next"]:
		var e := InputEventJoypadButton.new()
		match a:
			"left": e.button_index = JOY_BUTTON_DPAD_LEFT
			"right": e.button_index = JOY_BUTTON_DPAD_RIGHT
			"up": e.button_index = JOY_BUTTON_DPAD_UP
			"down": e.button_index = JOY_BUTTON_DPAD_DOWN
			"jump": e.button_index = JOY_BUTTON_A
			"attack": e.button_index = JOY_BUTTON_X
			"grapple": e.button_index = JOY_BUTTON_Y
			"interact": e.button_index = JOY_BUTTON_LEFT_SHOULDER
			"region_prev": e.button_index = JOY_BUTTON_LEFT_SHOULDER
			"region_next": e.button_index = JOY_BUTTON_RIGHT_SHOULDER
		InputMap.action_add_event(a,e)

func load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE) == OK:
		var stored = config.get_value("progress","records",{})
		if stored is Dictionary:
			for i in range(LEVELS):
				if stored.has(str(i)) and stored[str(i)] is Dictionary and map_available(i):
					records[str(i)] = stored[str(i)]

func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress","records",records)
	config.save(SAVE)

func level_data(index: int) -> Dictionary:
	if level_cache.has(index):
		return level_cache[index]
	var path: String = "res://levels/%02d.json" % (index+1)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		level_cache[index] = parsed
		return parsed
	return {}

func clear_ui() -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	overlay = null
	hud = null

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

func requirements(index: int) -> Array:
	var base: int = int(index/REGION_SIZE)*REGION_SIZE
	match index%REGION_SIZE:
		0: return [] if base == 0 else [base-1]
		1,2: return [base]
		3: return [base+1,base+2]
		4: return [base+3]
	return []

func map_available(index: int) -> bool:
	if index < 0 or index >= LEVELS:
		return false
	for required in requirements(index):
		if not records.has(str(required)):
			return false
	return true

func map_requirement(index: int) -> String:
	var missing: PackedStringArray = []
	for required in requirements(index):
		if not records.has(str(required)):
			missing.append("%d-%d" % [int(required/REGION_SIZE)+1,required%REGION_SIZE+1])
	return "Conclua " + " e ".join(missing) if not missing.is_empty() else ""

func treasures_found() -> int:
	var count: int = 0
	for record in records.values():
		if bool(record.get("treasure",false)):
			count += 1
	return count

func next_unfinished() -> int:
	for i in range(LEVELS):
		if map_available(i) and not records.has(str(i)):
			return i
	return LEVELS-1

func advance_map() -> void:
	current = next_unfinished()
	show_menu()

func show_menu() -> void:
	state = "menu"
	clear_world()
	clear_ui()
	var map := Overworld.new()
	map.setup(self,current)
	root.add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func start_level(index: int) -> void:
	if not map_available(index):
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
	world.failed.connect(on_failed)
	add_child(world)
	make_hud()

func make_hud() -> void:
	var view := HUD.new()
	view.setup(self)
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = view

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if state == "play":
			pause_game()
		elif state == "pause":
			resume_game()
		elif state == "win" or state == "failed":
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
	# Challenge medals are optional; older campaign records remain valid.
	var medals: int = 1 + int(world.gems == 3) + int(world.deaths == 0)
	records[key] = {"gems":maxi(int(old["gems"]),world.gems),"coins":maxi(int(old["coins"]),world.coins),"time":minf(float(old["time"]),world.elapsed),"medals":maxi(int(old.get("medals",1)),medals),"treasure":bool(old.get("treasure",false)) or world.treasure_claimed}
	save_progress()
	var text: String = "Cristais: %d/3  |  Moedas: %d\nTempo: %.1f s  |  Quedas: %d" % [world.gems,world.coins,world.elapsed,world.deaths]
	text += "\nMedalhas: %d/3  ·  Cristais + sem perder tentativa" % medals
	if not world.bonus.is_empty():
		text += "\nTesouro secreto: " + ("recuperado" if world.treasure_claimed else "não encontrado nesta tentativa")
	if current == LEVELS-1:
		text = "Núcleo de Energia recuperado!\nCampanha: %d/%d fases\n" % [records.size(),LEVELS] + text
	var title: String = "NÚCLEO RECUPERADO!" if current == LEVELS-1 else ("REGIÃO CONCLUÍDA!" if current%REGION_SIZE == 4 else "FASE CONCLUÍDA!")
	var box: VBoxContainer = panel(title,text)
	button(box,"Jogar novamente",start_level.bind(current))
	button(box,"Voltar ao mapa",advance_map)

func on_failed() -> void:
	state = "failed"
	var box: VBoxContainer = panel("FIM DAS TENTATIVAS","A fase não foi concluída. O progresso das outras fases permanece.")
	button(box,"Tentar novamente",start_level.bind(current))
	button(box,"Voltar ao mapa",show_menu)
