extends Node3D
const G = preload("res://shapes.gd")
const U = Vector3.UP
const SEA = "067e88"
const IVORY = "fff3d6"
const SUN = "e7ad50"
const NAVY = "223047"
var tails := []
var hems := []
var time := 0.0
var lift := 0.0

func dress(body) -> void:
	var face = body.head
	G.oval(face,U*.104,Vector3(.328,.362,.32),"e3a072")
	G.oval(face,Vector3(0,.203,.022),Vector3(.392,.314,.382),"e8e9fa")
	G.drum(face,Vector3(0,.085,-.154),.023,0,.056,"d18865",5)
	G.box(face,Vector3(0,.035,-.145),Vector3(.062,.008,.012),"833f42")
	for i in 13:
		var a := i*2.4
		var dir := Vector3(sin(a),.28+sin(i*7)*.41,cos(a))
		dir.z = dir.z*.56+.72
		var lock := G.drum(face,U*(.218+.064*cos(i))+Vector3(sin(a)*.109,0,.04)+dir*.078,.107,0,.286,["fffdf4","d9dff3","f7f6ff"][i%3],5)
		lock.quaternion = Quaternion(U,dir.normalized())
	var chest = body.torso
	G.drum(chest,U*.24,.204,.298,.463,IVORY).scale.z = .77
	G.drum(chest,U*.044,.216,.219,.092,"673d32")
	G.drum(chest,U*.49,.293,.183,.158,SEA).scale.z = .83
	G.drum(chest,U*.554,.212,.193,.065,"11a2a4")
	G.box(chest,Vector3(0,.27,.198),Vector3(.142,.142,.022),SUN).rotation.z = PI/4
	G.box(chest,Vector3(0,.27,.215),Vector3(.087,.087,.022),SEA).rotation.z = PI/4
	for i in 2:
		var side := i*2-1
		var eye := Vector3(side*.065,.114,-.146)
		G.oval(face,eye,Vector3(.072,.047,.023),"fff8df")
		G.oval(face,eye+Vector3.FORWARD*.01,Vector3(.033,.047,.02),"15566b")
		G.box(face,eye+U*.035,Vector3(.078,.014,.021),NAVY).rotation.z = side*.19
		G.oval(face,Vector3(side*.16,.097,0),Vector3(.064,.099,.065),"efad76")
		for j in 3:
			var fringe := G.drum(face,Vector3(side*(.038+j*.055),.21-j*.02,-.136+j*.017),.074,.002,.191+j*.022,IVORY if j==0 else "e4e9ff",5)
			fringe.rotation = Vector3(-.21,0,PI+side*.43)
		var shoulder = body.arms[i]
		G.oval(shoulder,Vector3.ZERO,Vector3(.284,.237,.287) if i else Vector3(.228,.21,.23),SEA if i else IVORY)
		if i:
			G.drum(shoulder,-U*.044,.16,.154,.042,SUN,8)
			G.drum(shoulder,U*.024,.161,.104,.117,NAVY,8)
		var elbow = body.elbows[i]
		G.drum(elbow,-U*.134,.09,.115,.211,NAVY,8)
		G.drum(elbow,-U*.051,.114,.122,.045,SUN,8)
		G.box(elbow,Vector3(side*.104,-.124,0),Vector3(.022,.105,.105),SUN).rotation.x = PI/4
		G.box(elbow,Vector3(side*.119,-.124,0),Vector3(.021,.074,.074),"30ddd0").rotation.x = PI/4
		for j in 4:
			G.oval(elbow,Vector3(-side*.054,-.374,j*.033-.05),Vector3(.096,.093,.046),"bd8057")
		G.oval(elbow,Vector3(-side*.054,-.329,-.061),Vector3(.069,.06,.08),"b9784c")
		G.drum(body.knees[i],-U*.233,.085,.107,.277,NAVY)
		G.drum(body.knees[i],-U*.11,.109,.111,.043,SUN)
		G.oval(body.knees[i],Vector3(0,-.038,-.074),Vector3(.165,.196,.082),IVORY)
		G.oval(body.boots[i],Vector3(0,.012,-.076),Vector3(.191,.153,.298),"724034")
		var hem := G.pivot(chest,Vector3(side*.133,-.003,.132))
		hems.append(hem)
		G.drum(hem,-U*.18,.159,.11,.414,IVORY,6).scale.z = .35
		G.drum(hem,-U*.37,.164,.159,.039,SUN,6).scale.z = .36
		var joint := G.pivot(chest,Vector3(side*.069,.49,.174))
		var chain := []
		for j in 6-i:
			chain.append(joint)
			G.box(joint,Vector3.BACK*.071,Vector3(.118-.008*j,.021,.158),SUN if j==4-i else SEA)
			joint = G.pivot(joint,Vector3.BACK*.139)
		tails.append(chain)

func wave(dt: float, speed: float, air: bool) -> void:
	time += dt
	lift = lerpf(lift,clampf(speed*.102+(.34 if air else 0.),0,1),1-exp(-8*dt))
	for i in 2:
		var side := i*2-1
		hems[i].rotation = Vector3(-.29-lift*.85,0,side*.17)
		for j in tails[i].size():
			var joint = tails[i][j]
			var pulse := sin(time*(3+lift*6)-j*1.23+i)
			joint.rotation.x = (1.12-lift*1.03 if j==0 else .0)+pulse*.132
			joint.rotation.y = side*.31 if j==0 else sin(time*4-j+i)*.107
			joint.rotation.z = pulse*.08
