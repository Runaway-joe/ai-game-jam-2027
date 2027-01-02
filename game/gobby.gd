extends CharacterBody3D
const G = preload("res://shapes.gd")
const U = Vector3.UP
const RUN = 6.45
const ROUTE = [Vector3(6,0,1),Vector3(6,0,-5),Vector3(3,0,2),Vector3(-4,0,3)]
var world
var c
var p
var w
var spear
var rig
var torch
var hp := 3
var state := "Patrol"
var controlled := false
var restraint := 0.0
var tilt := 0.0
var recovery := 0.0
var time := 0.0
var heading := Vector3.BACK
var impulse := Vector3.ZERO
var peak := 0.0
var route := 0
var alert := false
var gap := INF
var inaccessible := 0.0
var gaining := 0.0
var leap_cd := 0.0
var locked_dir := Vector3.ZERO
var thrown := false
var knocked := false

var flash := 0.0
var turn_side := 1.0
var path_timer := 0.0
var grid := AStarGrid2D.new()

func setup(level) -> void:
	world = level
	c = level.combat
	p = c.p
	w = level.wind
	grid.region = Rect2i(-15,-15,31,31)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	collision_mask = 3
	var hit := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.24
	hit.shape = shape
	hit.position.y = 0.62
	add_child(hit)
	rig = preload("res://goblin_model.gd").new()
	add_child(rig)
	torch = level.effects.torch(rig.left,Vector3.ZERO,0.66)
	spear = preload("res://spear.gd").new()
	level.add_child(spear)
	spear.setup(self)
	respawn()

func respawn() -> void:
	if w.mode==w.STOLEN:
		w.spawn(position+U)
	if c.hand and c.hand.carrier==self:
		c.hand.carrier = null
	if torch.get_parent()!=rig.left:
		torch.reparent(rig.left,false)
	torch.transform = Transform3D.IDENTITY
	torch.scale = Vector3.ONE*0.66
	world.effects.fallen = null
	world.effects.fall_speed = 0
	torch.show()
	spear.equip()
	collision_layer = 1
	hp = 3
	show()
	position = Vector3(1,0.05,1)
	if p.position.distance_to(position)<1.2:
		position = Vector3(5,0.1,1)
	velocity = Vector3.ZERO
	impulse = Vector3.ZERO
	heading = Vector3.BACK
	peak = position.y
	route = 0
	alert = false
	controlled = false
	path_timer = 0
	restraint = 0
	recovery = 0
	tilt = 0
	flash = 0
	knocked = false
	thrown = false
	leap_cd = 0
	gap = INF
	inaccessible = 0
	gaining = 0
	enter("Patrol")

func enter(next: String, duration := 0.0) -> void:
	state = next
	time = duration

func recover(seconds: float) -> void:
	recovery = maxf(recovery,seconds)
	enter("Recover")
	inaccessible = 0
	gaining = 0

func release(force: Vector3,pinned: bool) -> void:
	controlled = false
	if hp<=0:
		return
	restraint = 0.5 if pinned else 0.0
	impulse = force.slide(U)
	velocity.y = force.y
	recover(0.5 if pinned else 0.28)

func drop_blade() -> void:
	if w.mode==w.STOLEN:
		w.spawn(position+U*1.45)

func hurt(amount: int) -> void:
	if hp<=0 or amount<=0:
		return
	world.effects.blood(position,mini(amount,hp))
	hp = maxi(0,hp-amount)
	flash = 0.17
	world.currents.burst(position+U*.7,.85)
	world.sound.play_at("hurt" if hp else "death",position)
	if hp==0:
		drop_blade()
		if spear.mode==spear.EQUIPPED:
			spear.drop()
		torch.reparent(world.effects)
		world.effects.fallen = torch
		if c.hand and c.hand.carrier==self:
			c.hand.carrier = null
		controlled = false
		collision_layer = 0
		enter("Dead")

func impact(force: Vector3,damage := 1,mass := 0.0) -> void:
	if hp<=0:
		return
	alert = true
	drop_blade()
	impulse = force.slide(U)
	velocity.y = force.y
	tilt += 0.13+mass*0.78 if mass>0 else 0.28
	hurt(damage)
	if hp==0:
		return
	if tilt>=1:
		knocked = true
		tilt = 0
		recover(1)
	else:
		recover(0.55 if damage else 0.26)

func power_hit(direction: Vector3) -> void:
	var launch := direction.slide(U).normalized()
	if launch.is_zero_approx():
		launch = -heading
	impact(launch*17+U*10+velocity*0.35,2)
	thrown = true
	if hp:
		recover(1.05)
	world.sound.play_at("slam",position)
	world.notify("Power hit",0)
	world.hitstop()

