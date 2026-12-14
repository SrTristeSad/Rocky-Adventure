extends RefCounted
# User-owned licensed art stays in the local, git-ignored assets/fantasy folder.
# A fresh checkout retains the old graphics until the complete pack is imported.
const KNIGHT_ANIMS: Array[String] = ["idle","run","attack1","attack2","attack3","block","block_idle","jump","fall","roll","hit","death","ledge","wall_slide"]
const KNIGHT_COUNTS: Array[int] = [8,10,6,6,8,5,8,3,4,9,3,10,5,5]
const KNIGHT_FPS: Array[float] = [8.0,12.0,10.0,10.0,10.0,14.0,8.0,8.0,8.0,26.0,15.0,20.0,10.0,10.0]
const MOB_COUNTS: Array[int] = [6,6,4,8,8,8,4,4]
static var cache: Dictionary = {}
# Synthetic textures can exercise exactly the same code in headless tests.
static var fixtures: Dictionary = {}

static func texture(name: String) -> Texture2D:
	if fixtures.has(name):
		return fixtures[name]
	if cache.has(name):
		return cache[name]
	var path: String = "res://assets/fantasy/"+name+".png"
	if not ResourceLoader.exists(path):
		return null
	var value: Texture2D = load(path) as Texture2D
	if value != null:
		cache[name] = value
	return value

static func valid(name: String, size: Vector2) -> bool:
	var tex: Texture2D = texture(name)
	return tex != null and tex.get_size()==size

static func knight_ready() -> bool:
	return valid("knight",Vector2(1000,770))

static func forest_ready() -> bool:
	return valid("forest_tiles",Vector2(80,64)) and valid("forest_sky",Vector2(480,272)) and valid("forest_props",Vector2(672,128)) and valid("forest_mobs",Vector2(512,512))

static func frame(tex: Texture2D, rect: Rect2) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = tex
	result.region = rect
	result.filter_clip = true
	return result

static func knight_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	var atlas: Texture2D = texture("knight")
	for row in range(KNIGHT_ANIMS.size()):
		var name: String = KNIGHT_ANIMS[row]
		frames.add_animation(name)
		frames.set_animation_speed(name,KNIGHT_FPS[row])
		frames.set_animation_loop(name,name in ["idle","run","block_idle","fall","wall_slide"])
		for col in range(KNIGHT_COUNTS[row]):
			frames.add_frame(name,frame(atlas,Rect2(col*100,row*55,100,55)))
	return frames

static func add_mob(frames: SpriteFrames, name: String, row: int, speed: float, loop: bool = true) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name,speed)
	frames.set_animation_loop(name,loop)
	var atlas: Texture2D = texture("forest_mobs")
	for i in range(MOB_COUNTS[row]):
		frames.add_frame(name,frame(atlas,Rect2(i*64,row*64,64,64)))

static func tile(x: int, y: int, cols: int, rows: int) -> Rect2:
	var col: int = 0 if x==0 else (4 if x==cols-1 else 1+x%3)
	var row: int = 0 if y==0 else (2 if y==rows-1 else 1)
	if rows==1:
		col = 0 if x==0 else (2 if x==cols-1 else 1)
		row = 3
	return Rect2(col*16,row*16,16,16)

static func background(canvas: CanvasItem, camera: Vector2) -> void:
	var sky: Texture2D = texture("forest_sky")
	var x: float = floorf(camera.x-240.0)-fposmod(camera.x*0.12-240.0,480.0)
	for i in range(3):
		canvas.draw_texture(sky,Vector2(x+i*480,floorf(camera.y-137.0)))

static func prop(canvas: CanvasItem, at: Vector2, index: int, height: float = 128.0, tint: Color = Color.WHITE) -> void:
	var size: Vector2 = Vector2(112,128)*height/128.0
	canvas.draw_texture_rect_region(texture("forest_props"),Rect2(at-Vector2(size.x*0.5,size.y),size),Rect2(clampi(index,0,5)*112,0,112,128),tint)
