extends Node3D
const G = preload("res://shapes.gd")
var mass := 0.0
var speed := Vector3.ZERO
var powered := 0.0
var age := 0.0
var struck := {}
var carrier = null
var core: Node3D
var plates: Node3D
var shield := false

func _ready() -> void:
	core = G.pivot(self,Vector3.ZERO)
	G.drum(core,Vector3(0,0,-0.12),0.32,0.018,1.18,"704530",6).rotation.x = -PI/2
	G.drum(core,Vector3(0,0,0.59),0.17,0.32,0.29,"bd7240",6).rotation.x = -PI/2
	G.drum(core,Vector3(0,0,0.42),0.34,0.34,0.09,"ffcc64",6).rotation.x = -PI/2
	for i in 3:
		var streak := G.drum(core,Vector3(cos(i*2.1)*.19,sin(i*2.1)*.19,.68),.04,.003,.61,"ffc26c",4)
		streak.rotation.x = PI/2
	plates = G.pivot(self,Vector3.ZERO)
	for i in range(-1,2):
		for j in range(-1,2):
			var center := Vector3(i*0.56,j*0.56,abs(i)*0.12)
			G.box(plates,center,Vector3(0.53,0.53,0.16),"804932" if (i+j)%2 else "ae7044")
			G.box(plates,center+Vector3.BACK*0.09,Vector3(0.13,0.13,0.03),"ffc660").rotation.z = PI/4
	plates.hide()

func resize(amount: float) -> void:
	mass = clampf(amount,0,1)
	scale = Vector3.ONE*(0.31+0.69*mass)

func form_shield() -> void:
	shield = true
	for child in plates.get_children():
		if child.position.z>0.08 and child.mesh.size.x<.2:
			child.material_override = child.material_override.duplicate()
			child.material_override.emission_enabled = true
			child.material_override.emission = Color("f5bb4a")
	core.hide()
	plates.show()
	speed = Vector3.ZERO

func aim(dir: Vector3) -> void:
	if dir.length_squared()>0.001:
		look_at(global_position+dir, Vector3.RIGHT if absf(dir.normalized().y)>0.98 else Vector3.UP)
