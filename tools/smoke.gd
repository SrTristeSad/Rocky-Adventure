extends SceneTree
# Run after importing the project: godot --headless --path . --script res://tools/smoke.gd
# This checks instantiation and progress gates, not full platforming playthroughs.

var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func storage_fixture(coins: int) -> ConfigFile:
	var config := ConfigFile.new()
	config.set_value("progress","records",{"0":{"gems":1,"coins":coins,"time":10.0}})
	return config

func test_campaign_storage() -> void:
	var Store = preload("res://scripts/campaign_save.gd")
	var path: String = "user://rocky_storage_%d.cfg" % Time.get_ticks_usec()
	Store.cleanup_test_files(path)
	expect(Store.load_best(path)["source"]=="missing","Missing save not recognized")
	var legacy: ConfigFile = storage_fixture(12)
	expect(legacy.save(path)==OK and Store.load_best(path)["source"]=="primary","Legacy save rejected")
	var newer: ConfigFile = storage_fixture(20)
	newer.set_value("workshop","spent",5)
	newer.set_value("input","touch_mode",1)
	expect(Store.save_config(path,newer)==OK,"Transactional save failed")
	expect(Store.equal_config(Store.read_valid(path),newer),"Primary save round trip")
	expect(Store.equal_config(Store.read_valid(path+Store.BACKUP),legacy),"Previous committed save missing")
	var previous: PackedByteArray = FileAccess.get_file_as_bytes(path+Store.BACKUP)
	# Schema-valid parser input but invalid campaign payload.
	var invalid := ConfigFile.new()
	invalid.set_value("progress","records","invalid")
	expect(invalid.save(path)==OK,"Could not simulate corrupted primary")
	var recovered: Dictionary = Store.load_best(path)
	expect(recovered["source"]=="backup" and Store.equal_config(recovered["config"],legacy),"Corrupted primary did not recover backup")
	var replacement: ConfigFile = storage_fixture(25)
	expect(Store.save_config(path,replacement)==OK,"Save after recovery failed")
	expect(FileAccess.get_file_as_bytes(path+Store.BACKUP)==previous,"Corrupt primary overwrote good backup")
	expect(FileAccess.file_exists(path+Store.CORRUPT),"Corrupt primary not preserved")
	# Simulate process interruption after moving the old primary to backup.
	expect(storage_fixture(99).save(path+Store.PENDING)==OK,"Pending fixture write")
	expect(Store.equal_config(Store.load_best(path)["config"],replacement),"Pending file overrode committed primary")
	Store.remove_if_file(path)
	recovered = Store.load_best(path)
	expect(recovered["source"]=="backup" and Store.equal_config(recovered["config"],legacy),"Interrupted commit lost previous backup")
	expect(Store.save_config(path,storage_fixture(30))==OK,"Commit after interruption failed")
	expect(not FileAccess.file_exists(path+Store.PENDING),"Successful commit left pending file")
	var primary_bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	expect(DirAccess.make_dir_absolute(Store.absolute(path+Store.PENDING))==OK,"Could not simulate blocked pending path")
	expect(Store.save_config(path,storage_fixture(40))!=OK,"Blocked save reported success")
	expect(FileAccess.get_file_as_bytes(path)==primary_bytes,"Failed save changed committed primary")
	expect(FileAccess.get_file_as_bytes(path+Store.BACKUP)==previous,"Failed save changed backup")
	DirAccess.remove_absolute(Store.absolute(path+Store.PENDING))
	expect(Store.save_config(path,invalid)==ERR_INVALID_DATA,"Invalid data was committed")
	expect(FileAccess.get_file_as_bytes(path)==primary_bytes,"Invalid config changed committed data")
	# Real frame-clock values often lose sub-millisecond precision during
	# Godot 4.3's textual Variant serialization. Do not reject those saves.
	var elapsed: float = 0.0
	for frame in range(1,121):
		elapsed += 1.0/60.0
		if frame%37!=0:
			continue
		var timed: ConfigFile = storage_fixture(41)
		var timed_records: Dictionary = timed.get_value("progress","records",{})
		timed_records["0"]["time"] = elapsed
		timed.set_value("progress","records",timed_records)
		expect(Store.save_config(path,timed)==OK,"Fractional frame clock rejected by save")
		var reloaded: ConfigFile = Store.read_valid(path)
		expect(reloaded!=null,"Fractional time save unreadable")
		if reloaded!=null:
			var record: Dictionary = reloaded.get_value("progress","records",{})["0"]
			expect(absf(float(record["time"])-elapsed)<0.001,"Fractional time precision changed visibly")
			expect(record["coins"]==41 and record["gems"]==1,"Fractional time save changed rewards")
		var expected: PackedByteArray = timed.encode_to_text().to_utf8_buffer()
		expect(Store.verified_pending(path,expected),"Serialized UTF-8 verification failed")
		var different: PackedByteArray = storage_fixture(42).encode_to_text().to_utf8_buffer()
		expect(not Store.verified_pending(path,different),"Different valid payload accepted")
	# Even bytes matching the expectation must parse as a valid campaign.
	var invalid_bytes: PackedByteArray = invalid.encode_to_text().to_utf8_buffer()
	expect(invalid.save(path+Store.PENDING)==OK,"Invalid pending fixture write")
	expect(not Store.verified_pending(path+Store.PENDING,invalid_bytes),"Invalid schema passed byte verification")
	expect(not Store.verified_pending(path+Store.PENDING,PackedByteArray()),"Empty byte expectation accepted")
	Store.cleanup_test_files(path)
	expect(Store.load_best(path)["source"]=="missing","Storage fixture cleanup")
	print("PASS: campaign legacy save, verified commit, backup recovery, pending isolation and write failure")

func test_save_retry(game) -> void:
	var original: Dictionary = {"path":game.save_path,"records":game.records.duplicate(true),
		"spent":game.spent_coins,"selected":game.selected_module,"current":game.current,
		"touch":game.touch_mode,"sound":game.sound_enabled,"shake":game.shake_enabled,
		"pending":game.save_pending,"notice":game.save_notice}
	game.show_menu()
	var path: String = "user://rocky_retry_%d.cfg" % Time.get_ticks_usec()
	game.save_path = path
	game.load_progress()
	game.current = 0
	expect(game.save_progress(),"Retry fixture initial save")
	var blocker: String = game.CampaignSave.absolute(path+game.CampaignSave.PENDING)
	expect(DirAccess.make_dir_absolute(blocker)==OK,"Could not block save fixture")
	var baseline: PackedByteArray = FileAccess.get_file_as_bytes(path)
	game.start_level(0)
	game.world.coins = 13
	game.world.gems = 2
	game.world.elapsed = 12.0
	game.on_finish()
	expect(game.state=="win" and game.save_pending and game.records.has("0"),"Failed completion lost progress in memory")
	expect(game.save_retry_button.visible and not game.save_retry_button.disabled,"Result retry missing")
	expect(not game.retry_pending_save() and game.save_pending,"Retry succeeded while blocked")
	expect(FileAccess.get_file_as_bytes(path)==baseline,"Failed retry changed committed save")
	game.return_to_campaign()
	expect(game.campaign_menu.save_retry_button.visible,"Menu lost pending retry")
	expect(game.map_available(1),"Failed save hid in-memory unlock")
	# Sandbox can neither commit pending real progress nor clear it.
	game.begin_test_session()
	expect(game.save_pending and not game.campaign_menu.save_retry_button.visible,"Sandbox exposed real retry")
	expect(not game.retry_pending_save(),"Sandbox retried real save")
	game.end_test_session()
	expect(game.save_pending and game.records.has("0"),"Sandbox lost pending campaign")
	expect(DirAccess.remove_absolute(blocker)==OK,"Could not unblock save fixture")
	expect(game.retry_pending_save() and not game.save_pending,"Retry did not commit pending result")
	var saved: ConfigFile = game.CampaignSave.read_valid(path)
	expect(saved!=null and saved.get_value("progress","records",{})==game.records,"Retry saved wrong result")
	expect(not game.campaign_menu.save_retry_button.visible,"Successful retry still offered")
	# Failed module payment is rolled back and must not invent pending changes.
	game.selected_module = "repair"
	expect(game.save_progress(),"Could not save module fixture")
	game.start_level(0)
	game.world.hero.hp = 2
	expect(DirAccess.make_dir_absolute(blocker)==OK,"Could not block module payment")
	var balance: int = game.wallet()
	expect(not game.activate_module() and game.wallet()==balance and not game.save_pending,"Rolled-back purchase created dirty save")
	# A real unsaved setting stays pending, even if a later purchase fails.
	game.pause_game()
	game.toggle_feedback("sound")
	expect(game.save_pending and game.save_retry_button.visible,"Pause did not expose failed setting save")
	game.resume_game()
	expect(not game.activate_module() and game.save_pending and game.wallet()==balance,"Rolled-back purchase lost earlier dirty save")
	game.pause_game()
	expect(DirAccess.remove_absolute(blocker)==OK,"Could not unblock settings")
	expect(game.retry_pending_save() and not game.save_pending,"Pause retry failed")
	expect(game.save_retry_button.disabled and game.save_retry_button.text=="Progresso salvo","Pause success feedback missing")
	saved = game.CampaignSave.read_valid(path)
	expect(saved!=null and bool(saved.get_value("feedback","sound",true))==game.sound_enabled,"Settings retry not persisted")
	expect(game.wallet()==balance and not game.world.module_used,"Retry unexpectedly purchased module")
	game.show_menu()
	game.CampaignSave.cleanup_test_files(path)
	game.save_path = original["path"]
	game.records = original["records"]
	game.spent_coins = int(original["spent"])
	game.selected_module = str(original["selected"])
	game.current = int(original["current"])
	game.touch_mode = int(original["touch"])
	game.sound_enabled = bool(original["sound"])
	game.shake_enabled = bool(original["shake"])
	game.save_pending = bool(original["pending"])
	game.save_notice = str(original["notice"])
	game.show_menu()
	print("PASS: retry failed campaign result and settings, preserve rollback and sandbox isolation")

