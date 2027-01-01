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
	G.box(self,Vector3(0,-0.3,0),Vector3(32,0.6,32),"a29c8e",true)
	for i in range(-15,16):
		var line := "77786f" if i%5 == 0 else "928d82"
		G.box(self,Vector3(i,0,0),Vector3(0.022,0.006,32),line)
		G.box(self,Vector3(0,0, i),Vector3(32,0.005,0.022),line)
	for i in 4:
		var edge := G.pivot(self,Vector3.ZERO)
		edge.rotation.y = i*PI/2
		G.box(edge,Vector3(0,0.47,-16),Vector3(32.5,0.94,0.5),"45555b",true)
		G.box(edge,Vector3(0,0.95,-16),Vector3(32.5,0.07,0.55),"e7ae59")
		for x in [-15,-10,-5,0,5,10,15]:
			G.box(edge,Vector3(x,0.9,-16.32),Vector3(0.55,1.8,0.55),"263f49")
			G.box(edge,Vector3(x,1.76,-16.32),Vector3(0.56,0.08,0.56),"ecaf54")
	# Distant sandstone spires provide orientation cues during orbit.
	for i in 46:
		var angle := i*2.4
		var radius := 37.0+(i%7)*3
		var height := 4.0+(i*7%17)
		G.drum(self,Vector3(sin(angle)*radius,-4,cos(angle)*radius),9,2+i%4,height*1.5,["bb8870","d9a786","ca9376"][i%3],7).create_convex_collision()
	G.box(self,Vector3(-5,1.7,-2),Vector3(6,3.4,0.8),"304755",true)
	for x in range(-8,-1):
		G.box(self,Vector3(x,1.7,-2),Vector3(0.045,3.38,0.83),"708287")
	G.box(self,Vector3(-5,3.24,-2),Vector3(6.01,0.13,0.84),"f5ae46")
	for y in [1,2,3]:
		G.box(self,Vector3(-5,y,-1.58),Vector3(5.97,0.023,0.015),"91acac")
	# Low cover on the right, with room to approach from either side.
	G.box(self, Vector3(5,0.675,-2), Vector3(6,1.35,0.8), "395867", true)
	G.box(self, Vector3(5,1.29,-2), Vector3(6.01,0.10,0.82), "57d1b4")
	var fighters := [dummy(Vector3(0.62,0,0)),dummy(Vector3(0.62,0,-4.7)),dummy(Vector3(10,0,1))]
	var combat = preload("res://combat.gd").new()
	add_child(combat)
	combat.setup($Player,fighters)
	traversal_course()
	var hud := Hud.new()
	add_child(hud)
	hud.player = $Player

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

func traversal_course() -> void:
	# Leave the outer charge lanes and original wall-to-wall route intact.
	obstacle(Vector3(-5,0,-10),1,5.6,7)
	obstacle(Vector3(-1,0,-10),1,5.6,7)
	obstacle(Vector3(3,0,-12),7,4.1,1)
	for i in 3:
		obstacle(Vector3(3+i*3.5,0,11),2.8,1.3+i*1.25,2.5)
