extends Node2D
const CombatArt = preload("res://scripts/combat_art.gd")
const MAX_COMBAT_EVENTS: int = 24
# Presentation only: no effect on movement, collision, hit timing or campaign.
# The short original mono sounds are synthesized once, then shared by every stage.
const RATE: int = 22050
const MAX_VOICES: int = 5
const MAX_MOTES: int = 72
const MAX_SHAKE: float = 3.0
const SHAKE_TIME: float = 0.24
const HEAR_RANGE: float = 300.0
# Duration, start Hz, end Hz, noise blend, gain.
const CUES: Dictionary = {
	"chain":[0.19,520.0,180.0,0.55,0.31],
	"impact":[0.16,172.0,74.0,0.48,0.38],
	"crumble":[0.42,122.0,48.0,0.72,0.42],
	"mechanism":[0.23,270.0,390.0,0.26,0.30],
	"confirm":[0.24,440.0,660.0,0.04,0.26],
	"water":[0.26,260.0,100.0,0.74,0.29],
	"pickup":[0.13,660.0,990.0,0.02,0.22],
	"hurt":[0.20,210.0,95.0,0.32,0.35],
	"jump":[0.12,230.0,460.0,0.10,0.19],
	"shot":[0.13,155.0,68.0,0.50,0.30],
	"swing":[0.13,430.0,145.0,0.78,0.23],
	"strike":[0.12,230.0,92.0,0.60,0.30],
	"heavy":[0.22,156.0,55.0,0.63,0.39],
	"block":[0.14,660.0,330.0,0.22,0.24],
	"parry":[0.23,880.0,530.0,0.10,0.28],
	"dodge":[0.10,310.0,135.0,0.85,0.16]
}
static var clips: Dictionary = {}
var world
var voices: Array[AudioStreamPlayer2D] = []
var voice_index: int = 0
var sound_enabled: bool = true
var shake_enabled: bool = true
var shake_left: float = 0.0
var shake_strength: float = 0.0
var shake_clock: float = 0.0
var motes: Array[Dictionary] = []
var combat_events: Array[Dictionary] = []

