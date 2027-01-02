extends Node3D
# Effects are observers only. Reuse the same orbiters and wind ribbons.
const G = preload("res://shapes.gd")
const U = Vector3.UP
var pebbles := []
var gusts := []
var clock := 0.0
var was_air := false
var drive := false
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 716
	for i in 10:
		var shard := G.drum(self,Vector3.ZERO,.077,.037,.121,"875640" if i%2 else "daa66a",5)
		shard.hide()
		pebbles.append(shard)
	for i in 3:
		var ribbon := MeshInstance3D.new()
		ribbon.mesh = ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ribbon.material_override = mat
		ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ribbon)
		gusts.append(ribbon)

func burst(at: Vector3, strength: float, wind := false) -> void:
	if get_child_count()>72:
		return
	for i in 10:
		var v := Vector3(sin(i*2.4),rng.randf_range(.25,1.28),cos(i*2.4))*strength
		var chip := G.drum(self,at,.069,.025,.128,"b7fff9" if wind else "dfba83" if i%2 else "947252",4)
		chip.rotation = v*3
		var t := create_tween()
		t.tween_property(chip,"position",at+v*.6,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(chip,"rotation",v*7,.32)
		t.parallel().tween_property(chip,"scale",Vector3.ONE*.01,.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(chip,"position",at+v-U*v.y,.21).set_delay(.14)
		t.tween_callback(chip.queue_free)

func _process(dt: float) -> void:
	var world = get_parent()
	var c = world.combat
	var p = c.p
	var w = world.wind
	clock += dt
	if was_air and not p.airborne and not p.traversal.hanging:
		burst(p.position,.62)
	was_air = p.airborne
	if not drive and w.drive>0:
		burst(p.position,1.65,true)
	drive = w.drive>0
	for i in pebbles.size():
		var item = pebbles[i]
		item.visible = c.hand!=null and c.state in [c.FORM,c.GATHER,c.PIN,c.GUARD,c.PULL]
		if item.visible:
			var a := i*TAU/10+clock*4
			var r: float = .36+c.hand.mass*.42
			var pos := Vector3(sin(a),sin(a*2)*.46,cos(a))*r
			if c.state==c.PIN:
				pos = Vector3(sin(a)*.72,-.78+sin(clock*8+i)*.08,cos(a)*.72)
			elif c.state==c.GUARD:
				pos = c.hand.global_basis*Vector3(sin(a),cos(a),0)
			elif c.state==c.PULL:
				pos += c.hand.speed.normalized()*(-.13*i)
			item.position = c.hand.global_position+pos
			item.rotation = Vector3(a,a*2,0)
	for i in 3:
		var node = gusts[i]
		node.visible = drive or w.glide or c.dash_time>0 or (p.airborne and p.velocity.length()>5) or w.mode in [w.ESCAPING,w.STOLEN,w.RETURNING]
		if not node.visible:
			continue
		var blade: bool = w.mode in [w.ESCAPING,w.STOLEN,w.RETURNING] or drive or w.glide
		node.position = w.position if blade else p.position+U*.92
		var mesh: ImmediateMesh = node.mesh
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in 19:
			var f := j/18.0
			var a := clock*(10 if blade else 6)+i*TAU/3-f*2.42
			var at := Vector3(sin(a),0,cos(a))*(.93+f*.47 if blade else .53+f*.26)
			at.y = (i-1)*.19-f*(.26 if blade else .77)
			if not blade:
				at -= p.velocity.limit_length(15)*f*.077
			var spread := U*.043*sin(PI*f)
			mesh.surface_set_color(Color(.72,1,1,.73*sin(PI*f)))
			mesh.surface_add_vertex(at+spread)
			mesh.surface_add_vertex(at-spread)
		mesh.surface_end()
