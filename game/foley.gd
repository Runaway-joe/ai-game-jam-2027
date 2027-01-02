extends Node3D
# Short, original noise and resonator patches. Cache once per session.
const RATE = 22050
static var bank := {}
var step := 1.0
var fire := 0.0
var rotor := 0.0
var airborne := false

func _ready() -> void:
	if bank.is_empty():
		for kind in ["coin","dig","stone","step","slam","swish","water","cry","hurt","death","panic","fire","rotor","breeze"]:
			bank[kind] = render(kind)

	if DisplayServer.get_name()!="headless":
		var air := AudioStreamPlayer.new()
		add_child(air)
		air.stream = bank["breeze"]
		air.volume_db = -24
		air.play()

func render(kind: String) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var buf := PackedByteArray()
	var duration := 4.0 if kind=="breeze" else 0.72 if kind in ["death","panic","coin"] else 0.38
	var n := int(duration*RATE)
	buf.resize(n*2)
	var low := 0.0
	var mid := 0.0
	var slow := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i)/RATE
		var x := t/duration
		var noise := rng.randf_range(-1,1)
		low += 0.057*(noise-low)
		mid += 0.42*(noise-mid)
		var v := 0.0
		match kind:
			"breeze":
				slow += .014*(low-slow)
				v = (low-slow)*(.64+.29*sin(TAU*x)+.14*sin(6*TAU*x))+mid*.046
			"coin":
				v = (sin(t*5670)+0.45*sin(t*8660))*0.16*exp(-7*t)
				if t>0.083:
					v += sin((t-0.083)*8710)*0.16*exp(-8*(t-0.083))
			"dig","stone","step","slam":
				var hz := 62 if kind=="slam" else 115
				v = (low*2.1+sin(TAU*(hz*t-26*t*t))*0.23)*exp(-16*t)
				v += mid*exp(-33*t)*0.62
				if kind in ["dig","stone"]:
					v += mid*pow(absf(sin(t*58)),8)*exp(-6*t)
				if kind=="step":
					v *= 0.43
			"rotor","swish":
				v = (low*2.45+mid*0.19)*sin(PI*x)*(0.54+0.4*sin(t*71) if kind=="rotor" else 1.0)
			"water":
				v = 0.16*sin(TAU*(580*t+2340*t*t))*exp(-22*t)+mid*0.22*exp(-12*t)
			"fire":
				v = (mid-low)*pow(absf(sin(t*45)),18)*exp(-8*t)+low*0.12
			_:
				var hz := 180-95*x
				if kind=="panic":
					hz = 395+125*sin(PI*x)
				elif kind=="cry":
					hz = 230+124*x
				elif kind=="hurt":
					hz = 290-205*x
				phase += TAU*(hz+13*sin(t*86)+noise*31)/RATE
				v = (sin(phase)+0.47*sin(phase*2)+0.38*sin(phase*3)+mid*0.5)*0.17*sin(PI*pow(x,0.72))
		var envelope := minf(1,t*600)*minf(1,(duration-t)*45)
		buf.encode_s16(i*2,int(tanh(v)*envelope*27600))
	wav.data = buf
	if kind=="breeze":
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav

func play_at(kind: String, at: Vector3) -> void:
	if DisplayServer.get_name()=="headless" or get_child_count()>=22:
		return
	if kind=="breeze":
		return
	var s := AudioStreamPlayer3D.new()
	add_child(s)
	s.position = at
	s.stream = bank[kind]
	s.pitch_scale = randf_range(0.91,1.08)
	s.unit_size = 5.5
	s.max_distance = 30
	s.volume_db = -13 if kind in ["fire","rotor","step"] else -7
	s.finished.connect(s.queue_free)
	s.play()

func _physics_process(dt: float) -> void:
	var level = get_parent()
	var p = level.combat.p
	if not p.active:
		return
	if not p.airborne:
		step -= p.motion.travel.length()*dt
		if step<0 or airborne:
			play_at("stone" if airborne else "step",p.position)
			step = 1.85
	airborne = p.airborne
	fire -= dt
	if fire<=0:
		fire = randf_range(0.14,0.4)
		for item in level.effects.fires:
			if item[0].is_visible_in_tree() and item[0].global_position.distance_to(p.position)<5:
				play_at("fire",item[0].global_position)
				break
	rotor -= dt
	var w = level.wind
	if rotor<=0 and (w.glide or w.drive>0 or w.mode in [w.ESCAPING,w.STOLEN,w.RETURNING]):
		play_at("rotor",w.position)
		rotor = 0.26
