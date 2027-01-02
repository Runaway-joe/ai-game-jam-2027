extends Node3D
# One deterministic bank per session. Individual cues have their own gain
# and cooldown so that multiple impacts in one physics tick cannot pile up.
const RATE := 22050
const LEVELS := {
	"step": -16, "land": -12, "cloth": -20, "slam": -10, "stone": -12,
	"dig": -14, "water": -19, "fire": -24, "swish": -13, "blade": -12,
	"coin": -16, "rotor": -15, "cry": -12, "hurt": -13, "death": -12,
	"panic": -10, "breeze": -22
}
static var bank := {}
var step := 1.0
var fire := 0.0
var airborne := false
var descent := 0.0
var quiet := {}
var rng := RandomNumberGenerator.new()
var wind_bed: AudioStreamPlayer
var blades: AudioStreamPlayer3D

func _ready() -> void:
	rng.seed = 2608
	if bank.is_empty():
		for kind in LEVELS:
			bank[kind] = render(kind)
	if DisplayServer.get_name()=="headless":
		return
	wind_bed = AudioStreamPlayer.new()
	add_child(wind_bed)
	wind_bed.stream = bank["breeze"]
	wind_bed.volume_db = LEVELS["breeze"]
	wind_bed.play()
	blades = AudioStreamPlayer3D.new()
	add_child(blades)
	blades.stream = bank["rotor"]
	blades.unit_size = 4.5
	blades.max_distance = 28
	blades.max_db = -10
	blades.volume_db = -60

# Compact noise envelopes for fragments, cloth folds and consonants.
static func puff(t: float, center: float, width: float) -> float:
	var u := (t-center)/width
	return exp(-u*u)

func render(kind: String) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var source := RandomNumberGenerator.new()
	source.seed = kind.hash()
	var durations := {"breeze":4.0,"rotor":1.0,"fire":.85,"coin":.76,"death":.86,"panic":.97,"cry":.47,"hurt":.32,"step":.23,"cloth":.27,"stone":.57,"dig":.53,"slam":.51}
	var n := roundi(float(durations.get(kind,.38))*RATE)
	var buf := PackedByteArray()
	buf.resize(n*2)
	var low := 0.0
	var mid := 0.0
	var slow := 0.0
	var body := 0.0
	var phase := 0.0
	var tone := 0.0
	var duration := float(n)/RATE
	for i in n:
		var t := float(i)/RATE
		var x := t/duration
		var noise := source.randf_range(-1,1)
		low += .069*(noise-low)
		mid += .36*(noise-mid)
		slow += .023*(low-slow)
		body += .17*(mid-body)
		var breath := low-slow
		var grit := mid-body
		var v := 0.0
		match kind:
			"breeze":
				var gust := .66+.18*sin(TAU*x)+.08*sin(3*TAU*x)
				v = (breath*1.16+body*.22+grit*.032)*gust
			"rotor":
				var sweep := .5+.5*cos(8*TAU*t+.38*sin(TAU*t))
				v = (.45+1.1*sweep*sweep)*breath+grit*.105*sweep
				v += .075*sin(TAU*107*t+2.2*sin(TAU*8*t))*sweep
			"swish","blade","cloth":
				var rush := puff(x,.34,.17)+.39*puff(x,.57,.25)
				v = (breath*1.27+grit*.19)*rush
				if kind=="blade":
					v += .126*sin(TAU*(1940*t-1840*t*t))*puff(x,.38,.18)
					v += .084*sin(TAU*2740*t)*puff(x,.48,.23)
				elif kind=="cloth":
					v = (body*.85+grit*.39)*(puff(x,.24,.17)+.55*puff(x,.64,.18))
			"coin":
				v = (.21*sin(6150*t)+.1*sin(9661*t)+.037*sin(14417*t))*exp(-6*t)
				v += .13*sin(9050*t)*puff(t,.112,.071)
			"stone","dig","slam","land","step":
				# The shoe, the heel and the ground each have a different decay.
				var hz := 117.0
				var decay := 22.0
				if kind=="slam":
					hz = 65.0
					decay = 13.0
				elif kind=="stone":
					hz = 89.0
					decay = 15.0
				elif kind=="land":
					hz = 81.0
					decay = 18.0
				v = (.25*sin(TAU*hz*t+1.56*(1-exp(-64*t)))+1.24*breath)*exp(-decay*t)
				v += .35*grit*puff(t,.014,.011)+.52*body*puff(t,.056,.027)
				if kind=="land" or kind=="step":
					v += (.36*body+.13*grit)*puff(t,.104,.044)
				if kind=="stone" or kind=="dig":
					var chips := puff(t,.043,.012)+.72*puff(t,.113,.014)+.44*puff(t,.156,.009)+.28*puff(t,.246,.019)+.19*puff(t,.351,.013)
					v += (.43*grit+.112*sin(4365*t)+.075*sin(7148*t))*chips
				if kind=="dig":
					v = v*.49+(.92*body+.18*grit)*puff(t,.186,.124)
				if kind=="slam":
					v += .21*sin(TAU*49*t)*puff(t,.068,.06)
			"fire":
				v = breath*.72*puff(x,.45,.39)+grit*(.14*puff(t,.15,.013)+.064*puff(t,.56,.024))
			"water":
				v = .166*sin(TAU*(470*t+1990*t*t))*exp(-26*t)+.32*body*puff(t,.022,.017)
				v += .077*sin(TAU*(684*t+476*t*t))*puff(t,.087,.041)
			_:
				# Nonverbal, pitch-bent goblin calls with two vowel resonances.
				var call_hz := 285.0-115*x
				var throat := .64
				if kind=="panic":
					call_hz = 342+195*sin(PI*x)+34*sin(38*t)
					throat = .76+.2*sin(29*t)
				elif kind=="cry":
					call_hz = 234+167*puff(x,.63,.25)
					throat = .79-.5*puff(x,.43,.071)
				elif kind=="death":
					call_hz = 223-132*x
					throat = .74-.54*x
				else:
					call_hz = 319-184*x
				phase += TAU*(call_hz+8*sin(51*t)+low*29)/RATE
				tone = sin(phase)+.38*sin(2*phase)+.27*sin(3*phase+.4)+.18*sin(5*phase)
				v = (.246*tone+.116*body+.065*grit)*throat*sin(PI*pow(x,.72))
		var envelope := minf(1,t*300)*minf(1,(duration-t)*48)
		buf.encode_s16(i*2,roundi(tanh(v)*envelope*24500))
	wav.data = buf
	if kind=="breeze" or kind=="rotor":
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav

func play_at(kind: String, at: Vector3, gain := 0.0) -> void:
	if not wind_bed or get_child_count()>=16 or kind in ["breeze","rotor"]:
		return
	if quiet.get(kind,0.0)>0.0:
		return
	quiet[kind] = .055
	var s := AudioStreamPlayer3D.new()
	add_child(s)
	s.position = at
	s.stream = bank[kind]
	s.pitch_scale = rng.randf_range(.93,1.07)
	s.unit_size = 4.5
	s.max_distance = 10 if kind in ["fire","water"] else 30
	s.volume_db = LEVELS[kind]+gain
	s.max_db = s.volume_db+2
	s.finished.connect(s.queue_free)
	s.play()

func _physics_process(dt: float) -> void:
	if not wind_bed:
		return
	var level = get_parent()
	var p = level.combat.p
	for kind in quiet:
		quiet[kind] = maxf(0,quiet[kind]-dt)
	var w = level.wind
	var spin: bool = p.active and (w.glide or w.drive>0 or w.mode in [w.ESCAPING,w.STOLEN,w.RETURNING])
	if spin:
		blades.position = w.position
		if not blades.playing:
			blades.play()
		blades.pitch_scale = 1.14 if w.drive>0 else .81 if w.glide else 1.0
	blades.volume_db = move_toward(blades.volume_db,LEVELS["rotor"] if spin else -60,dt*210)
	if not spin and blades.playing and blades.volume_db<=-59:
		blades.stop()
	wind_bed.volume_db = move_toward(wind_bed.volume_db,-18 if p.active and p.airborne else -22,dt*12)
	if not p.active:
		return
	if p.airborne:
		if not airborne:
			play_at("cloth",p.position)
		descent = maxf(descent,-p.velocity.y)
	elif airborne:
		if not p.traversal.hanging:
			play_at("land",p.position,clampf(descent*.7-9,-9,1))
		descent = 0
		step = 1.65
	else:
		step -= p.motion.travel.length()*dt
		if step<=0:
			play_at("step",p.position)
			step = 1.85
	airborne = p.airborne
	fire -= dt
	if fire<=0:
		fire = rng.randf_range(.96,2.15)
		var nearest := 5.2
		var flame: Node3D = null
		for item in level.effects.fires:
			var wick: Node3D = item[0]
			var distance: float = wick.global_position.distance_to(p.position)
			if wick.is_visible_in_tree() and distance<nearest:
				flame = wick
				nearest = distance
		if flame:
			play_at("fire",flame.global_position)