func test_performance_probe() -> void:
	var Probe = preload("res://scripts/performance_probe.gd")
	var p = Probe.new()
	p.reset_stage(1)
	expect(not p.enabled and not p.observe(0) and p.frames==0,"Performance probe default must be off")
	p.set_enabled(true)
	expect(not p.observe(1000000),"First frame must establish baseline")
	for i in range(1,61):
		p.observe(1000000+i*16667)
	expect(p.frames==60 and p.history.size()==1,"One-second diagnostic window")
	expect(absf(float(p.latest["fps"])-60.0)<0.01,"Measured FPS")
	expect(absf(float(p.latest["avg_frame_ms"])-16.667)<0.01,"Frame duration")
	expect(p.slow_frames==0,"Smooth frames flagged as slow")
	var before: int = p.elapsed_us
	p.suspend()
	p.observe(9000000)
	expect(p.elapsed_us==before,"Paused time entered diagnostics")
	p.observe(9050000)
	expect(p.slow_frames==1 and p.worst_us==50000,"Long frame was not recorded")
	p.set_enabled(false)
	p.observe(20000000)
	expect(p.elapsed_us==before+50000,"Disabled probe collected data")
	var report: Dictionary = p.report({"test":true})
	expect(report["stage"]==1 and report["summary"]["frames"]==61 and report["metadata"]["test"],"Diagnostic summary")
	var path: String = "user://rocky_probe_%d.json" % Time.get_ticks_usec()
	expect(p.save_report(path,{"test":true})==OK,"Diagnostic JSON save")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	expect(saved is Dictionary and saved.get("summary",{}).get("frames",0)==61,"Diagnostic JSON round trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	p.reset_stage(2)
	expect(p.frames==0 and p.history.is_empty() and p.latest.is_empty() and not p.enabled,"New stage retained old samples")
	expect(p.save_report(path)==ERR_UNAVAILABLE,"Empty diagnostic export")
	p.set_enabled(true)
	p.observe(0)
	for i in range(1,p.MAX_SAMPLES+3):
		p.observe(i*1000000)
	expect(p.history.size()==p.MAX_SAMPLES and p.dropped_samples==2,"Bounded diagnostic history")
	expect(p.frames==p.MAX_SAMPLES+2,"History truncation lost aggregate metrics")
	p.reset_stage(3)
	expect(p.enabled and p.frames==0 and p.dropped_samples==0,"Stage reset changed diagnostic toggle")
	print("PASS: optional frame probe, pause isolation, long frames, bounded history and local JSON export")

func test_guardian_balance(w, stage: int) -> void:
	var g = w.boss_node
	if not is_instance_valid(g):
		return
	var bot = w.hero
	var origin: Vector2 = g.origin
	var full_hp: int = g.max_hp
	var base: Array = g.TIMINGS[g.kind]
	g.active = true
	for rage in [false,true]:
		g.hp = maxi(1,floori(float(full_hp)*0.5)) if rage else full_hp
		for variant in range(2 if g.kind=="flame" else 1):
			g.position = origin
			g.round_index = variant
			w.shots.clear()
			bot.reset_at(origin-Vector2(40,0))
			g.begin_charge(bot)
			expect(is_equal_approx(g.timer,float(base[1 if rage else 0])) and g.phase_fraction()==1.0,"Guardian warning duration: %d" % stage)
			expect(g.phase_caption().contains("s") and g.cue()!="PREPARE-SE","Guardian attack-specific cue")
			var locked_aim: float = g.aim_x
			var locked_direction: float = g.direction
			bot.position = origin+Vector2(40,0)
			g._physics_process(0.01)
			expect(g.aim_x==locked_aim and g.direction==locked_direction,"Guardian retargeted after warning")
			g.begin_attack()
			for tick in range(90):
				if g.phase!="attack":
					break
				g.timer -= 1.0/60.0
				g.attack_step(1.0/60.0)
			expect(g.phase=="recover" and is_equal_approx(g.timer,float(base[2])),"Guardian recovery duration: %d" % stage)
			expect(g.vulnerable() and not g.body_dangerous(),"Guardian opening is unsafe")
			var expected: int = 0
			match g.attack_style:
				"desert_cactus": expected = 3
				"ice_bear": expected = 2
				"mine_cannon","fire_volley": expected = 4 if rage else 3
				"fire_wave": expected = 4 if rage else 2
			expect(w.shots.size()==expected,"Guardian projectile count: %d %s" % [stage,g.attack_style])
			for shot in w.shots:
				expect(bool(shot["guardian"]),"Guardian attack lost projectile ownership")
			expect(g.position.x>=g.left and g.position.x<=g.right,"Guardian escaped patrol")
	g.position = origin
	g.hp = full_hp
	g.hit_flash = 0.0
	w.shots.clear()
	# Use the real hit/contact path rather than directly calling receive_damage.
	bot.reset_at(origin)
	bot.invulnerable = 0.0
	g.set_phase("recover",g.recovery_time(),"idle")
	g._physics_process(0.0)
	expect(bot.hp==3 and g.hp==full_hp,"Vulnerable body contact still damages hero")
	g.begin_charge(bot)
	g._physics_process(0.0)
	expect(bot.hp==2,"Guardian contact no longer dangerous outside recovery")
	bot.reset_at(origin-Vector2(40,0))
	bot.begin_attack(1.0)
	bot.present_animation(bot.ATTACK_NAMES[bot.combo_step] if bot.knight else "attack",1.0,2 if bot.knight else 0)
	expect(bot.can_hit(origin),"Guardian melee test cannot reach target")
	g.begin_charge(bot)
	g._physics_process(0.0)
	expect(g.hp==full_hp,"Guardian took damage during warning")
	g.set_phase("recover",g.recovery_time(),"idle")
	g._physics_process(0.0)
	expect(g.hp==full_hp-bot.attack_damage() and g.phase=="approach","Valid melee strike did not close guardian opening")
	var once: int = g.hp
	g.hit_flash = 0.0
	g.set_phase("recover",g.recovery_time(),"idle")
	g._physics_process(0.0)
	expect(g.hp==once,"One swing damaged guardian twice")
	g.timer = g.duration*0.5
	expect(is_equal_approx(g.phase_fraction(),0.5),"Guardian timer bar fraction")
	w.restore_checkpoint()

func test_guardian(w, stage: int) -> void:
	var guardian = w.boss_node
	expect(is_instance_valid(guardian),"Missing guardian: %d" % stage)
	if not is_instance_valid(guardian):
		return
	var bot = w.hero
	expect(guardian.hp == guardian.max_hp and guardian.hp >= 4,"Initial guardian HP")
	expect(not w.gate_open,"Guardian gate must begin closed")
	guardian.active = true
	guardian.begin_charge(bot)
	expect(guardian.phase == "charge" and guardian.timer > 0.0,"Missing telegraph")
	guardian.begin_attack()
	expect(guardian.phase == "attack","Missing attack")
	# Advance the scripted attack without moving the hero or waiting for input.
	for tick in range(90):
		if guardian.phase != "attack":
			break
		guardian.timer -= 1.0/60.0
		guardian.attack_step(1.0/60.0)
	expect(guardian.phase == "recover" and guardian.timer >= 2.0,"Missing vulnerability window")
	expect(guardian.position.x >= guardian.left and guardian.position.x <= guardian.right,"Guardian left patrol bounds")
	if guardian.kind in ["desert_cactus","ice_bear","mine_cannon","flame"]:
		expect(not w.shots.is_empty(),"Guardian did not fire")
	# Satisfy the original gate requirements, then check that the guardian still blocks it.
	w.has_key = true
	w.switch_states.fill(true)
	for i in range(w.data.get("enemies",[]).size()):
		w.defeated[i] = true
	w.update_gate()
	expect(not w.gate_open,"Gate opened before guardian defeat")
	# Check the state transition independently of live input and hitbox physics.
	w.fire_enemy_shot(guardian.position,Vector2.ZERO,"cannon",false)
	for i in range(guardian.max_hp):
		guardian.receive_damage(bot)
	expect(w.boss_beaten and w.gate_open,"Guardian defeat did not open gate")
	expect(w.shots.size() == 1 and not bool(w.shots[0].get("guardian",false)),"Guardian projectile cleanup failed")
	w.restore_checkpoint()
	expect(is_instance_valid(w.boss_node) and not w.boss_beaten and not w.gate_open,"Checkpoint did not restore guardian")
	expect(w.boss_node.hp == w.boss_node.max_hp,"Checkpoint did not restore HP")

func unlock_secret(w) -> void:
	var rule = w.secrets
	match rule.mode:
		"symbols":
			for i in range(rule.order.size()):
				rule.strike(rule.order[i],100+i)
		"bridge":
			var bridge: Dictionary = w.suspension.bridges[rule.index]
			for i in range(bridge["locks"].size()):
				w.suspension.release_lock(rule.index,i,100+i)
			w.suspension.advance(rule.index,10.0)
		"plate":
			var at: Vector2 = w.puzzles.items[rule.index]["plate"]
			w.puzzles.move_weight(rule.index,at.x)
	if rule.mode=="panel":
		w.reveal_bonus()
	else:
		rule.step()

func test_secret_rules(w) -> void:
	var rule = w.secrets
	if rule.mode=="panel":
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	expect(not rule.ready(),"Secret started solved")
	w.reveal_bonus()
	expect(not w.bonus_unlocked,"Direct panel strike bypassed secret mechanism")
	if rule.mode=="symbols":
		expect(rule.strike(rule.order[0],1) and rule.progress==1,"First symbol rejected")
		expect(not rule.strike(rule.order[1],1) and rule.progress==1,"One attack activated multiple symbols")
		w.capture_checkpoint()
		rule.strike(rule.order[2],2)
		expect(rule.progress==0 and not rule.ready(),"Wrong symbol did not reset")
		w.restore_checkpoint()
		expect(rule.progress==1 and not w.bonus_unlocked,"Partial secret sequence not restored")
		for i in range(1,rule.order.size()):
			rule.strike(rule.order[i],10+i)
	elif rule.mode=="bridge":
		w.suspension.release_lock(rule.index,0,1)
		rule.step()
		expect(not w.bonus_unlocked,"Single cable revealed bridge secret")
		w.suspension.release_lock(rule.index,1,2)
		w.suspension.advance(rule.index,0.1)
		rule.step()
		expect(not w.bonus_unlocked,"Secret revealed before bridge landed")
		w.suspension.advance(rule.index,10.0)
	else:
		expect(w.puzzles.all_solved(),"Optional secret blocked required objectives")
		var at: Vector2 = w.puzzles.items[rule.index]["plate"]
		w.puzzles.move_weight(rule.index,at.x)
	rule.step()
	expect(rule.ready() and w.bonus_unlocked,"Secret mechanism did not reveal passage")
	w.capture_checkpoint()
	w.restore_checkpoint()
	expect(w.bonus_unlocked and rule.ready(),"Completed secret lost at checkpoint")
	w.snapshot = original
	w.restore_checkpoint()
	expect(not rule.ready() and not w.bonus_unlocked,"Secret rollback failed")

func test_bonus(w, stage: int) -> void:
	var bot = w.hero
	var original_position: Vector2 = w.point(w.data["spawn"])
	var initial_coins: int = w.coins
	var original_gate: bool = w.gate_open
	var reward: int = int(w.bonus["reward"])
	expect(not w.bonus_unlocked and not w.treasure_claimed and not w.in_bonus,"Secret initial state: %d" % stage)
	w.travel_bonus(true)
	expect(not w.in_bonus,"Unrevealed passage admitted hero")
	unlock_secret(w)
	bot.hp = 2
	bot.air = 5.0
	bot.shield_time = 6.0
	w.travel_bonus(true)
	expect(w.in_bonus and bot.position == w.bonus_point(w.bonus["spawn"]),"Secret entry failed")
	expect(bot.hp == 2 and is_equal_approx(bot.air,5.0),"Entry changed HP/air")
	expect(is_equal_approx(bot.shield_time,6.0),"Entry changed remaining shield time")
	expect(bot.camera.limit_left == int(w.bonus_origin.x),"Bonus camera bounds")
	w.claim_treasure()
	w.claim_treasure()
	expect(w.coins == initial_coins+reward and w.treasure_claimed,"Duplicate reward or missing treasure")
	w.travel_bonus(false)
	expect(not w.in_bonus and bot.position == w.point(w.bonus["entry"]),"Secret return failed")
	expect(bot.hp == 2 and is_equal_approx(bot.air,5.0),"Return changed HP/air")
	expect(is_equal_approx(bot.shield_time,6.0),"Return changed remaining shield time")
	expect(bot.camera.limit_left == 0 and w.gate_open == original_gate,"Return changed camera/gate")
	w.travel_bonus(true)
	w.restore_checkpoint()
	expect(not w.in_bonus and not w.treasure_claimed and not w.bonus_unlocked,"Secret checkpoint rollback")
	expect(w.coins == initial_coins and bot.position == original_position,"Bonus rollback lost position/coins")
	expect(bot.shield_time==0.0,"Checkpoint retained shield")
	unlock_secret(w)
	w.travel_bonus(true)
	w.claim_treasure()
	w.travel_bonus(false)
	w.capture_checkpoint()
	w.restore_checkpoint()
	expect(w.treasure_claimed and w.bonus_unlocked and w.coins == initial_coins+reward,"Captured secret state not preserved")
	w.travel_bonus(true)
	w.claim_treasure()
	expect(w.coins == initial_coins+reward,"Repeat entry duplicated reward")
	w.travel_bonus(false)

func test_workshop(game) -> void:
	# A legacy save has records but no workshop section.
	expect(game.wallet()==20 and game.spent_coins==0 and game.selected_module=="none","Legacy balance migration")
	game.open_workshop(0)
	expect(game.state=="shop","Workshop did not open")
	game.choose_module("repair")
	expect(game.selected_module=="repair" and game.wallet()==20,"Selection charged coins")
	game.start_level(0)
	var w = game.world
	expect(not game.activate_module() and game.wallet()==20,"Full HP repair charged")
	w.hero.hp = 2
	expect(game.activate_module() and w.hero.hp==3 and game.wallet()==15,"Repair transaction failed")
	expect(not game.activate_module() and game.wallet()==15,"Duplicate module purchase")
	w.restore_checkpoint()
	expect(w.module_used and not game.activate_module() and game.wallet()==15,"Checkpoint refunded module")
	game.show_menu()
	game.open_workshop(0)
	game.choose_module("shield")
	game.start_level(0)
	w = game.world
	expect(game.activate_module() and w.hero.shield_time>0.0 and game.wallet()==7,"Shield purchase failed")
	w.hero.invulnerable = 0.0
	w.hero.hurt(0.0)
	expect(w.hero.hp==3 and w.hero.shield_time==0.0,"Shield did not absorb exactly one hit")
	w.hero.invulnerable = 0.0
	w.hero.hurt(0.0)
	expect(w.hero.hp==2,"Shield blocked a second hit")
	game.show_menu()
	game.open_workshop(0)
	game.choose_module("overclock")
	game.start_level(0)
	w = game.world
	expect(game.activate_module() and game.wallet()==1 and w.hero.recovery_rate()==2.0,"Overclock purchase failed")
	w.hero.reset_at(w.checkpoint,true)
	expect(w.hero.recovery_rate()==2.0,"Transition cleared turbo")
	w.restore_checkpoint()
	expect(w.hero.recovery_rate()==1.0 and w.module_used,"Checkpoint restored consumed turbo")
	game.start_level(0)
	expect(not game.activate_module() and game.wallet()==1,"Insufficient balance allowed purchase")
	game.world.coins = 17
	game.on_finish()
	expect(game.wallet()==1,"Worse replay changed balance")
	game.start_level(0)
	game.world.coins = 26
	game.on_finish()
	expect(game.wallet()==7,"Replay failed to credit difference only")
	game.load_progress()
	expect(game.wallet()==7 and game.spent_coins==19 and game.selected_module=="overclock","Workshop save round trip failed")
	# The selected module can be used again next run, but not if the payment cannot be saved.
	game.start_level(0)
	var valid_path: String = game.save_path
	game.save_path = valid_path + "/missing/save.cfg"
	expect(not game.activate_module() and game.wallet()==7 and not game.world.module_used,"Failed save charged or activated module")
	game.save_path = valid_path
	game.show_menu()

func test_vine_lifts(w) -> void:
	var system = w.vine_lifts
	expect(system.lifts.size()==w.data.get("vine_lifts",[]).size(),"Vine lift manifest")
	if system.lifts.is_empty():
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var tex: Texture2D = preload("res://scripts/art.gd").tex(system.KNOTS)
	expect(is_instance_valid(tex) and tex.get_size()==Vector2(48,24),"Vine knot atlas")
	w.hero.frozen = true
	for i in range(system.lifts.size()):
		var lift: Dictionary = system.lifts[i]
		var collider: CollisionShape2D = lift["collider"]
		var start: Rect2 = lift["deck"]
		var end: Rect2 = lift["landing"]
		expect(lift["state"]=="tied" and collider.disabled and collider.one_way_collision,"Bundled deck started solid")
		expect(collider.shape.size==end.size,"Vine deck collision geometry")
		expect(system.activate(i) and not system.activate(i),"Duplicate vine release")
		system.advance(i,system.LOWER_TIME*0.5)
		var half: Rect2 = system.deck_rect(lift)
		expect(lift["state"]=="lowering" and collider.disabled and half.position.y>start.position.y and half.position.y<end.position.y,"Premature deck collision")
		expect(not bool(system.snapshot()[i]),"Partial descent persisted")
		system.advance(i,system.LOWER_TIME)
		await process_frame
		expect(lift["state"]=="ready" and not collider.disabled and system.deck_rect(lift).is_equal_approx(end),"Settled deck failed")
		expect(bool(system.snapshot()[i]),"Settled deck not recorded")
	w.capture_checkpoint()
	w.restore_checkpoint()
	w.hero.frozen = true
	await process_frame
	for lift in system.lifts:
		expect(lift["state"]=="ready" and not lift["collider"].disabled,"Checkpoint lost ready vine deck")
	w.snapshot = original
	w.restore_checkpoint()
	w.hero.frozen = true
	await process_frame
	for lift in system.lifts:
		expect(lift["state"]=="tied" and lift["collider"].disabled,"Retry retained released deck")
	w.hero.frozen = false

func test_sandstone_steps(w) -> void:
	var system = w.sandstone_steps
	expect(system.groups.size()==w.data.get("sandstone_steps",[]).size(),"Sandstone group manifest")
	if system.groups.is_empty():
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var tex: Texture2D = preload("res://scripts/art.gd").tex(system.ATLAS)
	expect(is_instance_valid(tex) and tex.get_size()==Vector2(64,48),"Sandstone atlas")
	w.hero.frozen = true
	for i in range(system.groups.size()):
		var group: Dictionary = system.groups[i]
		var plate: Vector2 = group["plate"]
		var steps: Array = group["steps"]
		for step in steps:
			var collider: CollisionShape2D = step["collider"]
			expect(collider.disabled and collider.one_way_collision and collider.shape.size==step["rect"].size,"Buried stone must be non-solid")
		system.press(i,1.0,plate,false)
		expect(group["state"]=="buried" and group["charge"]==0.0,"Airborne plate activation")
		system.press(i,1.0,plate+Vector2(40,0),true)
		expect(group["charge"]==0.0,"Distant plate activation")
		system.press(i,system.PRESS_TIME*0.5,plate,true)
		expect(group["state"]=="buried" and group["charge"]>0.0,"Pressure hold missing")
		system.press(i,1.0,plate+Vector2(40,0),true)
		expect(group["charge"]==0.0,"Pressure release did not reset")
		system.press(i,system.PRESS_TIME,plate,true)
		expect(group["state"]=="rising","Pressure plate did not activate")
		system.advance(i,system.RISE_TIME*0.5)
		for step in steps:
			expect(step["collider"].disabled,"Unsettled stone became solid")
		expect(not bool(system.snapshot()[i]),"Partial mechanism persisted")
		system.advance(i,system.RISE_TIME*0.5+0.001)
		await process_frame
		expect(not steps[0]["collider"].disabled,"First settled stone remained disabled")
		if steps.size()>1:
			expect(steps[1]["collider"].disabled and group["state"]=="rising","Staggered rise failed")
		# Exercise the exact terminal time, including the staggered second stone.
		var finish: float = system.settle_time(steps.size()-1)
		if steps.size()>1:
			system.advance(i,finish-float(group["age"])-0.0001)
			expect(group["state"]=="rising" and steps[-1]["collider"].disabled and not steps[-1]["ready"],"Last stone settled before its deadline")
		system.advance(i,2.0)
		await process_frame
		expect(float(group["age"])==finish,"Stone timer did not clamp to deadline")
		expect(group["state"]=="ready" and bool(system.snapshot()[i]),"Stone crossing failed to finish")
		for j in range(steps.size()):
			expect(system.rise_fraction(group,j)==1.0,"Completed stone not at exact visual endpoint")
		system.advance(i,10.0)
		expect(float(group["age"])==finish,"Completed stone timer advanced again")
		for step in steps:
			expect(not step["collider"].disabled and step["ready"],"Settled stone did not gain collision")
	w.capture_checkpoint()
	w.restore_checkpoint()
	w.hero.frozen = true
	await process_frame
	for group in system.groups:
		expect(group["state"]=="ready","Checkpoint lost crossing")
		for j in range(group["steps"].size()):
			expect(system.rise_fraction(group,j)==1.0,"Restored stone not at visual endpoint")
		for step in group["steps"]:
			expect(not step["collider"].disabled,"Checkpoint lost stone collision")
	w.snapshot = original
	w.restore_checkpoint()
	w.hero.frozen = true
	await process_frame
	for group in system.groups:
		expect(group["state"]=="buried" and group["charge"]==0.0,"Retry retained pressure state")
		for step in group["steps"]:
			expect(step["collider"].disabled,"Retry left stone collision active")
	w.hero.frozen = false

func test_frozen_springs(w) -> void:
	var system = w.frozen_springs
	expect(system.pads.size()==w.data.get("frozen_springs",[]).size(),"Frozen spring manifest")
	if system.pads.is_empty():
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var bot = w.hero
	var tex: Texture2D = preload("res://scripts/art.gd").tex(system.ATLAS)
	expect(is_instance_valid(tex) and tex.get_size()==Vector2(72,24),"Frozen spring atlas")
	if is_instance_valid(tex):
		for i in range(3):
			expect(tex.get_image().get_region(Rect2i(i*24,0,24,24)).get_used_rect().has_area(),"Empty frozen spring frame")
	for i in range(system.pads.size()):
		var pad: Dictionary = system.pads[i]
		var at: Vector2 = pad["p"]
		bot.reset_at(at-Vector2(16,0))
		w.spring_cooldown = 0.0
		expect(int(pad["layers"])==2 and not system.launch_near(at,true),"Frozen spring launched")
		system.step()
		expect(int(pad["layers"])==2,"Idle hero broke ice")
		bot.begin_attack(-1.0)
		bot.present_animation(bot.ATTACK_NAMES[bot.combo_step] if bot.knight else "attack",1.0,2 if bot.knight else 0)
		system.step()
		expect(int(pad["layers"])==2,"Wrong-facing swing broke ice")
		bot.reset_at(at-Vector2(16,0))
		bot.begin_attack(1.0)
		bot.present_animation(bot.ATTACK_NAMES[bot.combo_step] if bot.knight else "attack",1.0,2 if bot.knight else 0)
		expect(bot.can_hit(at),"Frozen spring approach not hittable")
		system.step()
		expect(int(pad["layers"])==1,"First valid attack did not crack ice")
		system.step()
		expect(int(pad["layers"])==1 and not system.launch_near(at,true),"Repeated frame broke both ice layers")
		var partial: Array = system.snapshot()
		system.restore(partial)
		expect(int(pad["layers"])==1,"Cracked ice checkpoint state lost")
		bot.reset_at(at-Vector2(16,0))
		bot.begin_attack(1.0)
		bot.present_animation(bot.ATTACK_NAMES[bot.combo_step] if bot.knight else "attack",1.0,2 if bot.knight else 0)
		system.step()
		expect(int(pad["layers"])==0,"Second attack did not free spring")
		expect(not system.launch_near(at,false),"Airborne spring triggered")
		expect(not system.launch_near(at+Vector2(20,0),true),"Distant spring triggered")
		bot.position = at
		expect(system.launch_near(at,true) and bot.velocity.y==-370.0 and bot.spring_launch_timer>0.0,"Released spring impulse")
		expect(not system.launch_near(at,true) and w.spring_cooldown>0.0,"Spring cooldown failed")
		expect(not system.hit(i,bot.swing_id+1),"Released spring broke again")
	w.capture_checkpoint()
	w.restore_checkpoint()
	for pad in system.pads:
		expect(int(pad["layers"])==0,"Checkpoint lost released spring")
	w.snapshot = original
	w.restore_checkpoint()
	for pad in system.pads:
		expect(int(pad["layers"])==2 and int(pad["last_swing"])==-1,"Retry retained broken ice")
	expect(w.spring_cooldown==0.0,"Retry retained spring cooldown")

func test_oxygen_balance(w) -> void:
	if str(w.data["theme"])!="water":
		return
	var bot = w.hero
	var original: Dictionary = w.snapshot.duplicate(true)
	bot.reset_at(w.checkpoint)
	bot.air = 2.0
	expect(bot.oxygen_state()=="land","Dry checkpoint classified as underwater")
	bot.step_air(0.5,false)
	expect(is_equal_approx(bot.air,5.0),"Land oxygen refill changed")
	bot.step_air(10.0,false)
	expect(bot.air==12.0,"Oxygen exceeds capacity")
	var deep: Vector2 = Vector2.ZERO
	for r in w.water_rects:
		if r.size.y<64.0:
			continue
		var probe: Vector2 = r.position+Vector2(8,32)
		bot.position = probe
		if bot.oxygen_state()=="submerged":
			deep = probe
			break
	expect(deep!=Vector2.ZERO,"No submerged oxygen probe")
	if deep!=Vector2.ZERO:
		bot.position = deep
		bot.air = 12.0
		bot.step_air(6.0,true)
		expect(is_equal_approx(bot.air,6.0) and bot.oxygen_hint().begins_with("OXIGÊNIO BAIXO"),"Low oxygen warning")
		bot.step_air(3.0,true)
		expect(is_equal_approx(bot.air,3.0) and bot.oxygen_hint().begins_with("SEM AR"),"Critical oxygen warning")
		bot.step_air(9.0,true)
		expect(bot.air==0.0 and bot.oxygen_hint().begins_with("SEM OXIGÊNIO"),"Oxygen depletion clamp")
	for a in w.data.get("air_pockets",[]):
		var r: Rect2 = w.area(a)
		bot.position = r.get_center()+Vector2(0,12)
		expect(bot.oxygen_state()=="pocket","Breathing region mismatch")
		bot.air = 3.0
		expect(bot.oxygen_hint()=="RECUPERANDO OXIGÊNIO","Air refill indicator missing")
		bot.step_air(0.5,true)
		expect(is_equal_approx(bot.air,7.5),"Air pocket refill changed")
		bot.step_air(2.0,true)
		expect(bot.air==12.0 and bot.oxygen_hint().is_empty(),"Refilled oxygen warning remained")
	if not w.data.get("air_pockets",[]).is_empty():
		var p: Vector2 = w.area(w.data["air_pockets"][0]).get_center()
		w.in_bonus = true
		expect(not w.has_air(p),"Main air pocket leaked into annex")
		w.in_bonus = false
	for r in w.bonus_air:
		expect(not w.has_air(r.get_center()),"Annex air pocket leaked into main stage")
		w.in_bonus = true
		expect(w.has_air(r.get_center()),"Annex air pocket inaccessible")
		w.in_bonus = false
	w.snapshot = original
	w.restore_checkpoint()
	expect(bot.air==12.0,"Checkpoint did not restore oxygen")

func test_water_currents(w) -> void:
	var system = w.water_currents
	expect(system.currents.size()==w.data.get("water_currents",[]).size(),"Current manifest")
	if system.currents.is_empty():
		expect(w.water_current_at(w.hero.position)==Vector2.ZERO,"Current on unrelated stage")
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var original_water: Array[Rect2] = w.water_rects.duplicate()
	var bot = w.hero
	var tex: Texture2D = preload("res://scripts/art.gd").tex(system.ATLAS)
	expect(is_instance_valid(tex) and tex.get_size()==Vector2(64,32),"Current valve atlas")
	for i in range(system.currents.size()):
		var current: Dictionary = system.currents[i]
		var wet: Rect2 = system.wet_area(current)
		var center: Vector2 = wet.get_center()
		var flow: Vector2 = current["flow"]
		var valve: Vector2 = current["valve"]
		expect(wet.has_area() and w.water_current_at(center)==Vector2.ZERO,"Inactive current produced force")
		bot.reset_at(valve-Vector2(16,0))
		system.step()
		expect(not current["enabled"],"Idle hero activated valve")
		bot.begin_attack(-1.0)
		bot.present_animation(bot.ATTACK_NAMES[bot.combo_step] if bot.knight else "attack",1.0,2 if bot.knight else 0)
		system.step()
		expect(not current["enabled"],"Wrong-facing attack activated valve")
		bot.reset_at(valve-Vector2(16,0))
		bot.begin_attack(1.0)
		bot.present_animation(bot.ATTACK_NAMES[bot.combo_step] if bot.knight else "attack",1.0,2 if bot.knight else 0)
		expect(bot.can_hit(valve) and w.is_water(bot.position-Vector2(0,1)),"Valve approach not accessible underwater")
		system.step()
		expect(current["enabled"] and not system.activate(i),"Valve did not activate exactly once")
		expect(w.water_current_at(center).is_equal_approx(flow),"Active current direction or strength")
		expect(w.water_current_at(Vector2(-500,-500))==Vector2.ZERO,"Current escaped wet region")
		expect(w.water_current_at(Vector2(wet.position.x,center.y))==Vector2.ZERO,"Current edge abrupt")
		expect(w.water_current_at(Vector2(wet.position.x+6.0,center.y)).is_equal_approx(flow*0.5),"Current edge fade")
		bot.position = center+Vector2(0,1)
		var against: Vector2 = -flow.normalized()
		var target: Vector2 = bot.swim_target(against.x,against.y)
		expect(target.dot(against)>0.0,"Swimmer cannot oppose current")
		expect(bot.swim_target(0.0,0.0).is_equal_approx(Vector2(0,8)+flow),"Current not applied to swim target")
		expect(bot.swim_target(1.0,-1.0).is_equal_approx(Vector2(92,-85)+flow),"Current modified authored swim response")
		var saved_pool: Rect2 = w.water_rects[int(current["pool"])]
		w.water_rects[int(current["pool"])] = Rect2(saved_pool.end,Vector2.ZERO)
		expect(w.water_current_at(center)==Vector2.ZERO,"Dry current still active")
		w.water_rects[int(current["pool"])] = saved_pool
		w.in_bonus = true
		expect(w.water_current_at(center)==Vector2.ZERO,"Main current leaked into annex")
		w.in_bonus = false
	expect(w.water_rects==original_water,"Current modified water volume")
	w.capture_checkpoint()
	w.restore_checkpoint()
	for current in system.currents:
		expect(current["enabled"],"Checkpoint lost open valve")
	w.snapshot = original
	w.restore_checkpoint()
	for current in system.currents:
		expect(not current["enabled"],"Retry retained open valve")
	expect(w.water_rects==original_water,"Retry modified water volume")

func test_mine_carts(w) -> void:
	var system = w.mine_carts
	expect(system.carts.size()==w.data.get("mine_carts",[]).size(),"Minecart manifest")
	if system.carts.is_empty():
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var bot = w.hero
	var tex: Texture2D = preload("res://scripts/art.gd").tex(system.ATLAS)
	expect(is_instance_valid(tex) and tex.get_size()==Vector2(56,24),"Minecart atlas")
	bot.frozen = true
	for i in range(system.carts.size()):
		var cart: Dictionary = system.carts[i]
		var body: AnimatableBody2D = cart["body"]
		var col: CollisionShape2D = cart["collider"]
		var stations: Array = cart["stations"]
		var left: Vector2 = cart["left"]
		var right: Vector2 = cart["right"]
		var boarding: Vector2 = left+Vector2(16,0)
		expect(col.one_way_collision and col.shape.size==Vector2(32,8) and body.collision_layer==1,"Minecart deck collision")
		expect(int(cart["dock"])==0 and not cart["moving"],"Minecart initial dock")
		expect(not system.request(boarding,false),"Airborne cart command")
		expect(not system.request(Vector2(-500,-500),true),"Remote cart command")
		expect(system.request(stations[0],true) and not cart["moving"],"Cart left without passenger")
		expect(system.request(boarding,true) and cart["moving"] and int(cart["target"])==1,"Boarded departure failed")
		expect(not system.depart(i,0),"Moving cart reversed mid-trip")
		system.advance(i,0.2)
		expect(float(cart["x"])>left.x and float(cart["x"])<right.x,"Minecart skipped transit")
		expect(int(system.snapshot()[i])==0,"Transit checkpoint not docked")
		system.advance(i,10.0)
		expect(not cart["moving"] and int(cart["dock"])==1 and float(cart["x"])==right.x,"Minecart arrival failed")
		expect(system.request(stations[0],true) and int(cart["target"])==0,"Remote station call failed")
		system.advance(i,10.0)
		expect(int(cart["dock"])==0 and float(cart["x"])==left.x,"Minecart return failed")
		expect(system.request(stations[1],true) and int(cart["target"])==1,"Opposite call failed")
		system.advance(i,10.0)
		expect(int(cart["dock"])==1,"Minecart return to opposite station failed")
	w.capture_checkpoint()
	var before_restore: Array[RID] = []
	for cart in system.carts:
		before_restore.append(cart["body"].get_rid())
	w.restore_checkpoint()
	bot.frozen = true
	await process_frame
	for i in range(system.carts.size()):
		var cart: Dictionary = system.carts[i]
		expect(int(cart["dock"])==1 and not cart["moving"] and is_equal_approx(cart["body"].position.x,float(cart["right"].x)),"Checkpoint lost cart dock")
		expect(cart["body"].get_rid()!=before_restore[i],"Checkpoint retained old cart physics body")
	w.snapshot = original
	w.restore_checkpoint()
	bot.frozen = true
	await process_frame
	for cart in system.carts:
		expect(int(cart["dock"])==0 and not cart["moving"] and is_equal_approx(cart["body"].position.x,float(cart["left"].x)),"Retry retained cart dock")
	# On the non-combat stage, verify that the real Godot moving platform carries
	# a standing hero with no movement input or manual position updates.
	if int(w.data["stage"])==3:
		var first: Dictionary = system.carts[0]
		# Allow the physics server to register the rebuilt collider. Check the
		# real broadphase with a ray, not just the visual node position.
		await physics_frame
		await physics_frame
		var start: Vector2 = first["left"]+Vector2(16,-4)
		var query := PhysicsRayQueryParameters2D.create(start-Vector2(0,8),start+Vector2(0,16),1)
		var contact: Dictionary = w.get_world_2d().direct_space_state.intersect_ray(query)
		expect(contact.get("collider")==first["body"],"Restored cart missing at its physical station")
		bot.reset_at(start)
		bot.frozen = false
		for tick in range(30):
			await physics_frame
			if bot.is_on_floor():
				break
		var landed: bool = bot.is_on_floor() and system.on_deck(first,bot.position,true)
		expect(landed,"Hero did not land on cart: feet=%s cart=%s" % [bot.position,first["body"].position])
		if landed:
			var initial_x: float = bot.position.x
			expect(system.request(bot.position,bot.is_on_floor()),"Physical boarding failed")
			for tick in range(65):
				await physics_frame
			expect(int(first["dock"])==1 and not first["moving"],"Physical cart trip did not finish")
			var carried: bool = bot.position.x>initial_x+36.0 and bot.is_on_floor() and system.on_deck(first,bot.position,true)
			expect(carried,"Moving cart did not carry grounded hero: feet=%s cart=%s" % [bot.position,first["body"].position])
			if carried:
				expect(system.request(bot.position,bot.is_on_floor()),"Physical return boarding failed")
				for tick in range(65):
					await physics_frame
				expect(int(first["dock"])==0 and not first["moving"] and absf(bot.position.x-initial_x)<8.0 and bot.is_on_floor() and system.on_deck(first,bot.position,true),"Physical return trip failed")
		bot.frozen = true
		w.snapshot = original
		w.restore_checkpoint()
	bot.frozen = false

func test_steam_vents(w) -> void:
	var system = w.steam_vents
	expect(system.vents.size()==w.data.get("steam_vents",[]).size(),"Steam vent manifest")
	if system.vents.is_empty():
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var bot = w.hero
	var tex: Texture2D = preload("res://scripts/art.gd").tex(system.ATLAS)
	expect(is_instance_valid(tex) and tex.get_size()==Vector2(128,96),"Steam atlas")
	if is_instance_valid(tex):
		var img: Image = tex.get_image()
		for i in range(4):
			expect(img.get_region(Rect2i(i*32,0,32,64)).get_used_rect().has_area(),"Empty steam plume frame")
			expect(img.get_region(Rect2i(i*32,64,32,32)).get_used_rect().has_area(),"Empty steam device frame")
	for i in range(system.vents.size()):
		var vent: Dictionary = system.vents[i]
		var valve: Vector2 = vent["valve"]
		var pad: Vector2 = vent["pad"]
		bot.reset_at(valve)
		w.spring_cooldown = 0.0
		expect(system.phase(vent)=="off" and not system.launch_near(pad,true),"Closed steam vent launched")
		expect(not system.request(valve,false) and not system.request(valve+Vector2(16,0),true),"Invalid steam valve command")
		expect(system.request(valve,true) and system.phase(vent)=="charging","Steam valve failed to start")
		system.advance(i,system.CHARGE_TIME-0.01)
		expect(system.phase(vent)=="charging" and not system.launch_near(pad,true),"Steam jet fired before warning ended")
		system.advance(i,0.02)
		expect(system.phase(vent)=="active","Steam jet did not start")
		expect(not system.launch_near(pad,false) and not system.launch_near(pad+Vector2(12,0),true),"Steam jet launched outside pad")
		bot.position = pad
		expect(system.launch_near(pad,true) and bot.velocity.y==-370.0 and bot.spring_launch_timer>0.0,"Steam jet impulse")
		expect(not system.launch_near(pad,true),"Steam jet ignored shared cooldown")
		w.spring_cooldown = 0.0
		system.advance(i,system.ACTIVE_END-float(vent["age"])+0.01)
		expect(system.phase(vent)=="cooling" and not system.launch_near(pad,true),"Cooling jet launched")
		system.advance(i,system.CYCLE-float(vent["age"])+0.01)
		expect(system.phase(vent)=="charging","Steam cycle failed to wrap")
		expect(system.request(valve,true) and system.phase(vent)=="off" and float(vent["age"])==0.0,"Steam valve did not close")
		expect(system.request(valve,true),"Steam valve did not reopen")
		system.advance(i,1.2)
		w.in_bonus = true
		expect(not system.launch_near(pad,true) and not system.request(valve,true),"Steam leaked into bonus room")
		w.in_bonus = false
	w.capture_checkpoint()
	w.restore_checkpoint()
	for vent in system.vents:
		expect(vent["enabled"] and system.phase(vent)=="charging" and float(vent["age"])==0.0,"Checkpoint failed to restart steam warning")
	w.snapshot = original
	w.restore_checkpoint()
	for vent in system.vents:
		expect(system.phase(vent)=="off","Retry retained open steam valve")
	# In the first tower, the real hero must rise through a one-way platform
	# and land on it using only the steam impulse and ordinary gravity.
	if int(w.data["stage"])==3:
		var first: Dictionary = system.vents[0]
		var pad: Vector2 = first["pad"]
		bot.reset_at(pad-Vector2(0,4))
		expect(system.request(first["valve"],true),"Physical steam valve failed")
		var launched: bool = false
		var landed: bool = false
		for tick in range(180):
			await physics_frame
			if bot.velocity.y<-250.0:
				launched = true
			if launched and bot.is_on_floor() and absf(bot.position.y-(pad.y-48.0))<3.0:
				landed = true
				break
		expect(launched,"Physical steam launch missing")
		expect(landed,"Steam failed to reach elevated platform: feet=%s pad=%s" % [bot.position,pad])
		w.snapshot = original
		w.restore_checkpoint()

func test_stage_interact_touch(game) -> void:
	var w = game.world
	var control = game.touch_controls
	var old_mode: int = game.touch_mode
	game.touch_mode = 1
	game.sync_touch_controls()
	var expected: bool = not w.bonus.is_empty() or not w.mine_carts.carts.is_empty() or not w.steam_vents.vents.is_empty()
	expect(control.available("interact")==expected,"Mobile interact visibility mismatch: %s" % w.data["name"])
	var at: Vector2 = control.BUTTONS["interact"].get_center()
	control.finger_down(99,at)
	var input = preload("res://scripts/touch_input.gd")
	expect(input.pressed("interact")==expected,"Mobile interact press mismatch: %s" % w.data["name"])
	control.finger_up(99,at)
	expect(not input.pressed("interact"),"Mobile interact remained pressed")
	game.touch_mode = old_mode
	game.sync_touch_controls()

func test_pacing_checkpoints(w) -> void:
	var checks: Dictionary = {1:Vector2(79,14),4:Vector2(54,13),6:Vector2(64.5,12),8:Vector2(64.25,17),18:Vector2(48,11),23:Vector2(57.5,15),25:Vector2(53.5,12)}
	var number: int = (int(w.data["region"])-1)*5+int(w.data["stage"])
	if not checks.has(number):
		return
	var pt: Vector2 = checks[number]*16.0
	var index: int = -1
	for i in range(w.data["checkpoints"].size()):
		if w.point(w.data["checkpoints"][i])==pt:
			index = i
			break
	expect(index>=0,"New pacing checkpoint missing")
	if index<0:
		return
	var old_checkpoint: Vector2 = w.checkpoint
	var old_index: int = w.active_checkpoint
	var old_snapshot: Dictionary = w.snapshot.duplicate(true)
	var old_attempts: int = w.attempts
	w.hero.reset_at(pt)
	w.hero.hp = 2
	w._physics_process(0.0)
	expect(w.active_checkpoint==index and w.checkpoint==pt,"New checkpoint did not activate: %s" % w.data["name"])
	expect(w.hero.hp==3,"Checkpoint healing failed")
	expect(w.attempts==old_attempts,"Checkpoint modified attempt count")
	w.restore_checkpoint()
	expect(w.hero.position==pt and w.active_checkpoint==index,"New checkpoint did not restore hero")
	w.checkpoint = old_checkpoint
	w.active_checkpoint = old_index
	w.snapshot = old_snapshot
	w.restore_checkpoint()

func test_hazard_signals(w) -> void:
	var signals = preload("res://scripts/hazard_signals.gd")
	expect(signals.pulse_state(-1.0)=="disabled" and not signals.pulse_dangerous(-1.0),"Disabled circuit danger")
	expect(signals.pulse_state(0.399)=="safe" and signals.pulse_state(0.4)=="warning","Pulse warning threshold")
	expect(not signals.pulse_dangerous(0.619) and signals.pulse_dangerous(0.62),"Pulse contact threshold")
	expect(is_equal_approx(signals.pulse_remaining(0.40,4.0),0.88),"Warning countdown")
	expect(is_equal_approx(signals.pulse_remaining(0.75,4.0),1.0),"Active countdown")
	expect(is_equal_approx(signals.pulse_fraction(0.0),1.0) and is_equal_approx(signals.pulse_fraction(0.62),1.0),"Pulse bar reset")
	expect(signals.pulse_hint(-1.0,4.0).is_empty(),"Disabled circuit hint")
	var saved: Vector2 = w.hero.position
	if not w.data.get("pulse",[]).is_empty():
		var r: Rect2 = w.area(w.data["pulse"][0])
		w.hero.position = r.get_center()
		expect(not w.nearby_pulse_hint().is_empty(),"Nearby timing hint missing")
		w.hero.position = Vector2(-2000,-2000)
		expect(w.nearby_pulse_hint().is_empty(),"Distant timing hint")
	w.hero.position = saved

func test_stage_events(w) -> void:
	var event = w.stage_events
	if not event.chase.is_empty():
		var start: float = float(event.chase["start"])*16.0
		var finish: float = float(event.chase["end"])*16.0
		expect(not event.update_chase(0.0,start-1.0) and event.chase_state=="idle","Chase started before trigger")
		expect(not event.update_chase(0.0,start) and event.chase_state=="warning","Missing chase countdown")
		expect(event.hint().begins_with("FUJA"),"Chase warning hint")
		expect(start-event.front>=128.0,"Chase spawned too close")
		var initial_front: float = event.front
		expect(not event.update_chase(1.0,start) and event.front==initial_front,"Chase moved during warning")
		event.update_chase(1.0,start)
		expect(event.chase_state=="running","Chase failed to begin")
		expect(event.hint().begins_with("CORRA"),"Chase route hint")
		expect(event.update_chase(4.0,start),"Waiting bot escaped advancing wall")
		event.reset()
		expect(event.chase_state=="idle" and event.front==0.0,"Chase reset failed")
		var checkpoint_x: float = w.point(w.data["checkpoints"][0]).x
		event.update_chase(0.0,checkpoint_x)
		expect(event.chase_state=="warning" and checkpoint_x-event.front>=128.0,"Checkpoint chase restart unsafe")
		expect(not event.update_chase(0.0,finish) and event.chase_state=="done","Safe zone did not end chase")
		w.restore_checkpoint()
		expect(event.chase_state=="idle","Checkpoint did not reset chase")
	elif not event.traps.is_empty():
		var trap: Dictionary = event.traps[0]
		var landing: Vector2 = trap["landing"]
		w.hero.reset_at(landing+Vector2(0,8))
		w.hero.invulnerable = 0.0
		event.update(0.0)
		expect(trap["state"]=="warning" and w.hero.hp==3,"Falling trap missing harmless warning")
		expect(event.hint().begins_with("QUEDA EM"),"Falling countdown missing")
		event.update(0.4)
		expect(trap["state"]=="warning" and w.hero.hp==3,"Falling trap warning too short")
		event.update(0.6)
		expect(trap["state"]=="fall","Falling trap did not release")
		expect(event.hint().begins_with("CUIDADO"),"Falling danger hint missing")
		for tick in range(90):
			if trap["state"]=="spent":
				break
			event.update(1.0/60.0)
		expect(trap["state"]=="spent" and w.hero.hp==2,"Falling trap hit/one-shot state failed")
		event.update(2.0)
		expect(w.hero.hp==2,"Spent trap hit again")
		w.restore_checkpoint()
		expect(event.traps[0]["state"]=="idle" and w.hero.hp==3,"Checkpoint did not reset trap")

func test_scenery(w) -> void:
	expect(w.scenery.region_index == int(w.data["region"])-1,"Scenery region mismatch")
	expect(w.scenery.placements.size()==3,"Scenery composition missing")
	expect(w.scenery.far_atlas != null and w.scenery.near_atlas != null and w.scenery.landmarks != null,"Scenery textures missing")

func test_enemy_patrol(w) -> void:
	for enemy in w.enemy_nodes:
		if not is_instance_valid(enemy) or enemy.right <= enemy.left:
			continue
		var saved: Vector2 = enemy.position
		var saved_dir: float = enemy.dir
		enemy.position.x = enemy.left
		enemy.dir = -1.0
		enemy.patrol(0.1)
		expect(enemy.dir == 1.0 and enemy.position.x >= enemy.left,"Enemy left edge reversal")
		enemy.position.x = enemy.right
		enemy.dir = 1.0
		enemy.patrol(0.1)
		expect(enemy.dir == -1.0 and enemy.position.x <= enemy.right,"Enemy right edge reversal")
		enemy.position.x = enemy.right
		enemy.dir = 1.0
		enemy.dash_step(0.1)
		expect(enemy.dash_blocked and enemy.dir == 1.0,"Dash reversed at boundary")
		enemy.dash_blocked = false
		enemy.position = saved
		enemy.dir = saved_dir
		enemy.update_facing()

func test_puzzles(w) -> void:
	if w.puzzles.items.is_empty():
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var required: bool = false
	for item in w.puzzles.items:
		required = required or bool(item["required"])
	expect(w.puzzles.all_solved()!=required,"Initial required puzzle state")
	for i in range(w.puzzles.items.size()):
		var item: Dictionary = w.puzzles.items[i]
		var plate: Vector2 = item["plate"]
		w.puzzles.move_weight(i,plate.x)
		expect(item["solved"] and is_equal_approx(item["body"].position.x,plate.x),"Pressure plate did not latch")
	expect(w.puzzles.all_solved(),"Puzzle did not finish")
	w.restore_checkpoint()
	expect(w.puzzles.all_solved()!=required and w.puzzles.solved_count()==0,"Checkpoint did not restore unsolved weights")
	for i in range(w.puzzles.items.size()):
		var item: Dictionary = w.puzzles.items[i]
		var plate: Vector2 = item["plate"]
		w.puzzles.move_weight(i,plate.x)
	w.capture_checkpoint()
	w.restore_checkpoint()
	expect(w.puzzles.all_solved(),"Solved puzzle was lost after checkpoint")
	w.snapshot = original
	w.restore_checkpoint()

func test_machines(w) -> void:
	var system = w.machines
	if system.systems.is_empty() and system.relays.is_empty():
		return
	expect(w.enemy_nodes.is_empty(),"Environmental stage spawned enemies")
	expect(not system.all_done(),"Machine stage starts solved")
	var original: Dictionary = w.snapshot.duplicate(true)
	if not system.systems.is_empty():
		var machine: Dictionary = system.systems[0]
		expect(not machine["lift"].powered,"Elevator started before the machine")
		system.activate(0)
		expect(machine["state"]=="gear","Lever failed to start gear")
		system.advance(0,0.5)
		expect(machine["state"]=="gear","Gear phase skipped")
		system.advance(0,0.3)
		expect(machine["state"]=="cart","Gear did not release cart")
		system.advance(0,0.1)
		expect(machine["state"]=="cart" and not machine["lift"].powered,"Cart phase skipped")
		system.advance(0,3.0)
		expect(machine["state"]=="collapse" and not machine["lift"].powered,"Cart did not hit barricade")
		system.advance(0,0.5)
		expect(machine["state"]=="done" and machine["lift"].powered,"Collapse did not power lift")
	if not system.relays.is_empty():
		w.has_key = true
		w.update_gate()
		expect(not w.gate_open,"Key bypassed circuit requirements")
		for i in range(4):
			expect(system.relay_index(i)==int(i/2),"JSON relay index did not resolve")
		system.activate_relay(0)
		expect(w.pulse_phase(0)<0.0 and w.pulse_phase(1)<0.0,"Circuit A remained energized")
		expect(w.pulse_phase(2)>=0.0 and not w.gate_open,"Circuit A disabled the wrong circuit or gate")
		system.activate_relay(1)
		expect(w.pulse_phase(2)<0.0 and w.pulse_phase(3)<0.0 and w.gate_open,"Circuit B did not complete the exit")
	expect(system.all_done(),"Machine stage remained unsolved")
	w.capture_checkpoint()
	w.restore_checkpoint()
	expect(system.all_done(),"Checkpoint lost completed machinery")
	w.snapshot = original
	w.restore_checkpoint()
	expect(not system.all_done(),"Checkpoint failed to restore unsolved machinery")
	if not system.systems.is_empty():
		expect(not system.systems[0]["lift"].powered,"Rollback left elevator powered")
	if not system.relays.is_empty():
		expect(w.pulse_phase(0)>=0.0 and not w.gate_open,"Rollback left circuit disabled or gate open")

func test_environment(w) -> void:
	if not w.tree_bridges.trees.is_empty():
		var system = w.tree_bridges
		var tree: Dictionary = system.trees[0]
		var original: Dictionary = w.snapshot.duplicate(true)
		var col: CollisionShape2D = tree["bridge"].get_child(0)
		expect(tree["state"]=="upright" and col.disabled,"Tree initial collision")
		system.activate(0)
		system.advance(0,0.4)
		expect(tree["state"]=="falling","Tree skipped fall")
		system.advance(0,0.6)
		expect(tree["state"]=="fallen","Tree did not complete bridge")
		w.capture_checkpoint()
		w.restore_checkpoint()
		expect(tree["state"]=="fallen","Checkpoint lost fallen tree")
		w.snapshot = original
		w.restore_checkpoint()
		expect(tree["state"]=="upright","Tree rollback failed")
	if bool(w.data.get("collapse_fragile",false)):
		expect(w.enemy_nodes.is_empty(),"Ice stage has enemies")
		var count: int = 0
		for platform in w.platforms:
			if platform.permanent_collapse:
				count += 1
				platform.break_platform()
				platform.advance_broken(3.0)
				expect(platform.broken,"Ice rebuilt itself")
		expect(count==w.data["fragile"].size(),"Collapse count mismatch")
		w.restore_checkpoint()
		for platform in w.platforms:
			if platform.permanent_collapse:
				expect(not platform.broken and platform.crack==0.0,"Ice reset failed")

func test_waterworks(w) -> void:
	var system = w.waterworks
	if system.basins.is_empty():
		return
	expect(w.enemy_nodes.is_empty() and system.basins.size()==3,"Reservoir stage configuration")
	var original: Dictionary = w.snapshot.duplicate(true)
	var first: Dictionary = system.basins[0]
	var middle: Dictionary = system.basins[1]
	var last: Dictionary = system.basins[2]
	var pool: Rect2 = first["original"]
	var probe: Vector2 = pool.get_center()
	expect(not w.is_water(probe) and not system.all_done(),"Empty basin began wet")
	system.activate_bank(0)
	system.advance(0,1.0)
	expect(first["phase"]=="filling" and not w.is_water(probe),"Fill jumped to full")
	system.advance(0,3.0)
	expect(first["phase"]=="done" and w.is_water(probe) and is_equal_approx(w.surface_y(probe),pool.position.y),"Swimming volume did not fill")
	var center: Vector2 = middle["original"].get_center()
	expect(w.is_water(center),"Middle reservoir must begin full")
	system.activate_bottom(1)
	expect(middle["phase"]=="idle","Dry pump worked underwater")
	system.activate_bank(1)
	system.advance(1,1.0)
	expect(middle["phase"]=="draining","Drain skipped animation")
	w.capture_checkpoint()
	system.advance(1,3.0)
	expect(middle["phase"]=="drained" and not w.is_water(center),"Drain left swimming volume")
	w.restore_checkpoint()
	expect(middle["phase"]=="draining" and first["phase"]=="done","Partial water state lost at checkpoint")
	system.advance(1,3.0)
	system.activate_bottom(1)
	system.advance(1,3.0)
	expect(middle["phase"]=="done" and w.is_water(center),"Dry pump failed to refill")
	system.activate_bottom(2)
	system.advance(2,3.0)
	expect(last["phase"]=="done" and system.all_done(),"Emergency valve failed or exit blocked")
	w.capture_checkpoint()
	w.restore_checkpoint()
	expect(system.all_done(),"Completed reservoirs lost at checkpoint")
	w.snapshot = original
	w.restore_checkpoint()
	expect(not system.all_done() and not w.is_water(probe) and w.is_water(center),"Initial water state not restored")

func test_suspension(w) -> void:
	var system = w.suspension
	if system.bridges.is_empty() or int(system.bridges[0]["requires_plate"])>=0:
		return
	expect(w.enemy_nodes.is_empty() and system.bridges.size()==2,"Suspension stage configuration")
	var original: Dictionary = w.snapshot.duplicate(true)
	var a: Dictionary = system.bridges[0]
	var b: Dictionary = system.bridges[1]
	var deck: Rect2 = a["deck"]
	expect(a["phase"]=="held" and is_equal_approx(float(a["y"]),deck.position.y),"Bridge initial state")
	expect(system.release_lock(0,0,1),"Single lock refused")
	system.advance(0,0.5)
	expect(a["phase"]=="lowering" and a["y"]>deck.position.y and a["y"]<a["landing"],"Bridge did not lower gradually")
	system.advance(0,2.0)
	expect(a["phase"]=="landed" and is_equal_approx(float(a["y"]),float(a["landing"])),"Bridge did not land")
	expect(system.release_lock(1,0,2) and b["phase"]=="held","First lock released entire double bridge")
	expect(not system.release_lock(1,1,2),"One swing released two locks")
	w.capture_checkpoint()
	expect(system.release_lock(1,1,3),"Second lock refused")
	system.advance(1,2.0)
	expect(b["phase"]=="landed","Double bridge failed to descend")
	w.restore_checkpoint()
	expect(a["phase"]=="landed" and b["phase"]=="held" and b["released"][0] and not b["released"][1],"Checkpoint lost bridge or partial release")
	expect(system.release_lock(1,1,4),"Remaining lock cannot release after checkpoint")
	system.advance(1,0.3)
	w.capture_checkpoint()
	var saved_y: float = b["y"]
	system.advance(1,3.0)
	w.restore_checkpoint()
	expect(b["phase"]=="lowering" and is_equal_approx(float(b["y"]),saved_y),"Mid-descent checkpoint failed")
	w.snapshot = original
	w.restore_checkpoint()
	expect(a["phase"]=="held" and b["phase"]=="held" and b["released"].count(true)==0,"Initial suspension reset failed")

func test_breaches(w) -> void:
	var system = w.breaches
	if system.walls.is_empty():
		return
	expect(system.walls.size()==2 and not system.all_open(),"Initial barricade configuration")
	var original: Dictionary = w.snapshot.duplicate(true)
	var a: Dictionary = system.walls[0]
	var b: Dictionary = system.walls[1]
	var source_a: int = a["source"]
	var source_b: int = b["source"]
	var rect: Rect2 = a["rect"]
	var cannon: Vector2 = a["cannon"]
	var at := Vector2(rect.position.x-4.0,cannon.y-14.0)
	var hit := {"collider":a["body"],"position":at}
	expect(system.active(source_a) and system.active(source_b),"Protected cannon missing")
	expect(not system.impact(hit,{"kind":"cannon","source_id":source_b}),"Wrong cannon broke wall")
	expect(not system.impact(hit,{"kind":"fire","source_id":source_a}),"Wrong projectile broke wall")
	expect(not system.impact({"collider":b["body"],"position":at},{"kind":"cannon","source_id":source_a}),"Shot went through a different collider")
	w.switch_states.fill(true)
	w.update_gate()
	expect(not w.gate_open,"Switches bypassed barricades")
	# A real physics ray is used by update_shots; no manual wall-hit injection here.
	w.fire_enemy_shot(at,Vector2(150,0),"cannon",false,source_a)
	w.update_shots(0.06)
	expect(a["broken"] and not system.active(source_a) and w.shots.is_empty(),"Cannon ray did not break first wall")
	expect(not b["broken"] and not w.gate_open,"First wall opened second wall or exit")
	w.capture_checkpoint()
	var r: Rect2 = b["rect"]
	var c: Vector2 = b["cannon"]
	w.fire_enemy_shot(Vector2(r.position.x-4.0,c.y-14.0),Vector2(150,0),"cannon",false,source_b)
	w.update_shots(0.06)
	expect(b["broken"] and system.all_open() and w.gate_open,"Second wall did not unlock exit")
	w.restore_checkpoint()
	expect(a["broken"] and not b["broken"] and not system.active(source_a) and system.active(source_b),"Checkpoint did not preserve first wall")
	expect(not w.gate_open,"Checkpoint left exit open")
	w.snapshot = original
	w.restore_checkpoint()
	expect(not a["broken"] and not b["broken"] and system.active(source_a),"Initial breach state not restored")

func test_linked_bridge(w) -> void:
	var system = w.suspension
	if system.bridges.is_empty() or int(system.bridges[0]["requires_plate"])<0:
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var bridge: Dictionary = system.bridges[0]
	var weight: Dictionary = w.puzzles.items[0]
	var plate: Vector2 = weight["plate"]
	var deck: Rect2 = bridge["deck"]
	expect(w.puzzles.all_solved() and not w.puzzles.is_solved(0),"Optional plate blocked stage exit")
	system.advance(0,2.0)
	expect(bridge["phase"]=="held" and is_equal_approx(float(bridge["y"]),deck.position.y),"Bridge lowered without plate")
	expect(not system.release_lock(0,0,1),"Automatic winch accepted nonexistent manual lock")
	w.puzzles.move_weight(0,plate.x)
	expect(w.puzzles.is_solved(0) and w.puzzles.all_solved(),"Optional plate not latched")
	system.advance(0,0.3)
	expect(bridge["phase"]=="lowering" and float(bridge["y"])>deck.position.y,"Pressure plate failed to energize bridge")
	w.capture_checkpoint()
	var saved_y: float = bridge["y"]
	system.advance(0,2.0)
	expect(bridge["phase"]=="landed","Powered bridge did not land")
	w.restore_checkpoint()
	expect(w.puzzles.is_solved(0) and bridge["phase"]=="lowering" and is_equal_approx(float(bridge["y"]),saved_y),"Linked checkpoint lost synchronization")
	system.advance(0,2.0)
	expect(bridge["phase"]=="landed","Restored winch did not finish")
	w.snapshot = original
	w.restore_checkpoint()
	expect(not w.puzzles.is_solved(0) and bridge["phase"]=="held" and w.puzzles.all_solved(),"Optional mechanism rollback failed")

func test_collapse_chain(w) -> void:
	var system = w.collapse_chain
	if system.groups.is_empty():
		return
	expect(system.groups.size()==2 and w.fragile_platforms.size()==9,"Cascade configuration")
	var a: Dictionary = system.groups[0]
	var b: Dictionary = system.groups[1]
	var spans: Array = a["spans"]
	expect(a["state"]=="idle" and b["state"]=="idle","Cascade was not idle")
	system.advance(0,20.0)
	expect(not spans[0].broken,"Idle cascade destroyed a platform")
	expect(system.start(0) and not system.start(0),"Cascade trigger repeated")
	system.advance(0,0.7)
	expect(not spans[0].broken and spans[0].crack>0.0,"First span lacked warning")
	system.advance(0,0.5)
	expect(spans[0].broken and not spans[1].broken and not spans[2].broken,"First cascade step not isolated")
	system.advance(0,1.5)
	expect(spans[1].broken and not spans[2].broken,"Second cascade step failed")
	system.advance(0,1.3)
	expect(spans[2].broken and a["state"]=="done","Cascade did not complete")
	expect(b["state"]=="idle" and not b["spans"][0].broken and not w.fragile_platforms[3].broken,"Cascade propagated outside its group")
	w.restore_checkpoint()
	expect(a["state"]=="idle" and b["state"]=="idle" and a["next"]==0,"Checkpoint retained cascade timer")
	for platform in w.fragile_platforms:
		expect(not platform.broken and platform.crack==0.0,"Checkpoint did not rebuild platform")
	expect(system.start(1),"Second cascade could not trigger")
	system.advance(1,4.0)
	expect(b["state"]=="done" and not spans[0].broken,"Independent second cascade failed")
	w.restore_checkpoint()

func test_combat_feedback(w) -> void:
	var art = preload("res://scripts/combat_art.gd")
	var source = preload("res://scripts/art.gd")
	for asset in [[art.SWEEP,Vector2(180,120),Vector2i(60,40),3,3],[art.IMPACT,Vector2(128,192),Vector2i(32,32),4,6]]:
		var tex: Texture2D = source.tex(asset[0])
		expect(is_instance_valid(tex) and tex.get_size()==asset[1],"Combat atlas dimensions")
		if is_instance_valid(tex):
			var img: Image = tex.get_image()
			var cell: Vector2i = asset[2]
			for y in range(int(asset[4])):
				for x in range(int(asset[3])):
					expect(img.get_region(Rect2i(x*cell.x,y*cell.y,cell.x,cell.y)).get_used_rect().has_area(),"Empty combat frame")
	expect(art.sweep_region(0,2)==Rect2(0,0,60,40) and art.sweep_region(2,5)==Rect2(120,80,60,40),"Combo sweep mapping")
	var fx = w.feedback
	fx.configure(false,false)
	fx.reset()
	w.hero.begin_attack(1.0)
	expect(fx.combat_events.is_empty() and fx.shake_left==0.0,"Empty swing created contact effect")
	w.hero.attack_timer = 0.0
	for kind in art.KINDS:
		fx.combat(kind,w.hero.position,1.0,1 if kind=="hit" else 0)
	expect(fx.combat_events.size()==6,"Distinct contact effect kinds")
	expect(fx.combat_events[0]["kind"]=="hit" and fx.combat_events[0]["amount"]==1,"Damage feedback payload")
	fx.combat("hit",w.hero.position+Vector2(1000,0),1.0,1)
	expect(fx.combat_events.size()==6,"Distant contact feedback")
	for i in range(40):
		fx.combat("block",w.hero.position)
	expect(fx.combat_events.size()==24 and fx.shake_left==0.0,"Combat cap or disabled shake")
	for voice in fx.voices:
		expect(not voice.playing,"Muted combat sound")
	fx.step(1.0)
	expect(fx.combat_events.is_empty(),"Expired contact effect retained")
	fx.combat("parry",w.hero.position)
	w.restore_checkpoint()
	expect(fx.combat_events.is_empty(),"Checkpoint retained combat effects")
	fx.configure(w.sound_enabled,w.shake_enabled)

func test_feedback(game) -> void:
	expect(game.sound_enabled and game.shake_enabled,"Old save did not receive feedback defaults")
	game.start_level(0)
	var w = game.world
	var fx = w.feedback
	test_combat_feedback(w)
	expect(fx.voices.size()==5,"Audio pool count")
	for name in fx.CUES:
		var clip: AudioStreamWAV = fx.stream_for(name)
		expect(is_instance_valid(clip),"Missing generated cue "+str(name))
		if is_instance_valid(clip):
			expect(clip.data.size()>0 and clip.mix_rate==22050 and not clip.stereo,"Invalid cue buffer "+str(name))
			expect(clip==fx.stream_for(name),"Cue was not cached")
	fx.configure(false,true)
	fx.cue("crumble",w.hero.position,3.0)
	expect(fx.shake_left>0.0 and fx.motes.size()>0,"Impact did not start local feedback")
	fx.step(0.025)
	expect(w.hero.camera.offset.length()>0.0 and w.hero.camera.offset.length()<=4.3,"Shake missing or excessive")
	fx.step(1.0)
	expect(w.hero.camera.offset==Vector2.ZERO and fx.motes.is_empty(),"Impact did not decay")
	fx.cue("impact",w.hero.position+Vector2(1000,0),3.0)
	expect(fx.shake_left==0.0 and fx.motes.is_empty(),"Distant effect triggered")
	for i in range(30):
		fx.cue("impact",w.hero.position,3.0)
	expect(fx.motes.size()<=72,"Unbounded particle pool")
	w.restore_checkpoint()
	expect(fx.motes.is_empty() and w.hero.camera.offset==Vector2.ZERO,"Retry left impact feedback")
	game.pause_game()
	expect(game.state=="pause","Settings pause did not open")
	game.toggle_feedback("sound")
	game.toggle_feedback("shake")
	expect(not fx.sound_enabled and not fx.shake_enabled,"Feedback settings not applied")
	expect(game.save_progress(),"Feedback settings save failed")
	game.load_progress()
	expect(not game.sound_enabled and not game.shake_enabled,"Feedback preferences did not persist")
	game.resume_game()
	fx.cue("crumble",w.hero.position,3.0)
	fx.step(0.025)
	expect(w.hero.camera.offset==Vector2.ZERO,"Disabled shake continued")
	for voice in fx.voices:
		expect(not voice.playing,"Muted sound played")
	game.show_menu()
	game.sound_enabled = true
	game.shake_enabled = true
	game.save_progress()

func test_alpha_sandbox(game) -> void:
	# The smoke runner already redirects the campaign save to a temporary file.
	var old_records: Dictionary = game.records.duplicate(true)
	var old_spent: int = game.spent_coins
	var old_selected: String = game.selected_module
	var old_current: int = game.current
	var old_touch: int = game.touch_mode
	var old_sound: bool = game.sound_enabled
	var old_shake: bool = game.shake_enabled
	var old_probe: bool = game.probe.enabled
	var old_notice: String = game.shop_notice
	var original_save: PackedByteArray = FileAccess.get_file_as_bytes(game.save_path)
	var original_backup: PackedByteArray = FileAccess.get_file_as_bytes(game.save_path+game.CampaignSave.BACKUP)
	game.begin_test_session()
	expect(game.test_session and game.records.is_empty() and game.spent_coins==0,"Sandbox did not isolate campaign")
	for index in range(game.LEVELS):
		expect(game.map_available(index),"Sandbox stage locked: %d" % index)
	expect(not game.map_available(-1) and not game.map_available(game.LEVELS),"Sandbox bypassed bounds")
	expect(game.probe.enabled and game.campaign_menu.summary.text.begins_with("TESTE"),"Sandbox status or profiling missing")
	game.begin_test_session()
	expect(game.normal_session["records"]==old_records,"Nested entry overwrote campaign backup")
	game.start_level(29)
	expect(is_instance_valid(game.world) and game.current==29 and game.state=="play","Sandbox could not open final stage directly")
	game.records["29"] = {"gems":3,"coins":99,"time":1.0,"medals":3}
	game.spent_coins = 5
	game.selected_module = "repair"
	game.touch_mode = (old_touch+1)%3
	game.sound_enabled = not old_sound
	game.shake_enabled = not old_shake
	game.shop_notice = "sandbox"
	expect(game.save_progress(),"Volatile save contract")
	expect(FileAccess.get_file_as_bytes(game.save_path)==original_save,"Sandbox wrote normal save")
	game.end_test_session()
	expect(game.test_session,"Sandbox exited during gameplay")
	game.show_menu()
	game.end_test_session()
	expect(not game.test_session and game.normal_session.is_empty(),"Sandbox exit failed")
	expect(game.records==old_records and game.spent_coins==old_spent and game.selected_module==old_selected,"Sandbox contaminated campaign")
	expect(game.current==old_current and game.touch_mode==old_touch and game.sound_enabled==old_sound and game.shake_enabled==old_shake,"Sandbox contaminated settings")
	expect(game.probe.enabled==old_probe and game.shop_notice==old_notice,"Sandbox contaminated diagnostics/shop")
	expect(FileAccess.get_file_as_bytes(game.save_path)==original_save,"Sandbox changed normal save on exit")
	expect(FileAccess.get_file_as_bytes(game.save_path+game.CampaignSave.BACKUP)==original_backup,"Sandbox changed campaign backup")
	expect(not FileAccess.file_exists(game.save_path+game.CampaignSave.PENDING),"Sandbox created pending save")
	expect(not game.map_available(29),"Campaign finale stayed unlocked after sandbox")
	print("PASS: debug test sandbox, all 30 stage gates, normal campaign and save isolation")

func test_campaign_menu(game) -> void:
	var menu = game.campaign_menu
	expect(is_instance_valid(menu) and menu.stage_buttons.size()==5,"Campaign stage list missing")
	expect(not menu.play_button.disabled and menu.region==0 and menu.selected==0,"New campaign selection")
	menu.choose_stage(3)
	expect(menu.play_button.disabled and not menu.detail.text.is_empty(),"Locked stage selectable for play")
	menu.play_selected()
	expect(game.state=="menu" and not is_instance_valid(game.world),"Locked stage launched")
	menu.change_region(1)
	expect(menu.region==1 and menu.play_button.disabled,"Locked region launched")
	menu.change_region(-1)
	expect(menu.region==0 and menu.selected==0,"Region return failed")
	game.records["0"] = {"gems":2,"coins":5,"time":10.0,"medals":2}
	menu.refresh()
	expect(menu.stage_status[0].text.begins_with("OK"),"Completed stage status missing")
	menu.choose_stage(1)
	expect(not menu.play_button.disabled,"Unlocked branch unavailable in menu")
	menu.choose_stage(2)
	expect(not menu.play_button.disabled,"Second branch unavailable in menu")
	menu.choose_stage(3)
	expect(menu.play_button.disabled,"Junction bypassed unfinished branches")
	game.continue_campaign()
	expect(game.state=="play" and game.current==1,"Continue did not launch next unfinished phase")
	game.records.clear()
	game.current = 0
	game.show_menu()
	for i in range(game.LEVELS):
		game.records[str(i)] = {"gems":0,"coins":0,"time":1.0}
	menu = game.campaign_menu
	menu.refresh()
	expect(menu.continue_button.disabled,"Completed campaign still offered next phase")
	expect(not menu.play_button.disabled,"Completed stage cannot be replayed")
	game.records.clear()
	game.current = 0
	game.show_menu()

func test_hero_controls(w) -> void:
	var controls = preload("res://scripts/hero_controls.gd")
	var bot = w.hero
	bot.reset_at(w.checkpoint)
	expect(controls.acceleration("forest",true,1.0,0.0,115.0)==1300.0,"Ground acceleration")
	expect(controls.acceleration("forest",true,-1.0,115.0,-115.0)==1600.0,"Ground reversal")
	expect(controls.acceleration("forest",true,0.0,115.0,0.0)==1600.0,"Ground brake")
	expect(controls.acceleration("forest",false,1.0,0.0,115.0)==1000.0,"Air control changed")
	expect(controls.acceleration("snow",true,1.0,0.0,115.0)==210.0 and controls.acceleration("snow",true,0.0,115.0,0.0)==80.0,"Ice friction changed")
	bot.step_jump_intent(0.0,true,false,true)
	expect(not bot.try_buffered_jump(bot.JUMP,false),"Air jump from buffered input")
	bot.step_jump_intent(0.04,false,true,true)
	expect(bot.jump_buffer_released and bot.try_buffered_jump(bot.JUMP,true),"Buffered short jump missing")
	expect(bot.velocity.y==controls.SHORT_JUMP and bot.jump_buffer==0.0 and not bot.jump_buffer_released,"Short tap became full jump")
	expect(not bot.try_buffered_jump(bot.JUMP,true),"Jump buffer consumed twice")
	bot.step_jump_intent(0.0,true,false,true)
	expect(bot.try_buffered_jump(bot.JUMP,true) and bot.velocity.y==bot.JUMP,"Held jump changed impulse")
	bot.step_jump_intent(0.0,true,false,true)
	bot.step_jump_intent(0.17,false,false,true)
	expect(not bot.try_buffered_jump(bot.JUMP,true),"Expired jump accepted")
	bot.step_jump_intent(0.0,true,false,true)
	bot.step_jump_intent(0.01,false,false,false)
	expect(bot.jump_buffer==0.0 and not bot.jump_buffer_released,"Invalid movement retained jump")
	bot.begin_attack(1.0)
	var swing: int = bot.swing_id
	expect(not bot.step_attack_intent(0.0,true,-1.0) and bot.swing_id==swing and bot.attack_buffer>0.0,"Early attack canceled swing")
	expect(not bot.begin_roll(-1.0) and bot.facing==1.0,"Rejected roll reversed current attack")
	bot.attack_timer = 0.0
	bot.recovery_timer = 0.04
	expect(not bot.step_attack_intent(0.03,false,-1.0),"Attack bypassed recovery")
	bot.recovery_timer = 0.0
	expect(bot.step_attack_intent(0.03,false,-1.0) and bot.swing_id==swing+1 and bot.facing==-1.0,"Queued attack missing")
	expect(bot.attack_buffer==0.0 and not bot.step_attack_intent(0.01,false,-1.0),"Queued attack repeated")
	bot.step_attack_intent(0.0,true,1.0)
	bot.step_attack_intent(0.17,false,1.0)
	bot.attack_timer = 0.0
	bot.recovery_timer = 0.0
	expect(not bot.step_attack_intent(0.0,false,1.0),"Expired attack accepted")
	bot.step_jump_intent(0.0,true,false,true)
	bot.attack_timer = 0.1
	bot.step_attack_intent(0.0,true,1.0)
	bot.reset_at(w.checkpoint)
	expect(bot.jump_buffer==0.0 and bot.attack_buffer==0.0 and not bot.jump_buffer_released,"Retry retained input")
	w.feedback.reset()

func test_hero_motion(w) -> void:
	var motion = preload("res://scripts/hero_motion.gd")
	var bot = w.hero
	bot.reset_at(w.checkpoint)
	expect(motion.air_phase(-100.0,"ground")=="rise","Jump phase")
	expect(motion.air_phase(0.0,"rise")=="apex","Jump apex")
	expect(motion.air_phase(5.0,"fall")=="fall","Fall hysteresis")
	expect(motion.air_phase(80.0,"apex")=="fall","Descent phase")
	expect(motion.pose_frame(1,0.75)==0 and motion.pose_frame(4,1.0)==3,"Pose clamp")
	expect(is_equal_approx(motion.run_rate(115.0,115.0),1.0),"Normal run cadence")
	bot.velocity = Vector2(57.5,0)
	bot.update_motion_animation(true)
	expect(bot.sprite.animation=="run" and is_equal_approx(bot.sprite.speed_scale,0.65),"Slow run cadence")
	bot.velocity = Vector2(0,-150)
	bot.update_motion_animation(false)
	expect(bot.motion_phase=="rise" and bot.sprite.animation==("jump" if bot.knight else "run"),"Air rise animation")
	bot.velocity.y = 0.0
	bot.update_motion_animation(false)
	expect(bot.motion_phase=="apex" and bot.visual_held and not bot.sprite.is_playing(),"Apex pose")
	bot.velocity.y = 120.0
	bot.update_motion_animation(false)
	expect(bot.motion_phase=="fall" and bot.sprite.animation==("fall" if bot.knight else "run"),"Fall animation")
	bot.swim = true
	bot.update_motion_animation(false)
	expect(bot.motion_phase=="swim" and bot.visual_held and not bot.sprite.is_playing(),"Swim held pose")
	bot.swim = false
	bot.velocity = Vector2(115,0)
	bot.update_motion_animation(true)
	expect(bot.sprite.animation=="run" and bot.sprite.is_playing() and not bot.visual_held,"Run did not resume after held pose")
	bot.update_grapple_animation()
	expect(bot.motion_phase=="hook" and bot.sprite.animation==("ledge" if bot.knight else "run"),"Grapple pose")
	bot.velocity.y = -155.0
	bot.update_motion_animation(false)
	expect(bot.motion_phase=="rise" and bot.sprite.animation==("jump" if bot.knight else "run"),"Grapple exit pose")
	bot.begin_attack(-1.0)
	expect(bot.sprite.flip_h and is_equal_approx(bot.sprite.speed_scale,1.0) and not bot.visual_held,"Attack facing/rate/hold")
	if bot.knight:
		bot.sprite.frame = 2
		bot.update_motion_animation(false)
		expect(bot.active_swing() and bot.sprite.frame==2,"Motion update restarted sword swing")
	else:
		bot.attack_timer = 0.5
		bot.update_motion_animation(false)
		bot.sprite.frame = 1
		bot.update_motion_animation(false)
		expect(bot.active_swing() and bot.sprite.frame==1,"Motion update restarted chain swing")
	bot.reset_at(w.checkpoint)
	expect(bot.sprite.animation=="idle" and bot.sprite.frame==0 and not bot.visual_held and bot.motion_phase=="ground","Checkpoint visual reset")

func test_fantasy(game) -> void:
	var art = preload("res://scripts/fantasy_art.gd")
	# CI uses synthetic sheets to exercise the licensed-art branch without sharing the source files.
	var sizes := {"knight":Vector2i(1000,770),"forest_tiles":Vector2i(80,64),"forest_sky":Vector2i(480,272),"forest_props":Vector2i(672,128),"forest_mobs":Vector2i(512,512)}
	for key in sizes:
		if not art.valid(key,Vector2(sizes[key])):
			var sz: Vector2i = sizes[key]
			var img := Image.create(sz.x,sz.y,false,Image.FORMAT_RGBA8)
			img.fill(Color("688c73"))
			art.fixtures[key] = ImageTexture.create_from_image(img)
	game.start_level(0)
	var w = game.world
	var bot = w.hero
	expect(bot.knight and w.fantasy_forest,"Fantasy art branch not installed")
	test_hero_controls(w)
	test_hero_motion(w)
	expect(bot.sprite.sprite_frames.get_frame_count("attack3")==8 and bot.sprite.sprite_frames.get_frame_count("block_idle")==8 and bot.sprite.sprite_frames.get_frame_count("death")==10,"Knight atlas mapping")
	for index in range(3):
		bot.begin_attack(1.0)
		expect(bot.combo_step==index,"Combo did not rotate")
		bot.sprite.frame = 3 if index==2 else 2
		expect(bot.active_swing(),"Sword contact frame inactive")
	bot.attack_timer = 0.0
	bot.combo_window = 0.0
	bot.invulnerable = 0.0
	bot.facing = 1.0
	bot.guarding = true
	bot.hurt(-100.0,true)
	expect(bot.hp==3 and bot.guard_energy<1.0,"Front shield did not block")
	bot.invulnerable = 0.0
	bot.hurt(100.0,true)
	expect(bot.hp==2,"Rear attack blocked")
	bot.invulnerable = 0.0
	bot.roll_timer = 0.30
	bot.hurt(-100.0,true)
	expect(bot.hp==2,"Roll failed to dodge combat")
	bot.hurt(0.0)
	expect(bot.hp==1,"Roll made environmental hazard harmless")
	w.restore_checkpoint()
	expect(bot.hp==3 and bot.guard_energy==1.0 and bot.roll_timer==0.0,"Checkpoint left knight combat state")
	bot.invulnerable = 0.0
	bot.guarding = true
	bot.facing = 1.0
	bot.parry_left = bot.PARRY_TIME
	expect(bot.hurt(-100.0,true)=="parry" and bot.hp==3 and bot.counter_window>0.0,"Precise defense failed")
	expect(is_equal_approx(bot.guard_energy,0.88) and bot.parry_left==0.0,"Parry repeated or used normal guard cost")
	bot.guarding = false
	bot.begin_attack(1.0)
	expect(bot.counter_swing and bot.counter_window==0.0 and bot.attack_damage()==2,"Counterattack not consumed")
	bot.update_knight_animation()
	expect(bot.guard_flash==0.0 and bot.sprite.animation==bot.ATTACK_NAMES[bot.combo_step],"Block animation interrupted riposte")
	w.potions.apply("strength")
	expect(bot.attack_damage()==2,"Strength stacked with counterattack")
	bot.begin_attack(1.0)
	expect(not bot.counter_swing,"Counterattack was reused")
	w.restore_checkpoint()
	expect(bot.counter_window==0.0 and not bot.counter_swing and bot.parry_left==0.0,"Retry retained parry")
	var skins: Dictionary = {}
	for enemy in w.enemy_nodes:
		if not enemy.forest_skin.is_empty():
			skins[enemy.forest_skin] = true
	expect(skins.has("boar") and skins.has("snail") and skins.has("bee"),"Forest mob skins not selected")
	game.show_menu()
	art.fixtures.clear()

func test_potions(w) -> void:
	var buffs = w.potions
	if buffs.items.is_empty():
		return
	var bot = w.hero
	var original: Dictionary = w.snapshot.duplicate(true)
	var original_coins: int = w.coins
	var original_gems: int = w.gems
	var original_gate: bool = w.gate_open
	expect(bot.attack_damage()==1 and is_equal_approx(bot.ground_speed(),115.0),"Potion leaked into new stage")
	for i in range(buffs.items.size()):
		var item: Dictionary = buffs.items[i]
		var kind: String = item["kind"]
		bot.position = Vector2(-1000,-1000)
		expect(not buffs.collect(i),"Distant potion collected")
		bot.position = item["p"]+Vector2(0,9)
		if kind=="heal":
			bot.hp = 3
			expect(not buffs.collect(i) and not item["taken"],"Full health wasted potion")
			bot.hp = 2
			expect(buffs.collect(i) and bot.hp==3,"Healing potion failed")
		else:
			expect(buffs.collect(i) and buffs.active(kind),"Timed potion failed")
			var duration: float = buffs.DURATIONS[kind]
			buffs.tick(0.5)
			expect(is_equal_approx(buffs.time_left(kind),duration-0.5),"Potion timer did not decay")
			buffs.apply(kind)
			expect(is_equal_approx(buffs.time_left(kind),duration),"Repeated potion stacked duration")
		expect(not buffs.collect(i),"Potion collected twice")
	expect(w.coins==original_coins and w.gems==original_gems and w.gate_open==original_gate,"Potion changed objectives/economy")
	buffs.apply("strength")
	expect(bot.attack_damage()==2,"Strength did not double combat damage")
	buffs.apply("haste")
	expect(is_equal_approx(bot.ground_speed(),143.75),"Haste changed ground speed incorrectly")
	buffs.apply("ward")
	bot.hp = 3
	bot.invulnerable = 0.0
	bot.guarding = false
	bot.roll_timer = 0.0
	bot.shield_time = 0.0
	bot.hurt(0.0)
	expect(bot.hp==2 and buffs.active("ward"),"Potion blocked environmental hazard")
	bot.invulnerable = 0.0
	bot.hurt(100.0,true)
	expect(bot.hp==2 and not buffs.active("ward"),"Ward did not absorb exactly one combat hit")
	bot.invulnerable = 0.0
	bot.hurt(100.0,true)
	expect(bot.hp==1,"Ward absorbed a second hit")
	buffs.tick(20.0)
	expect(bot.attack_damage()==1 and is_equal_approx(bot.ground_speed(),115.0),"Potion did not expire")
	if not w.bonus.is_empty() and w.secrets.mode=="panel":
		buffs.apply("haste")
		buffs.tick(1.25)
		var left: float = buffs.time_left("haste")
		w.reveal_bonus()
		w.travel_bonus(true)
		expect(w.in_bonus and is_equal_approx(buffs.time_left("haste"),left),"Bonus entry refilled or cleared potion")
		buffs.tick(0.5)
		w.travel_bonus(false)
		expect(not w.in_bonus and is_equal_approx(buffs.time_left("haste"),left-0.5),"Bonus return refilled or cleared potion")
	buffs.apply("strength")
	w.capture_checkpoint()
	w.restore_checkpoint()
	expect(not buffs.active("strength"),"Checkpoint revived temporary buff")
	for item in buffs.items:
		expect(item["taken"],"Checkpoint duplicated collected potion")
	w.snapshot = original
	w.restore_checkpoint()
	for item in buffs.items:
		expect(not item["taken"],"Retry did not restore potion after checkpoint")
	expect(not buffs.active("strength") and not buffs.active("haste") and not buffs.active("ward"),"Retry retained timed buffs")

func test_forest_combat(w) -> void:
	if str(w.data.get("theme",""))!="forest":
		return
	var original: Dictionary = w.snapshot.duplicate(true)
	var bot = w.hero
	var tested: Dictionary = {}
	for enemy in w.enemy_nodes:
		var role: String = enemy.forest_role
		if role.is_empty() or tested.has(role):
			continue
		tested[role] = true
		var enemy_at: Vector2 = enemy.position
		bot.position = enemy_at+Vector2(8,0)
		bot.hp = 3
		bot.invulnerable = 0.0
		bot.guarding = false
		bot.roll_timer = 0.0
		bot.shield_time = 0.0
		enemy.state = "patrol"
		enemy.attack_spent = false
		enemy.hurt_timer = 0.0
		expect(not enemy.try_forest_hit(bot,enemy_at,enemy_at) and bot.hp==3,"Patrol made creature hurt on contact")
		if role=="snail":
			enemy.state = "guard"
			bot.swing_id += 1
			var hp: int = enemy.hp
			enemy.receive_swing(bot)
			expect(enemy.hp==hp and enemy.state=="counter_aim" and enemy.timer>0.0,"Shell failed to block and warn")
			enemy.receive_swing(bot)
			expect(enemy.hp==hp,"Single swing struck shell twice")
			enemy.timer = 0.0
			enemy.forest_step(bot,0.0)
			expect(enemy.state=="counter" and not enemy.attack_spent,"Snail did not begin countercharge")
		elif role=="bee":
			bot.position = Vector2(enemy.right+500.0,enemy.base_y+500.0)
			enemy.begin_bee_aim(bot)
			var target: Vector2 = enemy.dive_target
			expect(target.x<=enemy.right and target.y<=enemy.base_y+52.0,"Bee dive target exceeded bounds")
			bot.position = enemy_at+Vector2(8,0)
			enemy.timer = 0.0
			enemy.forest_step(bot,0.0)
			expect(enemy.state=="dive" and enemy.dive_target==target,"Bee tracked after warning")
		else:
			enemy.state = "aim"
			enemy.timer = 0.0
			enemy.forest_step(bot,0.0)
			expect(enemy.state=="dash" and not enemy.attack_spent,"Boar failed to charge after warning")
		bot.position = enemy.position+Vector2(8,0)
		bot.invulnerable = 0.0
		bot.hp = 3
		bot.hurt_timer = 0.0
		expect(enemy.try_forest_hit(bot,enemy.position,enemy.position) and bot.hp==2,"Committed creature attack failed")
		bot.invulnerable = 0.0
		expect(not enemy.try_forest_hit(bot,enemy.position,enemy.position) and bot.hp==2,"Creature hit twice in one attack")
		enemy.forest_recover(1.0)
		expect(not enemy.try_forest_hit(bot,enemy.position,enemy.position),"Recovery still dealt contact damage")
		var coins: int = w.coins
		enemy.damage(enemy.hp)
		expect(enemy.dead and w.defeated.has(enemy.enemy_id) and w.coins==coins+enemy.reward,"Defeat reward missing")
		enemy.defeat()
		expect(w.coins==coins+enemy.reward,"Defeat reward duplicated")
	w.capture_checkpoint()
	w.restore_checkpoint()
	for enemy in w.enemy_nodes:
		expect(not w.defeated.has(enemy.enemy_id),"Checkpoint respawned defeated creature")
	w.snapshot = original
	w.restore_checkpoint()
	expect(w.coins==int(original["coins"]) and w.defeated.size()==original["defeated"].size(),"Creature reward rollback failed")

func test_desktop_controls(game) -> void:
	# Verify all four signed stick directions, neutral deadzone and old bindings.
	var bindings: Array = [["left","right",JOY_AXIS_LEFT_X,-1.0],
		["right","left",JOY_AXIS_LEFT_X,1.0],["up","down",JOY_AXIS_LEFT_Y,-1.0],
		["down","up",JOY_AXIS_LEFT_Y,1.0]]
	for binding in bindings:
		var action: String = binding[0]
		var opposite: String = binding[1]
		var motion := InputEventJoypadMotion.new()
		motion.device = 0
		motion.axis = binding[2]
		motion.axis_value = binding[3]
		expect(InputMap.event_is_action(motion,action,true),"Missing signed stick direction: "+action)
		expect(not InputMap.event_is_action(motion,opposite,true),"Stick direction also matched opposite: "+action)
		expect(is_equal_approx(InputMap.action_get_deadzone(action),0.25),"Stick deadzone changed")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F11
	key.pressed = true
	expect(InputMap.event_is_action(key,"fullscreen",true),"Fullscreen shortcut missing")
	key.physical_keycode = KEY_A
	expect(InputMap.event_is_action(key,"left",true),"Keyboard movement removed")
	var dpad := InputEventJoypadButton.new()
	dpad.button_index = JOY_BUTTON_DPAD_LEFT
	dpad.pressed = true
	expect(InputMap.event_is_action(dpad,"left",true),"D-pad movement removed")
	var before: int = InputMap.action_get_events("left").size()
	game.install_input()
	expect(InputMap.action_get_events("left").size()==before,"Input installation duplicated mappings")
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	expect(InputMap.event_is_action(start,"controller_pause",true),"Controller Start missing")
	game.start_level(0)
	game._input(start)
	expect(game.state=="pause" and game.world.hero.frozen,"Controller Start did not pause")
	start.pressed = false
	game._input(start)
	expect(game.state=="pause","Controller Start release resumed")
	start.pressed = true
	game._input(start)
	expect(game.state=="play" and not game.world.hero.frozen,"Controller Start did not resume")
	game.show_menu()
	if DisplayServer.get_name()=="headless":
		expect(not game.desktop_display_available() and not is_instance_valid(game.campaign_menu.fullscreen_button),"Headless test exposed window controls")
		game.toggle_fullscreen()
	print("PASS: four signed analog directions, existing bindings, idempotent setup and controller pause")

func test_touch_controls(game) -> void:
	var input = preload("res://scripts/touch_input.gd")
	var old_mode: int = game.touch_mode
	expect(old_mode==0,"Legacy save did not get automatic touch mode")
	game.touch_mode = 1
	game.start_level(0)
	await process_frame
	var touch = game.touch_controls
	expect(is_instance_valid(touch) and touch.enabled and touch.visible,"Desktop touch preview not enabled")
	expect(not Input.emulate_mouse_from_touch,"Play still emulated mouse clicks")
	var right: Vector2 = touch.PAD_CENTER+Vector2(36,0)
	var diagonal: Vector2 = touch.PAD_CENTER+Vector2(36,-34)
	var left: Vector2 = touch.PAD_CENTER+Vector2(-36,0)
	var jump: Vector2 = touch.BUTTONS["jump"].get_center()
	var attack: Vector2 = touch.BUTTONS["attack"].get_center()
	var pause: Vector2 = touch.BUTTONS["pause"].get_center()
	touch.finger_down(0,right)
	touch.finger_down(1,jump)
	touch.finger_down(2,attack)
	expect(input.axis("left","right")==1.0 and input.pressed("jump") and input.pressed("attack"),"Three simultaneous fingers failed")
	touch.finger_drag(0,diagonal)
	expect(input.pressed("right") and input.pressed("up"),"Diagonal swimming direction failed")
	touch.finger_drag(0,left)
	expect(input.axis("left","right")==-1.0 and not input.pressed("up") and input.pressed("jump"),"Direction slide released another finger")
	touch.finger_down(3,jump)
	touch.finger_up(1,jump)
	expect(input.pressed("jump"),"First of two fingers released shared jump")
	Input.action_press("jump")
	touch.finger_up(3,jump)
	expect(Input.is_action_pressed("jump") and input.pressed("jump") and not Input.is_action_pressed(input.virtual_action("jump")),"Touch release also released keyboard action")
	Input.action_release("jump")
	touch.finger_drag(2,Vector2(200,140))
	expect(not input.pressed("attack") and input.pressed("left"),"Leaving button failed to release only that action")
	touch.finger_up(2,Vector2(200,140),true)
	touch.finger_up(0,left,true)
	expect(touch.held.is_empty() and touch.fingers.is_empty() and not input.pressed("left"),"Canceled touches stuck")
	# The actual Godot ScreenTouch path uses viewport coordinates, including stretch.
	var event := InputEventScreenTouch.new()
	event.index = 7
	event.position = touch.get_global_transform_with_canvas()*(jump*touch.size/touch.DESIGN)
	event.pressed = true
	touch._input(event)
	expect(input.pressed("jump"),"Viewport touch conversion failed")
	event.pressed = false
	event.canceled = true
	touch._input(event)
	expect(not input.pressed("jump"),"ScreenTouch cancellation failed")
	touch.finger_down(0,right)
	touch.finger_down(1,pause)
	touch.finger_up(1,pause)
	await process_frame
	expect(game.state=="pause" and not touch.enabled and not input.pressed("right"),"Pause button did not release and hide controls")
	expect(Input.emulate_mouse_from_touch,"Native menu touch clicks not restored")
	game.cycle_touch_mode()
	expect(game.touch_mode==2,"Touch mode did not cycle")
	game.cycle_touch_mode()
	expect(game.touch_mode==0,"Touch mode did not return to automatic")
	game.cycle_touch_mode()
	expect(game.touch_mode==1 and game.save_progress(),"Touch mode save failed")
	game.load_progress()
	expect(game.touch_mode==1,"Touch mode not persistent")
	game.resume_game()
	expect(touch.enabled and touch.fingers.is_empty(),"Resume left stale touches")
	touch.finger_down(0,right)
	game.world.restore_checkpoint()
	expect(not input.pressed("right") and touch.fingers.is_empty(),"Checkpoint kept movement pressed")
	touch.finger_down(0,jump)
	game.world.hero.step_jump_intent(0.0,true,false,true)
	game.world.hero.attack_buffer = 0.1
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not input.pressed("jump"),"Focus loss kept touch pressed")
	expect(game.world.hero.jump_buffer==0.0 and game.world.hero.attack_buffer==0.0,"Focus loss retained queued input")
	touch.finger_down(0,attack)
	game.show_menu()
	expect(not input.pressed("attack") and not game.touch_visible() and Input.emulate_mouse_from_touch,"Leaving stage kept touch actions")
	game.touch_mode = old_mode
	game.save_progress()

