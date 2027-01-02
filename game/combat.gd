extends Node3D

const G = preload("res://shapes.gd")
const Stone = preload("res://stone.gd")
const CARRY_MASS := 0.75
const RANGE := 26.0
enum { READY, FORM, GATHER, PULL, PIN, GUARD, SPENT }
const LABELS := ["Ready","Raise spike","Gather","Retrieve","Ground","Shield","Release LMB"]
var state := READY
var garden
var source_step
var source_soil := false
var p
var targets := []
var stones := []
var steps := []
var blocks := []
var hand
var charge := 0.0
var previous := false
var aim_point := Vector3.ZERO
var selected
var gather_at := Vector3.ZERO
var dash_time := 0.0
var dash_velocity := Vector3.ZERO
var dash_used := false
var shots := []
var pending := []
var boosted := false
var spring_lock := 0.0

func setup(player, fighters: Array) -> void:
	p = player
	p.combat = self
	targets = fighters
	build_blocks()

func build_blocks() -> void:
	if garden:
		return
	for x in [8.8,10.0,11.2]:
		var block := G.box(self,Vector3(x,1.1,-5),Vector3(1.16,2.2,0.9),"a15132",true)
		for y in [-0.65,0.0,0.65]:
			G.box(block,Vector3(0,y,0),Vector3(1.17,0.07,0.92),"ffc365")
		block.get_child(0).add_to_group("fracture")
		blocks.append(block)

func reset() -> void:
	if not garden:
		for d in targets:
			d.restore()
	elif garden.gob.controlled:
		garden.gob.release(Vector3.ZERO,false)
	if garden and garden.gob.spear.mode in [garden.gob.spear.RECALL,garden.gob.spear.CAPTURED]:
		garden.gob.spear.drop()
	for list in ([stones,blocks,shots] if garden else [steps,stones,blocks,shots]):
		for item in list:
			remove_child(item)
			item.queue_free()
		list.clear()
	build_blocks()
	hand = null
	state = READY
	dash_time = 0
	dash_used = false
	spring_lock = 0
	previous = false
	pending.clear()

func new_stone(at: Vector3, amount: float):
	var rock := Stone.new()
	add_child(rock)
	rock.global_position = at
	rock.resize(amount)
	stones.append(rock)
	return rock

func discard(rock) -> void:
	stones.erase(rock)
	rock.queue_free()

func trace(a: Vector3,b: Vector3,ignore_targets := true) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a,b,1)
	if ignore_targets:
		var ids: Array[RID] = []
		for d in targets:
			ids.append(d.get_rid())
		query.exclude = ids
	return get_world_3d().direct_space_state.intersect_ray(query)

func chest() -> Vector3:
	return p.global_position+Vector3.UP*1.12

func choose() -> void:
	selected = null
	aim_point = p.focus_point
	var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP,p.facing)
	var stick: Vector2 = p.movement_input()
	if not stick.is_zero_approx():
		var intent := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,p.yaw)
		forward = (forward+intent*0.6).normalized()
	var best := INF
	for d in targets:
		if garden and d.hp<=0:
			continue
		var center: Vector3 = d.global_position+Vector3.UP*(0.78 if garden else 1.05)
		var delta_pos := center-chest()
		var distance := delta_pos.length()
		if distance>RANGE or not trace(chest(),center).is_empty():
			continue
		if p.locked:
			if aim_point.distance_to(center)<1.13 and Vector2(aim_point.x-center.x,aim_point.z-center.z).length()<0.5 and aim_point.y>d.global_position.y+0.03:
				selected = d
			continue
		var flat := Vector3(delta_pos.x,0,delta_pos.z).normalized()
		var alignment := forward.dot(flat)
		var view: Vector3 = -p.camera.global_basis.z
		var score := distance+3*(1-alignment)+2*(1-view.dot(delta_pos.normalized()))
		if alignment>0.53 and score<best:
			selected = d
			best = score
			aim_point = center
	if not p.locked and not selected:
		var end := chest()+forward*RANGE
		aim_point = trace(chest(),end).get("position",end)

# Only recall material in the intended corridor or just beyond the focal point.
func eligible():
	var end := chest()+(aim_point-chest()).limit_length(RANGE)
	var best := INF
	var found = null
	for rock in stones:
		if rock == hand or rock.shield:
			continue
		var pos: Vector3 = rock.global_position
		var closest := Geometry3D.get_closest_point_to_segment(pos,chest(),end)
		var dist := pos.distance_to(end)
		if pos.distance_to(chest())>RANGE or (closest.distance_to(pos)>1.20 and dist>3.0):
			continue
		if dist<best and trace(chest(),pos).is_empty():
			best = dist
			found = rock
	return found

