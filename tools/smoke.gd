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
		guardian.receive_damage(bot,false,true)
	expect(w.boss_beaten and w.gate_open,"Guardian defeat did not open gate")
	expect(w.shots.size() == 1 and not bool(w.shots[0].get("guardian",false)),"Guardian projectile cleanup failed")
	w.restore_checkpoint()
	expect(is_instance_valid(w.boss_node) and not w.boss_beaten and not w.gate_open,"Checkpoint did not restore guardian")
	expect(w.boss_node.hp == w.boss_node.max_hp,"Checkpoint did not restore HP")

func run() -> void:
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.records.clear()
	game.current = 0
	game.show_menu()
	await process_frame
	expect(game.map_available(0),"Stage 1 must be available")
	expect(not game.map_available(29),"Final stage must be locked")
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
		expect(w.anchors.size()==w.data.get("anchors",[]).size(),"Anchor count mismatch")
		if not w.anchors.is_empty():
			var bot = w.hero
			bot.start_grapple(0)
			expect(bot.hook_index==0 and bot.air_hooks==1,"Grapple state did not initialize")
			bot.end_grapple(false)
			expect(bot.hook_index==-1 and bot.hook_cooldown>0.0,"Grapple cancellation failed")
			bot.reset_at(w.checkpoint)
			expect(bot.air_hooks==0 and bot.hook_index==-1 and bot.hook_cooldown==0.0,"Checkpoint did not reset grapple")
		if i%5 == 4:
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
	print("Smoke test failures: %d" % failures)
	quit(1 if failures > 0 else 0)
