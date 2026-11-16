class_name MugicMovement
extends Node3D
## Reusable 3D movement receiver. Feed parsed dictionaries through apply_motion().
## Override _apply_movement() for continuous movement and _perform_action() for gestures.
## No Bluetooth ownership: the containing scene supplies the input explicitly.

signal action_triggered(action: StringName, data: Dictionary)

@export var movement_enabled := true
@export var follow_orientation := true
@export var respond_to_flick := true
@export var action_name: StringName = &"flick"
@export_range(0.0, 5.0, 0.01) var cooldown_seconds := 0.25
@export var keyboard_enabled := true
@export var keyboard_key: Key = KEY_SPACE

var _last_action_ms := -1000000000
# Require a neutral packet after startup/reset before accepting a device flick.
var _flick_held := true


func apply_motion(data: Dictionary) -> void:
	if not _accepts_input() or data.is_empty():
		return
	_apply_movement(data)
	var flicked: bool = data.get("flick", false)
	var rising_edge := flicked and not _flick_held
	_flick_held = flicked
	if respond_to_flick and rising_edge:
		handle_action(action_name, data)


func _apply_movement(data: Dictionary) -> void:
	# MugicParser has already calibrated/inverted these angles, in degrees.
	if follow_orientation and data.has("pitch") and data.has("yaw") and data.has("roll"):
		rotation_degrees = Vector3(data["pitch"], data["yaw"], data["roll"])


func handle_action(action: StringName, data: Dictionary = {}) -> bool:
	if not _accepts_input() or action != action_name:
		return false
	var now := Time.get_ticks_msec()
	if now - _last_action_ms < cooldown_seconds * 1000.0:
		return false
	if not _perform_action(action, data):
		return false
	_last_action_ms = now
	action_triggered.emit(action, data)
	return true


func _perform_action(_action: StringName, _data: Dictionary) -> bool:
	return true


func reset_movement() -> void:
	_last_action_ms = -1000000000
	_flick_held = true


func _accepts_input() -> bool:
	return movement_enabled and is_inside_tree() and is_visible_in_tree() and can_process()


func _unhandled_key_input(event: InputEvent) -> void:
	if not keyboard_enabled or not _accepts_input():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == keyboard_key or event.keycode == keyboard_key:
			handle_action(action_name, {"source": "keyboard"})
			get_viewport().set_input_as_handled()
