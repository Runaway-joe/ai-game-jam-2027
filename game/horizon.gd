extends Node3D
# Decorative geometry only. Batch repeated shapes by color and mesh.
const U = Vector3.UP
var seedling := RandomNumberGenerator.new()
var groups := {}
var shapes := {}
var falls := []
var woods: Array[ShaderMaterial] = []
@onready var player: Node3D = get_parent().get_node("Player")
var clock := 0.0
var waterfall := ShaderMaterial.new()

func part(kind: String, at: Vector3, size: Vector3, tint: String, tilt := Vector3.ZERO) -> void:
	var key := kind+tint
	if not groups.has(key):
		groups[key] = []
		var mesh: PrimitiveMesh
		if kind=="block":
			mesh = BoxMesh.new()
		elif kind in ["leaf","crown"]:
			var ball := SphereMesh.new()
			ball.radial_segments = 9
			ball.rings = 4
			ball.height = 1
			mesh = ball
		else:
			var rock := CylinderMesh.new()
			rock.radial_segments = 7
			rock.height = 1
			rock.top_radius = 0.5
			rock.bottom_radius = 0.04 if kind=="cliff" else 0.7
			mesh = rock
		if kind=="twig" or kind=="crown":
			var leaves := ShaderMaterial.new()
			leaves.shader = preload("res://grove.gdshader")
			leaves.set_shader_parameter("tint",Color(tint))
			leaves.set_shader_parameter("leafy",kind=="crown")
			woods.append(leaves)
			mesh.material = leaves
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(tint)
			mat.roughness = .95
			mesh.material = mat
		shapes[key] = mesh
	groups[key].append(Transform3D(Basis.from_euler(tilt).scaled_local(size),at))

func tree(base: Vector3, h: float, close := false) -> void:
	var limb := "twig" if close else "bark"
	var leaf := "crown" if close else "leaf"
	part(limb,base+U*h*.24,Vector3(.104,.53,.113)*h,"604145",Vector3(.06,0,-.19))
	part(limb,base+Vector3(.069,.51,.01)*h,Vector3(.069,.322,.079)*h,"644546",Vector3(-.06,0,.19))
	for i in 7:
		var a := i*2.4+.27
		var dir := Vector3(cos(a),0,sin(a))
		var branch := base+Vector3(.076,.435+.032*i,.018)*h
		var span := .153+.038*sin(4.8*i)
		var at := branch+dir*h*span
		part(limb,at,Vector3(.036,.422,.044)*h,"624148",Vector3(0,-a,-.86))
		var crown := at+U*(.141+.026*sin(i))*h+dir*span*h
		var width := .417+.074*cos(i)
		part(leaf,crown,Vector3(width,.241,width*.96)*h,"256156",Vector3(.16,a,.14))
		part(leaf,crown+U*h*.083,Vector3(width*.93,.196,width*.78)*h,"649349",Vector3(.12,a,.19))
		if close:
			# Off-axis clusters break up the outline without individual leaf nodes.
			for j in 4:
				var offset := dir.rotated(U,j*1.75)*.134+U*(.049+.046*j)
				part(leaf,crown+offset*h,Vector3(.232,.159,.254)*h,"3c834f" if j<2 else "adc555",Vector3(.21,a+j,.34))
			part(limb,base+dir*h*.091+U*.064,Vector3(.056,.195,.068)*h,"604145",Vector3(0,-a,-1.28))
		else:
			part(leaf,crown+U*h*.154,Vector3(.322,.128,.314)*h,"98b545",Vector3(.1,a,.14))

func island(at: Vector3, r: float, index: int) -> void:
	part("cliff",at-U*r*.88,Vector3(2,1.72,2)*r,"626586")
	part("bark",at-U*.25,Vector3(r*1.8,.52,r*1.8),"8ca850")
	for i in 9:
		var a := i*TAU/9
		var side := Vector3(sin(a),0,cos(a))
		var h := seedling.randf_range(.42,1.24)*r
		part("cliff",at+side*.76*r-U*(h*.5+.23),Vector3(.63*r,h,.58*r),["727393","87859d","575879"][i%3])
		if i%3==0:
			tree(at+side*r*.65,r*.45)
	if index%2==0:
		var center := at+U*r*.45
		var facing := atan2(-at.x,-at.z)
		for i in 22:
			if i==4 and index%4==0:
				continue
			var a := i*TAU/22
			var basis := Basis(U,facing)*Basis(Vector3.BACK,a)
			part("block",center+basis.y*r*.43,Vector3(.12,.12,.15)*r,"dcd4be" if i%4 else "af9e89",basis.get_euler())
		for i in [-1,1]:
			part("block",at+Basis(U,facing).x*r*.54*i+U*r*.32,Vector3(.14,.71,.14)*r,"ccc4bc")
		var start := at-at.slide(U).normalized()*r*.96
		for i in 7:
			var strip := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(r*.05,29,.31)
			strip.mesh = box
			add_child(strip)
			strip.position = start+Basis(U,facing).x*(i-3)*r*.043-U*14.55
			strip.rotation.y = facing
			strip.material_override = waterfall
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			falls.append(strip)

func _ready() -> void:
	seedling.seed = 740
	waterfall.shader = preload("res://cascades.gdshader")
	for i in 16:
		var a := PI+i*TAU/16+.16
		var radius := 42.0+(i%3)*9
		island(Vector3(sin(a)*radius,6-(i*7)%17,cos(a)*radius),7.8 if i%2==0 else 4.3,i)
	for i in 85:
		var a := i*2.4
		var r := 30+i%8*5
		part("leaf",Vector3(sin(a)*r,-18+i%9,cos(a)*r),Vector3(18,7,15),"eff8ff")
	for at in [Vector3(-10,3,-6),Vector3(10,4,3),Vector3(7,5,-10)]:
		tree(at+Vector3(.48,0,-.48),3.6,true)
	for key in groups:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = shapes[key]
		batch.instance_count = groups[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,groups[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)
		if key.ends_with("eff8ff"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	groups.clear()

func _process(dt: float) -> void:
	clock += dt
	for surface in woods:
		surface.set_shader_parameter("hero",player.global_position+U*1.08)
	for i in falls.size():
		falls[i].scale.x = .99+.16*sin(clock*3+i*1.8)
