extends RefCounted
# Obsidian architecture and molten rock and original sprites. Presentation only.
const Art = preload("res://scripts/art.gd")
const TILES: String = "medieval/volcano_tiles.svg"
const RUINS: String = "medieval/volcano_ruins.svg"
const DECOR: String = "medieval/volcano_decor.svg"
const BACKGROUND: String = "medieval/volcano_background.svg"
const MOBS: String = "medieval/volcano_mobs.svg"
const SENTINEL: String = "medieval/volcano_sentinel.svg"

static func masonry(data: Dictionary) -> bool:
	return int(data.get("stage",0)) in [3,4,5]

static func terrain(x: int, y: int, cols: int, rows: int, temple: bool) -> Rect2:
	var col: int = 0 if x==0 else (4 if x==cols-1 else 1+x%3)
	var row: int = 3 if rows==1 else (0 if y==0 else (2 if y==rows-1 else 1))
	if temple:
		row += 4
	return Rect2(col*16,row*16,16,16)

static func ground_color(temple: bool) -> Color:
	return Color("3e3044") if temple else Color("503340")

static func background(canvas: CanvasItem, camera: Vector2, temple: bool) -> void:
	var tex: Texture2D = Art.tex(BACKGROUND)
	for layer in range(2):
		var h: float = 270.0 if layer==0 else 128.0
		var sy: float = 0.0 if layer==0 else 270.0
		var parallax: float = 0.12 if layer==0 else 0.34
		var first: float = floorf(camera.x-240.0)-fposmod(floorf(camera.x*parallax)-240.0,512.0)
		var tint: Color = Color("efb19a") if temple else Color.WHITE
		for i in range(3):
			canvas.draw_texture_rect_region(tex,Rect2(first+i*512.0,floorf(camera.y+135.0-h),512.0,h),Rect2(0,sy,512.0,h),tint)

static func landmark(canvas: CanvasItem, at: Vector2, id: int, camera: Vector2) -> void:
	if absf(at.x-camera.x)>320.0 or absf(at.y-camera.y)>250.0:
		return
	canvas.draw_texture_rect_region(Art.tex(RUINS),Rect2(at-Vector2(64,112),Vector2(128,112)),Rect2(clampi(id,0,4)*128,0,128,112))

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
	if kind.begins_with("slime"):
		var row: int = 0 if kind=="slime_red" else 2
		add_animation(frames,"medieval/volcano_slimes.svg","move",Vector2(16,16),row,[0,1,2,3],9.0)
		add_animation(frames,"medieval/volcano_slimes.svg","death",Vector2(16,16),row+1,[0,1],10.0,false)
	else:
		var row: int = 0 if kind=="snake" else (1 if kind=="bat" else 2)
		add_animation(frames,MOBS,"move",Vector2(32,32),row,[0,1,2,3] if kind!="cannon" else [0],9.0)
		if kind=="snake":
			add_animation(frames,MOBS,"death",Vector2(32,32),3,[0,1],10.0,false)
		elif kind=="cannon":
			add_animation(frames,MOBS,"windup",Vector2(32,32),2,[1],1.0,false)
			add_animation(frames,MOBS,"fire",Vector2(32,32),2,[2,3],9.0,false)
	return frames

static func guardian_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	var names: Array[String] = ["idle","move","charge","attack"]
	var fps: Array[float] = [4.0,6.0,6.0,12.0]
	for row in range(names.size()):
		add_animation(frames,SENTINEL,names[row],Vector2(48,48),row,[0,1,2,3],fps[row])
	return frames

static func magma(canvas: CanvasItem, rect: Rect2, time: float, camera: Vector2) -> void:
	var visible_rect: Rect2 = rect.intersection(Rect2(camera-Vector2(256,150),Vector2(512,300)))
	if not visible_rect.has_area():
		return
	canvas.draw_rect(visible_rect,Color("b83d32"))
	var first: int = maxi(0,floori((visible_rect.position.x-rect.position.x)/16.0))
	var last: int = mini(ceili(rect.size.x/16.0),ceili((visible_rect.end.x-rect.position.x)/16.0))
	for i in range(first,last):
		var width: float = minf(16.0,rect.size.x-i*16.0)
		var height: float = minf(16.0,rect.size.y)
		var frame: int = posmod(int(time*7.0)+i,4)
		canvas.draw_texture_rect_region(Art.tex("medieval/volcano_magma.svg"),Rect2(rect.position+Vector2(i*16,0),Vector2(width,height)),Rect2(frame*16,0,width,height))
