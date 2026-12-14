extends RefCounted

static var cache: Dictionary = {}

static func tex(path: String) -> Texture2D:
	if not cache.has(path):
		cache[path] = load("res://assets/" + path)
	return cache[path] as Texture2D

static func atlas(path: String, rect: Rect2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex(path)
	a.region = rect
	a.filter_clip = true
	return a

static func frames(path: String, size: Vector2i, count: int, offset: Vector2i = Vector2i.ZERO, vertical: bool = false) -> SpriteFrames:
	var f := SpriteFrames.new()
	f.set_animation_speed("default", 9.0)
	for i in range(count):
		var p := offset + Vector2i(0, size.y * i) if vertical else offset + Vector2i(size.x * i, 0)
		f.add_frame("default", atlas(path, Rect2(Vector2(p), Vector2(size))))
	return f

# Each tileset has its own atlas layout. In particular the snow set is only
# eleven columns wide and its floating platforms start at column seven.
static func terrain_region(theme: String, x: int, y: int, cols: int, rows: int) -> Rect2:
	var c: int = 3+x%2
	var r: int = 3
	var edge: int = 5 if theme == "snow" or theme == "lava" else 6
	if rows == 1:
		var start: int = 7 if theme == "snow" else (11 if theme == "lava" else 8)
		if cols == 1:
			c = 7 if theme == "snow" else (9 if theme == "lava" else 8)
			r = 1
		else:
			c = start if x == 0 else (start+2 if x == cols-1 else start+1)
			r = 1 if theme == "lava" else 3
	elif y == 0:
		c = 2 if x == 0 else (edge-1 if x == cols-1 else 3+x%2)
		r = 1
	else:
		c = 1 if x == 0 else (edge if x == cols-1 else 3+x%2)
		r = 4 if y == rows-1 else 3
	return Rect2(c*16,r*16,16,16)

static func ground_color(theme: String) -> Color:
	match theme:
		"desert": return Color("796153")
		"snow": return Color("373951")
		"water", "lava": return Color("39344e")
	return Color("493d3b")
