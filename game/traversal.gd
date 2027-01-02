extends RefCounted

const REACH := 0.79
const SEPARATION := 1.18
const RELEASE := 0.14
var hanging := false
var climbing := false
var grace := 0.0
var lockout := 0.0
var ledge := Vector3.ZERO
var normal := Vector3.ZERO
var blocked_normal := Vector3.ZERO
var last_wall := Vector3.ZERO
var available := false
var kick_pose := 0.0

func ray(p, start: Vector3, end: Vector3) -> Dictionary:
	return p.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(start,end,1))

# A wall must be near the feet or torso. Prefer the closest valid plane.
func sense(p) -> Dictionary:
	var pos: Vector3 = p.global_position
	if blocked_normal.dot(pos-last_wall) > SEPARATION:
		blocked_normal = Vector3.ZERO
	var best := {}
	var distance := REACH+0.01
	for i in 12:
		var toward := Vector3.FORWARD.rotated(Vector3.UP,TAU*i/12)
		for h in [0.32,1.08]:
			var from: Vector3 = pos+Vector3.UP*h
			var hit := ray(p,from,from+toward*REACH)
			if hit.is_empty() or hit.collider.is_in_group("training_dummy") or hit.collider is CharacterBody3D:
				continue
			var n: Vector3 = hit.normal
			if absf(n.y)>0.05 or n.dot(blocked_normal)>0.97:
				continue
			var d := from.distance_to(hit.position)
			if d<distance:
				distance = d
				best = hit
	return best

func grab(p, hit: Dictionary) -> bool:
	var pos: Vector3 = p.global_position
	var n: Vector3 = hit.normal
	var edge := pos - n*n.dot(pos-hit.position)
	var inside := edge-n*0.12
	var top := ray(p,inside+Vector3.UP*2.13,inside+Vector3.UP*1.76)
	if top.is_empty() or top.collider != hit.collider or top.normal.y<0.98:
		return false
	edge.y = top.position.y
	var hang := edge+n*0.45-Vector3.UP*1.91
	if hang.y < 0 or p.test_move(p.global_transform,hang-pos):
		return false
	# Reserve headroom and a clear path onto the platform.
	var above := edge+n*0.45+Vector3.UP*0.05
	var check: Transform3D = p.global_transform
	check.origin = hang
	if p.test_move(check,above-hang):
		return false
	check.origin = above
	if p.test_move(check,-n*0.98):
		return false
	normal = n
	ledge = edge
	p.global_position = hang
	p.velocity = Vector3.ZERO
	p.motion.travel = Vector3.ZERO
	p.motion.launch = Vector3.ZERO
	p.motion.carry = 0
	hanging = true
	grace = RELEASE
	return true

func push_off(p, n: Vector3, request: Dictionary) -> void:
	if p.combat:
		p.combat.dash_time = 0
		p.combat.dash_used = false
		if p.combat.garden:
			p.combat.garden.wind.used = false
	var stick: Vector2 = request.axes.limit_length()
	var wish := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,request.yaw)
	var outward := wish.dot(n)
	var boost: bool = request.shift
	var side: Vector3 = p.motion.travel.slide(n)*0.85 + wish.slide(n)*(7 if boost else 4.8)
	var impulse := n*(4.4+outward*2.45)*(1.35 if boost else 1.0)
	p.motion.travel = (side+impulse).limit_length(12)
	p.motion.launch = p.motion.travel
	p.motion.boosted = boost
	p.motion.flight_name = "Wall leap" if boost else "Wall kick"
	p.velocity.y = (10.0 if boost else 7.6)-outward*1.15
	blocked_normal = n
	last_wall = p.global_position
	last_wall.y = 0
	var contact := ray(p,p.global_position+Vector3.UP*0.32,p.global_position+Vector3.UP*0.32-n*REACH)
	if not contact.is_empty():
		last_wall = contact.position
	hanging = false
	lockout = 0.28
	kick_pose = 0.16
	available = false

# Returns true while traversal owns the body. A release can still become a
# boosted push-off until the short grip window expires.
func tick(p, dt: float, grip: bool, wish: Vector3, request: Dictionary) -> bool:
	lockout = maxf(0,lockout-dt)
	kick_pose = maxf(0,kick_pose-dt)
	available = false
	if not p.airborne:
		blocked_normal = Vector3.ZERO
		return false
	if climbing:
		var up: Vector3 = ledge+normal*0.45+Vector3.UP*0.05
		var dest := up-normal*0.98
		var goal := up if p.global_position.y < up.y-0.001 else dest
		var step: Vector3 = p.global_position.move_toward(goal,dt*5.4)-p.global_position
		if p.move_and_collide(step) or p.global_position.distance_to(dest)<0.001:
			climbing = false
			hanging = false
			lockout = 0.28
			p.motion.flight_name = "Settle"
		return true
	if hanging:
		grace = RELEASE if grip else grace-dt
		if not request.is_empty():
			push_off(p,normal,request)
			return false
		if grace<=0:
			hanging = false
			lockout = 0.35
			p.motion.flight_name = "Drop"
			return false
		if grip and wish.dot(-normal)>0.55:
			climbing = true
		return true
	var wall := sense(p)
	if wall.is_empty():
		return false
	available = true
	if not request.is_empty():
		push_off(p,wall.normal,request)
	elif grip and lockout<=0 and grab(p,wall):
		return true
	return false
