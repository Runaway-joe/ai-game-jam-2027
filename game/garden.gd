extends Node3D

const G = preload("res://shapes.gd")
const Hud = preload("res://hud.gd")

func _ready() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("397e99")
	sky.sky_horizon_color = Color("ffebce")
	sky.ground_horizon_color = Color("ffebce")
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff4ed")
	env.ambient_light_energy = 0.43
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,-36,0)
	sun.shadow_enabled = true
	sun.light_energy = 0.48
	sun.directional_shadow_max_distance = 55
	env.sky.sky_material.ground_bottom_color = Color("7086ab")
	env.sky.sky_material.ground_horizon_color = Color("ffdbac")
	soil = preload("res://soil.gd").new()
	add_child(soil)
	for i in 34:
		var angle := i*2.4
		var radius := 47.0+i%7*4
		var pos := Vector3(sin(angle)*radius,-14+i%11*1.8,cos(angle)*radius)
		G.drum(self,pos,1,5+i%4,21,"70657a",7)
		G.drum(self,pos+Vector3.UP*11,5+i%4,4+i%4,1,"699e8b",7)
	for i in 22:
		var a := i*2.4
		G.drum(self,Vector3(sin(a)*10,-6,cos(a)*10),1,5,6+i%5,"4b4657",7)
	platform(Vector3(-2,1,-2),4,true)
	platform(Vector3(1,2.45,-6),4,false)
	for v in [Vector3(-10,3,-6),Vector3(-9,1.5,0),Vector3(10,4,3),Vector3(9,2,7),Vector3(7,5,-10)]:
		obstacle(Vector3(v.x,-5,v.z),2.8,v.y+5,3.3)
		G.drum(self,v,1.25,1.18,0.09,"76b894")
	landmarks()
	combat = preload("res://combat.gd").new()
	add_child(combat)
	combat.garden = self
	combat.setup($Player,[dummy(Vector3(1,0,1))])
	wind = preload("res://wind.gd").new()
	add_child(wind)
	wind.setup(combat)
	var hud := Hud.new()
	add_child(hud)
	hud.player = $Player
	$Player.pitch = -0.15

var soil
var combat
var wind
var lids := []
var lives := 3
var gold := 0
var notice := ""
var timer := 0.0
var resetting := false

func platform(at: Vector3, width: float, treasure: bool) -> void:
	obstacle(Vector3(at.x,-5,at.z),width,at.y+5,width)
	var trim := "ffbf46" if treasure else "52fadd"
	for i in 4:
		var rim := G.pivot(self,at)
		rim.rotation.y = i*PI/2
		G.box(rim,Vector3(0,0.01,1.84),Vector3(3.74,0.025,0.065),trim)
	var base := G.pivot(self,at)
	G.box(base,Vector3.UP*0.25,Vector3(1.22,0.5,0.76),"763923")
	var lid := G.pivot(base,Vector3(0,0.5,-0.38))
	lids.append(lid)
	G.box(lid,Vector3(0,0.13,0.38),Vector3(1.24,0.26,0.78),"b2542c")
	for x in [-0.48,0.48]:
		G.box(base,Vector3(x,0.25,0),Vector3(0.11,0.52,0.81),trim)
		G.box(lid,Vector3(x,0.13,0.38),Vector3(0.11,0.3,0.82),trim)
	G.box(lid,Vector3(0,0,0.81),Vector3(0.23,0.23,0.08),trim).rotation.z = PI/4

func notify(msg: String, hz: float) -> void:
	timer = 2
	notice = msg
	var sound := AudioStreamPlayer.new()
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	var samples := PackedByteArray()
	for i in 5500:
		var t := i/22050.0
		samples.append(roundi(128+sin(TAU*hz*t)*(1+sin(76*t)*0.25)*exp(-15*t)*39))
	wav.data = samples
	sound.stream = wav
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func restart() -> void:
	if not resetting:
		resetting = true
		get_tree().call_deferred("reload_current_scene")

func die() -> void:
	lives -= 1
	if lives<=0:
		restart()
		return
	wind.lose()
	lids[1].rotation.x = 0
	$Player.reset_pose()
	$Player.position.y = 0.2
	notify("Life lost   /   Sword chest refilled",180)