static func stream_for(kind: String) -> AudioStreamWAV:
	if clips.has(kind):
		return clips[kind]
	if not CUES.has(kind):
		return null
	var cfg: Array = CUES[kind]
	var count: int = roundi(float(cfg[0])*RATE)
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7411+int(kind.hash())
	var phase: float = 0.0
	var filtered: float = 0.0
	for i in range(count):
		var t: float = float(i)/float(count-1)
		var hz: float = lerpf(float(cfg[1]),float(cfg[2]),t)
		phase += TAU*hz/float(RATE)
		filtered = lerpf(filtered,rng.randf_range(-1.0,1.0),0.28)
		var tone: float = (sin(phase)+0.16*sin(phase*2.0))/1.16
		var wave: float = lerpf(tone,filtered,float(cfg[3]))
		# Soft attack and release prevent clicks or sudden full-volume transients.
		var envelope: float = minf(1.0,float(i)/(RATE*0.008))*pow(1.0-t,1.35)
		var sample: float = clampf(wave*envelope*float(cfg[4]),-0.9,0.9)
		pcm.encode_s16(i*2,roundi(sample*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = pcm
	clips[kind] = stream
	return stream

func setup(owner_world) -> void:
	world = owner_world
	for i in range(MAX_VOICES):
		var voice := AudioStreamPlayer2D.new()
		voice.max_distance = HEAR_RANGE
		voice.attenuation = 1.0
		voice.volume_db = -11.0
		add_child(voice)
		voices.append(voice)

func configure(sound: bool, shake: bool) -> void:
	sound_enabled = sound
	shake_enabled = shake
	if not sound_enabled:
		for voice in voices:
			voice.stop()
	if not shake_enabled:
		clear_shake()

func clear_shake() -> void:
	shake_left = 0.0
	shake_strength = 0.0
	shake_clock = 0.0
	if is_instance_valid(world.hero) and is_instance_valid(world.hero.camera):
		world.hero.camera.offset = Vector2.ZERO

func reset() -> void:
	for voice in voices:
		voice.stop()
	voice_index = 0
	motes.clear()
	combat_events.clear()
	clear_shake()

func cue(kind: String, at: Vector2, impact: float = 0.0, tint: Color = Color("d5b9a0")) -> void:
	if not CUES.has(kind) or not is_instance_valid(world.hero):
		return
	# Far-away mechanisms do not shake the camera or use audio voices.
	var distance: float = world.hero.position.distance_to(at)
	if distance>HEAR_RANGE:
		return
	if sound_enabled and not voices.is_empty():
		var selected: int = voice_index
		for i in range(voices.size()):
			var slot: int = (voice_index+i)%voices.size()
			if not voices[slot].playing:
				selected = slot
				break
		var voice: AudioStreamPlayer2D = voices[selected]
		voice.stop()
		voice.position = at
		voice.stream = stream_for(kind)
		voice.play()
		voice_index = (selected+1)%voices.size()
	if impact<=0.0:
		return
	var proximity: float = 1.0-clampf(distance/HEAR_RANGE,0.0,1.0)
	if shake_enabled:
		var power: float = clampf(impact*proximity,0.0,MAX_SHAKE)
		if power>=0.25:
			shake_strength = maxf(shake_strength,power)
			shake_left = SHAKE_TIME
			shake_clock = 0.0
	var count: int = mini(12,4+ceili(impact*2.0))
	for i in range(count):
		if motes.size()>=MAX_MOTES:
			motes.pop_front()
		var angle: float = PI+float(i)*PI/maxi(count-1,1)
		var speed: float = 22.0+float(i%4)*13.0+impact*12.0
		var life: float = 0.30+float(i%3)*0.12
		motes.append({"p":at,"v":Vector2(cos(angle),sin(angle))*speed,
			"age":0.0,"life":life,"size":float(2+i%3),"color":tint})

func combat(kind: String, at: Vector2, facing: float = 1.0, amount: int = 0) -> void:
	if CombatArt.duration(kind)<=0.0 or not is_instance_valid(world.hero):
		return
	if world.hero.position.distance_to(at)>HEAR_RANGE:
		return
	if combat_events.size()>=MAX_COMBAT_EVENTS:
		combat_events.pop_front()
	combat_events.append({"kind":kind,"p":at,"age":0.0,"facing":-1.0 if facing<0.0 else 1.0,"amount":maxi(0,amount)})
	match kind:
		"hit": cue("strike",at,0.65,Color("f8c88e"))
		"heavy": cue("heavy",at,1.8,Color("ffe184"))
		"block": cue("block",at,0.4,Color("a6c7d8"))
		"parry": cue("parry",at,0.7,Color("f5d38a"))
		"dodge": cue("dodge",at)
		"hurt": cue("hurt",at,1.5,Color("f4c39c"))

func step(delta: float) -> void:
	for i in range(combat_events.size()-1,-1,-1):
		var event: Dictionary = combat_events[i]
		event["age"] = float(event["age"])+delta
		if float(event["age"])>=CombatArt.duration(str(event["kind"])):
			combat_events.remove_at(i)
	if shake_left>0.0 and shake_enabled:
		shake_left = maxf(0.0,shake_left-delta)
		shake_clock += delta
		var amplitude: float = shake_strength*shake_left/SHAKE_TIME
		if shake_left>0.0 and is_instance_valid(world.hero.camera):
			var offset := Vector2(sin(shake_clock*71.0),cos(shake_clock*53.0))*amplitude
			world.hero.camera.offset = offset.round()
		else:
			clear_shake()
	for i in range(motes.size()-1,-1,-1):
		var mote: Dictionary = motes[i]
		mote["age"] = float(mote["age"])+delta
		if float(mote["age"])>=float(mote["life"]):
			motes.remove_at(i)
			continue
		mote["p"] += mote["v"]*delta
		mote["v"] += Vector2(0,140.0)*delta

func draw_effects() -> void:
	for mote in motes:
		var color: Color = mote["color"]
		color.a *= clampf(1.0-float(mote["age"])/float(mote["life"]),0.0,1.0)
		var size: float = mote["size"]
		world.draw_rect(Rect2(mote["p"],Vector2(size,size)),color)
	for event in combat_events:
		CombatArt.impact(world,event)
