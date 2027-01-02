extends CharacterBody3D

const Motion = preload("res://motion.gd")
const Body = preload("res://body.gd")
const START := Vector3(0,0,6)
const SENSITIVITY := 0.0026
const Traversal = preload("res://traversal.gd")
var traversal := Traversal.new()
var locked := false
var obstructed := false
var mouse_delta := Vector2.ZERO
var combat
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
			KEY_R:
				if combat and combat.garden:
					combat.garden.restart()
				else:
					reset_pose()
			KEY_SPACE:
				if active and not event.alt_pressed and not Input.is_key_pressed(KEY_ALT):
					jump_request = {"axes": movement_input(), "yaw": yaw,
						"focus": Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),
						"shift": event.shift_pressed or Input.is_key_pressed(KEY_SHIFT)}
	elif active and event is InputEventMouseMotion:
		mouse_delta += event.screen_relative

func reset_pose() -> void:
	if combat:
		combat.reset()
	traversal = Traversal.new()
	locked = false
	mouse_delta = Vector2.ZERO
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
	model.reset_animation()
	motion = Motion.new()

func movement_input() -> Vector2:
	return Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))

func _physics_process(dt: float) -> void:
	if combat and combat.garden and (combat.garden.freeze>0 or not active):
		return
	advance(dt,movement_input() if active else Vector2.ZERO,
		active and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),
		active and Input.is_key_pressed(KEY_ALT),active and Input.is_key_pressed(KEY_SHIFT),active and Input.is_key_pressed(KEY_CTRL))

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

func advance(dt: float, axes: Vector2, focus: bool, planted: bool, intense: bool, grip := false) -> void:
	var aim_changed := mouse_delta.length_squared() >= 4 if focus and locked else not mouse_delta.is_zero_approx()
	if aim_changed:
		yaw = wrapf(yaw-mouse_delta.x*SENSITIVITY,-PI,PI)
		pitch = clampf(pitch-mouse_delta.y*SENSITIVITY,-1.13,0.72)
		mouse_delta = Vector2.ZERO
	if focus and (not locked or aim_changed):
		if combat and combat.garden:
			combat.garden.wind.focused = false
		locked = false
		update_camera(0)
	locked = focus
	if combat and combat.garden:
		combat.garden.wind.focus(focus)
	var radial := focus_point-global_position
	radial.y = 0
	var heading := Motion.heading(radial) if locked and radial.length()>0.12 else yaw
	var wish := Vector3(axes.x,0,axes.y).normalized().rotated(Vector3.UP,heading)
	if planted:
		jump_request.clear()
	if not jump_request.is_empty() and focus:
		jump_request.yaw = heading
	if combat and not traversal.hanging and not jump_request.is_empty() and combat.spring(jump_request):
		jump_request.clear()
	var held := traversal.tick(self,dt,grip and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),wish,jump_request)
	if held:
		jump_request.clear()
		motion.mode = int(focus)*2
		motion.flight_name = "Pull up" if traversal.climbing else "Hanging"
		facing = Motion.heading(-traversal.normal)
		model.pose(dt,Vector3.ZERO,facing,facing,0,false,false,false,false,true,0,0,0)
		model.hold_edge(traversal.ledge.y-global_position.y)
		update_camera(dt)
		return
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
		planar = motion.travel if takeoff else motion.steer(dt,axes,heading)
	else:
		planar = motion.update(dt,axes,heading,focus,planted,intense)
		if focus and radial.length()>0.12 and not axes.is_zero_approx():
			# Integrate along an arc. A tangent step alone drifts outward every tick.
			var distance := radial.length()
			var inward := radial/distance
			var right := inward.cross(Vector3.UP)
			var side_speed := planar.dot(right)
			var approach := planar.dot(inward)
			if axes.y == 0:
				approach = 0.0
			var radius := maxf(minf(0.85,distance),distance-approach*dt)
			var arc := side_speed*dt/distance
			planar = (radial-inward.rotated(Vector3.UP,arc)*radius)/dt
		velocity.y = -2
	if combat and combat.garden:
		var wind = combat.garden.wind
		wind.flight(dt,active and Input.is_key_pressed(KEY_SPACE),intense)
		if wind.glide:
			planar = motion.travel.move_toward(wish*5,dt*13)
		if not airborne and wind.lunge()!=Vector3.ZERO:
			planar = wind.lunge()
	var vertical := velocity.y
	velocity = planar + Vector3.UP*vertical
	var dart: bool = combat and combat.dash_time>0 and airborne
	if dart:
		combat.dash_time -= dt
		velocity = combat.dash_velocity
	var bounced := false
	move_and_slide()
	if combat and combat.garden and not dart and airborne and vertical<0 and combat.spring_lock<=0:
		for i in get_slide_collision_count():
			var contact := get_slide_collision(i)
			var gob = combat.garden.gob
			if contact.get_collider()==gob and gob.hp>0 and contact.get_normal().y>0.55:
				gob.impact(Vector3.DOWN*3)
				combat.rebound()
				bounced = true
				break
	if dart:
		if get_slide_collision_count()>0:
			combat.dash_contact(get_slide_collision(0).get_collider())
		if combat.dash_time<=0:
			bounced = combat.spring_lock>0 and not combat.dash_used
			if not bounced:
				velocity *= 0.23
			motion.launch = Vector3(velocity.x,0,velocity.z)
	planar = Vector3(velocity.x,0,velocity.z)
	motion.travel = planar
	if is_on_wall():
		motion.carry = 0
		if airborne:
			motion.launch = planar
	if is_on_floor() and airborne and not bounced:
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
	var anchor := global_position + Vector3.UP*1.55
	if locked:
		var diff := focus_point-anchor
		var horizontal := Vector2(diff.x,diff.z).length()
		if horizontal > 0.8:
			yaw = Motion.heading(diff)+asin(0.62/horizontal)
		pitch = clampf(atan2(diff.y,sqrt(maxf(0.01,horizontal*horizontal-0.62*0.62))),-1.13,0.72)
	camera.rotation = Vector3(pitch,yaw,0)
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
	var eye := camera.global_position
	obstructed = false
	if locked:
		var line := focus_point-eye
		if line.length_squared()>0.001 and line.cross(Vector3.UP).length_squared()>0.0001:
			camera.look_at(focus_point)
			var block := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,focus_point,1))
			obstructed = not block.is_empty() and block.position.distance_to(focus_point)>0.06
	else:
		var end := eye-camera.basis.z*120
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,end,1))
		focus_point = hit.get("position",eye-camera.basis.z*30)
	model.visible = boom > 0.19
