extends CharacterBody3D

const CarWheel = preload("res://car_action_wheel.gd")

@export var walk_speed := 1.549
@export var run_speed := 2.656
@export var jump_velocity := 2.969
@export var mouse_sensitivity := 0.0025
@onready var visual: Node3D = $Visual
@onready var pivot: Node3D = $CameraPivot
@onready var arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var status: Label = $"../HUD/Status"
var animator: AnimationPlayer
var spawn := Vector3.ZERO
var captured := false
var active_car: Node3D
var wheel: Control
var wheel_car: Node3D
var interact_block_until := -1
var tracked_car: Node3D
var cancel_armed := false
var initial_movement := Vector2.ZERO
var tracked_state := -1

func bind_key(action: String, code: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = code
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)

func _ready() -> void:
	bind_key("town_left", KEY_A)
	bind_key("town_right", KEY_D)
	bind_key("town_forward", KEY_W)
	bind_key("town_back", KEY_S)
	bind_key("town_forward", KEY_UP)
	bind_key("town_back", KEY_DOWN)
	bind_key("town_left", KEY_LEFT)
	bind_key("town_right", KEY_RIGHT)
	bind_key("town_jump", KEY_SPACE)
	bind_key("town_run", KEY_SHIFT)
	bind_key("town_reset", KEY_R)
	bind_key("town_interact", KEY_F)
	var tree := get_tree()
	if tree.has_meta("arrival_position"):
		global_position = tree.get_meta("arrival_position")
		pivot.rotation.y = float(tree.get_meta("arrival_yaw", 0.0))
		tree.remove_meta("arrival_position")
		if tree.has_meta("arrival_yaw"):
			tree.remove_meta("arrival_yaw")
	spawn = global_position
	arm.add_excluded_object(get_rid())
	var players := $Visual.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		animator = players[0] as AnimationPlayer
		for anim in animator.get_animation_list():
			var clip := animator.get_animation(anim)
			if "Idle" in anim or "Jog" in anim:
				clip.loop_mode = Animation.LOOP_LINEAR
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	wheel = CarWheel.new()
	layer.add_child(wheel)
	wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_capture(true)

func set_capture(value: bool) -> void:
	captured = value
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if value else Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(status):
		status.text = "Esc release mouse" if value else "Click to resume mouse look"

func claim_car(car: Node3D) -> void:
	active_car = car
	tracked_car = null
	tracked_state = -1
func show_car_wheel(car: Node3D) -> void:
	wheel_car = car
	wheel.show_actions(car.car_actions())

func close_car_wheel(confirm: bool) -> void:
	var action: String = wheel.selected_action()
	wheel.visible = false
	interact_block_until = Engine.get_physics_frames() + 2
	if confirm and is_instance_valid(wheel_car):
		wheel_car.perform_action(action, self)
	wheel_car = null

func _input(event: InputEvent) -> void:
	if not is_instance_valid(wheel) or not wheel.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not wheel.selected_action().is_empty():
			close_car_wheel(true)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		wheel.move_pointer(event.screen_relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			close_car_wheel(false)
		elif event.is_action_pressed("town_interact"):
			if not wheel.selected_action().is_empty():
				close_car_wheel(true)
		elif event.keycode == KEY_UP:
			wheel.move_selection(-1)
		elif event.keycode == KEY_DOWN:
			wheel.move_selection(1)
		else:
			return
		get_viewport().set_input_as_handled()
func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(wheel) and wheel.visible:
		return
	if event is InputEventMouseMotion and captured:
		pivot.rotation.y -= event.relative.x * mouse_sensitivity
		pivot.rotation.x = clampf(pivot.rotation.x - event.relative.y * mouse_sensitivity, -1.15, 0.55)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		set_capture(false)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not captured:
		set_capture(true)
func _physics_process(delta: float) -> void:
	if is_instance_valid(wheel) and wheel.visible:
		velocity = Vector3.ZERO
		return
	if is_instance_valid(active_car):
		var movement := Input.get_vector("town_left", "town_right", "town_forward", "town_back")
		var current_state: int = active_car.get("state")
		if tracked_car != active_car or (current_state == 4 and tracked_state != 4):
			tracked_car = active_car
			initial_movement = movement
			cancel_armed = movement.length_squared() < 0.01
		tracked_state = current_state
		if movement.length_squared() < 0.01:
			cancel_armed = true
		elif cancel_armed or movement.normalized().dot(initial_movement.normalized()) < 0.65:
			active_car.cancel_entry()
		if is_instance_valid(active_car):
			if Input.is_action_just_pressed("town_interact"):
				active_car.request_exit()
			return
	else:
		tracked_car = null
		tracked_state = -1
	if Engine.get_physics_frames() > interact_block_until and Input.is_action_just_pressed("town_interact"):
		var scene := get_tree().current_scene
		if scene and scene.has_method("interact_player"):
			scene.interact_player(self)
			return
	if Input.is_action_just_pressed("town_reset") or global_position.y < -5:
		global_position = spawn
		velocity = Vector3.ZERO
	var input := Input.get_vector("town_left", "town_right", "town_forward", "town_back")
	var yaw_basis := Basis(Vector3.UP, pivot.global_rotation.y)
	var direction := yaw_basis * Vector3(input.x, 0, input.y)
	direction.y = 0
	direction = direction.normalized()
	var speed := run_speed if Input.is_action_pressed("town_run") else walk_speed
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, 7.966 * delta)
	velocity.z = move_toward(velocity.z, target.z, 7.966 * delta)
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	elif Input.is_action_just_pressed("town_jump"):
		velocity.y = jump_velocity
	else:
		velocity.y = -0.1
	# Step onto the 14 cm sidewalk curb.
	var motion := Vector3(velocity.x, 0, velocity.z) * delta
	if is_on_floor() and motion.length_squared() > 0 and test_move(global_transform, motion):
		var raised := global_transform.translated(Vector3.UP * 0.16)
		if not test_move(raised, motion) and test_move(raised, Vector3.DOWN * 0.20):
			global_position.y += 0.16
	move_and_slide()
	if direction.length_squared() > 0.01:
		var angle := atan2(direction.x, direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, angle, minf(1.0, 12.0 * delta))
	if animator:
		var moving := Vector2(velocity.x, velocity.z).length() > 0.2
		var desired := "Jog in Place" if moving else "Idle"
		if animator.has_animation(desired):
			if animator.current_animation != desired:
				animator.play(desired, 0.16)
			animator.speed_scale = (1.3 if speed == run_speed else 0.8) if moving else 1.0












