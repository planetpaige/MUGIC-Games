extends MugicMovement
## Detect an upward pitch stroke from MugicParser's degree-based output.
## Timing/scoring belongs to the scene receiving action_triggered.

@export_range(5.0, 90.0, 1.0) var flip_degrees := 25.0
@export_range(0.1, 1.0, 0.01) var stroke_window_seconds := 0.35
@export_range(0.0, 20.0, 1.0) var return_tolerance_degrees := 5.0
@export var invert_pitch := false

var _has_sample := false
var _last_pitch := 0.0
var _last_sample_ms := 0
var _pitch_position := 0.0
var _stroke_start := 0.0
var _stroke_started_ms := 0
var _armed := true


func _init() -> void:
	action_name = &"flip"
	follow_orientation = false
	respond_to_flick = false
	cooldown_seconds = 0.4


func _apply_movement(data: Dictionary) -> void:
	if not data.has("pitch"):
		return
	var pitch := float(data["pitch"])
	if not is_finite(pitch):
		return
	var now := Time.get_ticks_msec()
	var window_ms := stroke_window_seconds * 1000.0
	if not _has_sample or now - _last_sample_ms > window_ms:
		_has_sample = true
		_last_pitch = pitch
		_last_sample_ms = now
		_pitch_position = 0.0
		_stroke_start = 0.0
		_stroke_started_ms = now
		_armed = true
		return
	var change := wrapf(pitch - _last_pitch, -180.0, 180.0)
	_pitch_position += -change if invert_pitch else change
	_last_pitch = pitch
	_last_sample_ms = now
	if not _armed:
		if _pitch_position <= _stroke_start + minf(return_tolerance_degrees, flip_degrees * 0.5):
			_armed = true
			_stroke_start = _pitch_position
			_stroke_started_ms = now
		return
	if _pitch_position <= _stroke_start or now - _stroke_started_ms > window_ms:
		_stroke_start = _pitch_position
		_stroke_started_ms = now
		return
	if _pitch_position - _stroke_start >= flip_degrees:
		# Consume the stroke even during cooldown, so holding it cannot fire later.
		_armed = false
		handle_action(action_name, data)


func _perform_action(_action: StringName, _data: Dictionary) -> bool:
	_armed = false
	return true


func reset_movement() -> void:
	super.reset_movement()
	_has_sample = false
	_armed = true
