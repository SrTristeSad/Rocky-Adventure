extends Node2D

const World = preload("res://scripts/world.gd")
const FantasyArt = preload("res://scripts/fantasy_art.gd")
const CampaignMenu = preload("res://scripts/campaign_menu.gd")
const HUD = preload("res://scripts/hud.gd")
const TouchInput = preload("res://scripts/touch_input.gd")
const TouchControls = preload("res://scripts/touch_controls.gd")
const PerformanceProbe = preload("res://scripts/performance_probe.gd")
const CampaignSave = preload("res://scripts/campaign_save.gd")
# Separate campaign save: the six-stage prototype remains intact.
const SAVE: String = "user://rocky_campaign.cfg"
# Modules are optional, paid only when activated during a stage.
const MODULES: Dictionary = {
	"none": {"name":"Sem módulo","price":0,"description":"Aventura normal, sem gastar moedas."},
	"repair": {"name":"Reparo portátil","price":5,"description":"Recupera 1 ponto de vida."},
	"shield": {"name":"Escudo de emergência","price":8,"description":"Bloqueia 1 golpe durante 12 segundos."},
	"overclock": {"name":"Turbo da corrente","price":6,"description":"Recarga da corrente e gancho 2x por 12 s."}
}
var save_path: String = SAVE
var save_notice: String = ""
# A failed persistent result/settings write remains retryable in memory.
var save_pending: bool = false
var save_retry_button: Button
var panel_subtitle: Label
var spent_coins: int = 0
var selected_module: String = "none"
var shop_notice: String = ""
var sound_enabled: bool = true
var shake_enabled: bool = true
var sound_button: Button
var shake_button: Button
var fullscreen_button: Button
# Session-only display mode; leave saves and mobile orientation unchanged.
var previous_window_mode: Window.Mode = Window.MODE_WINDOWED
# 0 = automatic on mobile, 1 = show (desktop preview too), 2 = hide.
var touch_mode: int = 0
var touch_button: Button
var touch_controls: Control
var probe = PerformanceProbe.new()
var diagnostic_focused: bool = true
var diagnostic_button: Button
var report_button: Button
# Debug-only, in-memory campaign sandbox. Never writes the normal save.
var test_session: bool = false
var normal_session: Dictionary = {}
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
var campaign_menu: Control
var overlay: Control
var state: String = "menu"

func _process(_delta: float) -> void:
	if probe.enabled and state=="play" and diagnostic_focused:
		probe.observe(Time.get_ticks_usec())

func diagnostic_label() -> String:
	return "Diag.: ligado" if probe.enabled else "Diag.: desligado"

func toggle_diagnostics() -> void:
	probe.set_enabled(not probe.enabled)
	if is_instance_valid(diagnostic_button):
		diagnostic_button.text = diagnostic_label()
	if is_instance_valid(report_button):
		report_button.disabled = probe.frames<=0

func save_diagnostics() -> void:
	if probe.frames<=0 or not is_instance_valid(world):
		return
	var metadata: Dictionary = {"project_version":str(ProjectSettings.get_setting("application/config/version","")),
		"os":OS.get_name(),"engine":str(Engine.get_version_info().get("string","")),
		"renderer":str(ProjectSettings.get_setting("rendering/renderer/rendering_method","")),
		"stage_name":str(world.data["name"]),"logical_viewport":[480,270],"test_session":test_session}
	var result: Error = probe.save_report(probe.REPORT_PATH,metadata)
	if is_instance_valid(report_button):
		report_button.text = "Relatório salvo" if result==OK else "Erro ao salvar"
	if result==OK:
		print("Performance report: ",ProjectSettings.globalize_path(probe.REPORT_PATH))
	else:
		push_warning("Relatório de desempenho não salvo: "+error_string(result))

