extends Control

const Art = preload("res://scripts/art.gd")
const Medieval = preload("res://scripts/medieval_art.gd")
const Potions = preload("res://scripts/potions.gd")
const DESIGN := Vector2(480,270)
var game
var age: float = 0.0

func setup(owner_game) -> void:
	game = owner_game

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	age += delta
	queue_redraw()

func text_at(text: String, at: Vector2, font_size: int = 12, tint: Color = Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,at+Vector2(1,1),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("142330"))
	draw_string(ThemeDB.fallback_font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)

func icon_at(path: String, at: Vector2, frame: int = 0, tint: Color = Color.WHITE) -> void:
	if is_instance_valid(game.world) and game.world.medieval_props:
		Medieval.icon(self,"heart" if path=="hearts" else path,at,1 if path=="hearts" and frame>0 else frame)
		return
	draw_texture_rect_region(Art.tex("rocky/UI/"+path+".png"),Rect2(at,Vector2(16,16)),Rect2(frame*16,0,16,16),tint)

func mobile_hint(value: String) -> void:
	if value.is_empty():
		return
	value = value.replace("X / J","ATAQUE").replace("X/J","ATAQUE").replace("V / LB","USAR").replace("C / Y","GANCHO").replace("C/Y","GANCHO").replace("K ESCUDO","ESCUDO")
	var lines: Array[String] = []
	var line: String = ""
	for word in value.split(" ",false):
		var candidate: String = word if line.is_empty() else line+" "+word
		if not line.is_empty() and ThemeDB.fallback_font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x>158.0:
			lines.append(line)
			line = word
		else:
			line = candidate
	if not line.is_empty():
		lines.append(line)
	var height: float = float(lines.size())*13.0+8.0
	var top: float = 264.0-height
	draw_rect(Rect2(140,top,172,height),Color(0.07,0.13,0.18,0.88))
	for i in range(lines.size()):
		var text: String = lines[i]
		var width: float = ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		text_at(text,Vector2(226-width*0.5,top+14.0+i*13.0),10,Color("ffdf8d"))

