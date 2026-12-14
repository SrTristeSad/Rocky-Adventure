extends RefCounted
# Submerged architecture, reefs and original sprites. Presentation only.
const Art = preload("res://scripts/art.gd")
const Backdrop = preload("res://scripts/backdrop_art.gd")
const TILES: String = "medieval/reef_tiles.svg"
const RUINS: String = "medieval/reef_ruins.svg"
const DECOR: String = "medieval/reef_decor.svg"
const BACKGROUND: String = "medieval/reef_background.svg"
const MOBS: String = "medieval/reef_mobs.svg"
const SENTINEL: String = "medieval/reef_sentinel.svg"

static func masonry(data: Dictionary) -> bool:
	return int(data.get("stage",0)) in [1,5]

static func terrain(x: int, y: int, cols: int, rows: int, temple: bool) -> Rect2:
	var col: int = 0 if x==0 else (4 if x==cols-1 else 1+x%3)
	var row: int = 3 if rows==1 else (0 if y==0 else (2 if y==rows-1 else 1))
	if temple:
		row += 4
	return Rect2(col*16,row*16,16,16)

static func ground_color(temple: bool) -> Color:
	return Color("394c66") if temple else Color("376e78")

static func background(canvas: CanvasItem, camera: Vector2, temple: bool, stage: int = 1) -> void:
	var palette: Array[Color] = [Color("d1f0eb"),Color("eafcff"),Color("badce8"),Color("c5e4d9"),Color("a7c9df")]
	Backdrop.draw(canvas,Art.tex(BACKGROUND),camera,stage,palette,temple)

static func landmark(canvas: CanvasItem, at: Vector2, id: int, camera: Vector2, pools: Array[Rect2]) -> void:
	if absf(at.x-camera.x)>320.0 or absf(at.y-camera.y)>250.0:
		return
	var tint := Color.WHITE
	for pool in pools:
		if pool.has_point(at-Vector2(0,16)):
			tint = Color(0.58,0.80,0.93,0.78)
			break
	canvas.draw_texture_rect_region(Art.tex(RUINS),Rect2(at-Vector2(64,112),Vector2(128,112)),Rect2(clampi(id,0,4)*128,0,128,112),tint)

static func prop(canvas: CanvasItem, at: Vector2, kind: String, camera: Vector2) -> void:
	if absf(at.x-camera.x)>280.0 or absf(at.y-camera.y)>200.0:
		return
	var id: int = 1 if kind.begins_with("tree") else (2 if kind=="bush" else 0)
	var size := Vector2(48,64) if id==1 else Vector2(32,42)
	canvas.draw_texture_rect_region(Art.tex(DECOR),Rect2(at-Vector2(size.x*0.5,size.y),size),Rect2(id*48,0,48,64))

static func add_animation(frames: SpriteFrames, path: String, name: String, cell: Vector2, row: int, cols: Array, fps: float, loop: bool = true) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name,fps)
	frames.set_animation_loop(name,loop)
	for col in cols:
		frames.add_frame(name,Art.atlas(path,Rect2(Vector2(float(col)*cell.x,row*cell.y),cell)))

static func mob_frames(kind: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if kind=="fish":
		add_animation(frames,MOBS,"move",Vector2(32,16),0,[0,1,2,3],9.0)
	else:
		add_animation(frames,"medieval/reef_shark.svg","move",Vector2(64,32),0,[0,1,2,3],9.0)
	return frames

static func guardian_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	var names: Array[String] = ["idle","move","charge","attack"]
	var fps: Array[float] = [4.0,6.0,6.0,12.0]
	for row in range(names.size()):
		add_animation(frames,SENTINEL,names[row],Vector2(64,32),row,[0,1,2,3],fps[row])
	return frames

static func underwater(canvas: CanvasItem, pool: Rect2, camera: Vector2) -> void:
	# Faint background silhouettes, clipped to the current water volume.
	var visible_pool: Rect2 = pool.intersection(Rect2(camera-Vector2(240,135),Vector2(480,270)))
	if not visible_pool.has_area() or pool.size.y<32.0:
		return
	var first: int = maxi(0,floori((visible_pool.position.x-pool.position.x)/80.0)-1)
	var last: int = mini(ceili(pool.size.x/80.0),ceili((visible_pool.end.x-pool.position.x)/80.0)+1)
	for i in range(first,last):
		var size: float = minf(pool.size.y,48.0+float(posmod(i*17,3))*8.0)
		var dest := Rect2(pool.position.x+i*80.0+6.0,pool.end.y-size,size,size)
		var clipped: Rect2 = dest.intersection(visible_pool)
		if not clipped.has_area():
			continue
		var scale_factor: float = 64.0/size
		var source := Rect2(Vector2(posmod(i*3+floori(pool.position.x/16.0),4)*64,0)+(clipped.position-dest.position)*scale_factor,clipped.size*scale_factor)
		canvas.draw_texture_rect_region(Art.tex("medieval/reef_depth.svg"),clipped,source,Color(0.46,0.72,0.81,0.30))