func _ready() -> void:
	# Medieval art is mandatory in the official game; never launch the robot fallback.
	if not FantasyArt.knight_ready() or not FantasyArt.forest_ready():
		push_error("Rocky Adventure: required medieval atlases missing or invalid.")
		get_tree().quit(1)
		return
	install_input()
	var package_test: bool = OS.is_debug_build() and OS.has_feature("rocky_test") and OS.get_cmdline_user_args().has("--rocky-package-smoke")
	if not package_test:
		load_progress()
	else:
		# Exported-package smoke never opens or modifies the user's save.
		test_session = true
	current = next_unfinished()
	layer = CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	show_menu()
	if package_test:
		call_deferred("run_package_smoke")

func run_package_smoke() -> void:
	if not OS.is_debug_build() or not OS.has_feature("rocky_test") or not test_session:
		get_tree().quit(1)
		return
	var ok: bool = is_instance_valid(campaign_menu)
	for index in range(LEVELS):
		var level: Dictionary = level_data(index)
		if level.is_empty():
			push_error("Packaged stage missing: %d" % (index+1))
			ok = false
			break
		start_level(index)
		if not is_instance_valid(world) or not is_instance_valid(world.hero):
			push_error("Packaged stage creation failed: %d" % (index+1))
			ok = false
			break
		if not world.hero.knight or (index<REGION_SIZE and not world.fantasy_forest):
			push_error("Packaged medieval art missing: %d" % (index+1))
			ok = false
			break
		world.hero.frozen = true
		world.process_mode = Node.PROCESS_MODE_DISABLED
		if world.scenery.far_atlas==null or world.scenery.near_atlas==null or world.scenery.landmarks==null:
			push_error("Packaged stage scenery missing: %d" % (index+1))
			ok = false
			break
		if not FileAccess.file_exists("res://assets/scenery/stages.json"):
			push_error("Packaged scenery JSON missing")
			ok = false
			break
		print("Packaged stage %02d OK" % (index+1))
		await get_tree().process_frame
	show_menu()
	ok = ok and is_instance_valid(campaign_menu)
	if ok:
		print("ROCKY_PACKAGE_SMOKE_OK")
	get_tree().quit(0 if ok else 1)

func bind_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var e := InputEventKey.new()
		e.physical_keycode = key
		if not InputMap.action_has_event(action,e):
			InputMap.action_add_event(action,e)