func test_medieval_art(w) -> void:
	var art = preload("res://scripts/medieval_art.gd")
	var source = preload("res://scripts/art.gd")
	expect(w.medieval_props,"Shared medieval props must be active in all six regions")
	if not w.medieval_props:
		return
	for asset in [[art.ICON_PATH,Vector2(64,144),16,9],[art.OBJECT_PATH,Vector2(128,224),32,7],[art.GUARDIAN_PATH,Vector2(256,192),64,4]]:
		var tex: Texture2D = source.tex(asset[0])
		expect(is_instance_valid(tex) and tex.get_size()==asset[1],"Original art atlas dimensions")
		if is_instance_valid(tex):
			var img: Image = tex.get_image()
			var cell: int = asset[2]
			var height: int = 48 if cell==64 else cell
			for row in range(int(asset[3])):
				for col in range(4):
					var frame: Image = img.get_region(Rect2i(col*cell,row*height,cell,height))
					expect(frame.get_used_rect().has_area(),"Empty original art frame")
	for enemy in w.enemy_nodes:
		if enemy.kind=="cannon" and not w.mine_art and not w.volcano_art:
			var frame: AtlasTexture = enemy.sprite.sprite_frames.get_frame_texture("windup",0)
			expect(frame.atlas==source.tex(art.OBJECT_PATH) and enemy.faces_right,"Crossbow turret sprite/aim mismatch")
	if is_instance_valid(w.boss_node) and str(w.data["theme"])=="forest":
		var boss = w.boss_node
		expect(boss.sprite.sprite_frames.get_frame_count("attack")==4 and boss.sprite.scale==Vector2.ONE,"Stone guardian animation mapping")
		expect(boss.body_radius==20.0 and boss.body_height==27.0 and boss.max_hp==4,"Guardian collision or rules changed")
		var frame: AtlasTexture = boss.sprite.sprite_frames.get_frame_texture("attack",0)
		expect(frame.atlas==source.tex(art.GUARDIAN_PATH),"Stone guardian atlas not selected")

