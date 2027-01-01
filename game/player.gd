extends CharacterBody3D

const Motion = preload("res://motion.gd")
const Body = preload("res://body.gd")
const START := Vector3(0,0,6)
const SENSITIVITY := 0.0026
var motion := Motion.new()
var model := Body.new()
var yaw := 0.0
var pitch := -0.052
var facing := 0.0
var focus_point := Vector3.ZERO
var boom := 1.0
var probe := SphereShape3D.new()
var active := true
var airborne := false
var crouching := false
var landing := 0.0
var jump_request := {}
var zoom := 4.15
var zoom_goal := 4.15
var collider := CollisionShape3D.new()
@onready var camera: Camera3D = $Camera

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.41
	capsule.height = 1.88
	collider.shape = capsule
	collider.position.y = 0.94
	add_child(collider)
	add_child(model)
	probe.radius = 0.18
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		capture(false)

func capture(value: bool) -> void:
	active = value
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE
	if not active:
		jump_request.clear()
		if not airborne:
			motion = Motion.new()
			velocity = Vector3.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if active:
				var step := -0.45 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.45
				zoom_goal = clampf(zoom_goal+step,2.1,8.2)
		elif not active:
			capture(true)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: capture(false)
			KEY_R: reset_pose()
			KEY_SPACE:
				if active and not airborne and not event.alt_pressed and not Input.is_key_pressed(KEY_ALT):
					jump_request = {"axes": movement_input(), "yaw": yaw,
						"focus": Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),
						"shift": event.shift_pressed or Input.is_key_pressed(KEY_SHIFT)}
	elif active and event is InputEventMouseMotion:
		yaw = wrapf(yaw-event.screen_relative.x*SENSITIVITY,-PI,PI)
		pitch = clampf(pitch-event.screen_relative.y*SENSITIVITY,-1.13,0.72)

func reset_pose() -> void:
	airborne = false
	crouching = false
	landing = 0
	jump_request.clear()
	zoom_goal = 4.15
	position = START
	velocity = Vector3.ZERO
	yaw = 0
	pitch = -0.052
	facing = 0
	model.rotation.y = 0
	motion = Motion.new()

func movement_input() -> Vector2:
	return Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))

func _physics_process(dt: float) -> void:
	advance(dt,movement_input() if active else Vector2.ZERO,
		active and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),
		active and Input.is_key_pressed(KEY_ALT),active and Input.is_key_pressed(KEY_SHIFT))

# Sample waist and head height on the same bearing. Tall walls leave us upright.
func near_cover() -> bool:
	var space := get_world_3d().direct_space_state
	var waist := global_position + Vector3.UP*1.02
	for i in 12:
		var ray := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)*(1.18 if crouching else 1.0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(waist,waist+ray,1)).is_empty():
			var eyes := waist + Vector3.UP*0.55
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes,eyes+ray,1)).is_empty():
				return true
	return false

func advance(dt: float, axes: Vector2, focus: bool, planted: bool, intense: bool) -> void:
	landing = maxf(0,landing-dt*5)
	var takeoff := not airborne and not planted and not jump_request.is_empty()
	if takeoff:
		velocity.y = motion.takeoff(jump_request.axes,jump_request.yaw,jump_request.focus,jump_request.shift)
		airborne = true
		landing = 0
	jump_request.clear()
	crouching = planted and not intense and not airborne and near_cover()
	var height := move_toward(collider.shape.height,1.33 if crouching else 1.88,dt*4)
	collider.shape.height = height
	collider.position.y = height/2
	var planar: Vector3
	if airborne:
		motion.mode = 2*int(focus) + 4*int(motion.boosted)
		if not takeoff:
			velocity.y -= Motion.GRAVITY*dt
		planar = motion.travel if takeoff else motion.steer(dt,axes,yaw)
	else:
		planar = motion.update(dt,axes,yaw,focus,planted,intense)
		velocity.y = -2
	var vertical := velocity.y
	velocity = planar + Vector3.UP*vertical
	move_and_slide()
	planar = Vector3(velocity.x,0,velocity.z)
	motion.travel = planar
	if is_on_wall():
		motion.carry = 0
		if airborne:
			motion.launch = planar
	if is_on_floor() and airborne:
		landing = clampf(-vertical/10,0.25,1)
		airborne = false
	elif not is_on_floor() and not airborne:
		airborne = true
		motion.launch = planar
		motion.flight_name = "Fall"
		motion.boosted = false
		motion.carry = 0
	update_camera(dt)
	var direction := focus_point - (global_position+Vector3.UP*1.65)
	var gaze := Motion.heading(direction) if Vector2(direction.x,direction.z).length() > 0.3 else yaw
	var gaze_pitch := clampf(atan2(direction.y,Vector2(direction.x,direction.z).length()),-0.65,0.55)
	if focus and (airborne or planted or intense):
		facing = gaze
	elif planar.length() > 0.18:
		facing = Motion.heading(planar)
	if focus:
		# Turn the hips only as far as needed to avoid twisting the neck backward.
		var delta_angle := wrapf(facing-gaze,-PI,PI)
		if absf(delta_angle) > 3.05:
			delta_angle = 3.05 # stable shoulder when retreating straight back
		facing = gaze + clampf(delta_angle,-1.89,1.89)
	model.pose(dt,planar,facing,gaze,gaze_pitch,focus,planted and not airborne,
		motion.mode == Motion.Mode.CHARGE and planar.length()>0.5,
		motion.mode == Motion.Mode.SPRINT and not airborne,airborne,velocity.y,
		(1.88-height)/0.55,landing)

func update_camera(dt: float) -> void:
	var space := get_world_3d().direct_space_state
	camera.rotation = Vector3(pitch,yaw,0)
	var anchor := global_position + Vector3.UP*1.55
	zoom = move_toward(zoom,zoom_goal,dt*9)
	var offset := camera.basis * Vector3(0.62,0,zoom)
	var sweep := PhysicsShapeQueryParameters3D.new()
	sweep.shape = probe
	sweep.transform = Transform3D(Basis.IDENTITY,anchor)
	sweep.motion = offset
	sweep.collision_mask = 1
	var safe := space.cast_motion(sweep)[0]
	boom = minf(safe,boom+dt*2.5)
	camera.global_position = anchor + offset*boom
	var end := camera.global_position-camera.basis.z*80
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position,end,1))
	focus_point = hit.get("position",end)
	model.visible = boom > 0.19
