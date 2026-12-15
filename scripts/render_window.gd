extends RefCounted
# Rendering only. A generous border covers pixel snapping, camera shake,
# sprite overhang and objects entering the 480x270 logical viewport.
const HALF := Vector2(272,167)
const TILE: float = 16.0

static func view(camera: Vector2) -> Rect2:
	return Rect2(camera-HALF,HALF*2.0)

# Half-open interval of cells intersecting [low, high). The last cell is
# excluded when it merely touches the clip boundary; no rounding of origins.
static func span(origin: float, step: float, count: int, low: float, high: float) -> Vector2i:
	if count<=0 or step<=0.0 or high<=low:
		return Vector2i.ZERO
	var first: int = clampi(floori((low-origin)/step),0,count)
	var last: int = clampi(ceili((high-origin)/step),0,count)
	return Vector2i(first,maxi(first,last))

static func columns(rect: Rect2, clip: Rect2) -> Vector2i:
	return span(rect.position.x,TILE,int(rect.size.x/TILE),clip.position.x,clip.end.x)

static func rows(rect: Rect2, clip: Rect2, count: int) -> Vector2i:
	return span(rect.position.y,TILE,count,clip.position.y,clip.end.y)

static func water_surface(rect: Rect2, clip: Rect2) -> Vector2i:
	if rect.size.y<32.0 or not Rect2(rect.position,Vector2(rect.size.x,32)).intersects(clip):
		return Vector2i.ZERO
	return span(rect.position.x,32.0,int(rect.size.x/32.0),clip.position.x,clip.end.x)

static func water_bubbles(rect: Rect2, clip: Rect2) -> Vector2i:
	if rect.size.y<6.0 or not rect.grow(2.0).intersects(clip):
		return Vector2i.ZERO
	return span(rect.position.x,24.0,int(rect.size.x/24.0),clip.position.x-2.0,clip.end.x+2.0)

static func size_of(interval: Vector2i) -> int:
	return interval.y-interval.x

# Reconstruct the previous iteration bounds and count the selected new
# intervals on the same camera snapshot. These are loop-work counters, not
# measured GPU draw calls, frame times or device FPS.
static func profile(world, camera: Vector2) -> Dictionary:
	var clip: Rect2 = view(camera)
	var before: Dictionary = {"terrain_columns":0,"terrain_tiles":0,"water_surface":0,"water_bubbles":0,"spike_tiles":0}
	var after: Dictionary = before.duplicate()
	for r in world.ground_rects:
		var rect: Rect2 = r
		var cols: int = int(rect.size.x/TILE)
		var all_rows: int = int(rect.size.y/TILE)
		var drawn_rows: int = 1 if all_rows>1 and not world.fantasy_forest else all_rows
		before["terrain_columns"] += cols
		var legacy_start: int = clampi(ceili((camera.x-290.0-rect.position.x)/TILE),0,cols)
		var legacy_end: int = clampi(floori((camera.x+290.0-rect.position.x)/TILE)+1,0,cols)
		before["terrain_tiles"] += maxi(0,legacy_end-legacy_start)*drawn_rows
		if rect.intersects(clip):
			var xs: int = size_of(columns(rect,clip))
			after["terrain_columns"] += xs
			after["terrain_tiles"] += xs*size_of(rows(rect,clip,drawn_rows))
	for r in world.water_rects:
		var rect: Rect2 = r
		if not rect.has_area():
			continue
		if rect.size.y>=32.0:
			before["water_surface"] += int(rect.size.x/32.0)
		if rect.size.y>=6.0:
			before["water_bubbles"] += int(rect.size.x/24.0)
		if rect.intersects(clip):
			after["water_surface"] += size_of(water_surface(rect,clip))
			after["water_bubbles"] += size_of(water_bubbles(rect,clip))
	for r in world.danger_rects:
		var rect: Rect2 = r
		before["spike_tiles"] += int(rect.size.x/TILE)
		if rect.intersects(clip):
			after["spike_tiles"] += size_of(columns(rect,clip))
	return {"before":before,"after":after}
