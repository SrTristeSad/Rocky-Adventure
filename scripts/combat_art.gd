extends RefCounted
# Original atlas-based visual effects, independent of hit detection.
const Art = preload("res://scripts/art.gd")
const SWEEP: String = "medieval/combat_sweeps.svg"
const IMPACT: String = "medieval/combat_impacts.svg"
const KINDS: Array[String] = ["hit","heavy","block","parry","dodge","hurt"]
const DURATIONS: Array[float] = [0.22,0.30,0.23,0.32,0.20,0.26]

static func sweep_region(combo: int, frame: int) -> Rect2:
	var row: int = clampi(combo,0,2)
	return Rect2(clampi(frame-(3 if row==2 else 2),0,2)*60,row*40,60,40)

static func sweep(canvas: CanvasItem, combo: int, frame: int, facing: float, counter: bool) -> void:
	canvas.draw_set_transform(Vector2.ZERO,0.0,Vector2(-1.0 if facing<0.0 else 1.0,1.0))
	canvas.draw_texture_rect_region(Art.tex(SWEEP),Rect2(0,-32,57,40),sweep_region(combo,frame),Color("ffd791") if counter else Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO)

static func duration(kind: String) -> float:
	var index: int = KINDS.find(kind)
	return DURATIONS[index] if index>=0 else 0.0

static func impact_region(kind: String, age: float) -> Rect2:
	var row: int = maxi(0,KINDS.find(kind))
	var frame: int = clampi(floori(age/DURATIONS[row]*4.0),0,3)
	return Rect2(frame*32,row*32,32,32)

static func impact(canvas: CanvasItem, event: Dictionary) -> void:
	var kind: String = event["kind"]
	var at: Vector2 = event["p"]
	var age: float = float(event["age"])
	var life: float = duration(kind)
	if life<=0.0 or age>=life:
		return
	var alpha: float = clampf(1.0-maxf(0.0,age/life-0.55)/0.45,0.0,1.0)
	var size: float = 38.0 if kind in ["heavy","parry"] else 28.0
	canvas.draw_texture_rect_region(Art.tex(IMPACT),Rect2(at-Vector2.ONE*size*0.5,Vector2.ONE*size),impact_region(kind,age),Color(1,1,1,alpha))
	var amount: int = int(event["amount"])
	if amount>0 and kind in ["hit","heavy"]:
		var label: String = str(amount)
		var font: Font = ThemeDB.fallback_font
		var p: Vector2 = at+Vector2(10.0*float(event["facing"]),-16.0-age*32.0)
		p.x -= font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x*0.5
		canvas.draw_string_outline(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,11,2,Color(0.12,0.10,0.16,alpha))
		canvas.draw_string(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color(1.0,0.88,0.66,alpha))
