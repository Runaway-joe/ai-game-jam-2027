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
@onready var camera: Camera3D = $Camera

func _ready() -> void:
	var collider := CollisionShape3D.new()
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
		motion = Motion.new()
		velocity = Vector3.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not active:
		capture(true)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: capture(false)
			KEY_R: reset_pose()
	elif active and event is InputEventMouseMotion:
		yaw = wrapf(yaw-event.screen_relative.x*SENSITIVITY,-PI,PI)
		pitch = clampf(pitch-event.screen_relative.y*SENSITIVITY,-1.13,0.72)

func reset_pose() -> void:
	position = START
	velocity = Vector3.ZERO
	yaw = 0
	pitch = -0.052
	facing = 0
	model.rotation.y = 0
	motion = Motion.new()

func _physics_process(dt: float) -> void:
	var axes := Vector2.ZERO
	if active:
		axes = Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
			int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	advance(dt,axes,active and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),
		active and Input.is_key_pressed(KEY_ALT),active and Input.is_key_pressed(KEY_SHIFT))

func advance(dt: float, axes: Vector2, focus: bool, planted: bool, intense: bool) -> void:
	var planar := motion.update(dt,axes,yaw,focus,planted,intense)
	velocity = planar + Vector3.DOWN*2
	move_and_slide()
	# Do not store charge speed against obstacles.
	planar = Vector3(velocity.x,0,velocity.z)
	motion.travel = planar
	update_camera(dt)
	var direction := focus_point - (global_position+Vector3.UP*1.65)
	var gaze := Motion.heading(direction) if Vector2(direction.x,direction.z).length() > 0.3 else yaw
	var gaze_pitch := clampf(atan2(direction.y,Vector2(direction.x,direction.z).length()),-0.65,0.55)
	if focus and (planted or intense):
		facing = gaze
	elif planar.length() > 0.18:
		facing = Motion.heading(planar)
	if focus:
		# Turn the hips only as far as needed to avoid twisting the neck backward.
		var delta_angle := wrapf(facing-gaze,-PI,PI)
		if absf(delta_angle) > 3.05:
			delta_angle = 3.05 # stable shoulder when retreating straight back
		facing = gaze + clampf(delta_angle,-1.89,1.89)
	model.pose(dt,planar,facing,gaze,gaze_pitch,focus,planted,
		motion.mode == Motion.Mode.CHARGE and planar.length()>0.5,motion.burst_left>0)

func update_camera(dt: float) -> void:
	var space := get_world_3d().direct_space_state
	camera.rotation = Vector3(pitch,yaw,0)
	var anchor := global_position + Vector3.UP*1.55
	var offset := camera.basis * Vector3(0.62,0,4.15)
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
