extends RefCounted
const TILES = preload("res://assets/adventure/dungeon/dungeon_cells.png")
const ITEMS = preload("res://assets/adventure/dungeon/dungeon_items.png")
const SkeletonAtlas = preload("res://assets/adventure/dungeon/skeleton1.png")
const CELL: float = 16.0

static func ready() -> bool:
	return TILES.get_size()==Vector2(128,32) and ITEMS.get_size()==Vector2(64,48) and SkeletonAtlas.get_size()==Vector2(544,160)

static func tile(canvas: CanvasItem, at: Vector2, index: int, tint: Color = Color.WHITE) -> void:
	var source := Rect2((index%8)*CELL,floori(float(index)/8.0)*CELL,CELL,CELL)
	canvas.draw_texture_rect_region(TILES,Rect2(at,Vector2(CELL,CELL)),source,tint)

static func item(canvas: CanvasItem, at: Vector2, row: int, frame: int, scale_factor: float = 1.0) -> void:
	var size: float = CELL*scale_factor
	canvas.draw_texture_rect_region(ITEMS,Rect2(at,Vector2(size,size)),Rect2((frame%4)*CELL,row*CELL,CELL,CELL))

static func entrance(canvas: CanvasItem, feet: Vector2) -> void:
	# Opening with original masonry, not a flag or a mechanical obstacle.
	canvas.draw_rect(Rect2(feet-Vector2(24,64),Vector2(48,64)),Color("252029"))
	for y in range(4):
		tile(canvas,feet+Vector2(-32,(y-4)*CELL),0 if y==0 else 2)
		tile(canvas,feet+Vector2(16,(y-4)*CELL),1 if y==0 else 3)
	tile(canvas,feet-Vector2(16,64),0)
	tile(canvas,feet-Vector2(0,64),1)
	tile(canvas,feet-Vector2(8,48),13)
	
static func draw_world(world, view: Rect2) -> void:
	world.draw_rect(view,Color("25232c"))
	var first: int = maxi(0,floori(view.position.x/CELL))
	var end: int = mini(int(world.data["width"]),ceili(view.end.x/CELL))
	var top: int = maxi(0,floori(view.position.y/CELL))
	var bottom: int = mini(int(world.data["height"]),ceili(view.end.y/CELL))
	# Dark rear masonry: columns, cells and lamps are deliberate room features.
	for x in range(first,end):
		for y in range(top,bottom):
			tile(world,Vector2(x*CELL,y*CELL),4+(x+y)%3,Color(0.65,0.64,0.72))
	for x in world.data.get("columns",[]):
		var at := Vector2(float(x)*CELL,8*CELL)
		if not view.grow(16.0).has_point(at):
			continue
		tile(world,at,10)
		for y in range(1,6):
			tile(world,at+Vector2(0,y*CELL),11)
		tile(world,at+Vector2(0,6*CELL),12)
	for x in world.data.get("cells",[]):
		for y in range(10,14):
			var at := Vector2(float(x)*CELL,y*CELL)
			if view.grow(16.0).has_point(at):
				tile(world,at,13 if y==10 else 14,Color(0.80,0.78,0.83))
	for x in world.data.get("torches",[]):
		var at := Vector2(float(x)*CELL,11*CELL)
		if view.grow(32.0).has_point(at):
			world.draw_circle(at+Vector2(8,8),29.0,Color(1.0,0.59,0.20,0.06))
			item(world,at,2,int(world.clock*8.0))
	var chest: Vector2 = world.point(world.data["chest"])
	if view.grow(24.0).has_point(chest):
		item(world,chest-Vector2(12,24),1 if world.has_key else 0,3 if world.has_key else 0,1.5)
	var gate: Rect2 = world.area(world.data["gate"])
	for y in range(7):
		var at: Vector2 = gate.position+Vector2(0,y*CELL)
		if view.grow(16.0).has_point(at):
			if not world.gate_open:
				tile(world,at,14)
			elif y==0:
				tile(world,at,13)
	var blocks: Array[Rect2] = []
	blocks.assign(world.ground_rects)
	blocks.append(world.area(world.data["ceiling"]))
	for r in blocks:
		if not r.intersects(view):
			continue
		var xs: Vector2i = Vector2i(maxi(0,floori((view.position.x-r.position.x)/CELL)),mini(int(r.size.x/CELL),ceili((view.end.x-r.position.x)/CELL)))
		var ys: Vector2i = Vector2i(maxi(0,floori((view.position.y-r.position.y)/CELL)),mini(int(r.size.y/CELL),ceili((view.end.y-r.position.y)/CELL)))
		for x in range(xs.x,xs.y):
			for y in range(ys.x,ys.y):
				tile(world,r.position+Vector2(x*CELL,y*CELL),x%2 if y==0 else 2+x%2)
	for particle in world.particles:
		world.draw_circle(particle["p"],1.0,particle["c"])
