extends Node3D

const Cabin = preload("res://car_cabin.gd")
const BonnetMotion = preload("res://assets/bonnet_grounded.glb")
const TrunkMotion = preload("res://assets/trunk_grounded.glb")
const Model = preload("res://assets/car_entry_lids.glb")
const START_TIME := 61.0 / 24.0
const OPEN_TIME := 4.625
const GROUND := 0.065
enum State { IDLE, APPROACH, ENTERING, SEATED, EXITING, OPENING, OPEN, LID_APPROACH, LID_ACTION, CLOSING }
@export var cabin_style := 0
@export var paint_color := Color("d5a43e")
var state := State.IDLE
var model: Node3D
var animator: AnimationPlayer
var rig: Node3D
var occupant: CharacterBody3D
var points: Array[Vector3] = []
var point_index := 0
var resume_open := false
var original_layer := 2
var original_mask := 1
var trunk_pivot: Node3D
var trunk_open := false
var bonnet_pivot: Node3D
var bonnet_open := false
var bonnet_tween: Tween
var trunk_tween: Tween
var enter_after_open := false
var closing_door := false
var leave_open_on_exit := false
var lid_kind := ""
var lid_target_open := false
var lid_return_state := State.IDLE

func _ready() -> void:
	model = Model.instantiate() as Node3D
	add_child(model)
	var paint := (model.get_node("Body") as MeshInstance3D).get_active_material(0)
	if paint is StandardMaterial3D:
		var colored := paint.duplicate() as StandardMaterial3D
		colored.albedo_color = paint_color
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			for surface in range(mesh.mesh.get_surface_count()):
				if mesh.get_active_material(surface) == paint:
					mesh.set_surface_override_material(surface, colored)
	var cabin := Cabin.new()
	add_child(cabin)
	cabin.setup(model, cabin_style)
	setup_trunk()
	setup_bonnet()

	animator = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	setup_lid_motions()
	rig = model.get_node("Human Rig") as Node3D
	animator.play("CarEntry")
	animator.seek(0, true)
	animator.pause()
	rig.visible = false

func distance_to_player(player: Node3D) -> float:
	var p := to_local(player.global_position)
	var nearest := Vector2(clampf(p.x, -0.44, 0.44), clampf(p.z, -0.85, 0.85))
	return Vector2(p.x, p.z).distance_to(nearest)


func begin_entry(player: CharacterBody3D, continue_into_car := false, close_door := false) -> void:
	if state != State.IDLE and state != State.OPEN:
		return
	closing_door = close_door and state == State.OPEN
	enter_after_open = continue_into_car
	resume_open = state == State.OPEN
	occupant = player
	occupant.call("claim_car", self)
	original_layer = occupant.collision_layer
	original_mask = occupant.collision_mask
	occupant.collision_layer = 0
	occupant.collision_mask = 0
	occupant.velocity = Vector3.ZERO
	animator.play("CarEntry")
	animator.seek(OPEN_TIME if resume_open else START_TIME, true)
	animator.pause()
	rig.visible = false
	var p := to_local(occupant.global_position)
	points.clear()
	if p.x < -0.55:
		var end_z := 1.10 if p.z >= 0 else -1.10
		if absf(p.z) < 1.02:
			points.append(to_global(Vector3(p.x, p.y, end_z)))
		points.append(to_global(Vector3(0.74, p.y, end_z if absf(p.z) < 1.02 else p.z)))
	elif p.x < 0.58:
		points.append(to_global(Vector3(0.74, p.y, p.z)))
	points.append(to_global(Vector3(1.06 if resume_open else 0.73, p.y, 0.08 if resume_open else 0.084)))
	point_index = 0
	state = State.APPROACH
func release_at_door() -> void:
	var local_rig := to_local(rig.global_position)
	occupant.global_position = to_global(Vector3(local_rig.x + 0.08, GROUND, local_rig.z))
	rig.visible = false
	var visual := occupant.get_node("Visual") as Node3D
	visual.visible = true
	var toward_car := global_position - occupant.global_position
	visual.rotation.y = atan2(toward_car.x, toward_car.z)
	occupant.collision_layer = original_layer
	occupant.collision_mask = original_mask
	occupant.velocity = Vector3.ZERO
	occupant.set("active_car", null)
	occupant = null

