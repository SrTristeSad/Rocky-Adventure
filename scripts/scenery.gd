extends RefCounted

# Purely visual layers. No collision nodes, physics, or changes to campaign data.
const Art = preload("res://scripts/art.gd")
const FAR_SIZE := Vector2(512,270)
const NEAR_SIZE := Vector2(512,128)
const CELL := Vector2(128,112)
var region_index: int = 0
var placements: Array = []
var far_atlas: Texture2D
var near_atlas: Texture2D
var landmarks: Texture2D

func setup(data: Dictionary) -> void:
	region_index = clampi(int(data.get("region",1))-1,0,5)
	far_atlas = Art.tex("scenery/far.png")
	near_atlas = Art.tex("scenery/near.png")
	landmarks = Art.tex("scenery/landmarks.png")
	var path := "res://assets/scenery/stages.json"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		var stage_id: String = "%02d" % (region_index*5+int(data.get("stage",1)))
		placements = parsed.get(stage_id,[])

func layer(canvas: CanvasItem, texture: Texture2D, size: Vector2, camera: Vector2, parallax: float, bottom: float) -> void:
	# Camera-aligned tiles at native pixel size, with extra margins for pixel snap.
	var left: float = floorf(camera.x-240.0)
	var offset: float = fposmod(floorf(camera.x*parallax)-240.0,size.x)
	var first: float = left-offset
	var source := Rect2(Vector2(0,region_index*size.y),size)
	for i in range(3):
		var dest := Rect2(Vector2(first+i*size.x,floorf(bottom-size.y)),size)
		canvas.draw_texture_rect_region(texture,dest,source)

func draw_background(canvas: CanvasItem, camera: Vector2) -> void:
	if far_atlas == null or near_atlas == null:
		return
	layer(canvas,far_atlas,FAR_SIZE,camera,0.12,camera.y+135.0)
	layer(canvas,near_atlas,NEAR_SIZE,camera,0.34,camera.y+135.0)

func draw_landmarks(canvas: CanvasItem, camera: Vector2, underwater: Array[Rect2]) -> void:
	if landmarks == null:
		return
	for a in placements:
		var at := Vector2(float(a[0]),float(a[1]))*16.0
		if absf(at.x-camera.x)>320.0 or absf(at.y-camera.y)>250.0:
			continue
		var tint := Color.WHITE
		for pool in underwater:
			if pool.has_point(at-Vector2(0,16)):
				tint = Color(0.58,0.80,0.93,0.78)
				break
		var dest := Rect2(at-Vector2(CELL.x*0.5,CELL.y),CELL)
		var src := Rect2(Vector2(int(a[2])*CELL.x,region_index*CELL.y),CELL)
		canvas.draw_texture_rect_region(landmarks,dest,src,tint)

func draw_water(canvas: CanvasItem, pool: Rect2, camera: Vector2, time: float) -> void:
	# Horizontal depth bands and soft caustics. Clip to both the pool and the view.
	var view := Rect2(camera-Vector2(240,135),Vector2(480,270))
	var visible_pool: Rect2 = pool.intersection(view)
	if not visible_pool.has_area():
		return
	var surface := Color("328fae")
	var deep := Color("23547f")
	for i in range(8):
		var y: float = pool.position.y+floorf(pool.size.y*i/8.0)
		var end: float = pool.position.y+floorf(pool.size.y*(i+1)/8.0)
		var band := Rect2(pool.position.x,y,pool.size.x,end-y)
		var clipped: Rect2 = band.intersection(visible_pool)
		if clipped.has_area():
			canvas.draw_rect(clipped,surface.lerp(deep,float(i)/7.0))
	var first: int = maxi(0,int(floorf((visible_pool.position.x-pool.position.x)/48.0))-1)
	var last: int = mini(ceili(pool.size.x/48.0),ceili((visible_pool.end.x-pool.position.x)/48.0)+1)
	for i in range(first,last):
		for j in range(3):
			var x: float = pool.position.x+i*48.0+fposmod(j*13.0+sin(time*0.8+i)*6.0,24.0)
			var y: float = pool.position.y+12.0+j*17.0+float((i*11)%8)
			var glint := Rect2(x,y,12.0+float((i+j)%3)*4.0,1.0).intersection(visible_pool)
			if glint.has_area():
				canvas.draw_rect(glint,Color(0.65,0.93,0.93,0.18))
