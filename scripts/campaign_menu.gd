extends Control
# Native controls: no avatar navigation, map coordinates or simulated paths.
const INK := Color("202a36")
const GOLD := Color("f2d18c")
const GREEN := Color("8cd6ac")
const MUTED := Color("8f9aa7")
var game
var region: int = 0
var selected: int = 0
var stage_buttons: Array[Button] = []
var stage_status: Array[Label] = []
var previous_button: Button
var next_button: Button
var region_title: Label
var summary: Label
var detail: Label
var play_button: Button
var continue_button: Button
var test_button: Button
var save_retry_button: Button
var fullscreen_button: Button

func setup(owner_game, index: int) -> void:
	game = owner_game
	var stage: int = clampi(index,0,game.LEVELS-1)
	region = int(stage/game.REGION_SIZE)
	selected = stage%game.REGION_SIZE

func style(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box

func text_label(parent: Control, text: String, font_size: int, tint: Color) -> Label:
	var item := Label.new()
	item.text = text
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",tint)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func make_button(parent: Control, text: String, action: Callable, expand: bool = false) -> Button:
	var item := Button.new()
	item.text = text
	item.custom_minimum_size.y = 23.0
	item.add_theme_font_size_override("font_size",11)
	item.add_theme_color_override("font_color",Color("e3eaf0"))
	item.add_theme_color_override("font_disabled_color",MUTED.darkened(0.15))
	item.add_theme_color_override("font_pressed_color",GOLD)
	item.add_theme_stylebox_override("normal",style(Color("354554"),Color("596b77")))
	item.add_theme_stylebox_override("hover",style(Color("485d68"),Color("9bb4b6")))
	item.add_theme_stylebox_override("pressed",style(Color("465955"),GOLD))
	item.add_theme_stylebox_override("hover_pressed",style(Color("52685e"),GOLD))
	item.add_theme_stylebox_override("disabled",style(INK,Color("3c4854")))
	var focus_style := StyleBoxFlat.new()
	focus_style.bg_color = Color(0,0,0,0)
	focus_style.border_color = GOLD
	focus_style.set_border_width_all(2)
	item.add_theme_stylebox_override("focus",focus_style)
	if expand:
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.pressed.connect(action)
	parent.add_child(item)
	return item

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = Color("17212c")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:
		margin.add_theme_constant_override("margin_"+side,12)
	for side in ["top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,8)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",3)
	margin.add_child(content)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation",4)
	content.add_child(heading)
	var heading_label: Label = text_label(heading,"ROCKY ADVENTURE",18,GOLD)
	heading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if game.desktop_display_available():
		fullscreen_button = make_button(heading,game.fullscreen_label(),game.toggle_fullscreen)
	var summary_row := HBoxContainer.new()
	summary_row.add_theme_constant_override("separation",4)
	content.add_child(summary_row)
	summary = text_label(summary_row,"",10,Color("bbcbd1"))
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_retry_button = make_button(summary_row,"Tentar salvar",retry_save)
	save_retry_button.hide()
	var regions := HBoxContainer.new()
	regions.add_theme_constant_override("separation",4)
	content.add_child(regions)
	previous_button = make_button(regions,"< Q",change_region.bind(-1))
	region_title = text_label(regions,"",12,GOLD)
	region_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_button = make_button(regions,"E >",change_region.bind(1))
	var stage_list := VBoxContainer.new()
	stage_list.add_theme_constant_override("separation",2)
	content.add_child(stage_list)
	for local in range(game.REGION_SIZE):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",5)
		stage_list.add_child(row)
		var stage := make_button(row,"",choose_stage.bind(local),true)
		stage.alignment = HORIZONTAL_ALIGNMENT_LEFT
		stage.toggle_mode = true
		stage_buttons.append(stage)
		var status := text_label(row,"",10,MUTED)
		status.custom_minimum_size.x = 112.0
		stage_status.append(status)
	detail = text_label(content,"",10,Color("c5d5d9"))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",4)
	content.add_child(actions)
	play_button = make_button(actions,"Jogar fase",play_selected,true)
	continue_button = make_button(actions,"Continuar campanha",continue_campaign,true)
	make_button(actions,"Oficina (B)",open_workshop,true)
	if game.test_mode_available():
		test_button = make_button(actions,"Sair do teste" if game.test_session else "Modo teste",toggle_test,true)
	refresh()
	stage_buttons[selected].grab_focus()

func stage_index(local: int) -> int:
	return region*game.REGION_SIZE+local

func choose_stage(local: int) -> void:
	if local<0 or local>=game.REGION_SIZE:
		return
	selected = local
	refresh()

func change_region(direction: int) -> void:
	var next: int = clampi(region+direction,0,game.REGIONS.size()-1)
	if next==region:
		return
	region = next
	selected = 0
	for local in range(game.REGION_SIZE):
		var index: int = stage_index(local)
		if game.map_available(index) and not game.records.has(str(index)):
			selected = local
			break
	refresh()
	stage_buttons[selected].grab_focus()

func refresh_display() -> void:
	if is_instance_valid(fullscreen_button):
		fullscreen_button.text = game.fullscreen_label()

func refresh() -> void:
	refresh_display()
	var completed: int = 0
	for local in range(game.REGION_SIZE):
		var index: int = stage_index(local)
		var level: Dictionary = game.level_data(index)
		var record: Dictionary = game.records.get(str(index),{})
		var available: bool = game.map_available(index)
		var done: bool = game.records.has(str(index))
		var stage: Button = stage_buttons[local]
		stage.text = "%d-%d   %s" % [region+1,local+1,str(level.get("name","Fase"))]
		stage.set_pressed_no_signal(local==selected)
		var status: Label = stage_status[local]
		if done:
			completed += 1
			status.text = "OK   %d/3 cristais" % clampi(int(record.get("gems",0)),0,3)
			status.add_theme_color_override("font_color",GREEN)
		elif available:
			status.text = "Disponível"
			status.add_theme_color_override("font_color",GOLD)
		else:
			status.text = "Bloqueada"
			status.add_theme_color_override("font_color",MUTED)
	region_title.text = "%d. %s   %d/%d" % [region+1,game.REGIONS[region],completed,game.REGION_SIZE]
	summary.add_theme_color_override("font_color",Color("bbcbd1"))
	save_retry_button.visible = game.save_pending and not game.test_session
	if game.test_session:
		summary.text = "TESTE · 30 fases livres · progresso temporário (%d/%d)" % [game.records.size(),game.LEVELS]
		summary.add_theme_color_override("font_color",GOLD)
	else:
		summary.text = "Campanha %02d/%d   |   Baús %02d/12   |   Moedas %d" % [game.records.size(),game.LEVELS,game.treasures_found(),game.wallet()]
		if game.save_pending:
			summary.text = "Save pendente · Campanha %02d/%d" % [game.records.size(),game.LEVELS]
			summary.add_theme_color_override("font_color",GOLD)
		elif not game.save_notice.is_empty():
			summary.text = "%s · Campanha %02d/%d" % [game.save_notice,game.records.size(),game.LEVELS]
			summary.add_theme_color_override("font_color",GOLD)
	previous_button.disabled = region==0
	next_button.disabled = region==game.REGIONS.size()-1
	var index: int = stage_index(selected)
	var available: bool = game.map_available(index)
	play_button.disabled = not available
	play_button.text = "Rejogar fase" if game.records.has(str(index)) else "Jogar fase"
	continue_button.disabled = game.records.size()>=game.LEVELS
	continue_button.text = "Campanha concluída" if continue_button.disabled else "Continuar campanha"
	if not available:
		detail.text = game.map_requirement(index)
	elif game.records.has(str(index)):
		var record: Dictionary = game.records[str(index)]
		detail.text = "Medalhas %d/3   |   Baú %s" % [int(record.get("medals",1)),"recuperado" if bool(record.get("treasure",false)) else "não recuperado"]
	else:
		detail.text = str(game.level_data(index).get("objective","Alcance a saída"))

func retry_save() -> void:
	game.retry_pending_save()

func toggle_test() -> void:
	game.call_deferred("toggle_test_session")

func play_selected() -> void:
	var index: int = stage_index(selected)
	if game.map_available(index):
		game.call_deferred("start_level",index)

func continue_campaign() -> void:
	game.call_deferred("continue_campaign")

func open_workshop() -> void:
	game.call_deferred("open_workshop",stage_index(selected))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("region_prev"):
		change_region(-1)
	elif event.is_action_pressed("region_next"):
		change_region(1)
	elif event.is_action_pressed("module"):
		open_workshop()
	else:
		return
	get_viewport().set_input_as_handled()
