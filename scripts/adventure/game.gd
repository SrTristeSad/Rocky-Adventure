extends "res://scripts/game.gd"

const Route = preload("res://scripts/adventure/route.gd")
const AdventureWorld = preload("res://scripts/adventure/world.gd")
const ADVENTURE_SAVE: String = "user://rocky_medieval_rebuild.cfg"
var saved_area: int = 0
var saved_hp: int = 3
var completed: bool = false
var dungeon_key: bool = false
var dungeon_gate: bool = false
var arrival_from_right: bool = false
var life_label: Label
var area_label: Label
var hint_label: Label

func _ready() -> void:
	if not FantasyArt.knight_ready() or not FantasyArt.forest_ready() or not AdventureWorld.DungeonArt.ready():
		push_error("Adventure: missing required forest/knight atlases")
		get_tree().quit(1)
		return
	install_input()
	var package_test: bool = OS.is_debug_build() and OS.has_feature("rocky_test") and OS.get_cmdline_user_args().has("--rocky-package-smoke")
	test_session = test_session or package_test
	if not test_session:
		load_progress()
	layer = CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	show_menu()
	if package_test:
		run_package_smoke.call_deferred()

func load_progress() -> void:
	var loaded: Dictionary = CampaignSave.load_best(ADVENTURE_SAVE)
	var cfg: ConfigFile = loaded["config"]
	if cfg==null:
		return
	saved_area = clampi(int(cfg.get_value("journey","area",0)),0,Route.AREAS.size()-1)
	saved_hp = clampi(int(cfg.get_value("journey","hp",3)),1,3)
	completed = bool(cfg.get_value("journey","completed",false)) and saved_area==Route.AREAS.size()-1
	dungeon_key = bool(cfg.get_value("journey","dungeon_key",false))
	dungeon_gate = dungeon_key and bool(cfg.get_value("journey","dungeon_gate",false))
	touch_mode = clampi(int(cfg.get_value("settings","touch",0)),0,2)
	sound_enabled = bool(cfg.get_value("settings","sound",true))
	shake_enabled = bool(cfg.get_value("settings","shake",true))

func save_progress() -> bool:
	if test_session:
		return true
	var cfg := ConfigFile.new()
	cfg.set_value("journey","area",saved_area)
	cfg.set_value("journey","hp",saved_hp)
	cfg.set_value("journey","completed",completed)
	cfg.set_value("journey","dungeon_key",dungeon_key)
	cfg.set_value("journey","dungeon_gate",dungeon_gate)
	cfg.set_value("settings","touch",touch_mode)
	cfg.set_value("settings","sound",sound_enabled)
	cfg.set_value("settings","shake",shake_enabled)
	var err: Error = CampaignSave.save_config(ADVENTURE_SAVE,cfg)
	save_pending = err!=OK
	return err==OK

func show_menu() -> void:
	state = "menu"
	clear_world()
	clear_ui()
	var box: VBoxContainer = panel("ROCKY ADVENTURE","Aventura medieval · Primeira região")
	var play: Button = button(box,"Continuar jornada" if saved_area>0 or completed else "Iniciar jornada",continue_journey)
	play.grab_focus()
	if saved_area>0 or completed:
		button(box,"Nova jornada",new_journey)
	if desktop_display_available():
		fullscreen_button = button(box,fullscreen_label(),toggle_fullscreen)

func continue_journey() -> void:
	arrival_from_right = false
	start_level(saved_area)

func new_journey() -> void:
	saved_area = 0
	saved_hp = 3
	completed = false
	dungeon_key = false
	dungeon_gate = false
	arrival_from_right = false
	save_progress()
	start_level(0)

