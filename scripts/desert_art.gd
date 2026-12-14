extends RefCounted
# Sandstone architecture, distant dunes and original sprites. Presentation only.
const Art = preload("res://scripts/art.gd")
const TILES: String = "medieval/desert_tiles.svg"
const RUINS: String = "medieval/desert_ruins.svg"
const DECOR: String = "medieval/desert_decor.svg"
const BACKGROUND: String = "medieval/desert_background.svg"
const MOBS: String = "medieval/desert_mobs.svg"
const SENTINEL: String = "medieval/desert_sentinel.svg"

static func masonry(data: Dictionary) -> bool:
	return int(data.get("stage",0)) in [3,5]

static func terrain(x: int, y: int, cols: int, rows: int, temple: bool) -> Rect2:
	var col: int = 0 if x==0 else (4 if x==cols-1 else 1+x%3)
	var row: int = 3 if rows==1 else (0 if y==0 else (2 if y==rows-1 else 1))
	if temple:
		row += 4
	return Rect2(col*16,row*16,16,16)

static func ground_color(temple: bool) -> Color:
	return Color("8f624b") if temple else Color("ba8759")

static func background(canvas: CanvasItem, camera: Vector2, temple: bool) -> void:
	var tex: Texture2D = Art.tex(BACKGROUND)
	for layer in range(2):
		var h: float = 270.0 if layer==0 else 128.0
		var sy: float = 0.0 if layer==0 else 270.0
		var parallax: float = 0.12 if layer==0 else 0.34
		var first: float = floorf(camera.x-240.0)-fposmod(floorf(camera.x*parallax)-240.0,512.0)
		var tint: Color = Color("e7c7a0") if temple else Color.WHITE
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

static func sand(canvas: CanvasItem, rect: Rect2, time: float, camera: Vector2) -> void:
	canvas.draw_rect(rect,Color("ba8759"))
	var left: int = maxi(0,floori((camera.x-256.0-rect.position.x)/16.0))
	var right: int = mini(ceili(rect.size.x/16.0),ceili((camera.x+256.0-rect.position.x)/16.0))
	for x in range(left,right):
		for y in range(ceili(rect.size.y/16.0)):
			var width: float = minf(16.0,rect.size.x-x*16.0)
			var height: float = minf(16.0,rect.size.y-y*16.0)
			var index: int = posmod(int(time*6.0)+x+y,4)
			canvas.draw_texture_rect_region(Art.tex(TILES),Rect2(rect.position+Vector2(x*16,y*16),Vector2(width,height)),Rect2(index*16,128,width,height))

static func add_animation(frames: SpriteFrames, path: String, name: String, cell: Vector2, row: int, cols: Array, fps: float, loop: bool = true) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name,fps)
	frames.set_animation_loop(name,loop)
	for col in cols:
		frames.add_frame(name,Art.atlas(path,Rect2(Vector2(float(col)*cell.x,row*cell.y),cell)))

static func mob_frames(kind: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	var cell := Vector2(32,32)
	match kind:
		"snake":
			add_animation(frames,MOBS,"move",cell,0,[0,1,2,3],9.0)
			add_animation(frames,MOBS,"death",cell,3,[0,1,2,3],12.0,false)
		"bird":
			add_animation(frames,MOBS,"move",cell,1,[0,1,2,3],10.0)
		"cactus":
			add_animation(frames,MOBS,"move",cell,2,[0],1.0)
			add_animation(frames,MOBS,"windup",cell,2,[1],1.0,false)
			add_animation(frames,MOBS,"fire",cell,2,[2,3],8.0,false)
	return frames

static func guardian_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	var names: Array[String] = ["idle","move","charge","attack"]
	var fps: Array[float] = [4.0,6.0,6.0,12.0]
	for row in range(names.size()):
		add_animation(frames,SENTINEL,names[row],Vector2(48,48),row,[0,1,2,3],fps[row])
	return frames
