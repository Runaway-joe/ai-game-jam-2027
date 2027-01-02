extends SceneTree
const DT = 1.0/60
var checks := 0
var failures := 0
var level
var g
var p
var s
var c
var w

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",msg)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	level = load("res://garden.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	c = level.combat
	p = c.p
	g = level.gob
	s = g.spear
	w = level.wind
	for i in 10:
		await physics_frame
	check(g.state=="Patrol" and g.position.x>1,"starts patrolling")
	check(g.hp==3 and level.hp==3,"three HP each")
	p.position = Vector3(1,0,4)
	for i in 140:
		await physics_frame
		if level.hp<3:
			break
	check(level.hp==2 and g.recovery>0,"chase, stab and recovery")
	check(level.effects.stains.size()==1,"one stain")
	g.respawn()
	p.position = Vector3(1,0,5)
	g.alert = true
	for i in 100:
		g.decide(DT)
	check(g.state=="Chase","stationary target never triggers throw")
	p.position = Vector3(1,2.45,-4.11)
	g.position = Vector3(1,0,-1)
	for i in 45:
		g.decide(DT)
	check(g.state=="Chase","perch grace period")
	for i in 36:
		g.decide(DT)
	check(g.state=="Throw","visible stationary player on high ledge")
	g.act(.5)
	check(s.mode==s.INBOUND,"throws uphill")
	g.respawn()
	p.position = Vector3(1,0,5)
	g.alert = true
	g.decide(DT)
	for i in 50:
		p.position.z += 0.046
		g.decide(DT)
	check(g.state=="Chase","short escape")
	for i in 27:
		p.position.z += 0.046
		g.decide(DT)
	check(g.state=="Throw","sustained escape")
	g.act(0.5)
	check(s.mode==s.INBOUND,"spear in flight")
	c.aim_point = g.position+Vector3.UP
	c.command(DT,true,false,true,false)
	for i in 32:
		s.tick(DT)
	check(s.mode==s.CAPTURED and level.hp==2,"safe interception")
	c.command(DT,false,false,true,true)
	check(s.mode==s.OUTBOUND and s.powered==24,"boosted redirect")
	for i in 30:
		s.tick(DT)
	check(g.hp==2 and s.mode==s.REST,"return spear damages once")
	g.respawn()
	for i in 4:
		g.impact(Vector3.ZERO,0,0.12)
	check(g.hp==3 and not g.knocked and g.tilt>0.8,"jab accumulation")
	g.impact(Vector3.ZERO,0,0.12)
	check(g.knocked and g.recovery>=1,"tips over")
	for i in 59:
		g.tick(DT)
	check(g.knocked,"full second down")
	for i in 3:
		g.tick(DT)
	check(not g.knocked,"regains footing")
	s.drop()
	s.position = g.position+Vector3.RIGHT*4
	p.position = g.position+Vector3.BACK*1.6
	g.tick(DT)
	check(g.state=="Dodge","evades proximity")
	g.impact(Vector3.ZERO,0,0.2)
	check(g.state=="Recover","jab breaks dodge")
	for i in 12:
		g.tick(DT)
	check(g.state=="Recover","no early dodge")
	p.position = Vector3(1,0,8)
	g.respawn()
	g.alert = true
	s.drop()
	s.position = g.position+Vector3.RIGHT*4
	w.spawn(g.position+Vector3.UP)
	g.tick(DT)
	check(g.state=="Triumph" and w.mode==w.STOLEN,"steals nearer sword")
	for i in 34:
		g.tick(DT)
	check(g.state=="Panic" and g.velocity.y>0,"takes off")
	c.dash_used = true
	c.dash_velocity = Vector3.FORWARD*21
	c.dash_contact(g)
	check(g.hp==1 and g.impulse.length()>10 and g.thrown,"power hit")
	check(w.mode==w.ESCAPING and w.age==0,"fresh dance on interception")
	check(not c.dash_used and p.velocity.y>0,"player rebounds")
	g.respawn()
	s.drop()
	s.position = Vector3(8,0,8)
	w.spawn(g.position+Vector3.UP)
	g.alert = true
	for i in 80:
		g.tick(DT)
	check(w.mode==w.ESCAPING and g.thrown,"natural release")
	g.respawn()
	s.mode = s.LOST
	w.lose()
	g.alert = true
	g.tick(DT)
	check(g.state=="Flee","no weapon available")
	g.respawn()
	g.hurt(2)
	var before: int = level.effects.stains.size()
	g.hurt(1)
	check(g.hp==0 and g.collision_layer==0 and g.torch.get_parent()==level.effects,"corpse and fallen torch")
	check(level.effects.stains.size()==before+1,"death stain")
	g.respawn()
	check(g.hp==3 and g.torch.get_parent()==g.rig.left and s.mode==s.EQUIPPED,"respawn")
	check(level.fall_loss(7.52)==0 and level.fall_loss(7.53)==1 and level.fall_loss(8.53)==2,"fall thresholds")
	for mass in [0.74,0.75,1.0]:
		g.respawn()
		var rock = c.new_stone(g.position+Vector3.UP*0.75,mass)
		rock.speed = Vector3.BACK*12
		c.fly(rock,DT)
		check(g.hp==(3 if mass<0.75 else 2),"outbound "+str(mass))
		c.discard(rock)
		g.respawn()
		c.hand = c.new_stone(g.position+Vector3.UP*0.76,mass)
		c.state = c.PULL
		c.retrieve(DT,false)
		check(g.hp==(2 if mass==0.75 else 3) and g.controlled==(mass==1.0),"recall "+str(mass))
		c.finish()
	g.respawn()
	w.spawn(c.chest())
	w.mode = w.HELD
	c.dash_contact(g)
	check(g.hp==1,"armed dart")
	g.respawn()
	w.lose()
	c.dash_contact(g)
	check(g.hp==2,"unarmed dart")
	g.respawn()
	for leftover in c.stones.duplicate():
		c.discard(leftover)
	level.freeze = 0
	p.position = g.position+Vector3.UP*2
	p.airborne = true
	p.velocity = Vector3.DOWN*3
	c.spring_lock = 0
	g.recover(1)
	for i in 24:
		await physics_frame
		if g.hp<3:
			break
	check(g.hp==2 and p.velocity.y>0,"automatic stomp")
	g.respawn()
	w.lose()
	g.alert = true
	g.position = Vector3(1,0.01,3)
	p.position = Vector3(1,0,6)
	g.tick(DT)
	c.aim_point = g.position+Vector3.UP
	c.hand = c.new_stone(c.chest()+Vector3.FORWARD*1.25,1)
	c.state = c.GUARD
	s.launch(c.chest())
	for i in 16:
		s.tick(DT)
	check(level.hp==2 and c.hand.mass<1,"shield stops spear")
	c.finish()
	c.hand = c.new_stone(g.position+Vector3.UP,1)
	c.state = c.PULL
	c.retrieve(DT,false)
	var released = c.hand
	c.finish()
	c.fly(released,DT)
	check(g.hp==3 and not g.controlled,"release cannot hit former passenger")
	c.discard(released)
	g.respawn()
	g.position = Vector3(1,0.01,3)
	s.drop()
	s.position = g.position+Vector3.RIGHT*0.45
	g.alert = true
	g.tick(DT)
	check(s.mode==s.EQUIPPED and g.recovery>0,"recovers spear")
	g.recovery = 0
	s.drop()
	s.position = Vector3(-4,0.1,-4)
	check(g.detour(s.position)!=Vector3.ZERO,"routes around platform")
	g.respawn()
	p.position = Vector3(0,0,6)
	p.airborne = false
	c.command(DT,true,true,false,false)
	level.damage(1)
	check(c.hand==null and c.state==c.SPENT and level.hp==1,"damage cancels gathering")
	c.command(DT,false,false,false,false)
	g.hurt(1)
	level.damage(1)
	await process_frame
	await process_frame
	check(level.hp==3 and level.lives==2 and g.hp==2,"enemy HP persists through player death")
	w.spawn(c.chest())
	w.mode = w.HELD
	c.aim_point = Vector3(0,1.12,-25)
	w.toss(true)
	check(w.powered==50 and w.mode==w.THROWN,"sword throw stays a projectile")
	w.position = Vector3(0,10,3)
	w.speed = Vector3.RIGHT*23
	w._physics_process(DT)
	check(is_zero_approx(w.speed.y),"powered flight")
	w.powered = 0
	for i in 15:
		w._physics_process(DT)
	check(w.speed.y< -1,"gravity after powered flight")
	check(level.sound.bank.size()==17,"audio patches")
	check(level.sound.bank.rotor.loop_end==22050 and level.sound.bank.rotor.loop_mode==AudioStreamWAV.LOOP_FORWARD,"rotor has a dedicated loop")
	check(level.sound.bank.land.data!=level.sound.bank.stone.data,"landings have a separate voice")
	for kind in level.sound.LEVELS:
		var cue: AudioStreamWAV = level.sound.bank[kind]
		check(cue.data.size()>0 and cue.data.decode_s16(0)==0,"valid attack for "+kind)
	check(level.sound.bank.breeze.loop_end==88200 and level.sound.bank.breeze.loop_mode==AudioStreamWAV.LOOP_FORWARD,"four second wind loop")
	print(checks," Gobby checks, ",failures," failures")
	quit(failures)
