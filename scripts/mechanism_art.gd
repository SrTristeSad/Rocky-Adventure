extends RefCounted
# Original atlas-backed visuals. The existing physics bodies own all collisions.
const Art = preload("res://scripts/art.gd")
const DECKS: String = "medieval/platform_decks.svg"
const DEVICES: String = "medieval/mechanism_devices.svg"
const TREE: String = "medieval/tree_bridge.svg"
const THEMES: Array[String] = ["forest","desert","snow","water","dirt","lava"]

static func deck_region(theme: String, fragile: bool, index: int, count: int) -> Rect2:
	var row: int = maxi(0,THEMES.find(theme))
	var column: int = 3 if count<=1 else (0 if index==0 else (2 if index==count-1 else 1))
	if fragile:
		column += 4
	return Rect2(column*16,row*16,16,16)

static func draw_deck(canvas: CanvasItem, rect: Rect2, theme: String, fragile: bool) -> void:
	if not rect.has_area():
		return
	var count: int = ceili(rect.size.x/16.0)
	var tex: Texture2D = Art.tex(DECKS)
	for i in range(count):
		var size := Vector2(minf(16.0,rect.size.x-i*16.0),minf(16.0,rect.size.y))
		var src: Rect2 = deck_region(theme,fragile,i,count)
		src.size.x = size.x
		canvas.draw_texture_rect_region(tex,Rect2(rect.position+Vector2(i*16,0),size),src)

static func device(canvas: CanvasItem, column: int, rect: Rect2, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(Art.tex(DEVICES),rect,Rect2(clampi(column,0,3)*32,0,32,32),tint)

static func tree(canvas: CanvasItem, length: float) -> void:
	var tex: Texture2D = Art.tex(TREE)
	for i in range(ceili(length/16.0)):
		var height: float = minf(16.0,length-i*16.0)
		canvas.draw_texture_rect_region(tex,Rect2(-6,-length+i*16.0,12,height),Rect2(0,0,12,height))
	canvas.draw_texture_rect_region(tex,Rect2(-32,-length-6,64,48),Rect2(16,0,64,48))