func _draw() -> void:
	if not is_instance_valid(game) or not is_instance_valid(game.world) or size.x < 1.0 or size.y < 1.0:
		return
	var w = game.world
	var p = w.hero
	var touch: bool = game.touch_visible()
	draw_set_transform(Vector2.ZERO,0.0,size/DESIGN)
	draw_rect(Rect2(0,0,480,27),Color("182735"))
	draw_rect(Rect2(0,26,480,1),Color("7d9c9b"))
	text_at("%d-%d" % [int(game.current/5)+1,game.current%5+1],Vector2(5,18),11,Color("eacb87"))
	for i in range(3):
		icon_at("hearts",Vector2(33+i*17,5),0 if i < p.hp else 3)
	text_at("x%d" % w.attempts,Vector2(91,18),12,Color("eacb87"))
	icon_at("coin",Vector2(125,5),int(age*5)%6)
	text_at("%02d" % w.coins,Vector2(144,18))
	icon_at("gem",Vector2(181,5),int(age*5)%5)
	text_at("%d/3" % w.gems,Vector2(200,18))
	var extra: String = ""
	if w.data.has("time_limit"):
		extra = "TEMPO %02d" % ceili(w.time_left)
		if w.data["theme"] == "water":
			extra += " AR %02d" % ceili(p.air)
	elif w.data.has("switches"):
		extra = "BOT %d/%d" % [w.switch_states.count(true),w.switch_states.size()]
		if w.data["theme"] == "water":
			extra += "  AR %02d" % ceili(p.air)
		elif bool(w.data.get("clear_enemies",false)):
			extra += "  GUA %d/%d" % [w.defeated.size(),w.data.get("enemies",[]).size()]
	elif bool(w.data.get("clear_enemies",false)):
		extra = "GUARDAS %d/%d" % [w.defeated.size(),w.data.get("enemies",[]).size()]
	elif w.data["theme"] == "water":
		extra = "AR %02d" % ceili(p.air)
		if not w.waterworks.basins.is_empty():
			extra += "  ÁGUA %d/%d" % [w.waterworks.done_count(),w.waterworks.basins.size()]
		elif w.data.has("key"):
			extra += "  CHAVE OK" if w.has_key else "  CHAVE ?"
	elif w.data.has("key"):
		extra = "CHAVE OK" if w.has_key else "CHAVE ?"
	elif w.data.has("boss"):
		extra = "GUARDIÃO OK" if w.boss_beaten else "GUARDIÃO"
	var oxygen_visible: bool = w.data["theme"]=="water"
	var oxygen_tint: Color = Color("83dcd7")
	if oxygen_visible:
		if p.air<=3.0:
			oxygen_tint = Color("f4a18a")
		elif p.air<=6.0:
			oxygen_tint = Color("f6ce83")
	text_at(extra,Vector2(247,15 if oxygen_visible else 18),11,oxygen_tint if oxygen_visible else Color("b1d9db"))
	if oxygen_visible:
		draw_rect(Rect2(247,20,124,4),Color("394852"))
		draw_rect(Rect2(248,21,122*clampf(p.air/12.0,0.0,1.0),2),oxygen_tint)
	text_at("ESPADA" if p.knight else "CORRENTE",Vector2(381,12),9,Color("c5d9d8"))
	draw_rect(Rect2(381,15,89,6),Color("394852"))
	var recovery: float = p.attack_timer+p.recovery_timer
	var ratio: float = clampf(1.0-recovery/1.42,0.0,1.0)
	draw_rect(Rect2(382,16,87*ratio,4),Color("7ad9b0") if p.chain_ready() else Color("dd9d60"))
	if p.knight:
		var guard_label: String = "CONTRA-ATAQUE!" if p.counter_window>0.0 else ("DEFESA PERFEITA" if p.parry_left>0.0 else ("ESCUDO" if touch else "K ESCUDO"))
		var guard_tint: Color = Color("f5d38a") if p.counter_window>0.0 or p.parry_left>0.0 else Color("c5d9d8")
		text_at(guard_label,Vector2(381,40),9,guard_tint)
		draw_rect(Rect2(381,43,89,5),Color("394852"))
		draw_rect(Rect2(382,44,87*p.guard_energy,3),Color("84c9e4"))
	# Compact module indicator, separate from objectives and guardian bar.
	if w.module_id != "none" and game.state == "play":
		var info: Dictionary = game.module_info(w.module_id)
		var module_text: String = ("ITEM · %s (%d)" if touch else "B · %s (%d)") % [info["name"],info["price"]]
		var module_tint: Color = Color("f4dc9f")
		if w.module_used:
			if p.shield_time > 0.0:
				module_text = "ESCUDO %ds" % ceili(p.shield_time)
				module_tint = Color("83e6ff")
			elif p.overclock_time > 0.0:
				module_text = "TURBO %ds" % ceili(p.overclock_time)
			else:
				module_text = "MÓDULO USADO"
				module_tint = Color("a3adb6")
		elif game.wallet() < int(info["price"]):
			module_text = "MÓDULO · SEM MOEDAS"
			module_tint = Color("a3adb6")
		var mw: float = ThemeDB.fallback_font.get_string_size(module_text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		var module_y: float = 51.0 if p.knight else 30.0
		draw_rect(Rect2(474-mw-8,module_y,mw+8,15),Color(0.07,0.13,0.18,0.86))
		text_at(module_text,Vector2(470-mw,module_y+11),10,module_tint)
	# Compact buff badges occupy the left edge, separate from module/guardian UI.
	if game.state=="play":
		var effect_y: float = 104.0 if age<2.8 else 56.0
		for kind in Potions.TIMED:
			var left: float = w.potions.time_left(kind)
			if left<=0.0:
				continue
			var tint: Color = Potions.COLORS[kind]
			draw_rect(Rect2(6,effect_y,94,20),Color(0.06,0.11,0.15,0.90))
			Potions.draw_icon(self,Vector2(7,effect_y+1),kind)
			text_at("%s %ds" % [Potions.LABELS[kind],ceili(left)],Vector2(24,effect_y+12),10,tint)
			draw_rect(Rect2(24,effect_y+15,70,3),Color("394852"))
			draw_rect(Rect2(24,effect_y+15,70*clampf(left/float(Potions.DURATIONS[kind]),0.0,1.0),3),tint)
			effect_y += 23.0
	# Show the approximate horizontal journey, not a percentage of objectives.
	var journey_x: float = w.point(w.bonus["entry"]).x if w.in_bonus else p.position.x
	var progress: float = clampf(journey_x/(float(w.data["width"])*16.0),0.0,1.0)
	draw_rect(Rect2(0,27,480,2),Color("293d49"))
	draw_rect(Rect2(0,27,480*progress,2),Color("a9cbb0"))
	if age < 2.8 and game.state == "play":
		var title: String = str(w.data["name"])
		var tw: float = ThemeDB.fallback_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		var title_y: float = 70.0 if w.module_id != "none" else 55.0
		draw_rect(Rect2((480-tw)*0.5-13,title_y,tw+26,28),Color(0.07,0.13,0.18,0.90))
		text_at(title,Vector2((480-tw)*0.5,title_y+19),17,Color("f8e4a7"))
	var event_message: String = w.stage_events.hint()
	if event_message.is_empty():
		event_message = w.collapse_chain.hint()
	if event_message.is_empty():
		event_message = w.nearby_pulse_hint()
	if event_message.is_empty() and oxygen_visible:
		event_message = p.oxygen_hint()
	if not touch and game.state == "play" and p.hook_candidate >= 0 and age >= 2.8 and event_message.is_empty():
		var caption: String = "C / Y  ·  PUXAR CORRENTE"
		var tw: float = ThemeDB.fallback_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		draw_rect(Rect2((480-tw)*0.5-5,218,tw+10,17),Color(0.07,0.13,0.18,0.9))
		text_at(caption,Vector2((480-tw)*0.5,230),10,Color("ffdf8d"))
	# The hint disappears; the scene is no longer permanently covered by a footer.
	if not touch and age < 7.0 and game.state == "play":
		draw_rect(Rect2(0,247,480,23),Color(0.07,0.13,0.18,0.88))
		var value: String = str(w.data["hint"])
		var tw: float = ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		text_at(value,Vector2(maxf(6.0,(480.0-tw)*0.5),262),10,Color("d4e3de"))
	if not touch and game.state == "play" and not event_message.is_empty():
		var ew: float = ThemeDB.fallback_font.get_string_size(event_message,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		draw_rect(Rect2(7,224,ew+12,18),Color(0.16,0.10,0.12,0.93))
		text_at(event_message,Vector2(13,237),11,Color("ffd18c"))
	var puzzle_message: String = w.puzzles.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.machines.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.tree_bridges.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.vine_lifts.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.sandstone_steps.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.frozen_springs.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.waterworks.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.water_currents.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.mine_carts.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.steam_vents.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.suspension.hint()
	if puzzle_message.is_empty():
		puzzle_message = w.breaches.hint()
	var bonus_message: String = w.bonus_hint()
	if not touch and game.state == "play" and bonus_message.is_empty() and not puzzle_message.is_empty() and age >= 7.0:
		var pw: float = ThemeDB.fallback_font.get_string_size(puzzle_message,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		draw_rect(Rect2((480-pw)*0.5-6,247,pw+12,23),Color(0.07,0.13,0.18,0.96))
		text_at(puzzle_message,Vector2((480-pw)*0.5,262),10,Color("ffdf8d"))
	if not touch and game.state == "play" and not bonus_message.is_empty():
		var bw: float = ThemeDB.fallback_font.get_string_size(bonus_message,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		draw_rect(Rect2((480-bw)*0.5-6,247,bw+12,23),Color(0.07,0.13,0.18,0.96))
		text_at(bonus_message,Vector2((480-bw)*0.5,262),10,Color("ffdf8d"))
	if touch and game.state=="play":
		var message: String = event_message
		if message.is_empty():
			message = bonus_message
		if message.is_empty():
			message = puzzle_message if not puzzle_message.is_empty() else (str(w.data["hint"]) if age<7.0 else "")
		if message.is_empty() and p.hook_candidate>=0:
			message = "GANCHO · alcançar o anel"
		mobile_hint(message)
	# Dedicated guardian HUD leaves the existing key/switch/oxygen indicators intact.
	if game.state == "play" and is_instance_valid(w.boss_node) and w.boss_node.active and not w.boss_beaten:
		var guardian = w.boss_node
		var tone: Color = Color("7de6bc") if guardian.phase == "recover" else (Color("fa9872") if guardian.phase=="attack" else Color("ffd18c"))
		var gx: float = 104.0 if touch else 78.0
		# Leave the bottom warning/hint area free, especially underwater.
		var gy: float = 111.0 if touch else 187.0
		var gw: float = 272.0 if touch else 324.0
		draw_rect(Rect2(gx,gy,gw,29),Color(0.07,0.13,0.18,0.94))
		draw_rect(Rect2(gx,gy,gw,29),Color("687f88"),false,1.0)
		var cue: String = guardian.phase_caption()
		var font_size: int = 10
		var cw: float = ThemeDB.fallback_font.get_string_size(cue,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		var nw: float = ThemeDB.fallback_font.get_string_size(guardian.display_name,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		if cw+nw>gw-22.0:
			font_size = 9
			cw = ThemeDB.fallback_font.get_string_size(cue,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		text_at(guardian.display_name,Vector2(gx+7,gy+10),font_size,Color("f6e3b0"))
		text_at(cue,Vector2(gx+gw-7-cw,gy+10),font_size,tone)
		var step: float = (gw-16.0)/float(guardian.max_hp)
		for i in range(guardian.max_hp):
			draw_rect(Rect2(gx+8+i*step,gy+14,step-2,6),Color("ec805f") if i < guardian.hp else Color("354550"))
		draw_rect(Rect2(gx+8,gy+23,gw-16,3),Color("354550"))
		draw_rect(Rect2(gx+8,gy+23,(gw-16)*guardian.phase_fraction(),3),tone)
	if w.status_time > 0.0 and game.state == "play":
		var value: String = w.status
		var tw: float = ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		var y: float = 48.0 if w.module_id != "none" else 32.0
		draw_rect(Rect2((480.0-tw)*0.5-6,y,tw+12,18),Color(0.07,0.13,0.18,0.82))
		text_at(value,Vector2((480.0-tw)*0.5,y+13),12,Color("f4dc9f"))

	# Developer/test overlay, hidden by default. Avoid the title, module,
	# guard, oxygen, touch and guardian bars.
	if game.probe.enabled and game.state=="play" and age>=2.8:
		var lines: Array[String] = game.probe.hud_lines()
		draw_rect(Rect2(317,70,158,36),Color(0.06,0.11,0.15,0.90))
		for i in range(lines.size()):
			text_at(lines[i],Vector2(322,80+i*10),9,Color("b7e2df"))
