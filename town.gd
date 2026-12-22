extends Node3D

const CarInteraction = preload("res://car_interaction.gd")

func add_box(parent: Node3D, center: Vector3, size: Vector3, label: String) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	body.name = label.validate_node_name()
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)

func add_interactive_cars() -> void:
	# The town mesh excludes its original vehicle geometry.
	for old_name in ["CarDetails", "CarStyles"]:
		var old := get_node_or_null(old_name) as Node3D
		if old:
			old.visible = false
	var style := 0
	for placement in [
		[Vector3(-1.18, 0, 7.1), 0.0, Color("b14825")],
		[Vector3(1.17, 0, -1.0), PI, Color("426d80")],
		[Vector3(-1.17, 0, -7.8), 0.0, Color("527354")]
	]:
		var car := CarInteraction.new()
		car.position = placement[0]
		car.rotation.y = placement[1]
		car.paint_color = placement[2]
		car.cabin_style = style
		style += 1
		add_child(car)

func nearest_car(player: Node3D) -> Node3D:
	var nearest: Node3D = null
	var best := 0.85
	for child in get_children():
		if child.get_script() == CarInteraction:
			var distance: float = child.distance_to_player(player)
			if distance < best:
				best = distance
				nearest = child
	return nearest
func _ready() -> void:
	add_interactive_cars()
	var collision := Node3D.new()
	collision.name = "TownCollisions"
	add_child(collision)
	# Road and raised sidewalks match the Blender surfaces.
	add_box(collision, Vector3(0, -0.05, 0), Vector3(5.2, 0.23, 22.6), "Road")
	for side in [-1.0, 1.0]:
		add_box(collision, Vector3(side * 6.1, 0.04, 0), Vector3(7, 0.33, 22.6), "Sidewalk")
		add_box(collision, Vector3(side * 9.52, 1.5, 0), Vector3(0.2, 3, 22.6), "Boundary")
		add_box(collision, Vector3(0, 1.5, side * 11.22), Vector3(19.2, 3, 0.2), "Boundary")
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/colliders.json"))
	if data is Array:
		for item in data:
			var c: Array = item.center
			var s: Array = item.size
			add_box(collision, Vector3(c[0], c[1], c[2]), Vector3(s[0], s[1], s[2]), str(item.name))

const Travel = preload("res://scene_travel.gd")

func near_bookstore(player: Node3D) -> bool:
	var p := player.global_position
	return Vector2(p.x - 4.4, p.z - 7.2).length() < 1.25 and p.x < 4.6

func near_workshop(player: Node3D) -> bool:
	var p := player.global_position
	return Vector2(p.x - 4.4, p.z).length() < 1.25 and p.x < 4.6

func remaining_shop(player: Node3D) -> String:
	var p := player.global_position
	if p.x < -4.6 or p.x > 4.6:
		return ""
	for entry in [
		["cafe", -4.4, 7.2],
		["studio", -4.4, 0.0],
		["market", -4.4, -7.2],
		["bakery", 4.4, -7.2]
	]:
		var x: float = entry[1]
		var z: float = entry[2]
		if absf(p.x - x) < 1.25 and Vector2(p.x - x, p.z - z).length() < 1.25:
			return str(entry[0])
	return ""

func interact_player(player: Node3D) -> void:
	var car := nearest_car(player)
	if car:
		player.show_car_wheel(car)
		return
	var shop := remaining_shop(player)
	if not shop.is_empty():
		Travel.travel(get_tree(), "res://" + shop + "_interior.tscn", Vector3(0, 0.06, 0.85), 0.0)
		return
	if near_workshop(player):
		Travel.travel(get_tree(), "res://workshop_interior.tscn", Vector3(0, 0.06, 0.918), 0.0)
		return
	if near_bookstore(player):
		Travel.travel(get_tree(), "res://bookstore_interior.tscn", Vector3(0, 0.06, 1.08), 0.0)

func _process(_delta: float) -> void:
	var prompt := get_node_or_null("HUD/Interaction") as Label
	var player := get_node_or_null("Player") as Node3D
	if prompt and player:
		var active = player.get("active_car")
		if is_instance_valid(active):
			prompt.text = "F  •  Exit car" if active.state == 3 else ""
			return
		var nearby := nearest_car(player)
		if nearby:
			prompt.text = "F  •  Car actions"
			return
		var shop := remaining_shop(player)
		if not shop.is_empty():
			prompt.text = "F  •  Enter " + shop
		elif near_workshop(player):
			prompt.text = "F  •  Enter workshop"
		elif near_bookstore(player):
			prompt.text = "F  •  Enter bookstore"
		else:
			prompt.text = ""





