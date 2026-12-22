extends Node3D

const Travel = preload("res://scene_travel.gd")

func near_exit(player: Node3D) -> bool:
	var p := player.global_position
	return absf(p.x) < 0.55 and p.z > 0.72 and p.z < 1.40

func interact_player(player: Node3D) -> void:
	if near_exit(player):
		Travel.travel(get_tree(), "res://main.tscn", Vector3(-4.12, 0.22, 0.0), -PI / 2.0)

func _process(_delta: float) -> void:
	var player := get_node_or_null("Player") as Node3D
	var prompt := get_node_or_null("HUD/Interaction") as Label
	if player and prompt:
		prompt.text = "F  •  Exit studio" if near_exit(player) else ""

