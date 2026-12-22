extends Node3D

const Travel = preload("res://scene_travel.gd")
@export var shop := "cafe"
var materials := {}
var rng := RandomNumberGenerator.new()

func material_for(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		materials[key] = mat
	return materials[key]

func box_at(p: Vector3, s: Vector3, color: Color, solid := false) -> void:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = s
	mesh.material = material_for(color)
	visual.mesh = mesh
	visual.position = p
	add_child(visual)
	if solid:
		collision_box(p, s)

func collision_box(p: Vector3, s: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = s
	shape.shape = box
	body.position = p
	body.add_child(shape)
	add_child(body)

func cylinder_at(p: Vector3, radius: float, height: float, color: Color, top := -1.0) -> void:
	var visual := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0 else top
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.material = material_for(color)
	visual.mesh = mesh
	visual.position = p
	add_child(visual)

func oval_at(p: Vector3, radii: Vector3, color: Color) -> void:
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = material_for(color)
	visual.mesh = mesh
	visual.scale = radii
	visual.position = p
	add_child(visual)

func donut_at(p: Vector3, icing: Color) -> void:
	for layer in range(2):
		var visual := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.032
		mesh.outer_radius = 0.085
		mesh.rings = 12
		mesh.ring_segments = 6
		mesh.material = material_for(Color("c58a42") if layer == 0 else icing)
		visual.mesh = mesh
		visual.position = p + Vector3(0, 0.019 * layer, 0)
		visual.scale.y = 0.75 if layer == 0 else 0.40
		add_child(visual)
	for angle in range(6):
		var a := angle * TAU / 6.0
		box_at(p + Vector3(cos(a) * 0.058, 0.031, sin(a) * 0.058), Vector3(0.018, 0.006, 0.007), Color("f5d9a1"))

func scale_fixtures_from(start: int, pivot: Vector3, factor: float) -> void:
	var parts := get_children().slice(start)
	var group := Node3D.new()
	group.name = "ScaledFixture"
	add_child(group)
	for part in parts:
		part.reparent(group, false)
	group.position = pivot * (1.0 - factor)
	group.scale = Vector3.ONE * factor

func label_at(text: String, p: Vector3, color: Color, size: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = size / 48.0
	label.modulate = color
	label.position = p
	add_child(label)

func _ready() -> void:
	rng.seed = 37
	var wall := Color("d5c7a5")
	var trim := Color("526d68")
	var wood := Color("98633d")
	match shop:
		"cafe":
			wall = Color("dcc29b")
			trim = Color("48746c")
		"studio":
			wall = Color("c7cdd1")
			trim = Color("526782")
		"market":
			wall = Color("d1c8a4")
			trim = Color("527345")
		"bakery":
			wall = Color("ead1af")
			trim = Color("a46155")
	# The room is 3.54 by 2.62 m, with a 1.35 m storefront opening.
	box_at(Vector3(0, -0.055, 0), Vector3(3.60, 0.11, 2.70), wood, true)
	for i in range(12):
		for j in range(8):
			var shade := wood.lightened(rng.randf_range(0.02, 0.16))
			box_at(Vector3(-1.62 + i * 0.295, 0.006, -1.14 + j * 0.325), Vector3(0.291, 0.012, 0.32), shade)
	box_at(Vector3(0, 1.06, -1.27), Vector3(3.55, 2.12, 0.10), wall, true)
	for x in [-1.73, 1.73]:
		box_at(Vector3(x, 1.06, 0), Vector3(0.10, 2.12, 2.60), wall, true)
		box_at(Vector3(x * 0.966, 0.075, 0), Vector3(0.035, 0.15, 2.50), trim)
	# Front wall has a real doorway and two glazed display panels.
	for x in [-1.08, 1.08]:
		box_at(Vector3(x, 1.06, 1.27), Vector3(1.38, 2.12, 0.10), wall, true)
		box_at(Vector3(x, 0.74, 1.205), Vector3(1.16, 0.89, 0.025), trim)
		box_at(Vector3(x, 0.74, 1.184), Vector3(1.05, 0.78, 0.022), Color("739ca0"))
		for offset in [-0.34, 0, 0.34]:
			box_at(Vector3(x + offset, 0.40, 1.16), Vector3(0.17, 0.17, 0.11), Color("c39b68"))
	box_at(Vector3(0, 1.76, 1.27), Vector3(0.80, 0.72, 0.10), wall, true)
	for x in [-0.40, 0.40]:
		box_at(Vector3(x, 0.70, 1.25), Vector3(0.055, 1.40, 0.12), trim)
	box_at(Vector3(0, 1.39, 1.25), Vector3(0.85, 0.06, 0.12), trim)
	box_at(Vector3(0, 2.13, 0), Vector3(3.55, 0.08, 2.60), wall, true)
	# A threshold prevents leaving the scene without using the exit.
	collision_box(Vector3(0, 0.68, 1.39), Vector3(0.80, 1.36, 0.08))
	match shop:
		"cafe":
			cafe_furniture(wood, trim)
		"studio":
			studio_furniture(wood, trim)
		"market":
			market_furniture(wood, trim)
		"bakery":
			bakery_furniture(wood, trim)
	label_at(shop.to_upper(), Vector3(0, 1.77, -1.205), trim, 0.22)
	for x in [-0.95, 0.95]:
		box_at(Vector3(x, 2.065, 0), Vector3(0.52, 0.04, 0.22), Color("fff0cf"))

func counter(p: Vector3, width: float, wood: Color, trim: Color) -> void:
	box_at(p + Vector3(0, 0.27, 0), Vector3(width, 0.54, 0.38), trim, true)
	box_at(p + Vector3(0, 0.55, 0), Vector3(width + 0.04, 0.06, 0.42), wood)
	for x in range(int(width / 0.20)):
		box_at(p + Vector3(-width / 2 + 0.10 + x * 0.20, 0.28, 0.194), Vector3(0.012, 0.40, 0.012), wood)

func shelves(wood: Color, trim: Color, factor := 1.0) -> void:
	for x in [-1.47, 1.47]:
		var start := get_child_count()
		collision_box(Vector3(x, 0.60, -0.05), Vector3(0.34, 1.20, 1.35))
		box_at(Vector3(signf(x) * 1.63, 0.60, -0.05), Vector3(0.04, 1.20, 1.35), trim)
		for end in [-0.71, 0.61]:
			box_at(Vector3(x, 0.60, end), Vector3(0.34, 1.20, 0.035), trim)
		for z in [0.13, 0.47, 0.81, 1.17]:
			box_at(Vector3(x, z, -0.05), Vector3(0.34, 0.045, 1.38), wood)
			if z < 1.1:
				var goods := [Color("cba460"), Color("a96743"), Color("8b9d55")]
				for i in range(4):
					var dz: float = -0.49 + i * 0.32
					if shop == "market":
						market_goods(Vector3(x, z + 0.023, dz - 0.05), i + int(z * 10), -signf(x))
					else:
						box_at(Vector3(x, z + 0.12, dz - 0.05), Vector3(0.23, 0.19, 0.24), goods[(i + int(z * 10)) % 3])
						box_at(Vector3(x - signf(x) * 0.12, z + 0.12, dz - 0.05), Vector3(0.012, 0.07, 0.13), Color("e3d4ad"))
		if factor < 1.0:
			scale_fixtures_from(start, Vector3(signf(x) * 1.64, 0.012, -0.05), factor)

func register_at(p: Vector3) -> void:
	var dark := Color("39494b")
	box_at(p + Vector3(0, 0.055, 0), Vector3(0.31, 0.11, 0.29), dark)
	box_at(p + Vector3(0, 0.055, 0.151), Vector3(0.24, 0.025, 0.015), Color("aeb5ae"))
	box_at(p + Vector3(0, 0.129, 0.06), Vector3(0.24, 0.045, 0.15), Color("667573"))
	for row in range(2):
		for col in range(3):
			box_at(p + Vector3(-0.07 + col * 0.07, 0.155, 0.02 + row * 0.06), Vector3(0.045, 0.014, 0.04), Color("d8d2bb"))
	box_at(p + Vector3(0, 0.15, -0.10), Vector3(0.035, 0.18, 0.035), dark)
	box_at(p + Vector3(0, 0.24, -0.10), Vector3(0.22, 0.10, 0.045), dark)
	box_at(p + Vector3(0, 0.24, -0.074), Vector3(0.17, 0.06, 0.012), Color("86b99b"))

func cafe_furniture(wood: Color, trim: Color) -> void:
	var start := get_child_count()
	counter(Vector3(0, 0.012, -0.88), 2.55, wood, trim)
	box_at(Vector3(-0.85, 0.77, -0.90), Vector3(0.40, 0.29, 0.27), Color("687577"))
	box_at(Vector3(-0.85, 0.66, -0.72), Vector3(0.36, 0.045, 0.16), Color("39494b"))
	for x in [-0.35, -0.10, 0.15]:
		cylinder_at(Vector3(x, 0.68, -0.86), 0.065, 0.13, Color("e3d4ad"), 0.075)
	register_at(Vector3(0.90, 0.612, -0.88))
	scale_fixtures_from(start, Vector3(0, 0.012, -0.88), 0.82)
	for x in [-1.18, 1.18]:
		start = get_child_count()
		cylinder_at(Vector3(x, 0.43, 0.27), 0.27, 0.055, wood)
		cylinder_at(Vector3(x, 0.22, 0.27), 0.045, 0.40, trim)
		cylinder_at(Vector3(x, 0.035, 0.27), 0.16, 0.04, trim)
		collision_box(Vector3(x, 0.22, 0.27), Vector3(0.46, 0.44, 0.46))
		box_at(Vector3(x, 0.21, 0.76), Vector3(0.32, 0.045, 0.30), wood)
		for dx in [-0.12, 0.12]:
			for dz in [-0.10, 0.10]:
				box_at(Vector3(x + dx, 0.105, 0.76 + dz), Vector3(0.035, 0.20, 0.035), trim)
			box_at(Vector3(x + dx, 0.34, 0.88), Vector3(0.035, 0.27, 0.035), trim)
		box_at(Vector3(x, 0.44, 0.88), Vector3(0.30, 0.10, 0.04), trim)
		collision_box(Vector3(x, 0.22, 0.76), Vector3(0.32, 0.44, 0.30))
		scale_fixtures_from(start, Vector3(signf(x) * 1.55, 0.012, 0.50), 0.85)

func studio_furniture(wood: Color, trim: Color) -> void:
	var start := get_child_count()
	counter(Vector3(0, 0.012, -0.92), 2.6, wood, trim)
	for x in [-0.8, -0.5, -0.2]:
		cylinder_at(Vector3(x, 0.70, -0.92), 0.055, 0.16, Color("ba7655"))
	register_at(Vector3(0.85, 0.612, -0.92))
	scale_fixtures_from(start, Vector3(0, 0.012, -0.92), 0.82)
	for x in [-1.18, 1.18]:
		start = get_child_count()
		box_at(Vector3(x, 0.31, 0.22), Vector3(0.43, 0.60, 0.40), wood, true)
		box_at(Vector3(x, 0.91, 0.16), Vector3(0.045, 0.64, 0.045), wood)
		box_at(Vector3(x, 0.96, 0.19), Vector3(0.42, 0.44, 0.035), Color("e6dbbc"))
		box_at(Vector3(x, 0.96, 0.212), Vector3(0.29, 0.29, 0.014), trim)
		scale_fixtures_from(start, Vector3(signf(x) * 1.55, 0.012, 0.22), 0.82)

func market_goods(p: Vector3, variant: int, inward: float) -> void:
	match variant % 3:
		0:
			# Canned goods with paper labels and metal lids.
			cylinder_at(p + Vector3(0, 0.085, 0), 0.078, 0.17, Color("b76640"))
			cylinder_at(p + Vector3(0, 0.085, 0), 0.080, 0.065, Color("e3c88d"))
			cylinder_at(p + Vector3(0, 0.172, 0), 0.078, 0.012, Color("929b96"))
		1:
			# Bottles and caps.
			cylinder_at(p + Vector3(0, 0.065, 0), 0.060, 0.13, Color("497d63"))
			cylinder_at(p + Vector3(0, 0.15, 0), 0.032, 0.06, Color("497d63"))
			cylinder_at(p + Vector3(0, 0.184, 0), 0.034, 0.022, Color("d1aa5b"))
			cylinder_at(p + Vector3(0, 0.075, 0), 0.062, 0.048, Color("e2c894"))
		2:
			# Boxed pantry goods, with a front label facing the aisle.
			box_at(p + Vector3(0, 0.10, 0), Vector3(0.17, 0.20, 0.21), Color("bd9049"))
			box_at(p + Vector3(inward * 0.087, 0.11, 0), Vector3(0.012, 0.09, 0.15), Color("e5d3a5"))

func market_furniture(wood: Color, trim: Color) -> void:
	shelves(wood, trim, 0.78)
	var start := get_child_count()
	counter(Vector3(0, 0.012, -0.86), 2.45, wood, trim)
	for i in range(4):
		var x: float = -0.96 + i * 0.47
		box_at(Vector3(x, 0.63, -0.86), Vector3(0.40, 0.06, 0.32), wood)
		for k in range(4):
			var fruit := Color("c95839") if i == 0 else (Color("d59b38") if i == 1 else Color("83a749"))
			oval_at(Vector3(x - 0.10 + (k % 2) * 0.20, 0.70, -0.94 + floori(float(k) / 2.0) * 0.16), Vector3(0.072, 0.072, 0.072), fruit)
	var register := Color("39494b")
	box_at(Vector3(1.04, 0.65, -0.86), Vector3(0.31, 0.11, 0.29), register)
	box_at(Vector3(1.04, 0.65, -0.709), Vector3(0.24, 0.025, 0.015), Color("aeb5ae"))
	box_at(Vector3(1.04, 0.724, -0.80), Vector3(0.24, 0.045, 0.15), Color("667573"))
	for row in range(2):
		for col in range(3):
			box_at(Vector3(0.97 + col * 0.07, 0.75, -0.84 + row * 0.06), Vector3(0.045, 0.014, 0.04), Color("d8d2bb"))
	box_at(Vector3(1.04, 0.76, -0.96), Vector3(0.035, 0.18, 0.035), register)
	box_at(Vector3(1.04, 0.85, -0.96), Vector3(0.22, 0.10, 0.045), register)
	box_at(Vector3(1.04, 0.85, -0.934), Vector3(0.17, 0.06, 0.012), Color("86b99b"))
	scale_fixtures_from(start, Vector3(0, 0.012, -0.86), 0.82)

func bakery_furniture(wood: Color, trim: Color) -> void:
	shelves(wood, trim, 0.78)
	var start := get_child_count()
	counter(Vector3(0, 0.012, -0.86), 2.45, wood, trim)
	# Trays and baked goods move with the counter when it is resized.
	for x in [-0.94, -0.48, 0.04]:
		box_at(Vector3(x, 0.61, -0.85), Vector3(0.38, 0.025, 0.32), Color("747b79"))
	box_at(Vector3(0.60, 0.61, -0.85), Vector3(0.55, 0.025, 0.32), Color("747b79"))
	# Round country loaf with a pale score.
	oval_at(Vector3(-0.94, 0.72, -0.85), Vector3(0.15, 0.10, 0.13), Color("b97832"))
	box_at(Vector3(-0.94, 0.813, -0.85), Vector3(0.15, 0.012, 0.025), Color("e1b572"))
	# Baguettes and a rectangular sandwich loaf.
	for z in [-0.93, -0.79]:
		oval_at(Vector3(-0.48, 0.678, z), Vector3(0.18, 0.055, 0.055), Color("d39847"))
		for x in [-0.57, -0.48, -0.39]:
			box_at(Vector3(x, 0.729, z), Vector3(0.014, 0.009, 0.067), Color("ebc17c"))
	box_at(Vector3(0.04, 0.682, -0.85), Vector3(0.28, 0.12, 0.22), Color("a96830"))
	oval_at(Vector3(0.04, 0.74, -0.85), Vector3(0.14, 0.045, 0.11), Color("cb9049"))
	# Strawberry, chocolate and vanilla doughnuts.
	for x in [0.41, 0.59, 0.77]:
		var icing := Color("d87d91") if x < 0.5 else (Color("67412f") if x < 0.7 else Color("e5c99a"))
		donut_at(Vector3(x, 0.642, -0.85), icing)
	# Cash drawer, keypad and raised customer display.
	var register := Color("39494b")
	box_at(Vector3(1.04, 0.65, -0.86), Vector3(0.31, 0.11, 0.29), register)
	box_at(Vector3(1.04, 0.65, -0.709), Vector3(0.24, 0.025, 0.015), Color("aeb5ae"))
	box_at(Vector3(1.04, 0.724, -0.80), Vector3(0.24, 0.045, 0.15), Color("667573"))
	for row in range(2):
		for col in range(3):
			box_at(Vector3(0.97 + col * 0.07, 0.75, -0.84 + row * 0.06), Vector3(0.045, 0.014, 0.04), Color("d8d2bb"))
	box_at(Vector3(1.04, 0.76, -0.96), Vector3(0.035, 0.18, 0.035), register)
	box_at(Vector3(1.04, 0.85, -0.96), Vector3(0.22, 0.10, 0.045), register)
	box_at(Vector3(1.04, 0.85, -0.934), Vector3(0.17, 0.06, 0.012), Color("86b99b"))
	scale_fixtures_from(start, Vector3(0, 0.012, -0.86), 0.82)

func near_exit(player: Node3D) -> bool:
	var p := player.global_position
	return absf(p.x) < 0.55 and p.z > 0.72 and p.z < 1.40

func interact_player(player: Node3D) -> void:
	if near_exit(player):
		var side := 1.0 if shop == "bakery" else -1.0
		var z := 7.2 if shop == "cafe" else (-7.2 if shop in ["market", "bakery"] else 0.0)
		Travel.travel(get_tree(), "res://main.tscn", Vector3(side * 4.12, 0.22, z), side * PI / 2.0)

func _process(_delta: float) -> void:
	var player := get_node_or_null("Player") as Node3D
	var prompt := get_node_or_null("HUD/Interaction") as Label
	if player and prompt:
		prompt.text = "F  •  Exit " + shop if near_exit(player) else ""