func cancel_entry() -> void:
	if not is_instance_valid(occupant):
		return
	if state == State.EXITING:
		leave_open_on_exit = true
		return
	if state == State.LID_APPROACH:
		occupant.collision_layer = original_layer
		occupant.collision_mask = original_mask
		occupant.velocity = Vector3.ZERO
		occupant.set("active_car", null)
		occupant = null
		state = lid_return_state
		return
	if state == State.APPROACH:
		occupant.get_node("Visual").visible = true
		rig.visible = false
		occupant.collision_layer = original_layer
		occupant.collision_mask = original_mask
		occupant.velocity = Vector3.ZERO
		occupant.set("active_car", null)
		occupant = null
		state = State.OPEN if resume_open else State.IDLE
	elif state == State.CLOSING:
		animator.pause()
		animator.seek(OPEN_TIME, true)
		release_at_door()
		state = State.OPEN
	elif state == State.OPENING or state == State.ENTERING:
		animator.pause()
		animator.seek(OPEN_TIME, true)
		release_at_door()
		state = State.OPEN
func request_exit() -> void:
	if state != State.SEATED:
		return
	leave_open_on_exit = false
	state = State.EXITING
	animator.play_backwards("CarEntry")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(occupant):
		return
	if state == State.LID_ACTION:
		update_lid_motion()
		return
	if state == State.APPROACH or state == State.LID_APPROACH:
		var dest := points[point_index]
		var d := dest - occupant.global_position
		d.y = 0
		if d.length() < 0.025:
			point_index += 1
			if point_index >= points.size():
				if state == State.LID_APPROACH:
					start_lid_motion()
					return
				occupant.get_node("Visual").visible = false
				rig.visible = true
				if closing_door:
					animator.play_backwards("CarEntry")
					animator.seek(OPEN_TIME, true)
					state = State.CLOSING
				else:
					animator.play("CarEntry")
					animator.seek(OPEN_TIME if resume_open else START_TIME, true)
					state = State.ENTERING if resume_open else State.OPENING
			return
		var step := d.normalized() * minf(1.55 * delta, d.length())
		occupant.global_position += step
		var visual := occupant.get_node("Visual") as Node3D
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(d.x, d.z), minf(1, 12 * delta))
		var walk := occupant.get("animator") as AnimationPlayer
		if walk and walk.has_animation("Jog in Place") and walk.current_animation != "Jog in Place":
			walk.play("Jog in Place", 0.12)
	elif state == State.OPENING or state == State.ENTERING or state == State.EXITING or state == State.SEATED or state == State.CLOSING:
		var local_rig := to_local(rig.global_position)
		var seated := clampf((animator.current_animation_position - OPEN_TIME) / 1.15, 0, 1)
		var height := lerpf(maxf(0, local_rig.y - 0.449), 0.17, seated)
		occupant.global_position = to_global(Vector3(local_rig.x, height, local_rig.z))
		if state == State.OPENING and animator.current_animation_position >= OPEN_TIME:
			if enter_after_open:
				animator.seek(OPEN_TIME, true)
				state = State.ENTERING
			else:
				animator.pause()
				animator.seek(OPEN_TIME, true)
				release_at_door()
				state = State.OPEN
		elif state == State.ENTERING and not animator.is_playing():
			state = State.SEATED
		elif state == State.CLOSING and animator.current_animation_position <= START_TIME:
			animator.pause()
			animator.seek(START_TIME, true)
			release_at_door()
			state = State.IDLE
		elif state == State.EXITING and leave_open_on_exit and animator.current_animation_position <= OPEN_TIME:
			animator.pause()
			animator.seek(OPEN_TIME, true)
			release_at_door()
			state = State.OPEN
		elif state == State.EXITING and animator.current_animation_position <= START_TIME:
			animator.pause()
			animator.seek(START_TIME, true)
			release_at_door()
			state = State.IDLE
func setup_trunk() -> void:
	trunk_pivot = Node3D.new()
	trunk_pivot.name = "TrunkHinge"
	model.add_child(trunk_pivot)
	trunk_pivot.position = Vector3(0, 0.625, -0.518)
	for part_name in ["Trunk lid and shut line", "Trunk latch surround", "Trunk latch"]:
		var piece := model.get_node_or_null(NodePath(part_name))
		if piece:
			piece.reparent(trunk_pivot, true)

func car_actions() -> Array:
	var actions := [{"id": "enter", "label": "Enter car"},
		{"id": "trunk", "label": "Close trunk" if trunk_open else "Open trunk"},
		{"id": "bonnet", "label": "Close bonnet" if bonnet_open else "Open bonnet"}]
	if state == State.IDLE or state == State.OPEN:
		actions.append({"id": "door", "label": "Close door" if state == State.OPEN else "Open door"})
	return actions

func perform_action(action: String, player: CharacterBody3D) -> void:
	match action:
		"enter":
			begin_entry(player, true)
		"door":
			begin_entry(player, false, state == State.OPEN)
		"bonnet", "trunk":
			begin_lid_action(action, player)