func test_desert_art(w) -> void:
	var art = preload("res://scripts/desert_art.gd")
	var source = preload("res://scripts/art.gd")
	expect(w.desert_art==(str(w.data["theme"])=="desert"),"Desert art region")
	if not w.desert_art:
		return
	expect(w.medieval_props and not w.fantasy_forest,"Desert imported forest art or old props")
	expect(w.desert_masonry==(int(w.data["stage"]) in [3,5]),"Temple material variant")
	for asset in [[art.TILES,Vector2(80,144),Vector2i(16,16),5,9],[art.RUINS,Vector2(640,112),Vector2i(128,112),5,1],[art.DECOR,Vector2(144,64),Vector2i(48,64),3,1],[art.BACKGROUND,Vector2(512,398),Vector2i(512,398),1,1],[art.MOBS,Vector2(128,128),Vector2i(32,32),4,4],[art.SENTINEL,Vector2(192,192),Vector2i(48,48),4,4]]:
		var tex: Texture2D = source.tex(asset[0])
		expect(is_instance_valid(tex) and tex.get_size()==asset[1],"Desert atlas size")
		if is_instance_valid(tex):
			var img: Image = tex.get_image()
			var cell: Vector2i = asset[2]
			for row in range(int(asset[4])):
				for col in range(int(asset[3])):
					var part: Image = img.get_region(Rect2i(Vector2i(col*cell.x,row*cell.y),cell))
					expect(part.get_used_rect().has_area(),"Desert atlas empty cell")
	for platform in w.platforms:
		expect(platform.sandstone and platform.temple==w.desert_masonry,"Desert moving/fragile tile mismatch")
		expect(platform.collider.shape.size==platform.bounds,"Desert platform geometry changed")
	for enemy in w.enemy_nodes:
		if enemy.kind in ["snake","bird","cactus"]:
			var frame: AtlasTexture = enemy.sprite.sprite_frames.get_frame_texture("move",0)
			expect(frame.atlas==source.tex(art.MOBS) and enemy.faces_right,"Desert creature sprite mapping")
	if is_instance_valid(w.boss_node):
		var boss = w.boss_node
		var frame: AtlasTexture = boss.sprite.sprite_frames.get_frame_texture("attack",0)
		expect(frame.atlas==source.tex(art.SENTINEL) and boss.sprite.sprite_frames.get_frame_count("attack")==4,"Sentinel animation mapping")
		expect(boss.body_radius==13.0 and boss.body_height==35.0 and boss.max_hp==4,"Desert guardian rules changed")
	var plain: Rect2 = art.terrain(2,0,5,3,false)
	var temple: Rect2 = art.terrain(2,0,5,3,true)
	expect(temple.position.y-plain.position.y==64.0,"Masonry row mapping")

