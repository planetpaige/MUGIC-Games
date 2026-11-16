class_name EggCrackingMovement
extends MugicMovement
## Attach to a Node3D/MeshInstance3D, then forward parsed motion to apply_motion().
## A short sequence of parser flicks (jolts) or Space presses calls crack_egg().
## Connect egg_cracked for game-specific animation, sound, or station behavior.

signal egg_cracked(data: Dictionary)
signal flick_progress_changed(count: int, required: int)

@export_range(1, 10, 1) var required_flicks := 2
@export_range(0.3, 10.0, 0.1) var flick_window_seconds := 1.5

var is_cracked := false
var flick_count := 0
var _sequence_started_ms := -1


func _init() -> void:
	action_name = &"crack_egg"


func _perform_action(_action: StringName, data: Dictionary) -> bool:
	if is_cracked:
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