func begin_pull() -> void:
	hand = eligible()
	if hand:
		state = PULL
		hand.age = 0
		hand.struck.clear()
		return
	var at := chest()+(aim_point-chest()).limit_length(RANGE)
	var floor_hit := trace(at+Vector3.UP*0.25,at+Vector3.DOWN*30)
	var obstruction := trace(chest(),at)
	if floor_hit.is_empty() or (obstruction and obstruction.position.distance_to(at)>0.03):
		state = SPENT
		return
	gather_at = floor_hit.position
	if garden:
		set_source(floor_hit)
	charge = 0
	hand = new_stone(gather_at,0.1)
	state = GATHER

func set_source(hit: Dictionary) -> void:
	source_step = null
	source_soil = false
	if hit:
		gather_at = hit.position
		source_soil = hit.collider.is_in_group("soil")
		if hit.collider.get_parent() in steps:
			source_step = hit.collider.get_parent()

func mass_at_source(request: float, consume: bool) -> float:
	if not garden:
		return request
	if source_soil:
		return garden.soil.draw_mass(gather_at,request,consume)
	if is_instance_valid(source_step):
		var stock: float = source_step.get_meta("mass")
		var taken := minf(request,stock)
		if consume:
			if taken>=stock-0.00001:
				steps.erase(source_step)
				source_step.get_child(0).collision_layer = 0
				source_step.queue_free()
				source_step = null
			else:
				source_step.set_meta("mass",stock-taken)
				source_step.scale *= pow(1-taken/stock,1.0/3)
		return taken
	return 0

func finish() -> void:
	if garden:
		garden.wind.release_pull()
		garden.gob.spear.redirect(boosted)
	if hand and state==FORM and garden:
		hand.resize(mass_at_source(0.12+0.88*charge,true))
		if hand.mass<=0:
			discard(hand)
			hand = null
			garden.notify("No loose earth",110)
	if hand:
		if state == FORM:
			p.model.throw_time = 0.27
			hand.speed = hand.global_position.direction_to(aim_point)*(13+hand.mass*5)
			if garden:
				hand.powered = 30 if boosted else 15
				hand.speed *= 1.45 if boosted else 1.0
				garden.sound.play_at("swish",chest())
			hand.aim(hand.speed)
			hand.age = 0
		else:
			if hand.carrier:
				hand.carrier.release(hand.speed*0.65,state==PIN)
				hand.carrier = null
			if garden and state in [PIN,GUARD]:
				garden.soil.return_mass(p.global_position if state==GUARD else hand.global_position,hand.mass)
			if state == PULL:
				hand.age = 0
			else:
				discard(hand)
	hand = null
	state = READY
	charge = 0

func command(dt: float, down: bool, alt: bool, ctrl: bool, shift: bool) -> void:
	boosted = shift
	var pressed := down and not previous
	previous = down
	if garden and not ctrl:
		garden.wind.release_pull()
		garden.gob.spear.redirect(shift)
	if not down:
		finish()
		return
	if state in [PULL,GATHER,GUARD,PIN] and (not ctrl or (state==PIN and not alt)):
		finish()
		state = SPENT
		return
	if pressed and not p.traversal.hanging:
		if ctrl:
			if garden and garden.gob.spear.mode==garden.gob.spear.INBOUND and garden.gob.spear.catchable():
				garden.gob.spear.mode = garden.gob.spear.RECALL
				state = SPENT
			elif garden and garden.wind.recall():
				state = SPENT
			elif garden and garden.gob.spear.catchable():
				garden.gob.spear.mode = garden.gob.spear.RECALL
				state = SPENT
			else:
				begin_pull()
		elif alt and p.airborne and garden and garden.wind.mode==garden.wind.HELD:
			garden.wind.toss(shift)
			state = SPENT
		elif alt and not p.airborne:
			if garden:
				set_source(trace(p.global_position+Vector3.UP*0.2,p.global_position+Vector3.DOWN*0.65))
			if garden:
				garden.sound.play_at("dig",chest())
			state = FORM
			hand = new_stone(p.global_position,0.12)
		elif shift and p.airborne and not dash_used:
			dash_velocity = chest().direction_to(aim_point)*21
			dash_time = minf(0.46,chest().distance_to(aim_point)/21+0.05)
			dash_used = true
			p.motion.flight_name = "Dart"
		elif garden and not p.airborne:
			garden.wind.strike(shift)
	if state == FORM:
		charge = minf(1,charge+dt/2)
		hand.resize(mass_at_source(0.12+0.88*charge,false))
		var forward := chest().direction_to(aim_point)
		# Keep the forming spike visible beside the shoulder and on our side of walls.
		var side: Vector3 = p.camera.global_basis.x
		var lift := minf(1,charge*4)
		var origin: Vector3 = p.global_position+Vector3.UP*(0.40+1.13*lift)
		var desired: Vector3 = origin+side*0.88+forward*0.50
		var surface := trace(origin,desired)
		hand.global_position = desired if surface.is_empty() else surface.position+surface.normal*0.05
		hand.aim(aim_point-hand.global_position)
	elif state == GATHER:
		charge = minf(1,charge+dt)
		hand.resize(mass_at_source(0.12+0.88*charge,false))
		hand.global_position = gather_at+Vector3.UP*charge
		if charge>=0.99999:
			hand.resize(mass_at_source(1,true))
			if hand.mass<=0:
				finish()
				state = SPENT
				garden.notify("No loose earth",110)
				return
			state = PULL
	if state == PULL:
		retrieve(dt,alt)
	if state == PIN:
		hand.speed = Vector3.DOWN*16
		var below := trace(hand.global_position,hand.global_position+Vector3.DOWN*(0.35+16*dt))
		if below.is_empty():
			hand.global_position += hand.speed*dt
		if hand.carrier:
			hand.carrier.move_and_collide(hand.speed*dt)
	if state == GUARD:
		var toward := chest().direction_to(aim_point)
		hand.global_position = chest()+toward*1.25
		hand.aim(toward)

