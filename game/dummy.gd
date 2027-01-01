extends CharacterBody3D

const DELAY := 1.5
var home: Transform3D
var remaining := 0.0
var restraint := 0.0
var controlled := false
var ring: MeshInstance3D

func setup() -> void:
	home = global_transform
	collision_mask = 1
	var torus := TorusMesh.new()
	torus.inner_radius = 0.49
	torus.outer_radius = 0.56
	ring = preload("res://shapes.gd").mesh(self,Vector3.UP*0.15,torus,"ffe45f")
	ring.hide()

func restore() -> void:
	global_transform = home
	velocity = Vector3.ZERO
	remaining = 0
	controlled = false
	restraint = 0
	ring.hide()

func impact(impulse: Vector3) -> void:
	remaining = DELAY
	if not controlled and restraint <= 0:
		velocity = impulse

func release(speed: Vector3, pinned: bool) -> void:
	controlled = false
	restraint = 0.5 if pinned else 0.0
	remaining = DELAY
	velocity = Vector3.DOWN*16 if pinned else speed

func tick(dt: float) -> void:
	ring.visible = controlled or restraint>0
	if controlled:
		remaining = DELAY
		return
	if restraint>0:
		restraint = maxf(0,restraint-dt)
		velocity = Vector3.DOWN*16
		move_and_slide()
		return
	if remaining<=0:
		return
	remaining -= dt
	if remaining<=0.00001:
		restore()
		return
	velocity.y -= 23*dt
	if is_on_floor():
		velocity = velocity.move_toward(Vector3(0,velocity.y,0),dt*15)
	move_and_slide()
