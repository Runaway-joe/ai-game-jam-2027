extends Node3D
const G = preload("res://shapes.gd")
const DEPTH := 5.0
const VOLUME := 3.0
var cells := {}

func _ready() -> void:
	G.box(self,Vector3(0,-5.4,0),Vector3(31,0.8,31),"344058",true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 103
	for x in range(-15,16):
		for z in range(-15,16):
			var tint: String = ["b78255","bc8757","c18c5d","c69161"][rng.randi_range(0,3)]
			if maxi(absi(x),absi(z))>=14 and rng.randf()>0.16:
				tint = ["7a994f","829f54","93a555"][rng.randi_range(0,2)]
			var column := G.box(self,Vector3(x,-DEPTH/2,z),Vector3(1,DEPTH,1),tint,true)
			column.material_override = G.masonry(tint in ["7a994f","829f54","93a555"],false)
			if maxi(absi(x),absi(z))>=14 and (x*37+z*19)%3==0:
				var tuft := G.pivot(column,Vector3(0,DEPTH*.5,0))
				for j in 5:
					var blade := G.drum(tuft,Vector3(sin(j*4)*.29,.09,cos(j*4)*.26),.058,0,.26+.075*sin(x+j),"95b346" if j%2 else "669643",3)
					blade.rotation.z = .62*sin(j+z)
				if (x+z)%2==0:
					G.drum(tuft,Vector3(0,.22,0),.07,.09,.07,"fff2bd",5)
			if abs(x)<5 and abs(z)<8 and (x*7+z*19)%5==0:
				G.box(column,Vector3(0.28,DEPTH*0.5,0.12),Vector3(0.15,0.013,0.074),"ad966f").rotation.y = z
			column.get_child(0).add_to_group("soil")
			cells[Vector2i(x,z)] = column

# Quantities in full spikes. A tap samples one column. A full pull
# spreads its cost across a disk. Empty cells never subsidize a shot.
func draw_mass(at: Vector3, requested: float, consume: bool) -> float:
	var center := Vector2i(roundi(at.x),roundi(at.z))
	var radius := 2.65*requested
	var stock := 0.0
	var pool := []
	for x in range(-3,4):
		for z in range(-3,4):
			var offset := Vector2i(x,z)
			if offset.length()>radius:
				continue
			var cell = cells.get(center+offset)
			if cell and cell.visible and absf(cell.position.y*2+DEPTH-at.y)<1.55:
				pool.append(cell)
				stock += cell.mesh.size.y/VOLUME
	var amount := minf(requested,stock)
	if consume:
		var left := amount*VOLUME
		while left>0.00001 and pool:
			var share := left/pool.size()
			for cell in pool.duplicate():
				var depth: float = cell.mesh.size.y
				var cut := minf(depth,share)
				depth -= cut
				left -= cut
				var body = cell.get_child(0)
				if depth<0.00001:
					body.collision_layer = 0
					cell.hide()
					pool.erase(cell)
				else:
					resize_cell(cell,depth)
	return amount

# Loose shield debris fills excavated space under the player first.
func return_mass(at: Vector3, amount: float) -> void:
	var center := Vector2i(roundi(at.x),roundi(at.z))
	var volume := amount*VOLUME
	for ring in 3:
		for x in range(-ring,ring+1):
			for z in range(-ring,ring+1):
				if maxi(absi(x),absi(z))!=ring:
					continue
				var cell = cells.get(center+Vector2i(x,z))
				if not cell:
					continue
				var depth: float = cell.mesh.size.y if cell.visible else 0.0
				var add := minf(volume,minf(DEPTH,at.y+DEPTH)-depth)
				if add>0.00001:
					resize_cell(cell,depth+add)
					volume -= add
				if volume<0.00001:
					return

func resize_cell(cell, depth: float) -> void:
	cell.show()
	cell.position.y = depth/2-DEPTH
	cell.mesh.size.y = depth
	for i in range(1,cell.get_child_count()):
		cell.get_child(i).position.y = depth*0.5
	cell.get_child(0).collision_layer = 1
	cell.get_child(0).get_child(0).shape.size.y = depth
