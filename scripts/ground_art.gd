extends RefCounted
# Continuous cross-section artwork, entirely inside the existing collision rectangles.
const Art = preload("res://scripts/art.gd")
const PATH: String = "medieval/ground_strata.svg"
const CELL := Vector2(128,64)
const THEMES: Array[String] = ["forest","desert","snow","water","dirt","lava"]

static func material_region(theme: String, masonry: bool) -> Rect2:
	var row: int = maxi(0,THEMES.find(theme))
	return Rect2(Vector2(CELL.x if masonry else 0.0,row*CELL.y),CELL)

static func visible_body(rect: Rect2, camera: Vector2) -> Rect2:
	if rect.size.y<=16.0:
		return Rect2()
	var body := Rect2(rect.position+Vector2(0,16),rect.size-Vector2(0,16))
	return body.intersection(Rect2(camera-Vector2(288,176),Vector2(576,352)))

static func source_rect(material: Rect2, tile_origin: Vector2, part: Rect2) -> Rect2:
	return Rect2(material.position+part.position-tile_origin,part.size)

static func draw_body(canvas: CanvasItem, rect: Rect2, camera: Vector2, theme: String, masonry: bool) -> void:
	var visible: Rect2 = visible_body(rect,camera)
	if not visible.has_area():
		return
	var tex: Texture2D = Art.tex(PATH)
	var material: Rect2 = material_region(theme,masonry)
	# World-aligned repeat, including negative coordinates, with no overhang or seams.
	var start_x: int = floori(visible.position.x/CELL.x)
	var end_x: int = ceili(visible.end.x/CELL.x)
	var start_y: int = floori(visible.position.y/CELL.y)
	var end_y: int = ceili(visible.end.y/CELL.y)
	for x in range(start_x,end_x):
		for y in range(start_y,end_y):
			var tile_origin := Vector2(x*CELL.x,y*CELL.y)
			var part: Rect2 = Rect2(tile_origin,CELL).intersection(visible)
			if part.has_area():
				canvas.draw_texture_rect_region(tex,part,source_rect(material,tile_origin,part))
	# Very subtle side shadows, not extra geometry or false walkable ledges.
	var left: Rect2 = Rect2(rect.position+Vector2(0,16),Vector2(minf(2.0,rect.size.x),rect.size.y-16.0)).intersection(visible)
	var right: Rect2 = Rect2(Vector2(rect.end.x-minf(2.0,rect.size.x),rect.position.y+16),Vector2(minf(2.0,rect.size.x),rect.size.y-16.0)).intersection(visible)
	if left.has_area():
		canvas.draw_rect(left,Color(0.1,0.08,0.13,0.16))
	if right.has_area():
		canvas.draw_rect(right,Color(0.1,0.08,0.13,0.27))
