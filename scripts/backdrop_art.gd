extends RefCounted
# Stage-specific parallax offsets prevent all levels sharing the same opening view.
# Both layers remain purely visual and use the existing 512x398 atlas layout.
static func phase(stage: int, layer: int) -> float:
	return float((clampi(stage,1,5)-1)*(91 if layer==0 else 137))

static func draw(canvas: CanvasItem, tex: Texture2D, camera: Vector2, stage: int, palette: Array[Color], temple: bool) -> void:
	var tint: Color = palette[clampi(stage,1,5)-1]
	for layer in range(2):
		var height: float = 270.0 if layer==0 else 128.0
		var source_y: float = 0.0 if layer==0 else 270.0
		var speed: float = 0.12 if layer==0 else 0.34
		var x: float = floorf(camera.x-240.0)-fposmod(floorf(camera.x*speed)+phase(stage,layer)-240.0,512.0)
		var shade: Color = tint if layer==0 else tint.lerp(Color.WHITE,0.25)
		if temple:
			shade = shade.darkened(0.06)
		for i in range(3):
			canvas.draw_texture_rect_region(tex,Rect2(x+i*512.0,floorf(camera.y+135.0-height),512.0,height),Rect2(0,source_y,512.0,height),shade)