func _physics_process(dt: float) -> void:
	timer = maxf(0,timer-dt)
	if $Player.position.y < -10:
		die()
		return
	for i in 2:
		var lid = lids[i]
		if lid.rotation.x>0 or $Player.position.distance_to(lid.get_parent().position)>1.32:
			continue
		lid.rotation.x = 0.01
		create_tween().tween_property(lid,"rotation:x",1.96,0.24)
		if i==0:
			gold += 100
			notify("+100 gold",1040)
			for j in 9:
				var coin := G.drum(self,lid.global_position+Vector3.BACK*0.4,0.14,0.14,0.05,"ffdc57")
				coin.rotation.x = PI/2
				var tween := create_tween()
				tween.tween_property(coin,"position",coin.position+Vector3(sin(j),1+j*0.13,cos(j)),0.32)
				tween.tween_property(coin,"position",$Player.position+Vector3.UP,0.27)
				tween.tween_callback(coin.queue_free)
		else:
			wind.spawn(lid.global_position+Vector3.UP*0.55)
			notify("Catch the blade   /   Ctrl + LMB",740)

func dummy(at: Vector3):
	var target = preload("res://dummy.gd").new()
	target.name = "Dummy"
	add_child(target)
	target.position = at
	target.add_to_group("training_dummy")
	var hit := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.43
	shape.height = 1.98
	hit.shape = shape
	target.add_child(hit)
	hit.position.y = 0.99
	G.drum(target,Vector3(0,0.07,0),0.46,0.38,0.14,"344654")
	G.drum(target,Vector3(0,0.54,0),0.108,0.1,0.88,"764937")
	G.drum(target,Vector3(0,1.22,0),0.235,0.34,0.74,"c85633")
	G.drum(target,Vector3(0,1.77,0),0.168,0.19,0.35,"ffa543")
	G.box(target,Vector3(0,1.79,0.156),Vector3(0.3,0.082,0.069),"472f34")
	for side in [-1,1]:
		G.drum(target,Vector3(side*0.4,1.32,0),0.085,0.116,0.41,"f39b33")
	for i in 3:
		G.drum(target,Vector3(0,1.285,0.302+0.022*i),0.21-i*0.071,0.21-i*0.071,0.045,["ffebc2","b73322","ffebc2"][i],24).rotation.x = PI/2

	target.setup()
	return target

func obstacle(at: Vector3, length: float, height: float, depth: float) -> void:
	G.box(self,at+Vector3.UP*height*0.5,Vector3(length,height,depth),"364e60",true)
	G.box(self,at+Vector3.UP*(height-0.12),Vector3(length+0.02,0.14,depth+0.02),"eb9960")
	for y in range(1,int(height)):
		G.box(self,at+Vector3.UP*y,Vector3(length+0.01,0.018,depth+0.01),"688595")

# Broken stone gateposts and wind pennants mark the exposed island edges.
func landmarks() -> void:
	for side in [-1,1]:
		for z in [-12,11]:
			var at := Vector3(side*12,0,z)
			obstacle(at+Vector3.DOWN*5,1.3,7.7,1.3)
			G.box(self,at+Vector3.UP*2.78,Vector3(1.48,0.18,1.48),"efb065")
			G.drum(self,at+Vector3.UP*3.98,0.06,0.04,2.24,"593942")
			G.drum(self,at+Vector3.UP*5.13,0.12,0,0.32,"ffba51")
			for j in 8:
				var flag := G.box(self,at+Vector3(0.09+j*0.18,4.65+sin(j*0.8)*0.07,cos(j*0.72)*0.12),Vector3(0.195,0.75-j*0.065,0.055),"fdcb67" if j==1 else "cb533f")
				flag.rotation.y = sin(j*0.72)*0.4
	for i in 4:
		var cliff := G.pivot(self,Vector3.ZERO)
		cliff.rotation.y = i*PI/2
		for j in range(-14,15,3):
			G.drum(cliff,Vector3(j,-7.7-(j%3)*0.38,13.5),0.25,2.1,5.1,"554960",6)
	for at in [Vector3(-10,3,-6),Vector3(10,4,3),Vector3(7,5,-10)]:
		for j in 3:
			var base: Vector3 = at+Vector3(j*0.59-0.7,0,-0.38)
			var h := 1.4+0.65*j
			G.drum(self,base+Vector3.UP*h*0.32,0.14,0.09,h*0.64,"61404a",6)
			for k in 3:
				G.drum(self,base+Vector3.UP*(0.48+k*0.18)*h,h*(0.31-0.045*k),0.02,h*0.53,["196465","218276","42a77c"][k],7)
