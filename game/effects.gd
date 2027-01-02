extends Node3D
const G = preload("res://shapes.gd")
const U = Vector3.UP
var fires := []
var fallen
var pool
var drip
var ring
var clock := 0.0
var stains := []
var fall_speed := 0.0
var surface_timer := 0.0
var stands := []

func bright(mesh, color: String) -> void:
	var mat = mesh.material_override.duplicate()
	mat.emission_enabled = true
	mat.emission = Color(color)
	mat.emission_energy_multiplier = 1.1
	mesh.material_override = mat

func torch(parent: Node3D, at: Vector3, size: float) -> Node3D:
	var body := G.pivot(parent,at)
	body.scale = Vector3.ONE*size
	G.drum(body,U*0.15,0.048,0.072,0.92,"693732")
	G.drum(body,U*0.51,0.098,0.158,0.23,"303141",8)
	for h in [0.45,0.59]:
		G.drum(body,U*h,0.16,0.16,0.04,"e9973e",8)
	var wick := G.pivot(body,U*0.61)
	var light := OmniLight3D.new()
	wick.add_child(light)
	light.position.y = 0.27
	light.light_color = Color("ff8d43")
	light.omni_range = 5.1
	light.omni_attenuation = 1.32
	for i in 3:
		var fire := G.drum(wick,Vector3(0.07*(i-1),0.19,0),0.098,0,0.405+i*0.082,"f86817",6)
		bright(fire,"ff4405")
	var core := G.drum(wick,U*0.084,0.164,0.022,0.31,"fff686",7)
	bright(core,"ffce44")
	var motes := []
	for i in 8:
		var bit := G.oval(wick,U,Vector3.ONE*0.024,"ffda68" if i<5 else "534554")
		if i<5:
			bright(bit,"ff9025")
		else:
			bit.material_override = bit.material_override.duplicate()
			bit.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bit.material_override.albedo_color = Color(.51,.48,.47,.22)
		motes.append(bit)
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.58,1.58)
	halo.mesh = quad
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://hearth.gdshader")
	halo.material_override = glow
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wick.add_child(halo)
	halo.position.y = .23
	fires.append([wick,light,motes])
	return body

func _ready() -> void:
	for at in [Vector3(-4,0,5),Vector3(4,0,5),Vector3(-5,0,-5),Vector3(5,0,-7),Vector3(0,0,11)]:
		var stand := G.pivot(self,at)
		stands.append(stand)
		G.drum(stand,U*0.21,0.37,0.22,0.42,"344052",7)
		G.drum(stand,U*0.64,0.15,0.08,0.56,"513b42",7)
		torch(stand,U*1.1,1.15)
	for at in [Vector3(-3.6,0.64,0.24),Vector3(2.65,1.58,-3.74)]:
		G.box(self,at,Vector3(0.14,0.15,0.54),"413643")
		torch(self,at,0.95).rotation.x = 0.3
	pool = G.pivot(self,Vector3(-3,0.025,2))
	var disk := G.drum(pool,Vector3.ZERO,1.29,1.28,0.021,"358fba",24)
	disk.scale.z = 0.65
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://spring.gdshader")
	disk.material_override = mat
	for i in 9:
		var a := i*2.4
		G.drum(pool,Vector3(cos(a)*1.3,0,sin(a)*0.85),0.12+i*0.011,0.087,0.128,"58617a",6)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.67
	torus.outer_radius = 0.7
	ring = G.mesh(pool,U*0.025,torus,"b9ffff")
	drip = G.drum(pool,U*15,0.035,0.017,0.224,"baffff",6)

func blood(at: Vector3,count: int) -> void:
	for i in count:
		var offset := Vector3.RIGHT.rotated(U,randf()*TAU)*randf_range(0.08,0.36)
		var hit: Dictionary = get_parent().combat.trace(at+offset+U*0.35,at+offset-U*34)
		if not hit:
			continue
		var stain := G.pivot(self,hit.position+U*0.016)
		stains.append(stain)
		stain.rotation.y = randf()*TAU
		for j in 5:
			var rad := 0.22 if j==0 else randf_range(0.026,0.104)
			var spot := Vector3.RIGHT.rotated(U,j*2.4)*minf(0.39,j*0.16)
			G.drum(stain,spot,rad,rad,0.012,"9e1934" if j else "79192f",8)
		stain.scale = Vector3.ONE*0.1
		stain.create_tween().tween_property(stain,"scale",Vector3(1.26,1,0.83),0.21)
		if stains.size()>96:
			stains.pop_front().queue_free()

func _physics_process(dt: float) -> void:
	var world = get_parent()
	if not world.combat or not world.combat.p.active:
		return
	surface_timer -= dt
	if surface_timer<=0:
		surface_timer = 0.18
		for item in stands+stains+[pool]:
			var hit: Dictionary = world.combat.trace(item.position+U*0.35,item.position-U*7)
			if hit:
				item.position.y = hit.position.y+(0.025 if item==pool else 0.016)
	var old := fmod(clock,1.4)
	clock += dt
	var t := fmod(clock,1.4)
	if t<old:
		world.sound.play_at("water",pool.position)
	drip.position.y = 18*(1-pow(t/1.4,2))
	ring.scale = Vector3.ONE*maxf(0.01,t)
	ring.visible = t<1.05
	if fallen and fallen.get_parent()==self:
		var hit: Dictionary = world.combat.trace(fallen.position+U*0.18,fallen.position-U*(fall_speed*dt+0.14))
		if hit:
			fallen.position = hit.position+U*0.12
			fallen.rotation = Vector3(0,0,1.46)
			fall_speed = 0
		else:
			fall_speed += 20*dt
			fallen.position.y -= fall_speed*dt
			fallen.rotate_z(dt*6)
			if fallen.position.y < -10:
				fallen.hide()
				fallen = null
				fall_speed = 0
	for i in fires.size():
		var wick = fires[i][0]
		var flicker := sin(clock*14+i*6.7)*0.12+sin(clock*23+i)*0.08
		fires[i][1].light_energy = (1.76+flicker*1.29)*minf(1.0,wick.global_basis.x.length())
		for j in 3:
			var flame = wick.get_child(j+1)
			flame.scale.y = 1+flicker+sin(j+clock*9)*0.21
			flame.rotation.z = sin(j+clock*8)*0.23-.135
			flame.rotation.x = sin(j*2.4+clock*6)*.16
		for j in 8:
			var bit = fires[i][2][j]
			var life := fmod(clock*(0.68+j*0.061)+j*0.37+i,1.0)
			bit.position = Vector3(sin(clock*4+j)*.129+life*life*.34,life*1.26+.15,cos(clock*4+j)*.115)
			bit.scale = Vector3.ONE*.024*(1-life if j<5 else sin(PI*life)*2.7)
