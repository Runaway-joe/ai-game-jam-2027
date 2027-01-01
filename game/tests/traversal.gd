extends SceneTree

const DT := 1.0/60
var errors := 0
var checks := 0
var p

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL: ",what)

func jump(direction: Vector2, boost := false) -> void:
	p.jump_request = {"yaw": p.yaw, "axes":direction, "focus":false, "shift":boost}

func step(axes := Vector2.ZERO, grip := false, focus := false) -> void:
	p.advance(DT,axes,focus,false,false,grip)

func grab_edge() -> void:
	p.reset_pose()
	p.position = Vector3(-5,1.43,-1.1)
	p.airborne = true
	step(Vector2.ZERO,true)

func run() -> void:
	var scene = load("res://court.tscn").instantiate()
	root.add_child(scene)
	p = scene.get_node("Player")
	p.set_physics_process(false)
	await physics_frame
	await physics_frame
	step()
	step(Vector2.ZERO,false,true)
	var target: Vector3 = p.focus_point
	check(target.distance_to(Vector3(0.62,1.24,0.34))<0.18,"dummy acquisition")
	# Orbit in a clear area to isolate geometry from steering.
	p.position = Vector3(-9,0,9)
	p.focus_point = Vector3(-9,0,6)
	var start: Vector3 = p.position
	for i in 255:
		step(Vector2.RIGHT,false,true)
	check(p.focus_point==Vector3(-9,0,6),"persistent floor point")
	check(absf(Vector2(p.position.x+9,p.position.z-6).length()-3)<0.02,"orbit radius")
	check(p.position.distance_to(start)<0.65,"complete orbit")
	check((-p.camera.global_basis.z).dot(p.camera.global_position.direction_to(p.focus_point))>0.999,"fixed framing")
	var old: Vector3 = p.focus_point
	step(Vector2.UP,false,true)
	check(old==p.focus_point,"approach does not retarget")
	p.mouse_delta = Vector2(87,0)
	step(Vector2.ZERO,false,true)
	check(p.focus_point.distance_to(old)>0.1,"mouse reacquisition")
	p.reset_pose()
	p.pitch = 0.65
	step(Vector2.ZERO,false,true)
	check(absf(p.camera.global_position.distance_to(p.focus_point)-30)<0.01,"sky fallback")
	p.position = Vector3(-5,0,0.75)
	p.focus_point = Vector3(-5,1,-6)
	step(Vector2.ZERO,false,true)
	check(p.obstructed and p.focus_point==Vector3(-5,1,-6),"blocked focus preserved")
	p.reset_pose()
	p.position = Vector3(-5,0,-1.01)
	jump(Vector2.ZERO)
	step()
	for i in 10:
		step()
	check(p.traversal.available,"wall within reach")
	jump(Vector2.UP)
	step(Vector2.UP)
	check(p.velocity.z>1 and p.velocity.y>8,"upward wall jump")
	var speed: float = p.velocity.y
	jump(Vector2.DOWN,true)
	step()
	check(p.velocity.y<speed,"cannot repeat without separation")
	p.position.z = 0.3
	step()
	p.position.z = -1.04
	jump(Vector2.RIGHT,true)
	step(Vector2.RIGHT)
	check(p.velocity.x>6 and p.velocity.y>9,"lateral kick after separation")
	grab_edge()
	check(p.traversal.hanging,"grab ledge")
	var pos: Vector3 = p.position
	for i in 45:
		step(Vector2.ZERO,true)
	check(p.position.is_equal_approx(pos),"sustain grip")
	for i in 6:
		step()
	jump(Vector2.DOWN,true)
	step(Vector2.DOWN)
	check(p.motion.boosted and p.velocity.y>8 and p.velocity.z>9,"grip to boosted leap")
	grab_edge()
	for i in 15:
		step()
	check(not p.traversal.hanging and p.velocity.y<0,"release and drop")
	grab_edge()
	for i in 5:
		step(Vector2.RIGHT,true)
	check(not p.traversal.climbing,"lateral input does not climb")
	step(Vector2.UP,true)
	for i in 50:
		step()
	check(p.is_on_floor() and absf(p.position.y-3.4)<0.02,"pull up onto original wall")
	p.reset_pose()
	p.position = Vector3(-5,0,0.75)
	jump(Vector2.UP)
	for i in 37:
		step(Vector2.ZERO,true)
	check(p.traversal.hanging,"grab during actual jump")
	p.reset_pose()
	p.position = Vector3(5,0,0.7)
	jump(Vector2.UP)
	step(Vector2.UP)
	for i in 44:
		step()
	check(p.is_on_floor() and absf(p.position.y-1.35)<0.02,"land on low wall")
	p.position.x = 2.25
	jump(Vector2.LEFT,true)
	for i in 40:
		step()
	check(p.is_on_floor() and absf(p.position.y-3.4)<0.02,"boost from low to high wall")
	p.reset_pose()
	p.position = Vector3(-3.98,0,-10)
	jump(Vector2.ZERO)
	for i in 12:
		step()
	jump(Vector2.RIGHT)
	step(Vector2.RIGHT)
	for i in 16:
		step(Vector2.RIGHT)
	jump(Vector2.LEFT)
	step(Vector2.LEFT)
	check(p.velocity.x< -5 and p.velocity.y>5,"alternate parallel walls")
	p.reset_pose()
	p.position = Vector3(9,1,4)
	p.airborne = true
	jump(Vector2.UP,true)
	step()
	check(p.velocity.y<0,"no midair jump without a surface")
	print(checks," traversal checks, ",errors," failures")
	quit(int(errors>0))
