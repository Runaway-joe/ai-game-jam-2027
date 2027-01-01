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
	motor = Motion.new()
	motor.update(DT,Vector2.RIGHT,0,true,true,true)
	check(motor.travel.length()<1,"quick steps begin without a burst")
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		var normal := Motion.new()
		var strong := Motion.new()
		check(normal.takeoff(direction,0,true,false)<strong.takeoff(direction,0,true,true),"increased lift")
		check(normal.travel.length()<strong.travel.length(),"increased displacement")
		for i in 60:
			strong.steer(DT,-direction,0)
		check(strong.travel.distance_to(strong.launch)<=1.46,"limited reversal")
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
	for x in [5,-5]:
		player.position = Vector3(x,0,-0.95)
		for i in 20:
			player.advance(DT,Vector2.ZERO,false,true,false)
		check(player.crouching == (x>0),"low versus tall cover")
		check((player.collider.shape.height<1.35) == (x>0),"cover collision height")
	player.reset_pose()
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	player._unhandled_input(wheel)
	player.advance(DT,Vector2.ZERO,false,false,false)
	check(player.zoom<4.15,"wheel zoom in")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	player._unhandled_input(wheel)
	player.advance(DT,Vector2.ZERO,false,false,false)
	check(is_equal_approx(player.zoom,4.15),"wheel zoom out")
	player.jump_request = {"axes":Vector2.ZERO,"focus":false,"shift":false,"yaw":0}
	player.advance(DT,Vector2.ZERO,false,true,false)
	check(not player.airborne,"Alt blocks Space")
	player.jump_request = {"axes":Vector2.ZERO,"focus":false,"shift":false,"yaw":0}
	player.advance(DT,Vector2.ZERO,false,false,false)
	check(is_equal_approx(player.velocity.y,Motion.JUMP_SPEED),"regular takeoff")
	for i in 12:
		player.advance(DT,Vector2.RIGHT,false,false,true)
	check(player.velocity.y<Motion.JUMP_SPEED-4 and not player.motion.boosted,"late Shift cannot boost")
	check(player.position.x>0 and player.position.x<0.35,"late movement is correction only")
	for gap in [0,6]:
		player.reset_pose()
		player.position = Vector3(-11,0,13)
		for i in 128:
			player.advance(DT,Vector2.UP,false,true,true)
		check(is_equal_approx(player.motion.travel.length(),12),"full charge")
		for i in gap:
			player.advance(DT,Vector2.UP,false,false,true)
		player.jump_request = {"axes":Vector2.UP,"focus":false,"shift":true,"yaw":0}
		var start_z: float = player.position.z
		player.advance(DT,Vector2.UP,false,false,true)
		check(is_equal_approx(player.motion.travel.length(),12) and player.airborne,"transfer after %d ticks"%gap)
		for i in 70:
			player.advance(DT,Vector2.ZERO,false,false,false)
			if not player.airborne:
				break
		print("Gap ",gap," ticks, travel ",start_z-player.position.z)
		check(player.landing>0 and start_z-player.position.z>10,"charge jump and compression")
		var before: float = player.motion.travel.length()
		player.advance(DT,Vector2.ZERO,false,false,false)
		check(player.motion.travel.length()<before and player.motion.travel.length()>10,"gradual braking")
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
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	Input.parse_input_event(space.duplicate())
	Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	check(not player.airborne,"physical Alt and Space excluded")
	space.pressed = false
	Input.parse_input_event(space.duplicate())
	var alt := InputEventKey.new()
	alt.physical_keycode = KEY_ALT
	alt.keycode = KEY_ALT
	alt.pressed = false
	Input.parse_input_event(alt)
	Input.flush_buffered_events()
	space.pressed = true
	Input.parse_input_event(space.duplicate())
	Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	check(player.airborne and player.motion.boosted,"physical focused leap")
	print(total," checks, ",failed," failures")
	quit(int(failed>0))