func retrieve(dt: float, alt: bool) -> void:
	var at: Vector3 = hand.global_position
	hand.speed = at.direction_to(chest())*9
	var dest := at.move_toward(chest(),9*dt)
	if not trace(at,dest).is_empty():
		finish()
		state = SPENT
		return
	if garden and hand.mass<0.99999 and not alt:
		var gob = garden.gob
		if gob.hp>0 and not hand.struck.has(gob) and dest.distance_to(gob.position+Vector3.UP*0.8)<0.8:
			hand.struck[gob] = true
			gob.impact(hand.speed*0.25,int(hand.mass>=0.75),hand.mass)
	if not hand.carrier and hand.mass>=(0.99999 if garden else CARRY_MASS):
		for d in targets:
			var center: Vector3 = d.global_position+Vector3.UP
			if center.distance_to(dest)<0.94 and d.restraint<=0 and (not garden or d.hp>0):
				hand.carrier = d
				hand.struck[d] = true
				d.controlled = true
				d.velocity = Vector3.ZERO
				break
	if alt:
		state = PIN
		return
	hand.global_position = dest
	if hand.carrier:
		var offset: Vector3 = dest-Vector3.UP-hand.carrier.global_position
		hand.carrier.move_and_collide(offset.limit_length(dt*12))
	if dest.distance_to(chest())<=1.5:
		if hand.carrier:
			hand.carrier.release(Vector3.ZERO,false)
			hand.carrier = null
		hand.form_shield()
		state = GUARD

func embed(at: Vector3, normal: Vector3, amount: float) -> void:
	var depth := 0.4+amount*0.85
	var size := Vector3(depth,0.22+amount*0.14,depth)
	var ledge := G.box(self,at+normal*(0.43*depth if absf(normal.y)<0.6 else 0.1),size,"a56b47",true)
	G.box(ledge,Vector3.UP*size.y*0.48,Vector3(depth+0.01,0.04,depth+0.01),"ffcc64")
	ledge.set_meta("mass",amount)
	steps.append(ledge)

func fracture(body) -> void:
	var block = body.get_parent()
	if not blocks.has(block):
		return
	blocks.erase(block)
	body.collision_layer = 0
	block.queue_free()
	for i in [-1,1]:
		var chip = new_stone(block.global_position+Vector3(i*0.33,0,0.55),0.8)
		chip.speed = Vector3(i*0.35,0,0.4)

func fly(rock, dt: float) -> void:
	rock.age += dt
	if garden:
		rock.powered -= rock.speed.length()*dt
		rock.speed.y -= dt*23*smoothstep(0,4,-rock.powered)
		rock.aim(rock.speed)
	if rock.age>4:
		discard(rock)
		return
	var start: Vector3 = rock.global_position
	var end: Vector3 = start+rock.speed*dt
	var hit := trace(start,end)
	if hit:
		end = hit.position
	for d in targets:
		if rock.struck.has(d) or (garden and d.hp<=0):
			continue
		var center: Vector3 = d.global_position+Vector3.UP
		var near := Geometry3D.get_closest_point_to_segment(center,start,end)
		if Vector2(near.x-center.x,near.z-center.z).length()<0.46+rock.mass*0.23 and absf(near.y-center.y)<1.05:
			rock.struck[d] = true
			var force: Vector3 = rock.speed.normalized()*(0.7+rock.mass*3)+Vector3.UP*rock.mass*2
			if garden:
				d.impact(force,int(rock.mass>=0.75),rock.mass)
			else:
				d.impact(force)
	if hit:
		if hit.collider.is_in_group("fracture"):
			fracture(hit.collider)
		else:
			embed(end,hit.normal,rock.mass)
			if garden:
				garden.sound.play_at("stone",end)
				garden.currents.burst(end,rock.mass+.55)
		discard(rock)
	else:
		rock.global_position = end

