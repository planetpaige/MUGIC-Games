extends Node
## Receives calibrated, degree-based dictionaries from the existing MugicParser.
## Outputs movement (right/back) and look rates (left/up), each in [-1, 1].

@export_range(0.0, 45.0, 1.0) var dead_zone_degrees := 10.0
@export_range(1.0, 90.0, 1.0) var full_speed_degrees := 30.0
@export_range(0.1, 2.0, 0.1) var packet_timeout_seconds := 0.5
## Recenter on the current pose after this much live-input time. Zero disables it.
@export_range(0.0, 60.0, 0.5, "or_greater") var auto_recalibration_seconds := 3.0:
	set(value):
		auto_recalibration_seconds = maxf(value, 0.0)
		_recalibration_elapsed = 0.0
@export var invert_pitch := false
## Look-mode pitch is separate from the walking forward/back pitch preference.
@export var invert_look_pitch := false
@export var invert_roll := false
@export var invert_yaw := false

var look_mode := false
var movement := Vector2.ZERO
var look := Vector2.ZERO
var angles := Vector3.ZERO # pitch, yaw, roll relative to the test's neutral pose
var sample_age := INF
var armed := false
var _raw_angles := Vector3.ZERO
var _neutral := Vector3.ZERO
var _needs_calibration := true
var _recalibration_elapsed := 0.0


func apply_motion(data: Dictionary) -> void:
	if not (data.has("pitch") and data.has("yaw") and data.has("roll")):
		return
	var sample := Vector3(float(data["pitch"]), float(data["yaw"]), float(data["roll"]))
	if not sample.is_finite():
		return
	# A resumed stream must pass through neutral before moving again.
	if sample_age > packet_timeout_seconds:
		armed = false
	_raw_angles = sample
	sample_age = 0.0
	if _needs_calibration:
		_neutral = sample
		_needs_calibration = false
		_recalibration_elapsed = 0.0
	angles = Vector3(
		wrapf(sample.x - _neutral.x, -180.0, 180.0),
		wrapf(sample.y - _neutral.y, -180.0, 180.0),
		wrapf(sample.z - _neutral.z, -180.0, 180.0)
	)
	var largest_angle := maxf(absf(angles.x), maxf(absf(angles.y), absf(angles.z)))
	if largest_angle <= dead_zone_degrees:
		armed = true
	_update_output()


func tick(delta: float) -> void:
	sample_age += delta
	if sample_age > packet_timeout_seconds:
		stop()
		_recalibration_elapsed = 0.0
	elif auto_recalibration_seconds > 0.0 and not _needs_calibration:
		_recalibration_elapsed += delta
		if _recalibration_elapsed >= auto_recalibration_seconds:
			recenter()
	_update_output()


func stop() -> void:
	armed = false
	movement = Vector2.ZERO
	look = Vector2.ZERO


func disconnect_motion() -> void:
	sample_age = INF
	_recalibration_elapsed = 0.0
	stop()


func recenter() -> void:
	stop()
	_recalibration_elapsed = 0.0
	_needs_calibration = true
	if sample_age <= packet_timeout_seconds:
		apply_motion({"pitch": _raw_angles.x, "yaw": _raw_angles.y, "roll": _raw_angles.z})


func reset_reference() -> void:
	# The parser may have changed its zero. Wait for a fresh packet in that frame.
	disconnect_motion()
	_needs_calibration = true
	angles = Vector3.ZERO


func calibration_profile() -> Dictionary:
	return {
		"neutral": _neutral,
		"dead_zone_degrees": dead_zone_degrees,
		"full_speed_degrees": full_speed_degrees,
		"invert_pitch": invert_pitch, "invert_roll": invert_roll, "invert_yaw": invert_yaw,
		"invert_look_pitch": invert_look_pitch,
		"auto_recalibration_seconds": auto_recalibration_seconds,
	}


func use_calibration_profile(profile: Dictionary) -> void:
	# Keep the setup reference across scene changes, but require neutral to rearm.
	set_neutral_pose(profile["neutral"])
	dead_zone_degrees = profile["dead_zone_degrees"]
	full_speed_degrees = profile["full_speed_degrees"]
	invert_pitch = profile["invert_pitch"]
	invert_look_pitch = profile.get("invert_look_pitch", profile["invert_pitch"])
	invert_roll = profile["invert_roll"]
	invert_yaw = profile["invert_yaw"]
	auto_recalibration_seconds = profile["auto_recalibration_seconds"]


func set_neutral_pose(pose: Vector3) -> void:
	reset_reference()
	_neutral = pose
	_needs_calibration = false


func toggle_mode() -> void:
	look_mode = not look_mode
	stop()


func _update_output() -> void:
	movement = Vector2.ZERO
	look = Vector2.ZERO
	if not armed:
		return
	var pitch := _axis(angles.x, invert_pitch)
	var yaw := _axis(angles.y, invert_yaw)
	var roll := _axis(angles.z, invert_roll)
	look.x = yaw
	if look_mode:
		look.y = _axis(angles.x, invert_look_pitch)
	else:
		movement = Vector2(roll, pitch).limit_length()


func _axis(angle: float, inverted: bool) -> float:
	var magnitude := clampf(
		(absf(angle) - dead_zone_degrees) / maxf(full_speed_degrees - dead_zone_degrees, 1.0),
		0.0, 1.0
	)
	var value := signf(angle) * magnitude
	return -value if inverted else value
