extends Node3D

const G = preload("res://shapes.gd")
const Hud = preload("res://hud.gd")

func _ready() -> void:
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://sky.gdshader")
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a4bce8")
	env.ambient_light_energy = .43
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-33,-141,0)
	sun.shadow_enabled = true
	sun.light_energy = .64
	sun.light_color = Color("ffdcac")
	sun.shadow_opacity = .88
	env.fog_enabled = true
	env.fog_light_color = Color("abbcda")
	env.fog_density = .011
	env.fog_sky_affect = .02
	sun.directional_shadow_max_distance = 55
	add_child(preload("res://horizon.gd").new())
	soil = preload("res://soil.gd").new()
	add_child(soil)
	for i in 22:
		var a := i*2.4
		G.drum(self,Vector3(sin(a)*10,-6,cos(a)*10),1,5,6+i%5,"4b4657",7)
	platform(Vector3(-2,1,-2),4,true)
	platform(Vector3(1,2.45,-6),4,false)
	for v in [Vector3(-10,3,-6),Vector3(-9,1.5,0),Vector3(10,4,3),Vector3(9,2,7),Vector3(7,5,-10)]:
		obstacle(Vector3(v.x,-5,v.z),2.8,v.y+5,3.3)
		G.drum(self,v,1.25,1.18,0.09,"76b894").material_override = G.masonry(true,false)
	landmarks()
	combat = preload("res://combat.gd").new()
	add_child(combat)
	combat.garden = self
	sound = preload("res://foley.gd").new()
	add_child(sound)
	effects = preload("res://effects.gd").new()
	add_child(effects)
	gob = preload("res://gobby.gd").new()
	add_child(gob)
	combat.setup($Player,[gob])
	wind = preload("res://wind.gd").new()
	add_child(wind)
	wind.setup(combat)
	currents = preload("res://currents.gd").new()
	add_child(currents)
	gob.setup(self)
	var hud := Hud.new()
	add_child(hud)
	hud.player = $Player
	$Player.pitch = -0.15

var currents
var sound
var effects
var gob
var hp := 3
var hurt_time := 0.0
var freeze := 0.0
var peak := 0.0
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
	var trim := "e7ad50" if treasure else "51ded4"
	for i in 4:
		var rim := G.pivot(self,at)
		rim.rotation.y = i*PI/2
		G.box(rim,Vector3(0,0.01,1.84),Vector3(3.74,0.025,0.065),trim)
	var base := G.pivot(self,at)
	G.box(base,Vector3.UP*0.25,Vector3(1.22,0.5,0.76),"763923")
	var lid := G.pivot(base,Vector3(0,0.5,-0.38))
	for side in [-1,1]:
		G.box(base,Vector3(0,.26,side*.39),Vector3(1.16,.36,.032),"432c31" if treasure else "164858")
		G.box(base,Vector3(0,.26,side*.418),Vector3(.239,.239,.041),trim).rotation.z = PI/4
		G.box(base,Vector3(0,.26,side*.447),Vector3(.137,.137,.031),"262538").rotation.z = PI/4
	for y in [.045,.46]:
		G.box(base,Vector3.UP*y,Vector3(1.25,.071,.85),"b57b3e")
	lids.append(lid)
	G.box(lid,Vector3(0,0.13,0.38),Vector3(1.24,0.26,0.78),"884325")
	for x in [-0.48,0.48]:
		G.box(base,Vector3(x,0.25,0),Vector3(0.11,0.52,0.81),trim)
		G.box(lid,Vector3(x,0.13,0.38),Vector3(0.11,0.3,0.82),trim)
	G.box(lid,Vector3(0,0,0.81),Vector3(0.23,0.23,0.08),trim).rotation.z = PI/4

func notify(msg: String, hz: float) -> void:
	timer = 2
	notice = msg
	# Second drive already has a tracked rotor. Avoid a second one-shot.
	if hz>=740:
		sound.play_at("coin",$Player.position)
	elif hz==125:
		sound.play_at("slam",$Player.position)
	elif hz>0 and hz!=410:
		sound.play_at("cloth",$Player.position)

