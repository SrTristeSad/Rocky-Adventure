extends SceneTree
# Render the real game, not a mock-up. Camera-only views do not alter the level.
var output_dir: String
var failures: int = 0
var render_samples: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func capture_view(game, index: int, view: String, target: Vector2) -> bool:
	var w = game.world
	var camera: Camera2D = w.hero.camera
	camera.position_smoothing_enabled = false
	camera.limit_smoothed = false
	camera.position = target-w.hero.global_position
	camera.reset_smoothing()
	camera.force_update_scroll()
	if is_instance_valid(game.hud):
		game.hud.visible = view=="spawn"
	w.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var metrics: Dictionary = w.render_profile(camera.get_screen_center_position())
	metrics["stage"] = index+1
	metrics["view"] = view
	metrics["canvas_draw_calls"] = int(root.get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	render_samples.append(metrics)
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("Empty rendered stage %02d %s" % [index+1,view])
		return false
	var destination: String = output_dir.path_join("stage_%02d_%s.png" % [index+1,view])
	if image.save_png(destination)!=OK:
		push_error("Cannot save "+destination)
		return false
	print("Captured stage %02d %s" % [index+1,view])
	return true

func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Visual review requires a real renderer (use Xvfb on CI).")
		quit(1)
		return
	output_dir = OS.get_environment("ROCKY_CAPTURE_DIR")
	if output_dir.is_empty():
		output_dir = ProjectSettings.globalize_path("user://visual-review")
	if DirAccess.make_dir_recursive_absolute(output_dir)!=OK:
		push_error("Cannot create capture directory: "+output_dir)
		quit(1)
		return
	root.size = Vector2i(960,540)
	var game = load("res://Main.tscn").instantiate()
	game.save_path = "user://rocky_visual_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.sound_enabled = false
	game.shake_enabled = false
	game.touch_mode = 2
	for i in range(30):
		game.records[str(i)] = {"gems":0,"coins":0,"time":0.0}
	for i in range(30):
		game.start_level(i)
		await process_frame
		if not is_instance_valid(game.world):
			failures += 1
			continue
		var w = game.world
		w.hero.frozen = true
		w.process_mode = Node.PROCESS_MODE_DISABLED
		w.hero.camera.process_mode = Node.PROCESS_MODE_ALWAYS
		var start: Vector2 = w.point(w.data["spawn"])
		var finish: Vector2 = w.point(w.data["goal"])
		var middle: Vector2 = start.lerp(finish,0.5)
		if w.scenery.placements.size()>1:
			middle = w.point(w.scenery.placements[1])
		for view in ["spawn","middle","goal"]:
			var target: Vector2 = start if view=="spawn" else (middle if view=="middle" else finish)
			var ok: bool = await capture_view(game,i,view,target-Vector2(0,34))
			if not ok:
				failures += 1
	var metrics_file: FileAccess = FileAccess.open(output_dir.path_join("render-work.json"),FileAccess.WRITE)
	if metrics_file==null:
		failures += 1
		push_error("Could not save render work samples")
	else:
		metrics_file.store_string(JSON.stringify(render_samples,"  "))
		metrics_file.close()
	game.clear_world()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("Visual capture failures: %d" % failures)
	quit(1 if failures>0 else 0)
