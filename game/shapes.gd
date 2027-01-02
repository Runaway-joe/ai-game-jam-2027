extends RefCounted

static var palette := {}

static func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n

static func mesh(parent: Node3D, at: Vector3, shape: Mesh, color: String) -> MeshInstance3D:
	if not palette.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.8
		palette[color] = mat
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = palette[color]
	parent.add_child(n)
	n.position = at
	return n

static func box(parent: Node3D, at: Vector3, size: Vector3, color: String, solid := false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var n := mesh(parent, at, shape, color)
	if solid:
		var body := StaticBody3D.new()
		n.add_child(body)
		var hit := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = size
		hit.shape = block
		body.add_child(hit)
	return n

static func drum(parent: Node3D, at: Vector3, bottom: float, top: float, height: float, color: String, sides := 10) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = sides
	return mesh(parent, at, shape, color)

static func masonry(turf: bool, wall: bool) -> ShaderMaterial:
	var key := str(turf,wall)
	if not palette.has(key):
		var shade := ShaderMaterial.new()
		shade.shader = preload("res://masonry.gdshader")
		shade.set_shader_parameter("turf",turf)
		shade.set_shader_parameter("wall",wall)
		palette[key] = shade
	return palette[key]

static func enamel(root: Node3D) -> void:
	for child in root.get_children():
		if child is MeshInstance3D and child.material_override is StandardMaterial3D:
			var color: Color = child.material_override.albedo_color
			var key := "toon"+color.to_html()
			if not palette.has(key):
				var mat := ShaderMaterial.new()
				mat.shader = preload("res://glaze.gdshader")
				mat.set_shader_parameter("pigment",color)
				var edge := ShaderMaterial.new()
				edge.shader = preload("res://outline.gdshader")
				mat.next_pass = edge
				palette[key] = mat
			child.material_override = palette[key]
		if child is Node3D:
			enamel(child)

static func oval(parent: Node3D, at: Vector3, size: Vector3, tint: String) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.height = 1
	sphere.radial_segments = 12
	sphere.rings = 6
	var item := mesh(parent,at,sphere,tint)
	item.scale = size
	return item