func fall_loss(distance: float) -> int:
	return 0 if distance<=1.88*4 else 1+floori(distance-1.88*4)

func damage(amount: int) -> void:
	if hp<=0 or resetting or amount<=0:
		return
	effects.blood($Player.position,mini(hp,amount))
	hp = maxi(0,hp-amount)
	sound.play_at("slam",$Player.position)
	hurt_time = 0.32
	if wind.mode==wind.HELD:
		wind.spawn(combat.chest())
		notify("Sword dropped",0)
	if combat.state in [combat.GATHER,combat.FORM]:
		combat.state = combat.SPENT
		combat.finish()
		combat.state = combat.SPENT
	if hp==0:
		call_deferred("die")

func hitstop() -> void:
	freeze = 0.07
	$Player.camera.h_offset = 0.085

func _process(dt: float) -> void:
	$Player.camera.h_offset = move_toward($Player.camera.h_offset,0,dt*0.6)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_G:
		gob.respawn()

func restart() -> void:
	if not resetting:
		resetting = true
		get_tree().call_deferred("reload_current_scene")

func die() -> void:
	hp = 3
	peak = 0
	lives -= 1
	if lives<=0:
		restart()
		return
	if wind.mode==wind.STOLEN and gob.hp>0:
		gob.recover(0.6)
	wind.lose()
	lids[1].rotation.x = 0
	$Player.reset_pose()
	$Player.position.y = 0.2
	notify("Life lost   /   Sword chest refilled",180)

func _physics_process(dt: float) -> void:
	timer = maxf(0,timer-dt)
	hurt_time = maxf(0,hurt_time-dt)
	freeze = maxf(0,freeze-dt)
	if freeze>0 or not $Player.active:
		return
	var y: float = $Player.position.y
	if $Player.traversal.hanging or wind.glide or $Player.velocity.y>0:
		peak = y
	peak = maxf(y,peak)
	if not $Player.airborne and y>=-5.2:
		damage(fall_loss(peak-y))
		peak = y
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

func obstacle(at: Vector3, length: float, height: float, depth: float) -> void:
	G.box(self,at+Vector3.UP*height*0.5,Vector3(length,height,depth),"364e60",true).material_override = G.masonry(false,true)
	for side in [-1,1]:
		for end in [-1,1]:
			var corner := at+Vector3(side*(length*.5-.115),height*.5,end*(depth*.5-.115))
			G.box(self,corner,Vector3(.25,height,.25),"a69787")
			G.box(self,corner+Vector3.UP*(height*.5-.32),Vector3(.29,.12,.29),"946440")
			G.box(self,corner+Vector3.UP*(height*.5-.55),Vector3(.28,.25,.28),"217275")
	G.box(self,at+Vector3.UP*(height-0.12),Vector3(length+0.02,0.14,depth+0.02),"b99359")
	for y in range(1,int(height)):
		G.box(self,at+Vector3.UP*y,Vector3(length+0.01,0.018,depth+0.01),"676579")

# Broken stone gateposts and wind pennants mark the exposed island edges.
func landmarks() -> void:
	for side in [-1,1]:
		for z in [-12,11]:
			var at := Vector3(side*12,0,z)
			obstacle(at+Vector3.DOWN*5,1.3,7.7,1.3)
			G.box(self,at+Vector3.UP*2.78,Vector3(1.48,0.18,1.48),"e6c88f")
			G.drum(self,at+Vector3.UP*3.98,0.06,0.04,2.24,"593942")
			G.drum(self,at+Vector3.UP*5.13,0.12,0,0.32,"ffba51")
			for j in 8:
				var flag := G.box(self,at+Vector3(0.09+j*0.18,4.65+sin(j*0.8)*0.07,cos(j*0.72)*0.12),Vector3(0.195,0.75-j*0.065,0.055),"fdcb67" if j==1 else "135267")
				flag.rotation.y = sin(j*0.72)*0.4
	for i in 4:
		var cliff := G.pivot(self,Vector3.ZERO)
		cliff.rotation.y = i*PI/2
		for j in range(-14,15,3):
			G.drum(cliff,Vector3(j,-7.7-(j%3)*0.38,13.5),0.25,2.1,5.1,"554960",6)