# Sample the walkable band at foot height only when a direct route is blocked.
# Re-sample to account for earth moving and steps being built during pursuit.
func detour(at: Vector3) -> Vector3:
	var start := Vector2i(roundi(position.x),roundi(position.z))
	var end := Vector2i(roundi(at.x),roundi(at.z))
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(end):
		return Vector3.ZERO
	if path_timer<=0:
		path_timer = 0.42
		for x in range(-15,16):
			for z in range(-15,16):
				var point := Vector3(x,position.y,z)
				var hit: Dictionary = c.trace(point+U*6,point-U*1.8)
				grid.set_point_solid(Vector2i(x,z),not hit or hit.position.y>position.y+0.62)
	var path := grid.get_id_path(start,end,true)
	if path.size()<2:
		return Vector3.ZERO
	return (Vector3(path[1].x,position.y,path[1].y)-position).normalized()

func reachable(at: Vector3) -> bool:
	if at.y< -5.1 or absf(at.x)>15.55 or absf(at.z)>15.55 or at.y-position.y>2.3:
		return false
	return c.trace(position+U*0.8,at).is_empty() or not detour(at).is_zero_approx()

func unarmed(delta: Vector3, distance: float) -> Vector3:
	if distance<1.95 and is_on_floor():
		locked_dir = -delta.normalized().rotated(U,randf_range(-0.72,0.72))
		enter("Dodge",0.31)
		return locked_dir*9
	var dest := Vector3.ZERO
	var best := INF
	if spear.mode==spear.REST and reachable(spear.position):
		dest = spear.position
		best = position.distance_to(dest)
	if w.mode in [w.ESCAPING,w.STUCK] and reachable(w.position) and position.distance_to(w.position)<best:
		dest = w.position
		best = position.distance_to(dest)
	if best<INF:
		enter("Retrieve")
		var diff := dest-position
		if not c.trace(position+U*0.8,dest).is_empty():
			return detour(dest)*RUN
		if diff.slide(U).length()<0.94 and absf(diff.y-0.74)<0.96:
			if dest==w.position:
				w.mode = w.STOLEN
				w.focused = false
				enter("Triumph",0.46)
				world.sound.play_at("cry",position)
			else:
				spear.equip()
				recover(0.36)
			return Vector3.ZERO
		return diff.slide(U).normalized()*RUN
	enter("Flee")
	return -delta.normalized()*RUN if distance<8 else Vector3.ZERO

func decide(dt: float) -> Vector3:
	var offset: Vector3 = p.position-position
	var delta := offset.slide(U)
	var distance := offset.length()
	var clear: bool = c.trace(position+U*0.84,c.chest()).is_empty()
	var increasing := distance>gap+dt*0.15
	gap = distance
	if not alert:
		if distance<4.65 and clear:
			alert = true
			world.sound.play_at("cry",position)
			enter("Spot",0.65)
			return Vector3.ZERO
		var leg: Vector3 = (ROUTE[route]-position).slide(U)
		if leg.length()<0.55:
			route = (route+1)%ROUTE.size()
			enter("Idle",0.8)
			return Vector3.ZERO
		enter("Patrol")
		return leg.normalized()*1.85
	if spear.mode!=spear.EQUIPPED:
		inaccessible = 0
		gaining = 0
		return unarmed(delta,distance)
	gaining = gaining+dt if increasing and clear else 0.0
	heading = delta.normalized() if delta.length()>0.01 else heading
	# A stationary perch gets a grace period. Step back for a clear
	# throwing lane if the lip hides the player, never through a wall.
	var perched: bool = offset.y>=1.25 and not p.airborne and is_on_floor()
	var blocked := false
	if not perched and is_on_floor() and not p.airborne and distance>=2.95:
		blocked = (inaccessible>0 or is_on_wall()) and not c.trace(position+U*.72,position+U*.72+heading*.95).is_empty()
	inaccessible = inaccessible+dt if perched or (blocked and clear) else 0.0
	if perched and not clear and delta.length()<offset.y*2.8+1:
		if is_on_wall():
			var tangent := get_wall_normal().cross(U).normalized()*turn_side
			if c.trace(position+U*.28+tangent,position-U*.6+tangent) and c.trace(position+U*.48,position+U*.48+tangent).is_empty():
				enter("Chase")
				return tangent*RUN
		for angle in [0.0,.55,-.55,1.12,-1.12,1.57,-1.57]:
			var away := (-heading).rotated(U,angle*turn_side)
			var back := position+away*1.15
			if not c.trace(back+U*.3,back-U*.55):
				continue
			var open := true
			for offset_x in [-.34,.34]:
				var eye: Vector3 = position+U*.55+away.cross(U)*offset_x
				if c.trace(eye,eye+away*1.15):
					open = false
					break
			if open:
				enter("Chase")
				return away*RUN*.65
	if clear and is_on_floor():
		if distance<2.95 and absf(offset.y)<1.25:
			locked_dir = heading
			enter("Thrust" if distance<1.75 else "Lunge",0.44 if distance<1.75 else 0.62)
			return Vector3.ZERO
		if inaccessible>0 and inaccessible<1.25:
			enter("Chase")
			return Vector3.ZERO
		if gaining>=1.25 or inaccessible>=1.25:
			enter("Throw",0.42)
			return Vector3.ZERO
	enter("Chase")
	if not clear:
		var next := detour(p.position)
		if not next.is_zero_approx():
			return next*RUN
	return heading*RUN

