# Run inside game/ with godot --headless --script tests/movement.gd
extends SceneTree

const Motion = preload("res://motion.gd")
const DT := 1.0/60
var failed := 0
var total := 0

func check(ok: bool, description: String) -> void:
	total += 1
	if not ok:
		failed += 1
		printerr("FAIL: ",description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for index in 8:
		var m := Motion.new()
		var expected := [5.0,2.0,5.0,2.0,8.0,7.0,7.0,4.3]
		for frame in 60:
			m.update(DT,Vector2.UP,0,bool(index&2),bool(index&1),bool(index&4))
		check(m.mode == index and absf(m.travel.length()-expected[index])<0.01,Motion.NAMES[index])
	var motor := Motion.new()
	for i in 60:
		motor.update(DT,Vector2(1,-1),PI/2,false,false,false)
	check(is_equal_approx(motor.travel.length(),5.0),"normalized diagonal")
	check(motor.travel.normalized().is_equal_approx(Vector3(-1,0,-1).normalized()),"camera-relative heading")
	motor.update(DT,Vector2.RIGHT,0,true,true,true)
	check(motor.burst_left>0,"initial dodge")
	for i in 80:
		motor.update(DT,Vector2.RIGHT,0,true,true,true)
		if i>=15 and motor.burst_left>0:
			check(false,"unexpected repeated dodge")
	motor.update(DT,Vector2.RIGHT,0,true,true,false)
	motor.update(DT,Vector2.RIGHT,0,true,true,true)
	check(motor.burst_left>0,"re-arm on release")

	var court = load("res://court.tscn").instantiate()
	root.add_child(court)
	var player = court.get_node("Player")
	player.set_physics_process(false)
	await physics_frame
	await physics_frame
	player.advance(DT,Vector2.ZERO,false,false,false)
	check(absf(player.focus_point.z)<0.5,"dummy under initial reticle")
	player.yaw = PI/2
	player.advance(DT,Vector2.ZERO,false,false,false)
	check(is_zero_approx(player.model.rotation.y),"free orbit preserves facing")
	player.reset_pose()
	for i in 40:
		player.advance(DT,Vector2.DOWN,true,false,false)
	check(absf(player.model.rotation.y)>1.4,"focused retreat opens hips")
	check(absf(player.model.head.global_basis.z.x)<0.2,"head remains attentive")
	for i in 36:
		player.advance(DT,Vector2.DOWN,true,true,false)
	check(absf(angle_difference(player.model.rotation.y,player.facing))<0.05,"engaged backpedal squares up")
	player.reset_pose()
	player.position.x = 0.62
	for i in 140:
		player.advance(DT,Vector2.UP,false,true,true)
	check(player.position.z>0.8 and player.position.z<0.95,"charge stops at dummy")
	check(player.motion.travel.length()<0.01,"no stored charge after impact")
	player.reset_pose()
	player.position.x = -5
	for i in 150:
		player.advance(DT,Vector2.UP,false,false,true)
	check(absf(player.position.z+1.19)<0.04,"wall collision")
	player.yaw = PI
	player.advance(DT,Vector2.ZERO,false,false,false)
	check(player.camera.global_position.z > -1.6 and player.boom<0.2,"camera retracts at wall")
	player.reset_pose()
	for i in 300:
		player.advance(DT,Vector2.RIGHT,false,false,true)
	check(absf(player.position.x-15.34)<0.05,"court boundary")
	player.reset_pose()
	player.set_physics_process(true)
	for index in 8:
		for k in [KEY_W,KEY_ALT,KEY_SHIFT]:
			var key := InputEventKey.new()
			key.keycode = k
			key.physical_keycode = k
			key.pressed = k == KEY_W or bool(index & (1 if k == KEY_ALT else 4))
			Input.parse_input_event(key)
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_RIGHT
		mouse.pressed = bool(index & 2)
		Input.parse_input_event(mouse)
		Input.flush_buffered_events()
		await physics_frame
		await physics_frame
		check(player.motion.mode == index and player.position.z<6,"input routing "+Motion.NAMES[index])
	print(total," checks, ",failed," failures")
	quit(int(failed>0))
