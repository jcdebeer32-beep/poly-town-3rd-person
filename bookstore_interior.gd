extends Node3D

const Travel = preload("res://scene_travel.gd")
const INTERIOR_SCALE := 0.8

func add_box(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	body.position = center * INTERIOR_SCALE
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size * INTERIOR_SCALE
	shape.shape = box
	body.add_child(shape)
	add_child(body)

func add_furniture_box(center: Vector3, size: Vector3) -> void:
	var adjusted_center := center
	var adjusted_size := size
	adjusted_center.y = 0.024 + (center.y - 0.024) * 0.72
	adjusted_size.y *= 0.72
	add_box(adjusted_center, adjusted_size)

func _ready() -> void:
	add_box(Vector3(0, -0.045, 0), Vector3(5.32, 0.138, 3.97))
	add_box(Vector3(0, 1.55, -1.85), Vector3(5.2, 3.1, 0.15))
	add_box(Vector3(0, 1.55, 1.85), Vector3(5.2, 3.1, 0.15))
	add_box(Vector3(0, 3.15, 0), Vector3(5.2, 0.1, 3.85))
	for x in [-2.525, 2.525]:
		add_box(Vector3(x, 1.55, 0), Vector3(0.15, 3.1, 3.85))
	for x in [-1.83, -0.61, 0.61, 1.83]:
		add_furniture_box(Vector3(x, 1.08, -1.57), Vector3(1.05, 2.16, 0.34))
	for x in [-2.25, 2.25]:
		for y in [-0.62, 0.56]:
			add_furniture_box(Vector3(x, 0.98, -y), Vector3(0.34, 1.96, 0.98))
	add_furniture_box(Vector3(0, 0.56, -0.275), Vector3(1.5, 1.12, 0.65))
	add_furniture_box(Vector3(1.55, 0.39, 1.13), Vector3(0.93, 0.78, 0.54))
	add_furniture_box(Vector3(-1.55, 0.45, 1.08), Vector3(0.56, 0.90, 0.52))
	add_furniture_box(Vector3(-0.98, 0.22, 1.1), Vector3(0.32, 0.44, 0.35))
	var ceiling := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(5.2, 0.08, 3.85)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.65, 0.55, 0.4)
	mesh.material = material
	ceiling.mesh = mesh
	ceiling.scale = Vector3.ONE * INTERIOR_SCALE
	ceiling.position.y = 3.12 * INTERIOR_SCALE
	add_child(ceiling)

func near_exit(player: Node3D) -> bool:
	var p := player.global_position
	return absf(p.x) < 0.7 * INTERIOR_SCALE and p.z > 1.05 * INTERIOR_SCALE and p.z < 1.85 * INTERIOR_SCALE

func interact_player(player: Node3D) -> void:
	if near_exit(player):
		Travel.travel(get_tree(), "res://main.tscn", Vector3(4.12, 0.22, 7.2), PI / 2.0)

func _process(_delta: float) -> void:
	var player := get_node_or_null("Player") as Node3D
	var prompt := get_node_or_null("HUD/Interaction") as Label
	if player and prompt:
		prompt.text = "F  •  Exit bookstore" if near_exit(player) else ""
