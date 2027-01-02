extends Node3D
const G = preload("res://shapes.gd")
enum { EQUIPPED, INBOUND, REST, RECALL, CAPTURED, OUTBOUND, LOST }
var mode := EQUIPPED
var gob
var c
var speed := Vector3.ZERO
var powered := 0.0
var age := 0.0

func setup(owner_gob) -> void:
	gob = owner_gob
	c = gob.c
	G.drum(self,Vector3(0,0,0.08),0.036,0.036,1.91,"9d572e",7).rotation.x = -PI/2
	G.drum(self,Vector3(0,0,-0.77),0.063,0.064,0.22,"ffad43",7).rotation.x = -PI/2
	G.drum(self,Vector3(0,0,-1.06),0.137,0.004,0.41,"dee5e7",4).rotation.x = -PI/2
	G.box(self,Vector3(0,0,-0.74),Vector3(0.076,0.42,0.061),"e43e31").rotation.x = 0.72

	for i in 6:
		G.drum(self,Vector3(0,0,.34+i*.083),.043,.043,.061,"492c32" if i%2 else "d59557",8).rotation.x = PI/2
	G.enamel(self)

func equip() -> void:
	show()
	mode = EQUIPPED
	speed = Vector3.ZERO

func launch(at: Vector3) -> void:
	position = gob.position+Vector3.UP*1.07
	speed = position.direction_to(at)*17
	powered = 12
	mode = INBOUND
	age = 0
	c.garden.sound.play_at("swish",position)

func drop() -> void:
	mode = REST
	speed = Vector3.ZERO
	rotation.x = 0.0

func catchable() -> bool:
	if mode not in [INBOUND,REST] or position.distance_to(c.chest())>c.RANGE:
		return false
	var near := Geometry3D.get_closest_point_to_segment(position,c.chest(),c.aim_point)
	return (mode==INBOUND or near.distance_to(position)<1.4) and c.trace(c.chest(),position).is_empty()

func redirect(boost: bool) -> void:
	if mode not in [CAPTURED,RECALL]:
		return
	mode = OUTBOUND
	powered = 24 if boost else 12
	speed = position.direction_to(c.aim_point)*(26 if boost else 18)
	age = 0
	c.garden.sound.play_at("swish",position)

func tick(dt: float) -> void:
	match mode:
		LOST: return
		EQUIPPED:
			position = gob.rig.right.global_position
			basis = gob.rig.global_basis*Basis(Vector3.RIGHT,0.0 if gob.state=="Stab" else 0.54)
			return
		RECALL,CAPTURED:
			var dest: Vector3 = c.chest()+c.p.camera.global_basis.x*0.78
			position = position.move_toward(dest,dt*23)
			if position==dest:
				mode = CAPTURED
			if (position-c.aim_point).slide(Vector3.UP).length()>0.01:
				look_at(c.aim_point)
			return
		REST:
			var support: Dictionary = c.trace(position+Vector3.UP*0.04,position+Vector3.DOWN*0.12)
			if support:
				position.y = support.position.y+0.085
				return
			speed.y -= 23*dt
		_:
			powered -= speed.length()*dt
			speed.y -= dt*23*smoothstep(0,4,-powered)
			if speed.slide(Vector3.UP).length()>0.01:
				look_at(position+speed)
	age += dt
	var end := position+speed*dt
	var surface: Dictionary = c.trace(position,end)
	if surface:
		end = surface.position+surface.normal*0.09
	if mode==INBOUND:
		if c.block(position,end):
			drop()
			return
		if Geometry3D.get_closest_point_to_segment(c.chest(),position,end).distance_to(c.chest())<0.53:
			drop()
			c.garden.damage(1)
			return
	elif mode==OUTBOUND and gob.hp>0:
		var target: Vector3 = gob.position+Vector3.UP*0.76
		if Geometry3D.get_closest_point_to_segment(target,position,end).distance_to(target)<0.58:
			gob.impact(speed.normalized()*4+Vector3.UP*2)
			drop()
			return
	position = end
	if surface:
		if mode!=REST:
			c.garden.sound.play_at("stone",position)
		drop()
	if position.y < -7:
		mode = LOST
		hide()
