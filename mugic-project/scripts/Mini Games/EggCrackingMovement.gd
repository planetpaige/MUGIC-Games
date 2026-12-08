class_name EggCrackingMovement
extends MugicMovement
## Attach to a Node3D/MeshInstance3D, then forward parsed motion to apply_motion().
## A short sequence of downward jolts or Space presses calls crack_egg().
## Connect egg_cracked for game-specific animation, sound, or station behavior.

signal egg_cracked(data: Dictionary)
signal flick_progress_changed(count: int, required: int)

@export_range(1, 10, 1) var required_flicks := 2
@export_range(0.3, 10.0, 0.1) var flick_window_seconds := 1.5
## Maximum angle away from straight down, relative to the calibrated resting grip.
@export_range(1.0, 89.0, 1.0) var downward_cone_degrees := 45.0

var is_cracked := false
var flick_count := 0
var _sequence_started_ms := -1


func _init() -> void:
	action_name = &"crack_egg"


func _perform_action(_action: StringName, data: Dictionary) -> bool:
	if is_cracked:
		return false
	if data.get("flick", false) and not _is_downward_flick(data):
		return false
	_expire_sequence()
	if flick_count == 0:
		_sequence_started_ms = Time.get_ticks_msec()
	flick_count += 1
	flick_progress_changed.emit(flick_count, required_flicks)
	if flick_count >= required_flicks:
		crack_egg(data)
	# Partial progress is an accepted action too: it must consume the base cooldown.
	return true


func _is_downward_flick(data: Dictionary) -> bool:
	var acc: Variant = data.get("acc")
	var rest_acc: Variant = data.get("rest_acc")
	if not (acc is Vector3 and rest_acc is Vector3):
		return false
	# At rest the accelerometer's gravity response points up. Subtract it to
	# estimate the jolt's acceleration in the same controller grip.
	var up: Vector3 = rest_acc
	var jolt: Vector3 = acc - up
	if not up.is_finite() or up.is_zero_approx() or not jolt.is_finite() or jolt.is_zero_approx():
		return false
	return jolt.normalized().dot(-up.normalized()) >= cos(deg_to_rad(downward_cone_degrees))


func _process(_delta: float) -> void:
	_expire_sequence()


func _expire_sequence() -> void:
	if is_cracked or flick_count == 0:
		return
	if Time.get_ticks_msec() - _sequence_started_ms >= flick_window_seconds * 1000.0:
		flick_count = 0
		_sequence_started_ms = -1
		flick_progress_changed.emit(flick_count, required_flicks)


func crack_egg(data: Dictionary = {}) -> bool:
	if is_cracked or not _accepts_input():
		return false
	# Set state before notifying listeners so repeated/reentrant input cannot complete twice.
	is_cracked = true
	egg_cracked.emit(data)
	return true


func reset_movement() -> void:
	super.reset_movement()
	is_cracked = false
	flick_count = 0
	_sequence_started_ms = -1
	flick_progress_changed.emit(flick_count, required_flicks)
