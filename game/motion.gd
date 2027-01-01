extends RefCounted

# Bit order: grounding, attention, intensity. All speeds are metres per second.
enum Mode { FREE, DELIBERATE, FOCUSED, ENGAGED, SPRINT, CHARGE, SWIFT, FOOTWORK }
const NAMES = ["Free", "Deliberate", "Focused", "Engaged", "Sprint", "Charge", "Swift", "Quick steps"]
const WALK := 5.0
const SPRINT_SPEED := 8.0
const CHARGE_MAX := 12.0
const GRAVITY := 23.0
const JUMP_SPEED := 7.6
const LEAP_SPEED := 10.0
const AIR_ADJUST := 1.45
var carry := 0.0
var launch := Vector3.ZERO
var boosted := false
var flight_name := "Fall"
var mode := Mode.FREE
var travel := Vector3.ZERO

# A jump samples intensity once. Steering changes only the small correction
# around that launch vector, so even a long fall cannot reverse a charge.
func takeoff(axes: Vector2, yaw: float, focus: bool, intense: bool) -> float:
	boosted = intense
	var stick := axes.limit_length()
	var wish := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,yaw)
	var speed := 8.0 if intense else 5.0
	flight_name = "Leap" if intense else "Jump"
	if focus and not wish.is_zero_approx():
		if absf(stick.x) >= absf(stick.y):
			speed = 9.5 if intense else 4.4
			flight_name = "Side leap" if intense else "Side hop"
		elif stick.y > 0:
			speed = 6.5 if intense else 3.0
			flight_name = "Back leap" if intense else "Back hop"
		else:
			speed = 10.0 if intense else 5.5
			flight_name = "Forward leap" if intense else "Advance"
	# Preserve actual charge direction, even if WASD is released at takeoff.
	if carry <= 0 or (travel.length() < speed and not wish.is_zero_approx()):
		travel = wish * speed
	launch = travel
	carry = 0
	return LEAP_SPEED if intense else JUMP_SPEED

func steer(dt: float, axes: Vector2, yaw: float) -> Vector3:
	var stick := axes.limit_length()
	var wish := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,yaw)
	var correction := wish * AIR_ADJUST
	if not launch.is_zero_approx():
		var forward := launch.normalized()
		correction -= forward * maxf(0,correction.dot(forward))
	travel = travel.move_toward(launch+correction,dt*6.0)
	return travel

static func heading(v: Vector3) -> float:
	return atan2(-v.x, -v.z)

func update(dt: float, axes: Vector2, yaw: float, focus: bool, grounded: bool, intense: bool) -> Vector3:
	var previous := mode
	mode = int(grounded) + 2 * int(focus) + 4 * int(intense)
	var stick := axes.limit_length()
	var wish := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	var moving := not wish.is_zero_approx()
	carry = maxf(0,carry-dt)
	if mode == Mode.CHARGE and moving:
		carry = 0.14
		if previous != Mode.CHARGE and travel.length()<2.2:
			travel = wish * 2.2
		var speed := minf(CHARGE_MAX, travel.length() + 4.8 * dt)
		var turn := lerpf(5.8, 0.92, speed / CHARGE_MAX)
		var angle := heading(wish) if travel.is_zero_approx() else rotate_toward(heading(travel), heading(wish), turn * dt)
		travel = Vector3.FORWARD.rotated(Vector3.UP, angle) * speed
		return travel
	var speed := WALK
	match mode:
		Mode.DELIBERATE: speed *= 0.4
		Mode.FOCUSED: speed *= 0.9 - 0.1 * stick.y
		Mode.ENGAGED: speed *= 0.35 - 0.05 * stick.y
		Mode.SPRINT: speed = SPRINT_SPEED
		Mode.SWIFT: speed = 7.0
		Mode.FOOTWORK: speed = 4.3
	# Give the thumb time to travel from Alt to Space without caching velocity.
	if carry > 0 and not grounded and (not moving or wish.dot(travel.normalized())>0.85):
		return travel
	var braking := 16.0 if travel.length() > SPRINT_SPEED else 34.0
	if mode == Mode.SPRINT and travel.length() > 4:
		braking = 21.0
	if mode == Mode.CHARGE and not moving:
		braking = 16.0
	travel = travel.move_toward(wish * speed, braking * dt)
	return travel