# Test-only inbound stones let the player check shield depletion without AI.
func test_shot() -> void:
	var dir := chest().direction_to(aim_point)
	var shot := G.drum(self,chest()+dir*5,0.18,0.15,0.32,"ff522c")
	shot.set_meta("speed",-dir*12)
	shot.set_meta("life",1.0)
	shots.append(shot)

func tick_shots(dt: float) -> void:
	for shot in shots.duplicate():
		shot.position += shot.get_meta("speed")*dt
		shot.set_meta("life",shot.get_meta("life")-dt)
		if state==GUARD and shot.position.distance_to(hand.global_position)<0.88*hand.mass+0.25:
			hand.resize(hand.mass-0.34)
			if hand.mass<=0:
				finish()
				state = SPENT
		elif shot.get_meta("life")>0 and shot.position.distance_to(chest())>0.4:
			continue
		elif garden and shot.position.distance_to(chest())<=0.4:
			garden.damage(1)
		shots.erase(shot)
		shot.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if not p.active:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_T:
		test_shot()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pending.append([event.pressed,event.alt_pressed,event.ctrl_pressed,event.shift_pressed])

func _physics_process(dt: float) -> void:
	if garden and (garden.freeze>0 or not p.active):
		pending.clear()
		return
	spring_lock = maxf(0,spring_lock-dt)
	choose()
	for d in targets:
		d.tick(dt)
	if garden:
		garden.gob.spear.tick(dt)
	for rock in stones.duplicate():
		if rock!=hand:
			fly(rock,dt)
	if not p.active:
		pending.clear()
		if state==FORM:
			state = SPENT
		finish()
		previous = false
		return
	for item in pending:
		command(0,item[0],item[1],item[2],item[3])
	pending.clear()
	command(dt,Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),Input.is_key_pressed(KEY_ALT),
		Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_SHIFT))
	tick_shots(dt)
	if not p.airborne:
		dash_used = false

func dash_contact(body) -> void:
	if body in targets:
		if garden and body.state=="Panic":
			body.power_hit(dash_velocity.normalized())
			rebound()
		elif garden:
			body.impact(dash_velocity*0.54+Vector3.UP*3,2 if garden.wind.mode==garden.wind.HELD else 1)
		else:
			body.impact(dash_velocity*0.54+Vector3.UP*3)
	elif body.is_in_group("fracture"):
		fracture(body)
	dash_time = 0

func spring(request: Dictionary) -> bool:
	if spring_lock>0:
		return false
	var base: Vector3 = p.global_position
	var carried := Vector3.ZERO
	var found := false
	for d in targets:
		if garden:
			continue
		var relative: Vector3 = base-d.global_position
		if relative.y>1.25 and relative.y<2.42 and Vector2(relative.x,relative.z).length()<0.93:
			carried = d.velocity
			found = true
			break
	for rock in stones:
		if rock == hand and state!=PULL:
			continue
		var rel: Vector3 = base-rock.global_position
		if rel.y>=-0.35 and rel.y<=0.85 and Vector2(rel.x,rel.z).length()<0.94:
			carried = rock.speed
			found = true
			break
	if found:
		spring_lock = 0.18
		p.velocity.y = p.motion.takeoff(request.axes,request.yaw,request.focus,request.shift)+maxf(0,carried.y)*0.45
		p.motion.travel += Vector3(carried.x,0,carried.z)*0.55
		p.motion.launch = p.motion.travel
		p.motion.flight_name = "Rebound"
		p.airborne = true
		dash_time = 0
	return found

func rebound() -> void:
	p.velocity.y = 8.5
	p.airborne = true
	p.motion.flight_name = "Rebound"
	dash_used = false
	garden.wind.used = false
	garden.peak = p.position.y
	spring_lock = 0.22

func block(a: Vector3,b: Vector3) -> bool:
	if state!=GUARD or not hand:
		return false
	var near := Geometry3D.get_closest_point_to_segment(hand.position,a,b)
	if near.distance_to(hand.position)>0.88*hand.mass+0.23:
		return false
	hand.resize(hand.mass-0.34)
	garden.sound.play_at("stone",near)
	if hand.mass<=0:
		finish()
		state = SPENT
	return true