func test_ice_art(w) -> void:
	var art = preload("res://scripts/ice_art.gd")
	var source = preload("res://scripts/art.gd")
	expect(w.ice_art==(str(w.data["theme"])=="snow"),"Ice art region")
	if not w.ice_art:
		return
	expect(not w.fantasy_forest,"Ice imported forest art")
	expect(art.masonry(w.data)==(int(w.data["stage"]) in [3,5]),"Frozen masonry variant")
	for asset in [[art.TILES,Vector2(80,128),Vector2i(16,16),5,8],[art.RUINS,Vector2(640,112),Vector2i(128,112),5,1],[art.DECOR,Vector2(144,64),Vector2i(48,64),3,1],[art.BACKGROUND,Vector2(512,398),Vector2i(512,398),1,1],[art.MOBS,Vector2(128,64),Vector2i(32,32),4,2],[art.SENTINEL,Vector2(192,192),Vector2i(48,48),4,4]]:
		var tex: Texture2D = source.tex(asset[0])
		expect(is_instance_valid(tex) and tex.get_size()==asset[1],"Ice atlas size")
		if is_instance_valid(tex):
			var img: Image = tex.get_image()
			var cell: Vector2i = asset[2]
			for row in range(int(asset[4])):
				for col in range(int(asset[3])):
					var part: Image = img.get_region(Rect2i(Vector2i(col*cell.x,row*cell.y),cell))
					expect(part.get_used_rect().has_area(),"Ice atlas empty cell")
	for platform in w.platforms:
		expect(platform.frozen and platform.ice_masonry==art.masonry(w.data),"Ice moving/fragile tile mismatch")
		expect(platform.collider.shape.size==platform.bounds,"Ice platform geometry changed")
	for enemy in w.enemy_nodes:
		if enemy.kind in ["penguin","bird"]:
			var frame: AtlasTexture = enemy.sprite.sprite_frames.get_frame_texture("move",0)
			expect(frame.atlas==source.tex(art.MOBS) and enemy.faces_right,"Ice creature sprite mapping")
	if is_instance_valid(w.boss_node):
		var boss = w.boss_node
		var frame: AtlasTexture = boss.sprite.sprite_frames.get_frame_texture("attack",0)
		expect(frame.atlas==source.tex(art.SENTINEL) and boss.sprite.sprite_frames.get_frame_count("attack")==4,"Sentinel animation mapping")
		expect(boss.body_radius==21.0 and boss.body_height==29.0 and boss.max_hp==5,"Ice guardian rules changed")
	var plain: Rect2 = art.terrain(2,0,5,3,false)
	var temple: Rect2 = art.terrain(2,0,5,3,true)
	expect(temple.position.y-plain.position.y==64.0,"Masonry row mapping")

