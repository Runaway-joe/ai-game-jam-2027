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
		elbow.rotation.x = 0.55
		G.drum(elbow,Vector3(0,-0.14,0),0.083,0.097,0.265,TEAL)
		G.drum(elbow,Vector3(0,-0.24,0),0.088,0.088,0.05,GOLD)
		G.box(elbow,Vector3(0,-0.337,0),Vector3.ONE*0.143,DARK)

# World-space yaw goals let the feet, chest and eyes turn independently.
func pose(dt: float, velocity: Vector3, goal: float, gaze: float, pitch: float, focus: bool, planted: bool, charge: bool, sprint: bool, air: bool, rise: float, crouch: float, landing: float) -> void:
	rotation.y = rotate_toward(rotation.y,goal,dt*11)
	var offset := wrapf(gaze-rotation.y,-PI,PI) if focus else 0.0
	var chest := clampf(offset*0.46,-0.88,0.88)
	torso.rotation.y = rotate_toward(torso.rotation.y,chest,dt*9)
	head.rotation.y = rotate_toward(head.rotation.y,clampf(offset-torso.rotation.y,-1.22,1.22),dt*14)
	var lean := -0.38 if charge else (-0.18 if planted else -0.045)
	if sprint:
		lean = -0.30
	lean -= crouch*0.49 + landing*0.18
	torso.rotation.x = move_toward(torso.rotation.x,lean,dt*3)
	head.rotation.x = move_toward(head.rotation.x,(pitch if focus else 0.0)-torso.rotation.x,dt*5)
	var speed := velocity.length()
	stride = move_toward(stride, 0.0 if air else minf(1,speed/4),dt*7)
	stance = move_toward(stance,float(planted),dt*6)
	phase = fmod(phase + dt * minf(17.0, 5.0+speed*1.35),TAU)
	var local := velocity.normalized().rotated(Vector3.UP,-rotation.y)
	position.y = -0.062*stance - 0.085*stride*absf(sin(phase))
	position.y -= 0.423*crouch + 0.16*landing*(1.0-crouch)
	torso.rotation.z = -local.x*0.22 if air else sin(phase)*stride*0.035
	for i in 2:
		var sign_side := 2*i-1
		var step := sin(phase)*sign_side*stride
		var lift := maxf(0,cos(phase)*sign_side)*stride
		legs[i].position.x = sign_side*(0.135+0.052*stance)
		# Two equal leg segments, bent to keep the supporting foot on the floor.
		var reach := Vector3(local.x*step*0.31, -0.783-position.y+lift*0.18,local.z*step*0.31)
		reach.x += sign_side*stance*0.075
		var bend := acos(clampf(reach.length()/0.783,0,1))
		legs[i].rotation.x = bend + asin(clampf(-reach.z/reach.length(),-1,1))
		legs[i].rotation.z = atan2(reach.x,-reach.y)
		knees[i].rotation.x = -2*bend
		if air:
			legs[i].rotation.x = 0.56 + sign_side*0.43 + clampf(rise*0.025,-0.23,0.23)
			legs[i].rotation.z = sign_side*0.14
			knees[i].rotation.x = -0.91
		boots[i].basis = knees[i].basis.inverse()*legs[i].basis.inverse()
		arms[i].rotation.z = sign_side*(0.12+stance*0.13)
		arms[i].rotation.x = -0.22 + stance*0.48 + (0.7 if focus else 0.0) - step*(0.95 if sprint else 0.55)
		if air:
			arms[i].rotation.z = sign_side*0.92

func hold_edge(height: float) -> void:
	rotation.y = get_parent().facing
	torso.rotation.x = 0
	torso.rotation.y = 0
	position.y = 0
	for i in 2:
		arms[i].rotation = Vector3(PI/2+atan2(height-1.425,0.45)-0.28,0,0)
		legs[i].rotation.x = 0.84
		knees[i].rotation.x = -1.25
		boots[i].basis = knees[i].basis.inverse()*legs[i].basis.inverse()

func kick(weight: float) -> void:
	legs[0].rotation.x += weight*0.68
	knees[0].rotation.x *= 1.0-weight
	arms[1].rotation.z += weight*0.42
