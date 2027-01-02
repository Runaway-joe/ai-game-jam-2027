extends Node3D
const G = preload("res://shapes.gd")
enum { LOST, ESCAPING, HELD, THROWN, STUCK, RETURNING, STOLEN }
var mode := LOST
var c
var p
var rotor: Node3D
var second: Node3D
var powered := 0.0
var speed := Vector3.ZERO
var age := 0.0
var struck := {}
var used := false
var drive := 0.0
var glide := false
var swing := 0.0
var heavy := false
var direction := Vector3.ZERO
var hit_pending := false
var last_mode := LOST
var focused := false

func focus(locked: bool) -> void:
	if not locked or mode in [LOST,HELD]:
		focused = false
		return
	var ray: Vector3 = p.camera.global_position.direction_to(global_position)
	var alignment: float = ray.dot(-p.camera.global_basis.z)
	if focused or (alignment>0.996 and c.trace(p.camera.global_position,global_position).is_empty()):
		focused = true
		p.focus_point = global_position

func setup(combat) -> void:
	c = combat
	p = c.p
	rotor = G.pivot(self,Vector3.ZERO)
	G.drum(rotor,Vector3.ZERO,0.12,0.12,0.18,"ffbd38")
	G.box(rotor,Vector3.ZERO,Vector3(0.42,0.075,0.1),"ffe29e")
	for i in 2:
		var blade := G.pivot(rotor,Vector3.ZERO)
		if i:
			second = blade
			blade.rotation.y = PI
		G.box(blade,Vector3(0,0,-0.58),Vector3(0.14,0.055,1.12),"12baca")
		G.box(blade,Vector3(-0.075,0,-0.65),Vector3(0.04,0.056,1.04),"e4fff7")
		G.drum(blade,Vector3(0,0,-1.22),0.105,0.005,0.24,"9affef",4).rotation.x = -PI/2
		for j in 3:
			G.box(blade,Vector3(0,0,-.19-j*.145),Vector3(.075,.074,.075),"ffe290").rotation.y = PI/4
	G.enamel(self)
	hide()

func lose() -> void:
	mode = LOST
	focused = false
	drive = 0
	glide = false
	used = false
	swing = 0
	hit_pending = false
	hide()

func spawn(at: Vector3) -> void:
	lose()
	show()
	mode = ESCAPING
	global_position = at
	age = 0
	speed = Vector3(0.58,9,2.1)

func recall() -> bool:
	if mode not in [ESCAPING,THROWN,STUCK,RETURNING] or global_position.distance_to(c.chest())>c.RANGE:
		return false
	if mode!=RETURNING:
		last_mode = mode
		mode = RETURNING
		struck.clear()
	return true

func release_pull() -> void:
	if mode==RETURNING:
		mode = ESCAPING if last_mode==ESCAPING else THROWN
		speed = Vector3(0.58,2,2.1) if mode==ESCAPING else speed*0.45

func toss(boost := false) -> void:
	mode = THROWN
	drive = 0
	glide = false
	global_position = c.chest()
	powered = 50 if boost else 25
	speed = global_position.direction_to(c.aim_point)*(32 if boost else 23)
	c.garden.sound.play_at("blade",global_position)
	struck.clear()
	p.model.throw_time = 0.27

func strike(intense: bool) -> void:
	if swing>0:
		return
	heavy = intense
	c.garden.sound.play_at("blade" if mode==HELD else "swish",c.chest())
	swing = 0.46 if heavy else 0.32
	direction = c.aim_point-c.chest()
	direction.y = 0
	direction = direction.normalized()
	if direction.is_zero_approx():
		direction = Vector3.FORWARD.rotated(Vector3.UP,p.facing)
	hit_pending = true

func lunge() -> Vector3:
	if swing>(0.27 if heavy else 0.18):
		return direction*(6.8 if heavy else 4.5)
	return Vector3.ZERO

func impact() -> void:
	var reach := (2.65 if mode==HELD else 1.38)+(0.38 if heavy else 0.0)
	for d in c.targets:
		if d.hp<=0:
			continue
		var center: Vector3 = d.global_position+Vector3.UP*0.77
		var delta: Vector3 = center-c.chest()
		if delta.length()<=reach and delta.normalized().dot(direction)>(0.2 if heavy else 0.54) and c.trace(c.chest(),center).is_empty():
			d.impact(direction*(9 if heavy else 5)*(1.45 if mode==HELD else 1.0)+Vector3.UP*3,2 if mode==HELD else 1)
			c.garden.notify("Wind cut" if mode==HELD else "Strike",125)

