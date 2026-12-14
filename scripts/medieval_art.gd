extends RefCounted
# Original, repository-owned pixel-art atlases. The SVGs are editable assets,
# rasterized at import time, rather than geometry drawn anew each frame.
const Art = preload("res://scripts/art.gd")
const ICONS: Dictionary = {"coin":0,"gem":1,"key":2,"heart":3,"spike":4,"spring":5,"bolt":6,"lock":7,"switch":8}
const OBJECTS: Dictionary = {"crate":0,"weight":1,"chest":2,"banner":3,"door":4,"gate":5,"turret":6}
const ICON_PATH: String = "medieval/icons.svg"
const OBJECT_PATH: String = "medieval/objects.svg"
const GUARDIAN_PATH: String = "medieval/guardian.svg"

static func region(kind: String, frame: int, object: bool = false) -> Rect2:
	var cell: float = 32.0 if object else 16.0
	var row: int = int((OBJECTS if object else ICONS).get(kind,0))
	return Rect2(Vector2(float(posmod(frame,4))*cell,float(row)*cell),Vector2.ONE*cell)

static func icon(canvas: CanvasItem, kind: String, at: Vector2, frame: int = 0) -> void:
	canvas.draw_texture_rect_region(Art.tex(ICON_PATH),Rect2(at,Vector2(16,16)),region(kind,frame))

static func object_rect(canvas: CanvasItem, kind: String, dest: Rect2, frame: int = 0, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(Art.tex(OBJECT_PATH),dest,region(kind,frame,true),tint)

static func prop(canvas: CanvasItem, kind: String, feet: Vector2, frame: int = 0) -> void:
	object_rect(canvas,kind,Rect2(feet-Vector2(16,32),Vector2(32,32)),frame)

static func gate(canvas: CanvasItem, rect: Rect2) -> void:
	# Tile vertically inside the original solid collider; the last row is cropped.
	var tex: Texture2D = Art.tex(OBJECT_PATH)
	for i in range(ceili(rect.size.y/16.0)):
		var height: float = minf(16.0,rect.size.y-i*16.0)
		var source := Rect2(0,5*32,32,height*2.0)
		canvas.draw_texture_rect_region(tex,Rect2(rect.position+Vector2(0,i*16.0),Vector2(rect.size.x,height)),source)
	icon(canvas,"lock",rect.get_center()-Vector2(8,8))

static func turret_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	for entry in [["move",0],["windup",1],["fire",2]]:
		var name: String = entry[0]
		frames.add_animation(name)
		frames.set_animation_loop(name,false)
		frames.set_animation_speed(name,5.0)
		frames.add_frame(name,Art.atlas(OBJECT_PATH,region("turret",int(entry[1]),true)))
	return frames

static func guardian_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	var names: Array[String] = ["idle","move","charge","attack"]
	var fps: Array[float] = [4.0,9.0,6.0,13.0]
	for row in range(names.size()):
		var name: String = names[row]
		frames.add_animation(name)
		frames.set_animation_speed(name,fps[row])
		frames.set_animation_loop(name,true)
		for col in range(4):
			frames.add_frame(name,Art.atlas(GUARDIAN_PATH,Rect2(col*64,row*48,64,48)))
	return frames