func test_reef_art(w) -> void:
	var art = preload("res://scripts/reef_art.gd")
	var source = preload("res://scripts/art.gd")
	expect(w.reef_art==(str(w.data["theme"])=="water"),"Reef art region")
	if not w.reef_art:
		return
	for asset in [[art.TILES,Vector2(80,128)],[art.RUINS,Vector2(640,112)],[art.DECOR,Vector2(144,64)],[art.BACKGROUND,Vector2(512,398)],[art.MOBS,Vector2(128,16)],["medieval/reef_shark.svg",Vector2(256,32)],[art.SENTINEL,Vector2(256,128)]]:
		var tex: Texture2D = source.tex(asset[0])
		expect(is_instance_valid(tex) and tex.get_size()==asset[1],"Reef atlas size")
	for platform in w.platforms:
		expect(platform.reef and platform.reef_masonry==art.masonry(w.data),"Reef platform art")
		expect(platform.collider.shape.size==platform.bounds,"Reef platform geometry")
	for enemy in w.enemy_nodes:
		if enemy.kind in ["fish","shark"]:
			var frame: AtlasTexture = enemy.sprite.sprite_frames.get_frame_texture("move",0)
			expect(frame.atlas==source.tex(art.MOBS if enemy.kind=="fish" else "medieval/reef_shark.svg") and enemy.faces_right,"Reef creature mapping")
	if is_instance_valid(w.boss_node):
		var boss = w.boss_node
		var frame: AtlasTexture = boss.sprite.sprite_frames.get_frame_texture("attack",0)
		expect(frame.atlas==source.tex(art.SENTINEL) and boss.sprite.sprite_frames.get_frame_count("attack")==4,"Reef guardian mapping")
		expect(boss.body_radius==24.0 and boss.body_height==30.0 and boss.max_hp==5,"Reef guardian rules")