func flight(dt: float, space: bool, shift: bool) -> void:
	glide = false
	drive = maxf(0,drive-dt)
	if not p.airborne:
		used = false
		drive = 0
		return
	if mode!=HELD or not space or c.dash_time>0:
		drive = 0
		return
	if p.velocity.y<=0:
		if not used and shift and p.motion.boosted and p.velocity.y > -0.6:
			used = true
			drive = 0.39
			p.velocity.y = 9.6
			c.garden.notify("Second drive",410)
		else:
			glide = true
			p.velocity.y = maxf(-1.85,p.velocity.y)

func animate(dt: float) -> void:
	var arm = p.model.arms[1]
	var elbow = p.model.elbows[1]
	if swing>0 and not p.airborne:
		var t := 1-swing/(0.46 if heavy else 0.32)
		var arc := smoothstep(0,0.62,t)
		arm.rotation = Vector3(1.32,lerpf(-1.35,0.95,arc),0.1)
		elbow.rotation.x = 0.18
		p.model.torso.rotation.y = lerpf(-0.46,0.55,arc)
	if mode==HELD:
		if glide or drive>0:
			arm.rotation = Vector3(PI if glide else 0.22,0,0.18)
			elbow.rotation.x = 0.05
			global_position = p.global_position+Vector3(0,2.28 if glide else -0.09,0)
			global_basis = Basis.IDENTITY
			if drive>0:
				for knee in p.model.knees:
					knee.rotation.x = -1.58
				for leg in p.model.legs:
					leg.rotation.x = 1.22
		else:
			global_position = elbow.to_global(Vector3(0,-0.337,0))
			global_basis = Basis(Vector3.UP,p.model.rotation.y+arm.rotation.y)*Basis(Vector3.RIGHT,0.06 if swing>0 else 0.39)
	var spinning := mode in [ESCAPING,RETURNING] or mode==STOLEN or glide or drive>0
	second.scale.z = move_toward(second.scale.z,1 if spinning else 0.001,dt*10)
	second.visible = second.scale.z>0.01
	rotor.rotation.y = rotor.rotation.y+dt*27 if spinning else 0.0

func _physics_process(dt: float) -> void:
	if c.garden.freeze>0 or not p.active:
		return
	swing = maxf(0,swing-dt)
	if hit_pending and swing<=(0.34 if heavy else 0.23):
		hit_pending = false
		impact()
	animate(dt)
	if mode in [HELD,LOST,STOLEN]:
		return
	age += dt
	var start := global_position
	if mode==ESCAPING:
		var below: Dictionary = c.trace(start,start+Vector3.DOWN*0.93,false)
		if below and speed.y<0:
			speed.y = 8.9
		speed.y = maxf(-2.6,speed.y-19*dt)
		var ahead: Dictionary = c.trace(start,start+Vector3(0.58,0,2.1).normalized()*0.42,false)
		if ahead:
			speed.y = 9
			global_position.y += speed.y*dt
		else:
			global_position += speed*dt
	elif mode==RETURNING:
		var dest: Vector3 = start.move_toward(c.chest(),dt*18)
		speed = start.direction_to(dest)*18
		global_position = dest
	elif mode==THROWN:
		powered -= speed.length()*dt
		speed.y -= dt*23*smoothstep(0,4,-powered)
		var end := start+speed*dt
		var hit: Dictionary = c.trace(start,end)
		global_position = hit.position+hit.normal*0.13 if hit else end
		if absf(speed.normalized().y)<0.999:
			look_at(start+speed)
		if hit:
			mode = STUCK
	if mode in [THROWN,STUCK,RETURNING]:
		for d in c.targets:
			var center: Vector3 = d.global_position+Vector3.UP*0.77
			if d.hp>0 and not struck.has(d) and center.distance_to(Geometry3D.get_closest_point_to_segment(center,start,global_position))<0.87:
				d.impact(speed.normalized()*9+Vector3.UP*3,2)
				struck[d] = true
	if global_position.y < -7:
		lose()
		c.garden.notify("Blade lost",150)
	elif (mode!=ESCAPING or age>0.55) and mode!=THROWN and global_position.distance_to(c.chest())<1.17:
		mode = HELD
		focused = false
		c.garden.notify("Wind sword",920)
