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