func test_mine_art(w) -> void:
	var art = preload("res://scripts/mine_art.gd")
	var source = preload("res://scripts/art.gd")
	expect(w.mine_art==(str(w.data["theme"])=="dirt"),"Mine art region")
	if not w.mine_art:
		return
	for asset in [[art.TILES,Vector2(80,128)],[art.RUINS,Vector2(640,112)],[art.DECOR,Vector2(144,64)],[art.BACKGROUND,Vector2(512,398)],[art.MOBS,Vector2(128,128)],["medieval/mine_slimes.svg",Vector2(64,64)],[art.SENTINEL,Vector2(192,192)]]:
		var tex: Texture2D = source.tex(asset[0])
		expect(is_instance_valid(tex) and tex.get_size()==asset[1],"Mine atlas size")
	for platform in w.platforms:
		expect(platform.mine and platform.mine_masonry==art.masonry(w.data),"Mine platform art")
		expect(platform.collider.shape.size==platform.bounds,"Mine platform geometry")
	for enemy in w.enemy_nodes:
		var frame: AtlasTexture = enemy.sprite.sprite_frames.get_frame_texture("move",0)
		expect(frame.atlas==source.tex("medieval/mine_slimes.svg" if enemy.kind.begins_with("slime") else art.MOBS) and enemy.faces_right,"Mine creature mapping")
	if is_instance_valid(w.boss_node):
		var boss = w.boss_node
		var frame: AtlasTexture = boss.sprite.sprite_frames.get_frame_texture("attack",0)
		expect(frame.atlas==source.tex(art.SENTINEL) and boss.sprite.sprite_frames.get_frame_count("attack")==4,"Mine guardian mapping")
		expect(boss.body_radius==15.0 and boss.body_height==29.0 and boss.max_hp==5,"Mine guardian rules")

func test_volcano_art(w) -> void:
	var art = preload("res://scripts/volcano_art.gd")
	var source = preload("res://scripts/art.gd")
	expect(w.volcano_art==(str(w.data["theme"])=="lava"),"Volcano art region")
	if not w.volcano_art:
		return
	for asset in [[art.TILES,Vector2(80,128)],[art.RUINS,Vector2(640,112)],[art.DECOR,Vector2(144,64)],[art.BACKGROUND,Vector2(512,398)],[art.MOBS,Vector2(128,128)],["medieval/volcano_slimes.svg",Vector2(64,64)],[art.SENTINEL,Vector2(192,192)],["medieval/volcano_magma.svg",Vector2(64,16)]]:
		var tex: Texture2D = source.tex(asset[0])
		expect(is_instance_valid(tex) and tex.get_size()==asset[1],"Volcano atlas size")
	for platform in w.platforms:
		expect(platform.volcanic and platform.volcanic_masonry==art.masonry(w.data),"Volcano platform art")
		expect(platform.collider.shape.size==platform.bounds,"Volcano platform geometry")
	for enemy in w.enemy_nodes:
		var frame: AtlasTexture = enemy.sprite.sprite_frames.get_frame_texture("move",0)
		expect(frame.atlas==source.tex("medieval/volcano_slimes.svg" if enemy.kind.begins_with("slime") else art.MOBS) and enemy.faces_right,"Volcano creature mapping")
	if is_instance_valid(w.boss_node):
		var boss = w.boss_node
		var frame: AtlasTexture = boss.sprite.sprite_frames.get_frame_texture("attack",0)
		expect(frame.atlas==source.tex(art.SENTINEL) and boss.sprite.sprite_frames.get_frame_count("attack")==4,"Volcano guardian mapping")
		expect(boss.body_radius==18.0 and boss.body_height==33.0 and boss.max_hp==6,"Volcano guardian rules")