func act(dt: float) -> Vector3:
	time = maxf(0,time-dt)
	match state:
		"Spot","Idle":
			if time>0:
				return Vector3.ZERO
		"Thrust","Lunge":
			if time<=0:
				var dash := state=="Lunge"
				impulse = locked_dir*(9 if dash else 2)
				enter("Stab",0.17 if dash else 0.11)
				world.sound.play_at("swish",position)
			return Vector3.ZERO
		"Stab":
			var diff: Vector3 = p.position-position
			if absf(diff.y)<1.18 and diff.slide(U).length()<1.95 and diff.slide(U).normalized().dot(locked_dir)>0.64 and c.trace(position+U*0.85,c.chest()).is_empty():
				if not c.block(position+U*0.85,c.chest()):
					world.damage(1)
				recover(0.8)
			elif time<=0:
				recover(0.8)
			return Vector3.ZERO
		"Throw":
			if time<=0:
				if c.trace(position+U,c.chest()).is_empty():
					spear.launch(c.chest())
				recover(0.9)
			return Vector3.ZERO
		"Dodge":
			if time>0:
				return locked_dir*9
			recover(0.75)
			return Vector3.ZERO
		"Triumph":
			if time<=0:
				enter("Panic")
				velocity.y = 15.5
				locked_dir = Vector3.RIGHT.rotated(U,randf()*TAU)*randf_range(5,11)
				world.sound.play_at("panic",position)
			return Vector3.ZERO
		"Panic":
			if velocity.y<=0:
				drop_blade()
				impulse = locked_dir
				thrown = true
				recover(0.6)
				return Vector3.ZERO
			return locked_dir
	return decide(dt)

func navigate(wish: Vector3) -> Vector3:
	if wish.is_zero_approx() or state in ["Dodge","Panic"]:
		return wish
	var ahead := wish.normalized()
	var start := position+U*0.24
	if c.trace(start,start+ahead*0.94).is_empty():
		return wish
	if c.trace(start+U*0.52,start+U*0.52+ahead*0.94).is_empty():
		if is_on_floor() and leap_cd<=0:
			velocity.y = 5.6
			leap_cd = 0.65
		return wish
	var tangent := ahead.rotated(U,turn_side*PI/2)
	if c.trace(start,start+tangent*0.85):
		turn_side *= -1
		tangent *= -1
	return tangent*wish.length()

func tick(dt: float) -> void:
	if not visible:
		return
	path_timer = maxf(0,path_timer-dt)
	flash = maxf(0,flash-dt)
	restraint = maxf(0,restraint-dt)
	recovery = maxf(0,recovery-dt)
	leap_cd = maxf(0,leap_cd-dt)
	if recovery<=0:
		knocked = false
		tilt = move_toward(tilt,0,dt*0.52)
	if controlled:
		alert = true
		drop_blade()
		recover(0.25)
		velocity = Vector3.ZERO
	else:
		var wish := Vector3.ZERO
		if hp>0 and recovery<=0 and restraint<=0 and not thrown:
			wish = navigate(act(dt))
			if wish.length()>0.1 and state!="Panic":
				heading = wish.normalized()
		velocity = wish+impulse+U*(velocity.y-23*dt)
		impulse = impulse.move_toward(Vector3.ZERO,dt*(18 if is_on_floor() else 0.9))
		move_and_slide()
		if is_on_wall():
			impulse = impulse.slide(get_wall_normal())
		peak = maxf(peak,position.y)
		if is_on_floor():
			var loss: int = world.fall_loss(peak-position.y)
			if loss and hp:
				hurt(loss)
				if hp:
					recover(0.6)
			peak = position.y
			thrown = false
		if position.y < -10:
			hurt(3)
			hide()
	rig.animate(self,dt)
	if w.mode==w.STOLEN:
		w.global_position = position+U*1.63
		w.global_basis = Basis.IDENTITY
