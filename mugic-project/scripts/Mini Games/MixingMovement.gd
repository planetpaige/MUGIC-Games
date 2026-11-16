class_name MixingMovement
extends MugicMovement
## Forward parsed orientation packets to apply_motion(). Each deliberate reversal
## can earn one more stroke. Space simulates one stroke through the same action.

signal mix_progress_changed(strokes: int, required: int)
signal mixing_finished

@export_enum("yaw", "roll") var mixing_axis: String = "yaw"
@export_range(5.0, 90.0, 1.0) var stroke_degrees := 30.0
@export_range(1, 30, 1) var required_strokes := 6

var strokes := 0
var is_mixed := false
var _has_sample := false
var _last_angle := 0.0
var _travel := 0.0
var _last_direction := 0


func _init() -> void:
	action_name = &"mix"
	respond_to_flick = false
	cooldown_seconds = 0.0


func _apply_movement(data: Dictionary) -> void:
	super._apply_movement(data)
	if is_mixed or not data.has(mixing_axis):
		return
	var angle := float(data[mixing_axis])
	if not _has_sample:
		_last_angle = angle
		_has_sample = true
		return
	_travel += wrapf(angle - _last_angle, -180.0, 180.0)
	_last_angle = angle
	# After a stroke, measure the return distance from the furthest point reached.
	if _last_direction * _travel > 0.0:
		_travel = 0.0
	if absf(_travel) >= stroke_degrees:
		var direction := int(signf(_travel))
		if handle_action(action_name, data):
			_last_direction = direction
			_travel = 0.0


func _perform_action(_action: StringName, _data: Dictionary) -> bool:
	if is_mixed:
		return false
	strokes += 1
	is_mixed = strokes >= required_strokes
	mix_progress_changed.emit(strokes, required_strokes)
	if is_mixed:
		mixing_finished.emit()
	return true


func reset_movement() -> void:
	super.reset_movement()
	strokes = 0
	is_mixed = false
	_has_sample = false
	_travel = 0.0
	_last_direction = 0
	mix_progress_changed.emit(strokes, required_strokes)
