extends RefCounted

# Bit order: attention, grounding, intensity. All speeds are metres per second.
enum Mode { FREE, DELIBERATE, FOCUSED, ENGAGED, SPRINT, CHARGE, SWIFT, EVADE }
const NAMES = ["Free", "Deliberate", "Focused", "Engaged", "Sprint", "Charge", "Swift", "Evasive"]
const WALK := 5.0
const SPRINT_SPEED := 8.0
const CHARGE_MAX := 12.0
const BURST_SPEED := 11.5
const BURST_TIME := 0.17
const RECOVERY := 0.32
var mode := Mode.FREE
var travel := Vector3.ZERO
var burst_left := 0.0
var cooldown := 0.0
var armed := true

static func heading(v: Vector3) -> float:
	return atan2(-v.x, -v.z)

func update(dt: float, axes: Vector2, yaw: float, focus: bool, grounded: bool, intense: bool) -> Vector3:
	var previous := mode
	mode = int(grounded) + 2 * int(focus) + 4 * int(intense)
	var stick := axes.limit_length()
	var wish := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	var moving := not wish.is_zero_approx()
	cooldown = maxf(0, cooldown - dt)
	# One burst per chord. Holding the chord continues with fast engaged steps.
	if mode != Mode.EVADE:
		armed = true
	elif moving and armed:
		armed = false
		if cooldown <= 0:
			burst_left = BURST_TIME
			cooldown = BURST_TIME + RECOVERY
			travel = wish * BURST_SPEED
	if burst_left > 0:
		burst_left = maxf(0, burst_left - dt)
		return travel
	if mode == Mode.CHARGE and moving:
		if previous != Mode.CHARGE:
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
		Mode.EVADE: speed = 4.3
	var braking := 16.0 if travel.length() > SPRINT_SPEED and previous == Mode.CHARGE else 34.0
	if mode == Mode.CHARGE and not moving:
		braking = 16.0
	travel = travel.move_toward(wish * speed, braking * dt)
	return travel