func test_backdrop(w) -> void:
	var art = preload("res://scripts/backdrop_art.gd")
	expect(art.phase(1,0)==0.0 and art.phase(5,0)==364.0,"Far scenery phase")
	expect(art.phase(1,1)==0.0 and art.phase(5,1)==548.0,"Near scenery phase")
	expect(art.phase(0,0)==art.phase(1,0) and art.phase(6,1)==art.phase(5,1),"Scenery phase range")
	if w.reef_art:
		var source = preload("res://scripts/art.gd")
		var tex: Texture2D = source.tex("medieval/reef_depth.svg")
		expect(is_instance_valid(tex) and tex.get_size()==Vector2(256,64),"Reef depth atlas")
		if is_instance_valid(tex):
			for i in range(4):
				expect(tex.get_image().get_region(Rect2i(i*64,0,64,64)).get_used_rect().has_area(),"Empty underwater silhouette")

func test_ground_art(w) -> void:
	var art = preload("res://scripts/ground_art.gd")
	var source = preload("res://scripts/art.gd")
	var tex: Texture2D = source.tex(art.PATH)
	expect(is_instance_valid(tex) and tex.get_size()==Vector2(256,384),"Ground strata atlas")
	if is_instance_valid(tex):
		var image: Image = tex.get_image()
		for y in range(6):
			for x in range(2):
				var cell: Image = image.get_region(Rect2i(x*128,y*64,128,64))
				expect(cell.get_used_rect()==Rect2i(0,0,128,64),"Ground material must fill cell")
	var natural: Rect2 = art.material_region(str(w.data["theme"]),false)
	var built: Rect2 = art.material_region(str(w.data["theme"]),true)
	expect(natural.position.x==0.0 and built.position.x==128.0 and natural.position.y==built.position.y,"Ground material columns")
	expect(natural.position.y==float(int(w.data["region"])-1)*64.0,"Ground material biome")
	expect(not art.visible_body(Rect2(0,0,64,16),Vector2(0,0)).has_area(),"Thin platform must not gain body")
	expect(art.visible_body(Rect2(0,0,64,48),Vector2(32,24))==Rect2(0,16,64,32),"Terrain body must start below surface")
	expect(not art.visible_body(Rect2(0,0,64,48),Vector2(2000,2000)).has_area(),"Offscreen body must be culled")
	var clipped: Rect2 = Rect2(130,70,12,14)
	var src: Rect2 = art.source_rect(built,Vector2(128,64),clipped)
	expect(src==Rect2(built.position+Vector2(2,6),Vector2(12,14)) and built.encloses(src),"Clipped material source")
	for r in w.ground_rects:
		var visible: Rect2 = art.visible_body(r,r.get_center())
		if visible.has_area():
			expect(r.encloses(visible) and visible.position.y>=r.position.y+16.0,"Ground art outside collider")

var interaction_before: int = 0
var interaction_after: int = 0
var interaction_samples: int = 0

func test_interaction_grid(w) -> void:
	var Grid = preload("res://scripts/interaction_grid.gd")
	var fixture = Grid.new()
	var values: Array = [{"p":Vector2(64,64)},{"p":Vector2(-0.5,0)},{"p":Vector2(63.9,64)},{"p":Vector2(-64,0)},{"p":Vector2(0,0)}]
	fixture.build(values)
	expect(fixture.query(Vector2(0,0),Vector2(64,64))==[0,1,2,3,4],"Spatial grid boundary or order")
	# Broad phase returns the entire bucket, not exact point matches.
	# -64 and -0.5 share the half-open interval [-64,0).
	expect(fixture.query(Vector2(-64,0),Vector2.ZERO)==[1,3],"Negative spatial bucket")
	expect(fixture.query(Vector2(-64.01,0),Vector2.ZERO).is_empty(),"Previous negative bucket")
	expect(fixture.query(Vector2.ZERO,Vector2.ZERO)==[4],"Zero bucket boundary")
	expect(fixture.query(Vector2(64,64),Vector2.ZERO)==[0],"Positive bucket boundary")
	var exact: Array[int] = []
	for i in fixture.query(Vector2(-64,0),Vector2.ZERO):
		if values[i]["p"]==Vector2(-64,0):
			exact.append(i)
	expect(exact==[3],"Exact filter after negative broad phase")
	expect(fixture.query(Vector2(500,500),Vector2(1,1)).is_empty(),"Empty spatial query")
	fixture.build([])
	expect(fixture.query(Vector2.ZERO,Vector2(64,64)).is_empty(),"Spatial rebuild retained entries")
	# Samples include every authored item, both sides of tile boundaries and
	# ground midpoints. Exact narrow-phase results must match a full scan.
	var probes: Array[Vector2] = [w.point(w.data["spawn"]),w.point(w.data["goal"])]
	for item in w.pickups:
		probes.append(item["p"])
		probes.append(item["p"]+Vector2(15,0))
		probes.append(item["p"]-Vector2(0,15))
	for crate in w.crates:
		probes.append(crate["p"])
	for r in w.ground_rects:
		probes.append(Vector2(r.get_center().x,r.position.y-8.0))
	for p in probes:
		var actual: Array[int] = []
		var brute: Array[int] = []
		var candidates: Array[int] = w.pickup_grid.query(p,Vector2(15,15))
		interaction_before += w.pickups.size()
		interaction_after += candidates.size()
		interaction_samples += 1
		for i in candidates:
			if p.distance_squared_to(w.pickups[i]["p"])<225.0:
				actual.append(i)
		for i in range(w.pickups.size()):
			if p.distance_to(w.pickups[i]["p"])<15.0:
				brute.append(i)
		expect(actual==brute,"Grid changed exact pickup candidates or order")
		actual.clear()
		brute.clear()
		var half := Vector2(w.hero.ATTACK_RANGE,22.0)
		candidates = w.crate_grid.query(p,half)
		for i in candidates:
			var d: Vector2 = w.crates[i]["p"]-p
			if absf(d.x)<=half.x and absf(d.y)<=half.y:
				actual.append(i)
		for i in range(w.crates.size()):
			var d: Vector2 = w.crates[i]["p"]-p
			if absf(d.x)<=half.x and absf(d.y)<=half.y:
				brute.append(i)
		expect(actual==brute,"Grid lost a possible crate strike")
	# Restore does not rebuild buckets: flags change, coordinates do not.
	var original: Dictionary = w.snapshot.duplicate(true)
	if not w.pickups.is_empty():
		var item: Dictionary = w.pickups[0]
		var at: Vector2 = item["p"]
		var before: Array[int] = w.pickup_grid.query(at,Vector2(15,15))
		item["taken"] = true
		w.snapshot = original
		w.restore_checkpoint()
		expect(not item["taken"] and w.pickup_grid.query(at,Vector2(15,15))==before,"Checkpoint changed pickup grid")
	# Exercise cached platform geometry independently of transform updates.
	for platform in w.platforms:
		platform.refresh_deck()
		expect(not platform.refresh_deck(),"Unchanged deck redrawn")
		if not platform.fragile:
			var powered: bool = platform.powered
			platform.powered = not powered
			expect(platform.refresh_deck(),"Lift lamp change missed")
			expect(not platform.refresh_deck(),"Unchanged lift lamp redrawn")
			platform.powered = powered
			platform.refresh_deck()
		else:
			var crack: float = platform.crack
			platform.crack = 0.0
			platform.refresh_deck()
			platform.crack = 0.04
			expect(not platform.refresh_deck(),"Invisible crack change redrawn")
			platform.crack = 0.06
			expect(platform.refresh_deck(),"Visible crack threshold missed")
			platform.crack = crack
			platform.refresh_deck()

func test_render_window(w) -> void:
	var window = preload("res://scripts/render_window.gd")
	# Exact cell boundaries, fractional world positions, outside and empty clips.
	expect(window.span(0.0,16.0,10,16.0,48.0)==Vector2i(1,3),"Render span boundaries")
	expect(window.span(0.5,16.0,10,0.0,16.1)==Vector2i(0,1),"Fractional render origin")
	expect(window.span(0.0,16.0,10,-80.0,-16.0)==Vector2i.ZERO,"Left of render span")
	expect(window.span(0.0,16.0,10,160.0,200.0)==Vector2i(10,10),"Right of render span")
	expect(window.span(0.0,16.0,10,24.0,24.0)==Vector2i.ZERO,"Empty render span")
	# Compare the selected intervals to brute-force visible cells, including the
	# secret-room terrain. No visible tile may disappear at the camera boundary.
	for camera in [w.point(w.data["spawn"]),w.point(w.data["goal"]),Vector2(float(w.data["width"])*8.0,float(w.data["height"])*8.0),w.bonus_origin+Vector2(240,135)]:
		var clip: Rect2 = window.view(camera)
		for r in w.ground_rects:
			var rect: Rect2 = r
			var cols: int = int(rect.size.x/16.0)
			var rows: int = int(rect.size.y/16.0)
			var xs: Vector2i = window.columns(rect,clip)
			var ys: Vector2i = window.rows(rect,clip,rows)
			for x in range(cols):
				for y in range(rows):
					var cell := Rect2(rect.position+Vector2(x*16,y*16),Vector2(16,16))
					var selected: bool = rect.intersects(clip) and x>=xs.x and x<xs.y and y>=ys.x and y<ys.y
					expect(selected==cell.intersects(clip),"Render tile selection differs from brute force")
		for r in w.water_rects:
			var rect: Rect2 = r
			var span: Vector2i = window.water_surface(rect,clip)
			for i in range(int(rect.size.x/32.0)):
				var selected: bool = span.x<=i and i<span.y
				var cell := Rect2(rect.position+Vector2(i*32,0),Vector2(32,32))
				expect(selected==(rect.size.y>=32.0 and cell.intersects(clip)),"Water surface render selection")
		var metrics: Dictionary = w.render_profile(camera)
		for key in metrics["before"]:
			expect(int(metrics["after"][key])<=int(metrics["before"][key]),"Render work increased: %s" % key)

func test_mechanism_art(w) -> void:
	var art = preload("res://scripts/mechanism_art.gd")
	var source = preload("res://scripts/art.gd")
	for asset in [[art.DECKS,Vector2(128,96)],[art.DEVICES,Vector2(128,32)],[art.TREE,Vector2(80,48)]]:
		var tex: Texture2D = source.tex(asset[0])
		expect(is_instance_valid(tex) and tex.get_size()==asset[1],"Mechanism atlas size")
	var decks: Texture2D = source.tex(art.DECKS)
	if is_instance_valid(decks):
		var img: Image = decks.get_image()
		for row in range(6):
			for col in range(8):
				expect(img.get_region(Rect2i(col*16,row*16,16,16)).get_used_rect()==Rect2i(0,0,16,16),"Incomplete deck cell")
	var theme: String = str(w.data["theme"])
	var row_y: float = float(int(w.data["region"])-1)*16.0
	expect(art.deck_region(theme,false,0,1)==Rect2(48,row_y,16,16),"Single moving platform")
	expect(art.deck_region(theme,true,0,1)==Rect2(112,row_y,16,16),"Single fragile platform")
	expect(art.deck_region(theme,false,0,3)==Rect2(0,row_y,16,16),"Moving left cap")
	expect(art.deck_region(theme,true,1,3)==Rect2(80,row_y,16,16),"Fragile middle")
	expect(art.deck_region(theme,true,2,3)==Rect2(96,row_y,16,16),"Fragile right cap")
	for platform in w.platforms:
		expect(platform.collider.shape.size==platform.bounds,"Platform art changed collision size")
		expect(platform.collider.one_way_collision,"Platform art changed one-way collision")
	for bridge in w.suspension.bridges:
		var collider: CollisionShape2D = bridge["body"].get_child(0)
		var deck: Rect2 = bridge["deck"]
		expect(collider.shape.size==deck.size and collider.one_way_collision,"Suspended deck art changed collision")

func run() -> void:
	test_campaign_storage()
	test_performance_probe()
	var game = load("res://Main.tscn").instantiate()
	# Never modify the player's real campaign save.
	game.save_path = "user://rocky_smoke_%d.cfg" % Time.get_ticks_usec()
	var legacy := ConfigFile.new()
	legacy.set_value("progress","records",{"0":{"gems":0,"coins":20,"time":100.0}})
	expect(legacy.save(game.save_path)==OK,"Could not create temporary legacy save")
	root.add_child(game)
	test_workshop(game)
	test_feedback(game)
	game.records.clear()
	game.spent_coins = 0
	game.selected_module = "none"
	game.current = 0
	game.show_menu()
	await process_frame
	expect(game.map_available(0),"Stage 1 must be available")
	expect(not game.map_available(29),"Final stage must be locked")
	test_campaign_menu(game)
	test_alpha_sandbox(game)
	test_save_retry(game)
	test_desktop_controls(game)
	test_fantasy(game)
	await test_touch_controls(game)
	for i in range(30):
		expect(game.map_available(i),"Progression blocked at stage %d" % (i+1))
		if not game.map_available(i):
			break
		game.start_level(i)
		await physics_frame
		await process_frame
		expect(is_instance_valid(game.world),"World creation failed: %d" % (i+1))
		if not is_instance_valid(game.world):
			break
		expect(is_instance_valid(game.world.hero),"Player creation failed: %d" % (i+1))
		expect(game.world.data.get("stage",0)==i%5+1,"Stage metadata mismatch")
		var w = game.world
		test_stage_interact_touch(game)
		test_pacing_checkpoints(w)
		if i==0:
			test_hero_controls(w)
			test_hero_motion(w)
		expect(w.anchors.size()==w.data.get("anchors",[]).size(),"Anchor count mismatch")
		if not w.anchors.is_empty():
			var bot = w.hero
			bot.start_grapple(0)
			expect(bot.hook_index==0 and bot.air_hooks==1,"Grapple state did not initialize")
			bot.end_grapple(false)
			expect(bot.hook_index==-1 and bot.hook_cooldown>0.0,"Grapple cancellation failed")
			bot.reset_at(w.checkpoint)
			expect(bot.air_hooks==0 and bot.hook_index==-1 and bot.hook_cooldown==0.0,"Checkpoint did not reset grapple")
		test_medieval_art(w)
		test_desert_art(w)
		test_ice_art(w)
		test_reef_art(w)
		test_mine_art(w)
		test_volcano_art(w)
		test_potions(w)
		test_forest_combat(w)
		test_scenery(w)
		test_backdrop(w)
		test_ground_art(w)
		test_render_window(w)
		test_interaction_grid(w)
		test_mechanism_art(w)
		test_enemy_patrol(w)
		test_puzzles(w)
		test_machines(w)
		test_environment(w)
		test_waterworks(w)
		test_suspension(w)
		test_linked_bridge(w)
		test_collapse_chain(w)
		test_breaches(w)
		await test_vine_lifts(w)
		await test_sandstone_steps(w)
		test_frozen_springs(w)
		test_oxygen_balance(w)
		test_water_currents(w)
		await test_mine_carts(w)
		await test_steam_vents(w)
		test_hazard_signals(w)
		test_stage_events(w)
		if not w.bonus.is_empty():
			test_secret_rules(w)
			test_bonus(w,i+1)
		if i%5 == 4:
			test_guardian_balance(w,i+1)
			test_guardian(w,i+1)
		else:
			expect(not w.data.has("boss"),"Unexpected guardian outside region finale")
		# Mark synthetic records in memory only. Do not call on_finish/save_progress.
		game.records[str(i)] = {"gems":0,"coins":0,"time":0.0}
		if i%5==0:
			expect(game.map_available(i+1) and game.map_available(i+2),"Branches not unlocked")
			expect(not game.map_available(i+3),"Junction prematurely unlocked")
		if i%5==1:
			expect(game.map_available(i+1),"Second branch unavailable")
			expect(not game.map_available(i+2),"Junction bypasses second branch")
		print("Instantiated stage %02d" % (i+1))
	game.show_menu()
	await process_frame
	game.CampaignSave.cleanup_test_files(game.save_path)
	expect(interaction_after<interaction_before,"Pickup spatial index did not reduce candidates")
	print("Pickup query audit: %d samples; %d -> %d candidates" % [interaction_samples,interaction_before,interaction_after])
	print("Smoke test failures: %d" % failures)
	quit(1 if failures > 0 else 0)
