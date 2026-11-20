extends CharacterBody3D
## Keyboard and parsed MUGIC input share the same movement and collision path.

signal back_requested

@export var move_speed := 3.0
@export var look_speed := 1.8

@onready var camera: Camera3D = $Camera3D
@onready var spawn_transform := global_transform
@onready var motion_input = $MugicInput
@onready var status: Label = $Controls/Panel/VBox/Status


func _ready() -> void:
	$Controls/Panel/VBox/Buttons/Mode.pressed.connect(motion_input.toggle_mode)
	$Controls/Panel/VBox/Buttons/Recenter.pressed.connect(motion_input.recenter)
	$Controls/Panel/VBox/Buttons/Reset.pressed.connect(reset_player)
	$Controls/Panel/VBox/Buttons/Back.pressed.connect(func(): back_requested.emit())
	$Controls/Panel/VBox/Inversions/Pitch.set_pressed_no_signal(motion_input.invert_pitch)
	$Controls/Panel/VBox/Inversions/Roll.set_pressed_no_signal(motion_input.invert_roll)
	$Controls/Panel/VBox/Inversions/Yaw.set_pressed_no_signal(motion_input.invert_yaw)
	$Controls/Panel/VBox/Inversions/Pitch.toggled.connect(func(value): motion_input.invert_pitch = value)
	$Controls/Panel/VBox/Inversions/Roll.toggled.connect(func(value): motion_input.invert_roll = value)
	$Controls/Panel/VBox/Inversions/Yaw.toggled.connect(func(value): motion_input.invert_yaw = value)
	var interval: HSlider = $Controls/Panel/VBox/Calibration/Interval
	interval.max_value = maxf(interval.max_value, motion_input.auto_recalibration_seconds)
	interval.set_value_no_signal(motion_input.auto_recalibration_seconds)
	interval.value_changed.connect(_set_recalibration_interval)
	_update_recalibration_label()


func apply_motion(data: Dictionary) -> void:
	motion_input.apply_motion(data)


func _physics_process(delta: float) -> void:
	motion_input.tick(delta)
	var yaw := clampf(Input.get_axis("ui_right", "ui_left") + motion_input.look.x, -1.0, 1.0)
	var pitch := clampf(Input.get_axis("ui_down", "ui_up") + motion_input.look.y, -1.0, 1.0)
	rotate_y(yaw * look_speed * delta)
	camera.rotation.x = clampf(
		camera.rotation.x + pitch * look_speed * delta,
		deg_to_rad(-75.0), deg_to_rad(75.0)
	)

	var input := Input.get_vector(
		"player_move_left", "player_move_right", "player_move_forward", "player_move_back"
	)
	input = (input + motion_input.movement).limit_length()
	if motion_input.look_mode:
		input = Vector2.ZERO
	var direction := global_basis * Vector3(input.x, 0.0, input.y)
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	# The prototype floor has open edges. Return to spawn after walking off it.
	if global_position.y < spawn_transform.origin.y - 5.0:
		reset_player()
	_update_status()


func reset_player() -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	motion_input.stop()


func _set_recalibration_interval(seconds: float) -> void:
	motion_input.auto_recalibration_seconds = seconds
	_update_recalibration_label()


func _update_recalibration_label() -> void:
	var seconds: float = motion_input.auto_recalibration_seconds
	$Controls/Panel/VBox/Calibration/Value.text = "Off" if seconds == 0.0 else "%.1f s" % seconds


func _update_status() -> void:
	var mode := "LOOK" if motion_input.look_mode else "WALK"
	var stream := "Live" if motion_input.armed else "Return MUGIC to neutral"
	if motion_input.sample_age > motion_input.packet_timeout_seconds:
		stream = "Waiting for MUGIC — keyboard available"
	status.text = "%s | %s\nPitch %.1f°   Roll %.1f°   Yaw %.1f°" % [
		mode, stream, motion_input.angles.x, motion_input.angles.z, motion_input.angles.y
	]
	$Controls/Panel/VBox/Buttons/Mode.text = "Switch to Walk (M)" if motion_input.look_mode else "Switch to Look (M)"


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		match code:
			KEY_M:
				motion_input.toggle_mode()
			KEY_C:
				motion_input.recenter()
			KEY_R:
				reset_player()
			KEY_ESCAPE:
				back_requested.emit()
			_:
				return
		get_viewport().set_input_as_handled()
