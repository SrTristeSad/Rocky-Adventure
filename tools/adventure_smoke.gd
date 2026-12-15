extends SceneTree

const Game = preload("res://scripts/adventure/game.gd")
const Route = preload("res://scripts/adventure/route.gd")
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var game = Game.new()
	game.test_session = true
	root.add_child(game)
	await process_frame
	check(game.state=="menu","New menu missing")
	for i in range(Route.AREAS.size()):
		game.start_level(i)
		await physics_frame
		var w = game.world
		check(is_instance_valid(w) and w.hero.knight and w.art_ready(),"Missing original art")
		check(w.anchors.is_empty() and w.crates.is_empty() and w.pickups.is_empty(),"Legacy objects active")
		check(not w.data.has("puzzles") and (w.is_dungeon() or not w.data.has("gate")),"Legacy gates or puzzles")
		check(w.enemy_nodes.size()==w.data["enemies"].size(),"Wrong enemy count")
		for enemy in w.enemy_nodes:
			if w.is_dungeon():
				check(enemy.kind=="skeleton" and enemy.reward==0 and enemy.sprite.sprite_frames.get_frame_count("attack")==9,"Invalid original skeleton")
			else:
				check(enemy.kind in ["boar","snail","bee"] and enemy.forest_role==enemy.kind and enemy.reward==0,"Legacy enemy or reward")
		var end_x: float = 0.0
		for ground in w.data["ground"]:
			check(float(ground[0])==end_x,"Gap in terrain")
			end_x = float(ground[0])+float(ground[2])
		check(end_x==float(w.data["width"]),"Terrain must cover area")
		if i==1:
			check(w.enemy_nodes.is_empty() and w.data["shelters"].size()==2,"Village must be safe")
			w.hero.position = w.point(w.data["rest"])
			check(w.interaction_available(),"Shelter interaction missing")
		if i<Route.AREAS.size()-1:
			w.hero.hp = 2
			w.hero.position = w.point(w.data["goal"])
			await physics_frame
			await physics_frame
			await process_frame
			check(game.current==i+1 and game.world.hero.hp==2,"Forward travel or health transfer failed")
		print("Adventure area %d checked" % (i+1))
	game.start_level(3)
	await physics_frame
	var dungeon = game.world
	check(dungeon.is_dungeon() and not dungeon.gate_open and not dungeon.has_key,"Dungeon must start locked")
	dungeon.hero.position = Vector2(dungeon.area(dungeon.data["gate"]).position.x-12.0,15*16)
	check(dungeon.try_interact() and not dungeon.gate_open,"Door opened without key")
	dungeon.hero.position = dungeon.point(dungeon.data["chest"])
	check(dungeon.try_interact() and dungeon.has_key and game.dungeon_key,"Chest did not grant key")
	check(not dungeon.try_interact() and not dungeon.gate_open,"Chest repeated or door opened remotely")
	dungeon.hero.position = Vector2(dungeon.area(dungeon.data["gate"]).position.x-12.0,15*16)
	check(dungeon.try_interact() and dungeon.gate_open and game.dungeon_gate,"Key did not open gate")
	await process_frame
	game.start_level(3)
	await physics_frame
	dungeon = game.world
	check(dungeon.has_key and dungeon.gate_open,"Dungeon progression lost on reentry")
	var enemy = dungeon.enemy_nodes[0]
	dungeon.hero.position = enemy.position+Vector2(20,0)
	dungeon.hero.invulnerable = 0.0
	dungeon.hero.hp = 3
	enemy.begin_attack(dungeon.hero)
	check(not enemy.try_strike(dungeon.hero) and dungeon.hero.hp==3,"Skeleton hit before animation")
	enemy.elapsed = enemy.ACTIVE_TIME
	check(enemy.try_strike(dungeon.hero) and dungeon.hero.hp==2,"Skeleton active swing failed")
	dungeon.hero.invulnerable = 0.0
	check(not enemy.try_strike(dungeon.hero) and dungeon.hero.hp==2,"Skeleton struck twice")
	game.start_level(2)
	await physics_frame
	game.on_back()
	await process_frame
	check(game.current==1,"Backtracking failed")
	game.show_menu()
	await process_frame
	game.queue_free()
	await process_frame
	print("Adventure smoke failures: %d" % failures)
	quit(0 if failures==0 else 1)
