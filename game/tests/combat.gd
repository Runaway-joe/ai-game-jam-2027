extends SceneTree
const DT := 1.0/60
var c
var p
var d
var failed := 0
var total := 0

func check(ok: bool, what: String) -> void:
	total += 1
	if not ok:
		printerr("FAIL: ",what)
		failed += 1

func _initialize() -> void:
	call_deferred("run")

func hold(frames: int, alt: bool, ctrl: bool) -> void:
	for i in frames:
		c.command(DT,true,alt,ctrl,false)

func release() -> void:
	c.command(DT,false,false,false,false)

func fresh() -> void:
	p.reset_pose()
	p.facing = 0
	p.advance(DT,Vector2.ZERO,true,false,false)
	c.choose()

func run() -> void:
	var level = load("res://court.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	c = p.combat
	d = c.targets[0]
	p.set_physics_process(false)
	c.set_physics_process(false)
	await physics_frame
	await physics_frame
	fresh()
	check(c.selected == d,"explicit aim")
	var home: Transform3D = d.global_transform
	d.impact(Vector3(4,2,0))
	for i in 60:
		d.tick(DT)
	check(d.position.distance_to(home.origin)>0.2,"physical hit")
	d.impact(Vector3.LEFT*2)
	d.rotation.y = 1.6
	for i in 89:
		d.tick(DT)
	check(d.remaining>0 and d.rotation.y>1,"second impact restarts timer")
	d.tick(DT)
	check(d.global_transform.is_equal_approx(home) and d.velocity.is_zero_approx(),"snap to home at 1.5 s")
	hold(59,false,true)
	check(c.state==c.GATHER,"gather below 1 second")
	hold(1,false,true)
	check(c.state==c.PULL and d.controlled,"automatic pull")
	hold(10,false,true)
	check(d.position.z>1,"dummy travels")
	hold(1,true,true)
	check(c.state==c.PIN,"ground during transit")
	for i in 135:
		hold(1,true,true)
		d.tick(DT)
	check(d.controlled and d.position.z>1,"held past reset interval")
	release()
	for i in 29:
		d.tick(DT)
	check(d.restraint>0 and d.remaining==1.5,"restraint pauses countdown")
	for i in 93:
		d.tick(DT)
	check(d.global_transform.is_equal_approx(home) and not d.controlled,"reset after restraint")
	hold(70,false,true)
	release()
	check(not d.controlled and d.velocity.z>1,"release in transit")
	fresh()
	hold(1,true,false)
	var jab = c.hand
	check(jab.mass<0.2,"tap jab")
	release()
	for i in 28:
		c.fly(jab,DT)
	check(d.remaining>0,"jab hits")
	hold(1,false,true)
	check(c.state==c.PULL and not d.controlled,"small stone returns without passenger")
	release()
	fresh()
	hold(150,true,false)
	check(c.state==c.FORM and c.hand.mass==1 and c.hand.speed.is_zero_approx(),"wait at full charge")
	var spike = c.hand
	release()
	for i in 22:
		c.fly(spike,DT)
	check(spike.struck.has(d),"spike penetrates")
	hold(1,false,true)
	check(c.state==c.PULL and c.hand==spike,"existing spike bypasses gathering")
	hold(9,false,true)
	check(d.controlled,"return collects dummy")
	hold(55,false,true)
	check(c.state==c.GUARD and not d.controlled,"arrival forms barrier")
	for i in 3:
		c.test_shot()
		for j in 35:
			c.tick_shots(DT)
		if i==0:
			check(c.hand and c.hand.mass<0.7,"shield wears")
	hold(150,false,true)
	check(c.state==c.SPENT and c.hand==null,"depletion requires release")
	release()
	check(c.state==c.READY,"rearmed")
	fresh()
	c.new_stone(p.position+Vector3(3,1,0),1)
	hold(1,false,true)
	check(c.state==c.GATHER,"irrelevant stone ignored")
	release()
	fresh()
	hold(120,true,false)
	spike = c.hand
	release()
	for i in 39:
		c.fly(spike,DT)
	check(spike.struck.size()==2,"two targets in line")
	fresh()
	var step = c.new_stone(Vector3(-5,1,0),1)
	step.speed = Vector3.FORWARD*16
	for i in 10:
		if c.stones.has(step):
			c.fly(step,DT)
	check(c.steps.size()==1 and not c.stones.has(step),"embedded stone no longer active")
	p.position = Vector3(-5,2,c.steps[0].position.z)
	for i in 30:
		p.advance(DT,Vector2.ZERO,false,false,false)
	check(p.is_on_floor() and p.position.y>1,"step supports player")
	fresh()
	var req := {"axes":Vector2.ZERO,"yaw":0.0,"focus":false,"shift":false}
	p.position = d.position+Vector3.UP*2
	check(c.spring(req) and p.velocity.y>7,"dummy rebound")
	check(not c.spring(req),"one impulse per contact")
	c.spring_lock = 0
	p.position = Vector3(0,3,0)
	c.new_stone(Vector3(0,2.55,0),1).speed = Vector3.RIGHT*10
	check(c.spring(req) and p.motion.travel.x>5,"projectile rebound carries momentum")
	fresh()
	p.airborne = true
	p.position.y = 1
	c.choose()
	c.command(DT,true,false,false,true)
	for i in 22:
		p.advance(DT,Vector2.ZERO,true,false,true)
	check(d.remaining>0 and c.dash_time<=0,"dart hits dummy")
	fresh()
	p.position = Vector3(10,1,-2)
	p.airborne = true
	c.aim_point = Vector3(10,1,-5)
	c.command(DT,true,false,false,true)
	for i in 14:
		p.advance(DT,Vector2.ZERO,false,false,true)
	check(c.blocks.size()==2 and c.stones.size()==2,"dart breaks stone into reusable pieces")
	fresh()
	for boost in [false,true]:
		p.position = Vector3(-5,1,-0.4)
		p.airborne = true
		c.aim_point = Vector3(-5,2,-3)
		c.command(DT,true,false,false,true)
		release()
		for i in 6:
			p.advance(DT,Vector2.ZERO,false,false,false)
		c.command(DT,true,false,false,true)
		check(p.airborne and c.dash_used and c.dash_time<=0,"wall contact alone gives no dart")
		release()
		p.jump_request = {"axes":Vector2.ZERO,"yaw":0.0,"focus":false,"shift":boost}
		p.advance(DT,Vector2.ZERO,false,false,boost)
		check(p.velocity.y>0 and not c.dash_used,"wall push restores dart")
		c.aim_point = Vector3(-5,3,6)
		c.command(DT,true,false,false,true)
		check(c.dash_time>0 and c.dash_velocity.z>0,"second dart travels away from wall")
		release()
		fresh()
	# Sweep a full gait cycle and verify that posing doesn't move the controller.
	var rig = p.model
	var origin: Transform3D = p.global_transform
	var stable := true
	var lifted := [false,false]
	var grounded := [false,false]
	for frame in 90:
		rig.pose(DT,Vector3.FORWARD*8,0,0,0,false,false,false,true,false,0,0,0)
		for j in 2:
			var ankle: Transform3D = rig.boots[j].global_transform
			var height: float = ankle.origin.y-p.global_position.y
			stable = stable and ankle.is_finite() and height>=0.07
			lifted[j] = lifted[j] or height>0.22
			grounded[j] = grounded[j] or height<0.09
	check(stable and lifted.all(func(x): return x) and grounded.all(func(x): return x),"both feet lift and support sprint")
	check(p.global_transform==origin,"pose leaves controller unchanged")
	rig.reset_animation()
	rig.pose(DT,Vector3.ZERO,0,0,0,false,false,false,false,false,0,0,0.95)
	var hard: float = rig.position.y
	rig.reset_animation()
	rig.pose(DT,Vector3.ZERO,0,0,0,false,false,false,false,false,0,0,0.25)
	check(hard<rig.position.y,"harder landing compresses further")
	rig.throw_time = 0.27
	for frame in 5:
		rig.pose(DT,Vector3.ZERO,0,0,0,false,false,false,false,false,0,0,0)
	check(rig.arms[1].rotation.x>1.2,"cast follows through")
	fresh()
	check(rig.throw_time==0 and rig.impact==0,"reset clears animation transients")
	p.set_physics_process(true)
	c.set_physics_process(true)
	for k in [KEY_ALT,KEY_CTRL]:
		var key := InputEventKey.new()
		key.keycode = k
		key.physical_keycode = k
		key.pressed = true
		Input.parse_input_event(key)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.alt_pressed = k==KEY_ALT
		click.ctrl_pressed = k==KEY_CTRL
		click.pressed = true
		Input.parse_input_event(click)
		Input.flush_buffered_events()
		for i in 4:
			await physics_frame
		if k==KEY_ALT:
			check(c.state==c.FORM,"Alt + mouse via Godot input")
		else:
			check(c.state==c.GUARD or c.state==c.PULL,"quick Ctrl recall via Godot input")
		click = click.duplicate()
		click.pressed = false
		Input.parse_input_event(click)
		key = key.duplicate()
		key.pressed = false
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await physics_frame
		await physics_frame
		check(c.state==c.READY,"mouse release resets action")
	print(total," combat checks, ",failed," failures")
	quit(int(failed>0))
