extends Node3D

const G = preload("res://shapes.gd")
const DARK := "172639"
const TEAL := "088686"
const LIGHT := "d4ede2"
const GOLD := "ffae3a"
var torso: Node3D
var head: Node3D
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var boots: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
var stride := 0.0
var stance := 0.0

func _ready() -> void:
	G.drum(self, Vector3(0,0.89,0), 0.19,0.22,0.19,DARK)
	G.drum(self, Vector3(0,0.97,0), 0.225,0.225,0.055,GOLD)
	torso = G.pivot(self,Vector3(0,1,0))
	G.drum(torso,Vector3(0,0.24,0),0.2,0.305,0.48,TEAL,8).scale.z = 0.72
	G.drum(torso,Vector3(0,0.49,0),0.25,0.15,0.12,DARK)
	G.drum(torso,Vector3(0,0.54,0),0.21,0.2,0.08,GOLD)
	G.box(torso,Vector3(0,0.28,0.19),Vector3(0.13,0.13,0.025),LIGHT).rotation.z = PI/4
	head = G.pivot(torso, Vector3(0,0.59,0))
	G.drum(head, Vector3(0,0.12,0),0.15,0.17,0.29,LIGHT)
	G.box(head,Vector3(0,0.128,-0.13),Vector3(0.276,0.103,0.116),DARK)
	G.box(head,Vector3(0,0.13,-0.192),Vector3(0.19,0.035,0.01),GOLD)
	G.box(head,Vector3(0,0.23,-0.018),Vector3(0.065,0.094,0.34),TEAL)
	for side in [-1,1]:
		var hip := G.pivot(self,Vector3(side*0.135,0.86,0))
		legs.append(hip)
		G.drum(hip,Vector3(0,-0.19,0),0.089,0.113,0.39,DARK)
		var knee := G.pivot(hip,Vector3(0,-0.38,0))
		knees.append(knee)
		G.drum(knee,Vector3(0,-0.185,0),0.073,0.096,0.37,TEAL)
		var boot := G.pivot(knee,Vector3(0,-0.403,0))
		boots.append(boot)
		G.box(boot,Vector3(0,0,-0.05),Vector3(0.167,0.154,0.29),DARK)
		G.box(boot,Vector3(0,0.012,-0.18),Vector3(0.164,0.074,0.045),LIGHT)
		var arm := G.pivot(torso,Vector3(side*0.315,0.425,0))
		arms.append(arm)
		G.drum(arm,Vector3(0,-0.114,0),0.078,0.105,0.32,DARK)
		G.drum(arm,Vector3.ZERO,0.123,0.09,0.16,LIGHT)
		var elbow := G.pivot(arm,Vector3(0,-0.27,0))
		elbows.append(elbow)
		elbow.rotation.x = 0.55
		G.drum(elbow,Vector3(0,-0.14,0),0.083,0.097,0.265,TEAL)
		G.drum(elbow,Vector3(0,-0.24,0),0.088,0.088,0.05,GOLD)
		G.box(elbow,Vector3(0,-0.337,0),Vector3.ONE*0.143,DARK)

# Visual state only. Gameplay still owns heading, contact, launch and aim.
var throw_time := 0.0
var clock := 0.0
var previous := Vector3.ZERO
var acceleration := Vector3.ZERO
var impact := 0.0
var floor_offset := [0.0,0.0]
var travel_direction := Vector3.FORWARD
var air_mix := 0.0
var dart_mix := 0.0

func reset_animation() -> void:
	previous = Vector3.ZERO
	travel_direction = Vector3.FORWARD
	acceleration = Vector3.ZERO
	floor_offset = [0.0,0.0]
	phase = 0
	stride = 0
	stance = 0
	impact = 0
	air_mix = 0
	dart_mix = 0
	throw_time = 0
	position = Vector3.ZERO
	torso.rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	for i in 2:
		arms[i].rotation = Vector3.ZERO
		elbows[i].rotation.x = 0.55

