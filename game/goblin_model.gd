extends Node3D
const G = preload("res://shapes.gd")
const U = Vector3.UP
var left: Node3D
var right: Node3D
var torso: Node3D
var head: Node3D
var legs := []
var arms := []
var brows := []
var ears := []
var jaw: Node3D
var phase := 0.0
var roll := 0.0

func _ready() -> void:
	torso = G.pivot(self,U*0.43)
	G.drum(torso,U*0.14,0.235,0.165,0.42,"733438",7)
	G.drum(torso,U*0.045,0.236,0.22,0.09,"412738")
	G.box(torso,Vector3(0,0.05,-0.227),Vector3(0.095,0.075,0.02),"f5ac45")
	G.drum(torso,U*0.34,0.245,0.19,0.12,"d8582f",8)
	head = G.pivot(torso,Vector3(0,0.54,-0.085))
	G.drum(head,Vector3.ZERO,0.24,0.295,0.32,"86b94d",8)
	G.drum(head,U*0.16,0.295,0.21,0.11,"a0ce53",8)
	G.drum(head,U*0.24,0.075,0.05,0.09,"e98a35",6)
	G.drum(head,U*0.335,0.09,0.01,0.14,"512337",6).rotation.x = 0.5
	jaw = G.box(head,Vector3(0,-0.095,-0.228),Vector3(0.32,0.07,0.046),"3d2332")
	G.drum(head,Vector3(0,-0.044,-0.306),0.072,0.009,0.16,"68a142",5).rotation.x = -1.92
	for side in [-1,1]:
		var ear := G.drum(head,Vector3(side*0.352,0.068,0),0.123,0.002,0.32,"91ca4e",5)
		ears.append(ear)
		ear.rotation.z = -side*1.12
		G.drum(ear,Vector3(0,-0.018,-0.048),0.081,0,0.242,"cf7949",4)
		G.box(head,Vector3(side*0.109,0.033,-0.25),Vector3(0.122,0.086,0.032),"ffe069").rotation.z = side*0.18
		G.box(head,Vector3(side*0.1,0.032,-0.271),Vector3(0.024,0.063,0.012),"301d29")
		var brow := G.box(head,Vector3(side*0.108,0.09,-0.259),Vector3(0.173,0.042,0.04),"263634")
		brows.append(brow)
		G.oval(head,Vector3(side*.079,.047,-.285),Vector3.ONE*.016,"fff7ce")
		G.drum(head,Vector3(side*.052,-.076,-.264),0,.018,.048,"ffe8b6",5)
		G.drum(ear,Vector3(0,-.064,-.075),.086,.085,.026,"e0a247",8)
		G.drum(head,Vector3(side*0.117,-0.093,-0.265),0.026,0,0.104,"fff1c5",5)
		var leg := G.pivot(torso,Vector3(side*0.124,0,0))
		legs.append(leg)
		G.drum(leg,-U*0.19,0.061,0.097,0.35,"669846")
		G.box(leg,Vector3(0,-0.35,-0.043),Vector3(0.156,0.14,0.23),"452932")
		var arm := G.pivot(torso,Vector3(side*0.224,0.28,0))
		arms.append(arm)
		G.drum(arm,-U*0.16,0.065,0.083,0.34,"81bd4b")
		G.drum(arm,-U*0.245,0.08,0.08,0.086,"4d3230")
		var hand := G.pivot(arm,-U*0.33)
		G.oval(hand,Vector3.ZERO,Vector3(.158,.16,.174),"88b950")
		for digit in 3:
			G.oval(hand,Vector3(-side*.045,-.042,digit*.039-.04),Vector3(.103,.091,.051),"97c555")
		G.oval(arm,Vector3.ZERO,Vector3(.191,.188,.196),"905033")
		G.drum(leg,-U*.32,.085,.091,.027,"c58946",8)
		if side>0:
			right = hand
		else:
			left = hand

		G.drum(leg,-U*.285,.08,.092,.095,"875337")
		G.drum(arm,-U*.028,.112,.092,.093,"985431" if side>0 else "48263a")
		G.drum(arm,-U*.073,.118,.113,.031,"efa637")
	G.oval(head,Vector3(0,.164,.054),Vector3(.63,.348,.583),"703c2e")
	G.drum(head,U*.147,.318,.309,.049,"512737",10)
	for j in 7:
		var a := j*.37-1.11
		var stitch := G.box(head,Vector3(sin(a)*.315,.154,-cos(a)*.315),Vector3(.015,.03,.012),"ce8c49")
		stitch.rotation = Vector3(0,-a,.35)
	G.box(torso,Vector3(0,.205,-.197),Vector3(.081,.379,.048),"402432").rotation.z = .83
	G.enamel(self)

func animate(g,dt: float) -> void:
	var speed: float = g.velocity.slide(U).length()
	phase += dt*(3+speed*2)
	var stride := sin(phase)*minf(speed*0.16,0.86)
	rotation.y = lerp_angle(rotation.y,atan2(-g.heading.x,-g.heading.z),minf(1,dt*18))
	var prone: bool = g.hp==0 or g.knocked
	var panic: bool = g.state=="Panic"
	var stab: bool = g.state=="Stab"
	var windup: bool = g.state in ["Lunge","Thrust","Throw"]
	var dodge: bool = g.state=="Dodge"
	var scared: bool = panic or g.state=="Flee"
	jaw.scale.y = 2.1 if scared else (.28 if prone else 1.0)
	for i in 2:
		var side := i*2-1
		brows[i].rotation.z = side*(-.51 if scared else .51 if windup else .06 if g.recovery>0 else .29)
		ears[i].rotation.z = -side*(1.74 if scared or prone else 1.09+stride*.22)
	var height := 0.43+absf(stride)*0.063+sin(phase)*0.012
	if g.thrown:
		roll -= dt*11
	elif dodge:
		roll = -TAU*(1-g.time/0.31)
	else:
		roll = lerp_angle(roll,1.55 if prone else 0.0,minf(1,dt*17))
	torso.position.y = lerpf(torso.position.y,0.24 if prone else (0.57 if dodge else height),minf(1,dt*17))
	torso.rotation = Vector3(roll+(-0.32 if stab else 0.22 if windup else -speed*0.025),0,g.tilt*0.92+g.flash*1.6)
	head.rotation.x = 0.68 if panic else (0.2 if windup else sin(phase)*0.05)
	head.rotation.y = sin(phase*0.8)*0.5 if g.state=="Idle" else 0.0
	for i in 2:
		var signum := 1 if i else -1
		legs[i].rotation.x = 1.28 if dodge else stride*signum
		var angle := 0.88-stride*0.38*signum
		if panic or g.state=="Triumph":
			angle = 2.6+sin(phase*3)*0.42*signum
		elif i==1:
			angle = 1.57 if stab else (2.75 if g.state=="Throw" else 0.05 if windup else angle)
		arms[i].rotation = Vector3(angle,0,signum*0.34)
	left.global_basis = global_basis
