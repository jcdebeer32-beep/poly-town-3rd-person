extends RefCounted

static func travel(tree: SceneTree, scene_path: String, position: Vector3, yaw: float) -> void:
	tree.set_meta("arrival_position", position)
	tree.set_meta("arrival_yaw", yaw)
	tree.call_deferred("change_scene_to_file", scene_path)
