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
