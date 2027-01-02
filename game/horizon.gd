extends Node3D
# Decorative geometry only. Batch repeated shapes by color and mesh.
const U = Vector3.UP
var seedling := RandomNumberGenerator.new()
var groups := {}
var shapes := {}
var falls := []
var clock := 0.0

func part(kind: String, at: Vector3, size: Vector3, tint: String, tilt := Vector3.ZERO) -> void:
	var key := kind+tint
	if not groups.has(key):
		groups[key] = []
		var mesh: PrimitiveMesh
		if kind=="block":
			mesh = BoxMesh.new()
		elif kind=="leaf":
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
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = 0.95
		mesh.material = mat
		shapes[key] = mesh
	groups[key].append(Transform3D(Basis.from_euler(tilt).scaled_local(size),at))

func tree(base: Vector3, h: float) -> void:
	part("bark",base+U*h*0.29,Vector3(.105,.62,.105)*h,"654446",Vector3(.08,0,-.16))
	for i in 6:
		var a := i*2.4
		var dir := Vector3(cos(a),0,sin(a))
		var at := base+Vector3(.08,.57,.04)*h+dir*.17*h
		part("bark",at,Vector3(.043,.46,.043)*h,"624148",Vector3(0,-a,-.98))
		var crown := at+(U*(.13+i*.035)+dir*.13)*h
		for j in 3:
			part("leaf",crown+U*j*.064*h+dir*.046*j*h,Vector3(.59-j*.08,.28-j*.025,.53-j*.06)*h,["245756","498648","9ebd46"][j],Vector3(.13,a,.1))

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
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(["9ee9ff","c4efff","65bddf"][i%3])
			mat.emission_enabled = true
			mat.emission = mat.albedo_color*.23
			strip.material_override = mat
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			falls.append(strip)

func _ready() -> void:
	seedling.seed = 740
	for i in 16:
		var a := PI+i*TAU/16+.16
		var radius := 42.0+(i%3)*9
		island(Vector3(sin(a)*radius,6-(i*7)%17,cos(a)*radius),7.8 if i%2==0 else 4.3,i)
	for i in 85:
		var a := i*2.4
		var r := 30+i%8*5
		part("leaf",Vector3(sin(a)*r,-18+i%9,cos(a)*r),Vector3(18,7,15),"eff8ff")
	for at in [Vector3(-10,3,-6),Vector3(10,4,3),Vector3(7,5,-10)]:
		tree(at+Vector3(.48,0,-.48),3.6)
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
	for i in falls.size():
		falls[i].scale.x = .99+.16*sin(clock*3+i*1.8)