func start_level(index: int) -> void:
	if index<0 or index>=Route.AREAS.size():
		return
	clear_world()
	clear_ui()
	current = index
	var d: Dictionary = Route.area_data(index)
	d["saved_key"] = dungeon_key
	d["saved_gate"] = dungeon_gate
	if arrival_from_right:
		var exit_point: Array = d["goal"]
		d["spawn"] = [float(exit_point[0])-3.0,exit_point[1]]
	arrival_from_right = false
	state = "play"
	world = AdventureWorld.new()
	world.data = d
	world.back_enabled = index>0
	world.sound_enabled = sound_enabled
	world.shake_enabled = shake_enabled
	world.finished.connect(on_finish)
	world.back_requested.connect(on_back)
	world.rested.connect(on_rest)
	world.dungeon_progress_changed.connect(on_dungeon_progress)
	world.reset_controls.connect(release_touch)
	add_child(world)
	world.hero.hp = saved_hp
	saved_area = current
	save_progress()
	make_hud()
	make_touch_controls()

func make_hud() -> void:
	var view := Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = view
	life_label = label(view,"",12,Color("fff1d3"))
	life_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	life_label.position = Vector2(10,7)
	area_label = label(view,str(world.data["name"]),12,Color("fff1d3"))
	area_label.position = Vector2(150,7)
	area_label.size = Vector2(180,20)
	hint_label = label(view,"",10,Color("fff1d3"))
	hint_label.position = Vector2(100,27)
	hint_label.size = Vector2(280,24)

func _process(delta: float) -> void:
	super._process(delta)
	if state!="play" or not is_instance_valid(world) or not is_instance_valid(life_label):
		return
	life_label.text = "Vida %d/3" % world.hero.hp
	if world.interaction_available():
		hint_label.text = world.interaction_hint()
	elif world.status_time>0.0:
		hint_label.text = world.status
	elif world.is_dungeon() and world.data.has("gate") and world.has_key and not world.gate_open:
		hint_label.text = "Leve a chave ao portão."
	elif world.is_dungeon() and world.data.has("gate") and world.gate_open:
		hint_label.text = "Siga pela passagem aberta."
	else:
		hint_label.text = str(world.data["hint"])

func on_rest() -> void:
	saved_hp = 3
	save_progress()

func on_dungeon_progress() -> void:
	dungeon_key = world.has_key
	dungeon_gate = world.gate_open
	saved_hp = maxi(1,world.hero.hp)
	save_progress()

func on_back() -> void:
	if state!="play" or current<=0:
		return
	saved_hp = world.hero.hp
	state = "transition"
	release_touch()
	arrival_from_right = true
	start_level.call_deferred(current-1)

func on_finish() -> void:
	if state!="play":
		return
	saved_hp = world.hero.hp
	release_touch()
	if current<Route.AREAS.size()-1:
		state = "transition"
		start_level.call_deferred(current+1)
		return
	completed = true
	state = "win"
	save_progress()
	sync_touch_controls()
	var box: VBoxContainer = panel("GALERIA ATRAVESSADA","Você chegou ao limite explorável da masmorra.")
	button(box,"Voltar ao início",new_journey)
	button(box,"Menu",show_menu)

func pause_game() -> void:
	if state!="play" or not is_instance_valid(world):
		return
	state = "pause"
	release_touch()
	sync_touch_controls()
	world.feedback.reset()
	world.hero.frozen = true
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var box: VBoxContainer = panel("PAUSADO",str(world.data["name"]))
	button(box,"Continuar",resume_game)
	button(box,"Reiniciar área",start_level.bind(current))
	touch_button = button(box,touch_label(),cycle_touch_mode)
	if desktop_display_available():
		fullscreen_button = button(box,fullscreen_label(),toggle_fullscreen)
	button(box,"Menu",show_menu)

func on_failed() -> void:
	if state!="play":
		return
	state = "failed"
	sync_touch_controls()
	var box: VBoxContainer = panel("JORNADA INTERROMPIDA","Retome a partir da entrada da área.")
	button(box,"Tentar novamente",start_level.bind(current))
	button(box,"Menu",show_menu)

func run_package_smoke() -> void:
	for index in range(Route.AREAS.size()):
		start_level(index)
		if not is_instance_valid(world) or not world.hero.knight or not world.art_ready():
			get_tree().quit(1)
			return
		world.hero.frozen = true
		world.process_mode = Node.PROCESS_MODE_DISABLED
		print("Packaged adventure area %d OK" % (index+1))
		await get_tree().process_frame
	show_menu()
	print("ROCKY_PACKAGE_SMOKE_OK")
	get_tree().quit(0)
