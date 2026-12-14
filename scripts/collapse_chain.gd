extends RefCounted
# Groups of one-way spans share a timed structural failure. A real floor contact
# starts the sequence. Unloaded spans fail in order too, unlike ordinary fragile tiles.
const WARNING_TIME: float = 0.65
const AMBER := Color("efbb77")
var world
var groups: Array[Dictionary] = []

func setup(owner_world) -> void:
	world = owner_world
	for cfg in world.data.get("collapse_groups",[]):
		var spans: Array = []
		var times: Array[float] = []
		for index in cfg["spans"]:
			var platform = world.fragile_platforms[int(index)]
			platform.cascade_controlled = true
			platform.permanent_collapse = true
			spans.append(platform)
		for value in cfg["times"]:
			times.append(float(value))
		groups.append({"spans":spans,"times":times,"label":str(cfg["label"]),
			"state":"idle","elapsed":0.0,"next":0})

func reset() -> void:
	# The world restores every fragile span before resetting the group.
	# Retries therefore always have an intact route, including on checkpoint B.
	for group in groups:
		group["state"] = "idle"
		group["elapsed"] = 0.0
		group["next"] = 0

func start(index: int) -> bool:
	var group: Dictionary = groups[index]
	if group["state"]!="idle":
		return false
	group["state"] = "running"
	group["elapsed"] = 0.0
	group["next"] = 0
	world.announce("Estrutura cedendo! Continue!")
	world.cue("crumble",world.hero.position,0.75,AMBER)
	return true

func advance(index: int, delta: float) -> void:
	var group: Dictionary = groups[index]
	if group["state"]!="running":
		return
	var spans: Array = group["spans"]
	var times: Array = group["times"]
	group["elapsed"] = float(group["elapsed"])+maxf(delta,0.0)
	var elapsed: float = group["elapsed"]
	var next: int = group["next"]
	# Only the spans assigned to this group are removed.
	while next<spans.size() and elapsed>=float(times[next]):
		spans[next].break_platform()
		next += 1
	group["next"] = next
	if next>=spans.size():
		group["state"] = "done"
		return
	# Warning cracks spread to the following span before its collision disappears.
	var remaining: float = float(times[next])-elapsed
	if remaining<=WARNING_TIME:
		var platform = spans[next]
		platform.crack = maxf(platform.crack,0.08+0.44*clampf(1.0-remaining/WARNING_TIME,0.0,1.0))
		platform.queue_redraw()

func step(delta: float) -> void:
	if world.in_bonus or not is_instance_valid(world.hero) or world.hero.frozen or world.hero.dying:
		return
	for i in range(groups.size()):
		var group: Dictionary = groups[i]
		if group["state"]=="idle":
			for platform in group["spans"]:
				if not platform.broken and platform.is_loaded():
					start(i)
					break
		advance(i,delta)

func hint() -> String:
	if world.in_bonus or not is_instance_valid(world.hero):
		return ""
	var p: Vector2 = world.hero.position
	for group in groups:
		if group["state"]!="running":
			continue
		var spans: Array = group["spans"]
		var next: int = group["next"]
		var first = spans[0]
		var last = spans[-1]
		if p.x>=first.position.x-80.0 and p.x<=last.position.x+last.bounds.x+32.0:
			return "COLAPSO %s · %.1fs" % [group["label"],maxf(0.0,float(group["times"][next])-float(group["elapsed"]))]
	return ""

func draw() -> void:
	if world.in_bonus:
		return
	for group in groups:
		if group["state"]=="done":
			continue
		var spans: Array = group["spans"]
		var first = spans[0]
		var sign_at: Vector2 = first.position-Vector2(21,28)
		world.draw_rect(Rect2(sign_at-Vector2(8,9),Vector2(16,17)),Color("4c4147"))
		world.draw_rect(Rect2(sign_at-Vector2(2,6),Vector2(4,8)),AMBER)
		world.draw_rect(Rect2(sign_at-Vector2(2,-5),Vector2(4,3)),AMBER)
		if group["state"]!="running":
			continue
		var next: int = group["next"]
		var platform = spans[next]
		var remaining: float = float(group["times"][next])-float(group["elapsed"])
		if remaining>WARNING_TIME:
			continue
		var center: Vector2 = platform.position+Vector2(platform.bounds.x*0.5,-14.0)
		var tint := Color(1.0,0.68,0.34,0.55+0.35*sin(world.clock*28.0))
		world.draw_string(ThemeDB.fallback_font,center+Vector2(-4,0),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,14,tint)
		world.draw_line(platform.position-Vector2(0,2),platform.position+Vector2(platform.bounds.x,-2),tint,2.0)