func bind_stick(action: String, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = -1
	e.axis = axis
	e.axis_value = value
	InputMap.action_set_deadzone(action,0.25)
	if not InputMap.action_has_event(action,e):
		InputMap.action_add_event(action,e)

func install_input() -> void:
	TouchInput.install()
	bind_key("left",[KEY_A,KEY_LEFT])
	bind_key("right",[KEY_D,KEY_RIGHT])
	bind_key("up",[KEY_W,KEY_UP])
	bind_key("down",[KEY_S,KEY_DOWN])
	bind_key("jump",[KEY_SPACE,KEY_Z])
	bind_key("restart",[KEY_R])
	bind_key("attack",[KEY_X,KEY_J])
	bind_key("defend",[KEY_K,KEY_CTRL])
	bind_key("roll",[KEY_L,KEY_SHIFT])
	bind_key("grapple",[KEY_C,KEY_F])
	bind_key("interact",[KEY_V])
	bind_key("module",[KEY_B])
	bind_key("region_prev",[KEY_Q])
	bind_key("region_next",[KEY_E])
	bind_key("fullscreen",[KEY_F11])
	bind_stick("left",JOY_AXIS_LEFT_X,-1.0)
	bind_stick("right",JOY_AXIS_LEFT_X,1.0)
	bind_stick("up",JOY_AXIS_LEFT_Y,-1.0)
	bind_stick("down",JOY_AXIS_LEFT_Y,1.0)
	if not InputMap.has_action("controller_pause"):
		InputMap.add_action("controller_pause")
	var start := InputEventJoypadButton.new()
	start.device = -1
	start.button_index = JOY_BUTTON_START
	if not InputMap.action_has_event("controller_pause",start):
		InputMap.action_add_event("controller_pause",start)
	for a in ["left","right","up","down","jump","attack","defend","roll","grapple","interact","module","region_prev","region_next"]:
		var e := InputEventJoypadButton.new()
		match a:
			"left": e.button_index = JOY_BUTTON_DPAD_LEFT
			"right": e.button_index = JOY_BUTTON_DPAD_RIGHT
			"up": e.button_index = JOY_BUTTON_DPAD_UP
			"down": e.button_index = JOY_BUTTON_DPAD_DOWN
			"jump": e.button_index = JOY_BUTTON_A
			"attack": e.button_index = JOY_BUTTON_X
			"defend": e.button_index = JOY_BUTTON_RIGHT_SHOULDER
			"roll": e.button_index = JOY_BUTTON_RIGHT_STICK
			"grapple": e.button_index = JOY_BUTTON_Y
			"interact": e.button_index = JOY_BUTTON_LEFT_SHOULDER
			"module": e.button_index = JOY_BUTTON_B
			"region_prev": e.button_index = JOY_BUTTON_LEFT_SHOULDER
			"region_next": e.button_index = JOY_BUTTON_RIGHT_SHOULDER
		if not InputMap.action_has_event(a,e):
			InputMap.action_add_event(a,e)

func desktop_display_available() -> bool:
	return OS.has_feature("pc") and DisplayServer.get_name()!="headless"

func fullscreen_label() -> String:
	return "Janela (F11)" if get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else "Tela cheia (F11)"

func toggle_fullscreen() -> void:
	if not desktop_display_available():
		return
	var window: Window = get_window()
	if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.mode = previous_window_mode
	else:
		previous_window_mode = Window.MODE_MAXIMIZED if window.mode==Window.MODE_MAXIMIZED else Window.MODE_WINDOWED
		window.mode = Window.MODE_FULLSCREEN
	if is_instance_valid(fullscreen_button):
		fullscreen_button.text = fullscreen_label()
	if is_instance_valid(campaign_menu):
		campaign_menu.refresh_display()

func back_or_pause() -> void:
	if state=="play":
		pause_game()
	elif state=="pause":
		resume_game()
	elif state in ["win","failed","shop"]:
		show_menu()

func _input(event: InputEvent) -> void:
	# Global display and Start shortcuts are handled before GUI focus.
	if event.is_echo():
		return
	if event.is_action_pressed("fullscreen") and desktop_display_available():
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("controller_pause") and state!="menu":
		back_or_pause()
		get_viewport().set_input_as_handled()

func load_progress() -> void:
	if test_session:
		return
	var loaded: Dictionary = CampaignSave.load_best(save_path)
	var config: ConfigFile = loaded["config"]
	save_pending = false
	save_notice = ""
	if loaded["source"]=="backup":
		save_notice = "Backup recuperado"
	elif loaded["source"]=="invalid":
		save_notice = "Save ilegível · cópia preservada"
	records.clear()
	spent_coins = 0
	selected_module = "none"
	sound_enabled = true
	shake_enabled = true
	touch_mode = 0
	if config!=null:
		touch_mode = clampi(int(config.get_value("input","touch_mode",0)),0,2)
		sound_enabled = bool(config.get_value("feedback","sound",true))
		shake_enabled = bool(config.get_value("feedback","shake",true))
		var stored = config.get_value("progress","records",{})
		if stored is Dictionary:
			for i in range(LEVELS):
				if stored.has(str(i)) and stored[str(i)] is Dictionary and map_available(i):
					records[str(i)] = stored[str(i)]
		spent_coins = maxi(0,int(config.get_value("workshop","spent",0)))
		var saved_module: String = str(config.get_value("workshop","selected","none"))
		if MODULES.has(saved_module):
			selected_module = saved_module

func save_progress() -> bool:
	if test_session:
		return true # Intentionally volatile; no writes to the normal campaign.
	var config := ConfigFile.new()
	config.set_value("progress","records",records)
	config.set_value("workshop","spent",spent_coins)
	config.set_value("workshop","selected",selected_module)
	config.set_value("feedback","sound",sound_enabled)
	config.set_value("feedback","shake",shake_enabled)
	config.set_value("input","touch_mode",touch_mode)
	var result: Error = CampaignSave.save_config(save_path,config)
	save_pending = result!=OK
	if result != OK:
		save_notice = "Falha ao salvar · tente novamente"
		push_warning("Não foi possível salvar o progresso: %s" % error_string(result))
	else:
		save_notice = ""
	return result == OK

func make_save_retry(parent: Control) -> void:
	save_retry_button = button(parent,"Tentar salvar",retry_pending_save)
	save_retry_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh_save_retry()

func refresh_save_retry() -> void:
	if is_instance_valid(save_retry_button):
		save_retry_button.visible = save_pending and not test_session
		save_retry_button.disabled = false
		save_retry_button.text = "Tentar salvar"
	if state=="menu" and is_instance_valid(campaign_menu):
		campaign_menu.refresh()

func retry_pending_save() -> bool:
	if test_session or not save_pending:
		return false
	var saved: bool = save_progress()
	refresh_save_retry()
	if saved:
		if is_instance_valid(save_retry_button):
			save_retry_button.visible = true
			save_retry_button.disabled = true
			save_retry_button.text = "Progresso salvo"
		if state=="win" and is_instance_valid(panel_subtitle):
			panel_subtitle.text = panel_subtitle.text.replace("Atenção: progresso não salvo no disco.","Progresso salvo.")
	return saved

func earned_coins() -> int:
	# A replay adds only the improvement over the best completed run.
	var total: int = 0
	for record in records.values():
		total += maxi(0,int(record.get("coins",0)))
	return total

func wallet() -> int:
	return maxi(0,earned_coins()-spent_coins)

func module_info(id: String) -> Dictionary:
	return MODULES.get(id,MODULES["none"])

func open_workshop(index: int) -> void:
	if state != "menu":
		return
	current = clampi(index,0,LEVELS-1)
	shop_notice = ""
	show_workshop()

func show_workshop() -> void:
	state = "shop"
	clear_world()
	clear_ui()
	var selected: String = str(module_info(selected_module)["name"])
	var subtitle: String = "Saldo: %d moedas  |  Equipado: %s\nEscolha um módulo. O custo só é cobrado ao ativar na fase." % [wallet(),selected]
	var box: VBoxContainer = panel("OFICINA DO ROBÔ",subtitle)
	for id in ["repair","shield","overclock"]:
		var info: Dictionary = module_info(id)
		var price: int = int(info["price"])
		var title: String = "%s · %d moedas" % [info["name"],price]
		if selected_module == id:
			title += "  ✓"
		button(box,title,choose_module.bind(id),wallet()<price and selected_module!=id)
		label(box,str(info["description"]),10,Color("c8d9df"))
	button(box,"Sem módulo",choose_module.bind("none"),selected_module=="none")
	if not shop_notice.is_empty():
		label(box,shop_notice,10,Color("f0ba82"))
	var back: Button = button(box,"Voltar às fases",show_menu)
	back.grab_focus()

func choose_module(id: String) -> void:
	if state != "shop" or not MODULES.has(id):
		return
	if id == selected_module:
		return
	if wallet() < int(module_info(id)["price"]):
		return
	var previous: String = selected_module
	var pending_before: bool = save_pending
	var notice_before: String = save_notice
	selected_module = id
	shop_notice = ""
	if not save_progress():
		selected_module = previous
		save_pending = pending_before
		save_notice = notice_before
		shop_notice = "Falha ao salvar a seleção. Nada foi alterado."
	show_workshop()

func activate_module() -> bool:
	if state != "play" or not is_instance_valid(world) or not is_instance_valid(world.hero):
		return false
	var id: String = world.module_id
	if id == "none" or world.module_used:
		world.announce("Nenhum módulo disponível nesta fase")
		return false
	if not world.hero.can_use_module(id):
		world.announce("Reparo indisponível: vida cheia" if id == "repair" and world.hero.hp >= 3 else "Módulo indisponível agora")
		return false
	var info: Dictionary = module_info(id)
	var price: int = int(info["price"])
	if wallet() < price:
		world.announce("Moedas insuficientes")
		return false
	# Save payment before applying the effect. Checkpoints do not refund purchases.
	var pending_before: bool = save_pending
	var notice_before: String = save_notice
	spent_coins += price
	if not save_progress():
		spent_coins -= price
		save_pending = pending_before
		save_notice = notice_before
		world.announce("Falha ao salvar: módulo não cobrado")
		return false
	world.module_used = true
	world.hero.apply_module(id)
	world.announce("%s ativado!" % info["name"])
	return true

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
	if is_instance_valid(touch_controls):
		touch_controls.configure(false)
	touch_controls = null
	Input.emulate_mouse_from_touch = true
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	overlay = null
	hud = null
	campaign_menu = null
	fullscreen_button = null
	save_retry_button = null
	panel_subtitle = null

func clear_world() -> void:
	probe.suspend()
	release_touch()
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
	save_retry_button = null
	panel_subtitle = null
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
		panel_subtitle = label(box,subtitle,11,Color("bacfdd"))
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
	if test_session:
		return true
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

func continue_campaign() -> void:
	if records.size()<LEVELS:
		start_level(next_unfinished())

func return_to_campaign() -> void:
	current = next_unfinished()
	show_menu()

func test_mode_available() -> bool:
	# A release build cannot enable this through a command-line switch.
	return OS.is_debug_build() and (OS.has_feature("rocky_test") or OS.get_cmdline_user_args().has("--rocky-test"))

func toggle_test_session() -> void:
	if state!="menu" or not test_mode_available():
		return
	if test_session:
		end_test_session()
	else:
		begin_test_session()

func begin_test_session() -> void:
	# Internal entry point also exercised by smoke tests.
	if state!="menu" or test_session:
		return
	normal_session = {"records":records.duplicate(true),"spent":spent_coins,
		"selected":selected_module,"current":current,"touch":touch_mode,
		"sound":sound_enabled,"shake":shake_enabled,"probe":probe.enabled,
		"shop_notice":shop_notice}
	test_session = true
	records = {}
	spent_coins = 0
	selected_module = "none"
	shop_notice = ""
	# Preserve current input/feedback preferences initially, but changes in
	# the sandbox remain temporary. Enable profiling for this test session.
	probe.reset_stage(0)
	probe.set_enabled(true)
	show_menu()

func end_test_session() -> void:
	if state!="menu" or not test_session or normal_session.is_empty():
		return
	records = normal_session["records"].duplicate(true)
	spent_coins = int(normal_session["spent"])
	selected_module = str(normal_session["selected"])
	current = int(normal_session["current"])
	touch_mode = int(normal_session["touch"])
	sound_enabled = bool(normal_session["sound"])
	shake_enabled = bool(normal_session["shake"])
	shop_notice = str(normal_session["shop_notice"])
	probe.reset_stage(0)
	probe.set_enabled(bool(normal_session["probe"]))
	normal_session.clear()
	test_session = false
	show_menu()

func show_menu() -> void:
	state = "menu"
	clear_world()
	clear_ui()
	var menu := CampaignMenu.new()
	menu.setup(self,current)
	root.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	campaign_menu = menu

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
	probe.reset_stage(index+1)
	world = World.new()
	world.data = d
	world.module_id = selected_module
	world.sound_enabled = sound_enabled
	world.shake_enabled = shake_enabled
	world.finished.connect(on_finish)
	world.failed.connect(on_failed)
	world.reset_controls.connect(release_touch)
	add_child(world)
	make_hud()
	make_touch_controls()

func make_hud() -> void:
	var view := HUD.new()
	view.setup(self)
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = view

func touch_requested() -> bool:
	return touch_mode==1 or (touch_mode==0 and OS.has_feature("mobile"))

func touch_visible() -> bool:
	return is_instance_valid(touch_controls) and touch_controls.enabled

func make_touch_controls() -> void:
	var controls := TouchControls.new()
	controls.setup(self)
	root.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_controls = controls
	sync_touch_controls()

func release_touch() -> void:
	if is_instance_valid(touch_controls):
		touch_controls.release_all()
	if is_instance_valid(world) and is_instance_valid(world.hero):
		world.hero.clear_control_buffers()

func sync_touch_controls() -> void:
	var active: bool = state=="play" and touch_requested() and is_instance_valid(touch_controls)
	if is_instance_valid(touch_controls):
		touch_controls.configure(active)
	# Native Buttons in menus still accept touch as mouse clicks. During play
	# use only real screen events so one finger never creates two actions.
	Input.emulate_mouse_from_touch = not active

func touch_label() -> String:
	return "Toque: "+["automático","ligado","desligado"][touch_mode]

func cycle_touch_mode() -> void:
	touch_mode = (touch_mode+1)%3
	if is_instance_valid(touch_button):
		touch_button.text = touch_label()
	sync_touch_controls()
	save_progress()
	refresh_save_retry()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		diagnostic_focused = false
		probe.suspend()
		release_touch()
		# Headless validation has no interactive window to lose focus.
		if state=="play" and (OS.has_feature("mobile") or desktop_display_available()):
			pause_game.call_deferred()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN or what==NOTIFICATION_APPLICATION_RESUMED:
		diagnostic_focused = true
		probe.suspend()

func _unhandled_input(event: InputEvent) -> void:
	if state == "play" and event.is_action_pressed("module"):
		if not event.is_echo():
			activate_module()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if not event.is_echo():
			back_or_pause()
		get_viewport().set_input_as_handled()
	elif state == "play" and event.is_action_pressed("restart"):
		start_level.call_deferred(current)
		get_viewport().set_input_as_handled()

func pause_game() -> void:
	if state!="play" or not is_instance_valid(world):
		return
	state = "pause"
	probe.suspend()
	release_touch()
	sync_touch_controls()
	world.feedback.reset()
	world.hero.frozen = true
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var box: VBoxContainer = panel("PAUSADO · TESTE" if test_session else "PAUSADO",str(world.data["name"]))
	button(box,"Continuar",resume_game)
	var settings := HBoxContainer.new()
	settings.add_theme_constant_override("separation",6)
	box.add_child(settings)
	sound_button = button(settings,"Som: ligado" if sound_enabled else "Som: desligado",toggle_feedback.bind("sound"))
	sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_button = button(settings,"Tremor: ligado" if shake_enabled else "Tremor: desligado",toggle_feedback.bind("shake"))
	shake_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if desktop_display_available():
		fullscreen_button = button(settings,fullscreen_label(),toggle_fullscreen)
		fullscreen_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation",6)
	box.add_child(input_row)
	touch_button = button(input_row,touch_label(),cycle_touch_mode)
	touch_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	make_save_retry(input_row)
	var diagnostics := HBoxContainer.new()
	diagnostics.add_theme_constant_override("separation",6)
	box.add_child(diagnostics)
	diagnostic_button = button(diagnostics,diagnostic_label(),toggle_diagnostics)
	diagnostic_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	report_button = button(diagnostics,"Salvar relatório",save_diagnostics,probe.frames<=0)
	report_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(box,"Reiniciar fase",start_level.bind(current))
	button(box,"Voltar às fases",show_menu)

func toggle_feedback(kind: String) -> void:
	if kind=="sound":
		sound_enabled = not sound_enabled
	elif kind=="shake":
		shake_enabled = not shake_enabled
	else:
		return
	if is_instance_valid(world):
		world.feedback.configure(sound_enabled,shake_enabled)
	if is_instance_valid(sound_button):
		sound_button.text = "Som: ligado" if sound_enabled else "Som: desligado"
	if is_instance_valid(shake_button):
		shake_button.text = "Tremor: ligado" if shake_enabled else "Tremor: desligado"
	save_progress()
	refresh_save_retry()

func resume_game() -> void:
	if not is_instance_valid(world):
		return
	if is_instance_valid(overlay):
		root.remove_child(overlay)
		overlay.queue_free()
		overlay = null
	save_retry_button = null
	panel_subtitle = null
	fullscreen_button = null
	world.process_mode = Node.PROCESS_MODE_INHERIT
	world.hero.frozen = false
	probe.suspend()
	state = "play"
	sync_touch_controls()

func on_finish() -> void:
	probe.suspend()
	state = "win"
	sync_touch_controls()
	var key: String = str(current)
	var old: Dictionary = records.get(key,{"gems":0,"coins":0,"time":999999.0})
	var earned: int = maxi(0,world.coins-int(old.get("coins",0)))
	# Challenge medals are optional; older campaign records remain valid.
	var medals: int = 1 + int(world.gems == 3) + int(world.deaths == 0)
	records[key] = {"gems":maxi(int(old["gems"]),world.gems),"coins":maxi(int(old["coins"]),world.coins),"time":minf(float(old["time"]),world.elapsed),"medals":maxi(int(old.get("medals",1)),medals),"treasure":bool(old.get("treasure",false)) or world.treasure_claimed}
	var saved: bool = save_progress()
	var text: String = "Cristais: %d/3  |  Moedas: %d\nTempo: %.1f s  |  Quedas: %d" % [world.gems,world.coins,world.elapsed,world.deaths]
	text += "\nOficina: +%d moedas  |  Saldo: %d" % [earned,wallet()]
	if test_session:
		text += "\nModo teste: resultado temporário, sem salvar."
	elif not saved:
		text += "\nAtenção: progresso não salvo no disco."
	text += "\nMedalhas: %d/3  ·  Cristais + sem perder tentativa" % medals
	if not world.bonus.is_empty():
		text += "\nTesouro secreto: " + ("recuperado" if world.treasure_claimed else "não encontrado nesta tentativa")
	if current == LEVELS-1:
		text = "Núcleo de Energia recuperado!\nCampanha: %d/%d fases\n" % [records.size(),LEVELS] + text
	var title: String = "NÚCLEO RECUPERADO!" if current == LEVELS-1 else ("REGIÃO CONCLUÍDA!" if current%REGION_SIZE == 4 else "FASE CONCLUÍDA!")
	var box: VBoxContainer = panel(title,text)
	if records.size()<LEVELS:
		var next: Button = button(box,"Próxima fase",continue_campaign)
		next.grab_focus()
	if probe.frames>0 or (save_pending and not test_session):
		var report_row := HBoxContainer.new()
		report_row.add_theme_constant_override("separation",6)
		box.add_child(report_row)
		if probe.frames>0:
			report_button = button(report_row,"Salvar relatório",save_diagnostics)
			report_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if save_pending and not test_session:
			make_save_retry(report_row)
	button(box,"Jogar novamente",start_level.bind(current))
	button(box,"Voltar às fases",return_to_campaign)

func on_failed() -> void:
	probe.suspend()
	state = "failed"
	sync_touch_controls()
	var box: VBoxContainer = panel("FIM DAS TENTATIVAS","A fase não foi concluída. O progresso das outras fases permanece.")
	if probe.frames>0 or (save_pending and not test_session):
		var report_row := HBoxContainer.new()
		report_row.add_theme_constant_override("separation",6)
		box.add_child(report_row)
		if probe.frames>0:
			report_button = button(report_row,"Salvar relatório",save_diagnostics)
			report_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if save_pending and not test_session:
			make_save_retry(report_row)
	button(box,"Tentar novamente",start_level.bind(current))
	button(box,"Voltar às fases",show_menu)
