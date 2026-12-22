extends Node3D

var materials := {}

func mat(color: Color, emission := false) -> StandardMaterial3D:
	var key := color.to_html() + str(emission)
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.8
		if emission:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 0.35
		materials[key] = m
	return materials[key]

func part(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	mesh.material = material
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node

func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(parent, mesh, pos, material)

func disc(parent: Node3D, pos: Vector3, radius: float, depth: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = depth
	mesh.radial_segments = 12
	mesh.rings = 1
	var node := part(parent, mesh, pos, material)
	node.rotation.x = PI / 2
	return node

func setup(model: Node3D, style: int) -> void:
	var upholstery: Color = [Color("79503c"), Color("354b60"), Color("667052")][style]
	var accent: Color = [Color("c49a67"), Color("70b6c6"), Color("c8ae78")][style]
	var dash: Color = [Color("45332d"), Color("26343f"), Color("343d32")][style]
	var leather := mat(upholstery)
	var trim := mat(dash)
	var detail := mat(accent)
	var dark := mat(Color("20272a"))
	var silver := mat(Color("a0a9a8"))
	var glow := mat(accent.lightened(0.25), true)
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if str(n.name).begins_with("Seat ") or str(n.name).begins_with("Headrest"):
			n.set_surface_override_material(0, leather)
	for x in [-0.18, 0.09]:
		for dx in [-0.065, 0.065]:
			box(self, Vector3(x + dx, 0.405, -0.045), Vector3(0.009, 0.004, 0.15), detail)
		# Footwell mats sit below the pedals.
		box(self, Vector3(x, 0.274, 0.33), Vector3(0.20, 0.009, 0.21), dark)
	# Steering wheel and column.
	var wheel := Node3D.new()
	add_child(wheel)
	wheel.position = Vector3(0.09, 0.60, 0.35)
	wheel.rotation.x = deg_to_rad(65)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.073
	ring.outer_radius = 0.091
	ring.rings = 16
	ring.ring_segments = 6
	part(wheel, ring, Vector3.ZERO, trim)
	var spokes := 2 if style == 1 else 3
	for i in range(spokes):
		var a := TAU * float(i) / spokes + PI / 2
		var spoke := box(wheel, Vector3(cos(a) * 0.042, 0, sin(a) * 0.042), Vector3(0.014, 0.009, 0.076), silver if style == 0 else trim)
		spoke.rotation.y = PI / 2 - a
	var hub := CylinderMesh.new()
	hub.top_radius = 0.022
	hub.bottom_radius = 0.022
	hub.height = 0.022
	hub.radial_segments = 10
	part(wheel, hub, Vector3.ZERO, detail)
	var column := CylinderMesh.new()
	column.top_radius = 0.016
	column.bottom_radius = 0.016
	column.height = 0.13
	column.radial_segments = 8
	part(wheel, column, Vector3(0, 0.06, 0), dark)
	# Driver-facing instruments and center controls.
	box(self, Vector3(0.09, 0.598, 0.418), Vector3(0.23, 0.07, 0.015), trim)
	if style == 1:
		box(self, Vector3(0.09, 0.602, 0.407), Vector3(0.18, 0.044, 0.008), glow)
		for i in range(4):
			box(self, Vector3(0.035 + i * 0.035, 0.597, 0.401), Vector3(0.018, 0.005 + i * 0.004, 0.004), dark)
	else:
		for x in [0.035, 0.145]:
			disc(self, Vector3(x, 0.60, 0.405), 0.028, 0.009, silver)
			disc(self, Vector3(x, 0.60, 0.399), 0.023, 0.009, dark)
			var needle := box(self, Vector3(x + 0.006, 0.606, 0.393), Vector3(0.004, 0.020, 0.004), glow)
			needle.rotation.z = -0.65 if style == 0 else 0.65
	box(self, Vector3(-0.12, 0.58, 0.418), Vector3(0.17, 0.055, 0.016), trim)
	for i in range(3):
		disc(self, Vector3(-0.17 + i * 0.047, 0.58, 0.405), 0.012, 0.012, detail)
	box(self, Vector3(-0.045, 0.35, 0.10), Vector3(0.065, 0.10, 0.34), trim)
	var lever := box(self, Vector3(-0.045, 0.427, 0.15), Vector3(0.012, 0.075, 0.012), silver)
	lever.rotation.x = -0.15
	box(self, Vector3(-0.045, 0.46, 0.145), Vector3(0.028, 0.025, 0.028), detail)
	for x in [0.045, 0.135]:
		var pedal := box(self, Vector3(x, 0.30, 0.42), Vector3(0.045, 0.012, 0.058), dark)
		pedal.rotation.x = 0.3
	add_mirrors(model)
	add_glazing_and_plates(model, style)


func triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func mirror_shell(parent: Node3D, center: Vector3, width: float, height: float, depth: float, material: Material) -> void:
	var outline := PackedVector2Array([
		Vector2(-0.5, -0.32), Vector2(-0.39, -0.5), Vector2(0.39, -0.5),
		Vector2(0.5, -0.32), Vector2(0.5, 0.32), Vector2(0.39, 0.5),
		Vector2(-0.39, 0.5), Vector2(-0.5, 0.32)])
	var rear: Array[Vector3] = []
	var front: Array[Vector3] = []
	for p in outline:
		rear.append(center + Vector3(p.x * width, p.y * height, -depth * 0.5))
		front.append(center + Vector3(p.x * width * 0.83, p.y * height * 0.83, depth * 0.5))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(outline.size()):
		var j := (i + 1) % outline.size()
		triangle(st, rear[i], front[i], front[j])
		triangle(st, rear[i], front[j], rear[j])
		triangle(st, center + Vector3(0, 0, depth * 0.5), front[j], front[i])
		triangle(st, center + Vector3(0, 0, -depth * 0.5), rear[i], rear[j])
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = material
	parent.add_child(node)

func add_mirrors(model: Node3D) -> void:
	var paint := (model.get_node("Body") as MeshInstance3D).get_active_material(0)
	var rubber := mat(Color("252d30"))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("9bbbc7")
	glass.metallic = 0.75
	glass.roughness = 0.19
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hinge := model.find_child("*hinge*", true, false) as Node3D
	for side in [-1.0, 1.0]:
		var root := Node3D.new()
		root.name = "DriverMirror" if side > 0 else "PassengerMirror"
		if side > 0 and hinge:
			hinge.add_child(root)
		else:
			add_child(root)
		# Mirror geometry is authored in the car model's coordinates.
		root.global_transform = model.global_transform
		var start := Vector3(side * 0.35, 0.602, 0.395)
		var end := Vector3(side * 0.49, 0.655, 0.33)
		var stalk := box(root, (start + end) * 0.5, Vector3(0.022, 0.022, start.distance_to(end)), rubber)
		stalk.basis = Basis.looking_at(end - start, Vector3.UP)
		var center := Vector3(side * 0.51, 0.665, 0.32)
		mirror_shell(root, center, 0.14, 0.078, 0.055, paint)
		mirror_shell(root, center + Vector3(0, 0, -0.028), 0.128, 0.067, 0.008, rubber)
		mirror_shell(root, center + Vector3(0, 0, -0.033), 0.112, 0.053, 0.005, glass)


func glass_pane(parent: Node3D, corners: Array[Vector3], glass: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	triangle(st, corners[0], corners[1], corners[2])
	triangle(st, corners[0], corners[2], corners[3])
	st.generate_normals()
	var pane := MeshInstance3D.new()
	pane.mesh = st.commit()
	pane.material_override = glass
	parent.add_child(pane)

func add_glazing_and_plates(model: Node3D, style: int) -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(0.40, 0.66, 0.73, 0.22)
	glass.roughness = 0.19
	glass.metallic = 0.12
	glass_pane(self, [Vector3(-0.29,0.628,0.486), Vector3(0.29,0.628,0.486),
		Vector3(0.285,0.903,0.302), Vector3(-0.285,0.903,0.302)], glass)
	glass_pane(self, [Vector3(-0.29,0.628,-0.486), Vector3(0.29,0.628,-0.486),
		Vector3(0.285,0.903,-0.282), Vector3(-0.285,0.903,-0.282)], glass)
	var hinge := model.find_child("*hinge*", true, false) as Node3D
	for side in [-1.0, 1.0]:
		# The driver's front pane follows the door hinge.
		var root := Node3D.new()
		if side > 0 and hinge:
			hinge.add_child(root)
		else:
			add_child(root)
		root.global_transform = model.global_transform
		glass_pane(root, [Vector3(side*0.363,0.615,0.474), Vector3(side*0.363,0.615,-0.017),
			Vector3(side*0.298,0.902,-0.017), Vector3(side*0.298,0.902,0.296)], glass)
		glass_pane(self, [Vector3(side*0.363,0.615,-0.048), Vector3(side*0.363,0.615,-0.48),
			Vector3(side*0.298,0.902,-0.278), Vector3(side*0.298,0.902,-0.048)], glass)
	var rim := mat(Color("293337"))
	var plate := mat(Color("ded6af"))
	var ink := mat(Color("243039"))
	var number: String = ["PT 104", "PT 208", "PT 317"][style]
	for side in [-1.0, 1.0]:
		box(self, Vector3(0,0.374,side*0.878), Vector3(0.235,0.077,0.016), rim)
		box(self, Vector3(0,0.374,side*0.888), Vector3(0.213,0.060,0.008), plate)
		var label := Label3D.new()
		label.text = number
		label.font_size = 48
		label.pixel_size = 0.00072
		label.modulate = Color("243039")
		label.outline_size = 0
		label.position = Vector3(0,0.374,side*0.894)
		if side < 0:
			label.rotation.y = PI
		add_child(label)