func setup_bonnet() -> void:
	bonnet_pivot = Node3D.new()
	bonnet_pivot.name = "BonnetHinge"
	model.add_child(bonnet_pivot)
	bonnet_pivot.position = Vector3(0, 0.625, 0.518)
	var lid := model.get_node_or_null("Bonnet lid and shut line")
	if lid:
		lid.reparent(bonnet_pivot, true)




func setup_lid_motions() -> void:
	var library := AnimationLibrary.new()
	for pair in [[BonnetMotion, "Bonnet"], [TrunkMotion, "Trunk"]]:
		var source: Node = pair[0].instantiate()
		var player := source.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player and player.has_animation("Human Rig"):
			var clip := player.get_animation("Human Rig").duplicate() as Animation
			var source_rig := source.get_node("Human Rig") as Node3D
			# NOTE: only position + rotation tracks are added here on purpose.
			# A scale track must NOT be added: CarEntry has no scale track, so if any
			# animation in this player claims the rig's scale, seeking CarEntry resets
			# the rig scale to identity (1,1,1) and the character renders ~2.26x too
			# big while entering. The source rig scale (0.4425) equals the car rig's
			# rest scale anyway, so pinning it is redundant.
			for track_type in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
				var track := clip.add_track(track_type)
				clip.track_set_path(track, NodePath("Human Rig"))
				var value: Variant = source_rig.position
				if track_type == Animation.TYPE_ROTATION_3D:
					value = source_rig.quaternion
				clip.track_insert_key(track, 0, value)
			library.add_animation(pair[1], clip)
		source.free()
	animator.add_animation_library("LidMotion", library)

func begin_lid_action(kind: String, player: CharacterBody3D) -> void:
	if state != State.IDLE and state != State.OPEN:
		return
	lid_return_state = state
	lid_kind = kind
	lid_target_open = not (bonnet_open if kind == "bonnet" else trunk_open)
	occupant = player
	occupant.call("claim_car", self)
	original_layer = occupant.collision_layer
	original_mask = occupant.collision_mask
	occupant.collision_layer = 0
	occupant.collision_mask = 0
	occupant.velocity = Vector3.ZERO
	var p := to_local(occupant.global_position)
	var target_z := 0.99 if kind == "bonnet" else -0.99
	points.clear()
	if not (p.z * target_z > 0 and absf(p.z) >= 0.94):
		var side := 0.74 if p.x >= 0 else -0.74
		if absf(p.x) < 0.62:
			points.append(to_global(Vector3(side, p.y, p.z)))
		else:
			side = p.x
		points.append(to_global(Vector3(side, p.y, target_z)))
	points.append(to_global(Vector3(0, p.y, target_z)))
	point_index = 0
	state = State.LID_APPROACH
func start_lid_motion() -> void:
	occupant.get_node("Visual").visible = false
	rig.visible = true
	var clip := "LidMotion/Bonnet" if lid_kind == "bonnet" else "LidMotion/Trunk"
	animator.play(clip, 0, 1.0 if lid_target_open else -1.0, not lid_target_open)
	animator.seek(0.0 if lid_target_open else 3.0, true)
	state = State.LID_ACTION

func update_lid_motion() -> void:
	var t := clampf(animator.current_animation_position, 0, 3)
	var lift := smoothstep(17.0 / 24.0, 45.0 / 24.0, t)
	if lid_kind == "bonnet":
		bonnet_pivot.rotation.x = deg_to_rad(-55) * lift
	else:
		trunk_pivot.rotation.x = deg_to_rad(55) * lift
	var local_rig := to_local(rig.global_position)
	occupant.global_position = to_global(Vector3(local_rig.x, 0.065, local_rig.z))
	if not animator.is_playing():
		if lid_kind == "bonnet":
			bonnet_open = lid_target_open
			bonnet_pivot.rotation.x = deg_to_rad(-55) if bonnet_open else 0
		else:
			trunk_open = lid_target_open
			trunk_pivot.rotation.x = deg_to_rad(55) if trunk_open else 0
		var sign_z := 1.0 if lid_kind == "bonnet" else -1.0
		occupant.global_position = to_global(Vector3(0, GROUND, sign_z * 0.99))
		rig.visible = false
		var visual := occupant.get_node("Visual") as Node3D
		visual.visible = true
		var toward := global_position - occupant.global_position
		visual.rotation.y = atan2(toward.x, toward.z)
		occupant.collision_layer = original_layer
		occupant.collision_mask = original_mask
		occupant.velocity = Vector3.ZERO
		occupant.set("active_car", null)
		occupant = null
		animator.play("CarEntry")
		animator.seek(OPEN_TIME if lid_return_state == State.OPEN else 0, true)
		animator.pause()
		state = lid_return_state