func ground_height(offset: Vector3, depth: float) -> float:
	var origin: Vector3 = get_parent().global_position + basis*offset
	var query := PhysicsRayQueryParameters3D.create(origin+Vector3.UP*0.24,
		origin-Vector3.UP*depth,1,[get_parent().get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y<0.65:
		return -depth
	return hit.position.y-origin.y

# Analytic two-link leg. Align local -Y with the ankle and bend toward the toes.
func leg_ik(i: int, ankle: Vector3, toe: float, yaw: float) -> void:
	var delta := ankle-legs[i].position
	var distance := clampf(delta.length(),0.08,0.783)
	var up := -delta.normalized()
	var forward := Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var right := forward.cross(up).normalized()
	var thigh := acos(clampf((0.38*0.38+distance*distance-0.403*0.403)/(0.76*distance),-1,1))
	var bend := acos(clampf((distance*distance-0.38*0.38-0.403*0.403)/(2*0.38*0.403),-1,1))
	legs[i].basis = Basis(right,up,right.cross(up))*Basis(Vector3.RIGHT,thigh)
	knees[i].rotation.x = -bend
	boots[i].basis = (legs[i].basis*knees[i].basis).transposed()*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,toe)

func pose(dt: float, velocity: Vector3, goal: float, gaze: float, pitch: float, focus: bool, planted: bool, charge: bool, sprint: bool, air: bool, rise: float, crouch: float, landing: float) -> void:
	var p = get_parent()
	var c = p.combat
	clock += dt
	throw_time = maxf(0,throw_time-dt)
	var cast := smoothstep(0.0,0.21,throw_time)
	var dart: bool = air and c != null and c.dash_time>0
	dart_mix = move_toward(dart_mix,float(dart),dt*12)
	air_mix = move_toward(air_mix,float(air),dt*14)
	var kick: float = p.traversal.kick_pose/0.16 if air else 0.0
	var speed := velocity.length()
	var run := smoothstep(4.0,8.0,speed)
	var offset := wrapf(goal-rotation.y,-PI,PI)
	rotation.y = rotate_toward(rotation.y,goal,dt*11)
	var local := velocity.normalized().rotated(Vector3.UP,-rotation.y)
	if speed>0.05:
		travel_direction = local
	var accel := ((velocity-previous)/maxf(dt,0.001)).limit_length(42)
	previous = velocity
	acceleration = acceleration.lerp(Vector3.ZERO if air or landing>0 else accel,1-exp(-dt*10))
	var weight := acceleration.rotated(Vector3.UP,-rotation.y)/42
	impact = lerpf(impact,landing,1-exp(-dt*25))
	stance = move_toward(stance,float(planted),dt*7)
	stride = move_toward(stride,0 if air else minf(1,speed/1.7),dt*10)
	# Each foot bears weight for a fixed travel distance, then swings past the hip.
	var span := lerpf(0.25,0.43,run)*(1-0.23*stance)
	var support := lerpf(0.55,0.32,run)
	if not air:
		phase = fposmod(phase+dt*minf(3.5,speed*support/(2*span)),1.0)
	var wave := cos(TAU*(phase-support*0.5))*stride
	var bounce := -cos(TAU*(phase*2-support))*stride
	var breath := sin(clock*2.5)*(1-stride)*(1-air_mix)
	var anticipate := 0.0
	if air and rise<0:
		var depth := clampf(-rise*0.14,0.4,2.6)
		anticipate = smoothstep(-depth,0.0,ground_height(Vector3.ZERO,depth))
	var settle := maxf(impact,anticipate*0.38)
	position.x = -0.034*wave*(1-run*0.5)-weight.x*0.036
	position.y = -0.018+breath*0.009-0.067*stance-0.397*crouch
	position.y -= (0.064+0.062*run)*stride+0.036*bounce
	position.y -= (0.22*settle+0.06*weight.length())*(1-crouch)
	var look := wrapf(gaze-rotation.y,-PI,PI) if focus else 0.0
	var twist := clampf(look*0.46,-0.88,0.88)+cos(TAU*phase)*stride*(0.13+0.13*run)
	var lean := -0.05-0.16*stance-0.48*crouch-0.33*settle+weight.z*0.29
	if charge:
		lean -= 0.26
	elif sprint:
		lean -= 0.31*run
	var bank := -weight.x*0.26+wave*0.055-clampf(offset,-1,1)*stride*0.09
	if air:
		lean = -0.14-clampf(rise*0.021,-0.12,0.19)-0.31*anticipate
		lean = lerpf(lean,-1.04+clampf(rise/24,-0.36,0.56),dart_mix)
		bank = -local.x*0.26+kick*0.22
		twist += kick*0.32-dart_mix*0.18
	if c:
		match c.state:
			c.FORM: twist -= 0.52*c.charge
			c.GATHER: lean -= 0.28*(1-c.charge)
			c.PULL: lean += 0.23
			c.PIN: lean -= 0.36
			c.GUARD: lean -= 0.14
	twist += cast*0.52
	lean -= cast*0.26
	torso.rotation = torso.rotation.lerp(Vector3(lean,twist,bank),1-exp(-dt*16))
	head.rotation.y = rotate_toward(head.rotation.y,clampf(look-torso.rotation.y,-1.22,1.22),dt*14)
	head.rotation.x = move_toward(head.rotation.x,clampf((pitch if focus else 0.0)-torso.rotation.x,-0.65,0.85),dt*7)
	head.rotation.z = -torso.rotation.z*0.65
	for i in 2:
		var side := float(2*i-1)
		var t := fposmod(phase+0.5*i,1)
		var swing := clampf((t-support)/(1-support),0,1)
		var step := 1-2*t/support if t<support else -cos(PI*swing)
		var lift := sin(PI*swing)*stride
		var reach := travel_direction*step*span*stride
		reach.x = clampf(reach.x,-0.105,0.105)
		var hip_x := side*(0.135+0.045*stance)
		legs[i].position = Vector3(hip_x,0.86,-side*step*stride*0.036)
		var foot := Vector3(hip_x+side*stance*0.07,0,0)+reach
		var floor_y := 0.0
		if not air:
			floor_y = clampf(ground_height(foot,0.22),-0.09,0.2)
		floor_offset[i] = move_toward(floor_offset[i],floor_y,dt*2.8)
		foot.y = 0.077+floor_offset[i]+lift*(0.15+0.16*run)
		foot -= position
		var toe := -lift*(0.32+0.56*run)*(1-swing)
		var flying := Vector3(hip_x+side*0.09,0.23+side*0.09,-side*0.25)
		flying.z += dart_mix*0.42+clampf(-rise*0.016,-0.1,0.18)
		flying = flying.lerp(Vector3(hip_x*1.3,0.11,-0.08),anticipate)
		if kick>0 and i==0:
			var normal: Vector3 = p.traversal.blocked_normal.rotated(Vector3.UP,-rotation.y)
			var extension := sin(PI*pow(kick,1.5))
			flying = flying.lerp(Vector3(hip_x,0.47,0)-normal*(0.29+extension*0.36),smoothstep(0,0.34,kick))
		leg_ik(i,foot.lerp(flying,air_mix),lerpf(toe,-0.39*dart_mix,air_mix),-side*(0.08+stance*0.13))
		animate_arm(i,dt,side,step*stride,run,focus,air,anticipate,kick,cast,c)

func animate_arm(i: int,dt: float,side: float,step: float,run: float,focus: bool,air: bool,anticipate: float,kick: float,cast: float,c) -> void:
	var swing := -step*(0.64+0.45*run)
	var arm := Vector3(-0.22+0.4*stance+swing,0,side*(0.12+0.14*stance+impact*0.48))
	var bend := 0.43+run*0.92+0.19*swing
	if get_parent().crouching:
		arm.z += side*0.3
		bend += 0.55
	if focus:
		arm.x = 0.34+swing*0.4
		bend = 1.03
	if air:
		arm = Vector3(0.08-side*0.4,0,side*(1.04-anticipate*0.46))
		arm = arm.lerp(Vector3(2.45 if i==1 else -0.58,0,side*0.14),dart_mix)
		arm.x += side*kick*0.91
		bend = 0.52-0.36*dart_mix
	if c:
		match c.state:
			c.FORM:
				arm = Vector3(0.72+0.82*c.charge,0,0.86) if i==1 else Vector3(0.82,0,-0.32)
				bend = 1.08 if i==1 else 0.39
			c.GATHER:
				arm = Vector3(0.52+c.charge,0,side*0.41)
				bend = 0.34
			c.PULL:
				arm = Vector3(1.32,0,-0.22) if i==0 else Vector3(-0.16,0,0.45)
				bend = 0.31 if i==0 else 1.54
			c.PIN:
				arm = Vector3(1.0,0,side*0.41)
				bend = 0.15
			c.GUARD:
				arm = Vector3(1.25,0,side*0.18)
				bend = 0.83
	if cast>0:
		arm = arm.lerp(Vector3(2.05,0,0.17) if i==1 else Vector3(-0.53,0,-0.71),cast)
		bend = lerpf(bend,0.09,cast)
	var blend := 1-exp(-dt*23)
	arms[i].rotation = arms[i].rotation.lerp(arm,blend)
	elbows[i].rotation.x = lerpf(elbows[i].rotation.x,bend,blend)

func hold_edge(height: float) -> void:
	rotation.y = get_parent().facing
	var climb := smoothstep(0.0,1.5,1.68-height)
	torso.rotation = Vector3(-0.38*climb,0,0)
	position = Vector3.ZERO
	for i in 2:
		arms[i].rotation = Vector3(PI/2+atan2(height-1.425,0.45)-0.28,0,0)
		elbows[i].rotation.x = 0.55+0.51*climb
		legs[i].rotation = Vector3(0.84+climb*(0.63 if i==1 else -0.48),0,0)
		knees[i].rotation.x = -1.25
		boots[i].basis = (legs[i].basis*knees[i].basis).transposed()
