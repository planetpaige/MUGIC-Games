extends Node3D
## Forward parsed MUGIC packets to apply_motion(). Each flip ends one attempt.
## finished reports whether the indicator was inside the target window.

signal finished(success: bool)

@export_range(0.5, 10.0, 0.1) var cycle_seconds := 3.0
@export_range(0.0, 1.0, 0.01) var window_center := 0.5
@export_range(0.05, 1.0, 0.01) var window_width := 0.2

var cursor_position := 0.0
var is_finished := false
var was_successful := false
var _elapsed := 0.0
var _flip_tween: Tween

@onready var flip_input = $FlipInput
@onready var pancake: Node3D = $Pancake
@onready var _pancake_transform := pancake.transform


func _ready() -> void:
	%InvertPitch.set_pressed_no_signal(flip_input.invert_pitch)
	restart()


func apply_motion(data: Dictionary) -> void:
	flip_input.apply_motion(data)


func _process(delta: float) -> void:
	if not is_finished:
		_elapsed += delta
		cursor_position = pingpong(_elapsed * 2.0 / maxf(cycle_seconds, 0.1), 1.0)
	_update_feedback()


func restart() -> void:
	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	pancake.transform = _pancake_transform
	_elapsed = 0.0
	cursor_position = 0.0
	is_finished = false
	was_successful = false
	flip_input.reset_movement()
	flip_input.movement_enabled = true
	_update_feedback()


func _target_window() -> Vector2:
	return Vector2(
		clampf(window_center - window_width * 0.5, 0.0, 1.0),
		clampf(window_center + window_width * 0.5, 0.0, 1.0)
	)


func _on_flip(_action: StringName, _data: Dictionary) -> void:
	if is_finished:
		return
	var target := _target_window()
	# Vector2 stores rounded endpoints, so include visually exact boundary hits.
	var after_start := cursor_position >= target.x or is_equal_approx(cursor_position, target.x)
	var before_end := cursor_position <= target.y or is_equal_approx(cursor_position, target.y)
	was_successful = after_start and before_end
	is_finished = true
	flip_input.movement_enabled = false
	_flip_tween = create_tween()
	_flip_tween.tween_method(_animate_flip, 0.0, 1.0, 0.7)
	_update_feedback()
	finished.emit(was_successful)


func _animate_flip(progress: float) -> void:
	pancake.position = _pancake_transform.origin + Vector3.UP * sin(PI * progress) * 0.55
	pancake.rotation.x = PI * progress


func _update_feedback() -> void:
	var target := _target_window()
	%TargetZone.anchor_left = target.x
	%TargetZone.anchor_right = target.y
	%Cursor.anchor_left = cursor_position
	%Cursor.anchor_right = cursor_position
	%Ready.visible = not is_finished
	%Success.visible = is_finished and was_successful
	%Miss.visible = is_finished and not was_successful


func _on_invert_pitch_toggled(enabled: bool) -> void:
	flip_input.invert_pitch = enabled
	flip_input.reset_movement()


func _unhandled_key_input(event: InputEvent) -> void:
	if flip_input.keyboard_enabled and is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R or event.keycode == KEY_R:
			restart()
			get_viewport().set_input_as_handled()
