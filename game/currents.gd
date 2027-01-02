extends Node3D
# Effects are observers only. Reuse the same orbiters and wind ribbons.
const G = preload("res://shapes.gd")
const U = Vector3.UP
var pebbles := []
var gusts := []
var clock := 0.0
var was_air := false
var drive := false
var blade_stroke: MeshInstance3D
var trail: Array[Vector3] = []
var sweep_age := 0.0
var sample_time := 0.0
var rings: Array[MeshInstance3D] = []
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

	blade_stroke = MeshInstance3D.new()
	blade_stroke.mesh = ImmediateMesh.new()
	blade_stroke.material_override = gusts[0].material_override
	blade_stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blade_stroke)
	for i in 2:
		var disc := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		disc.mesh = plane
		var contact := ShaderMaterial.new()
		contact.shader = preload("res://contact.gdshader")
		disc.material_override = contact
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.hide()
		add_child(disc)
		rings.append(disc)

# Ground reference for jumps. This never becomes a collider or an aim target.
func _physics_process(_dt: float) -> void:
	var level = get_parent()
	var c = level.combat
	for i in 2:
		var actor: Node3D = c.p if i==0 else level.gob
		var disc := rings[i]
		disc.hide()
		if not actor.visible:
			continue
		var at := actor.global_position
		var floor_hit: Dictionary = c.trace(at+U*.25,at-U*8.0)
		if floor_hit.is_empty() or floor_hit.normal.y<.8:
			continue
		var height := clampf((at.y-floor_hit.position.y)/8.0,0.0,1.0)
		disc.global_position = floor_hit.position+U*.012
		disc.scale = Vector3.ONE*(.95+height*.61)
		var contact := disc.material_override as ShaderMaterial
		contact.set_shader_parameter("strength",lerpf(.42,.073,height))
		disc.show()

# Sample the hilt and tip at a fixed cadence. Break at teleports and pickups.
func blade_sweep(dt: float, w) -> void:
	var active: bool = w.mode==w.THROWN or (w.mode==w.HELD and w.swing>0 and not w.glide and w.drive<=0)
	var mesh := blade_stroke.mesh as ImmediateMesh
	if not active:
		if not trail.is_empty():
			trail.clear()
			mesh.clear_surfaces()
		sample_time = 0
		sweep_age = 0
		return
	sample_time -= dt
	if sample_time>0:
		return
	sample_time = maxf(0,sample_time+1.0/60.0)
	sweep_age = minf(1.0,sweep_age+dt*13.0)
	var origin: Vector3 = w.global_position
	if not trail.is_empty() and trail[0].distance_to(origin)>1.8:
		trail.clear()
	var tip: Vector3 = w.rotor.to_global(Vector3.FORWARD*1.31)
	trail.push_front(tip)
	trail.push_front(origin)
	if trail.size()>14:
		trail.resize(14)
	mesh.clear_surfaces()
	if trail.size()<4:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(0,trail.size(),2):
		var fade := 1.0-float(i)/(trail.size()-2)
		mesh.surface_set_color(Color(.05,.73,.8,.045*fade))
		mesh.surface_add_vertex(trail[i].lerp(trail[i+1],.24))
		mesh.surface_set_color(Color(.68,1.0,.94,.65*fade*sweep_age))
		mesh.surface_add_vertex(trail[i+1])
	mesh.surface_end()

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
	blade_sweep(dt,w)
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
			var spread := U*(.057 if blade else .036)*sin(PI*f)
			mesh.surface_set_color(Color(.52+f*.41,.91+f*.07,1,.67*sin(PI*f)))
			mesh.surface_add_vertex(at+spread)
			mesh.surface_add_vertex(at-spread)
		mesh.surface_end()
