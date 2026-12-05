extends Control
## Local onboarding. The parent owns BLE and optionally handles calibration_requested.
## completed is an integration seam for the LAN lobby; it does not start a network game.

signal calibration_requested
signal completed(profile: Dictionary)
signal back_requested

enum Phase { CALIBRATE, PRACTICE, READY }

@export var keyboard_mode := false
## Set by the parent that synchronously connects calibration_requested to the parser.
var parser_resets_reference := false
@export_range(0.5, 5.0, 0.1) var stable_hold_seconds := 1.5
@export_range(0.5, 10.0, 0.5) var stable_angle_degrees := 3.0
## Raw acceleration-vector tolerance in the existing parser's sensor units.
@export var stable_acceleration_tolerance := 0.5
@export var practice_hold_seconds := 0.25

const STEPS := [
	["Walk forward", "Tilt forward gently, then return to your resting pose.", "W", "move", 1, -1.0],
	["Walk backward", "Tilt backward gently, then return to your resting pose.", "S", "move", 1, 1.0],
	["Step left", "Tilt the controller to the left, then return to rest.", "A", "move", 0, -1.0],
	["Step right", "Tilt the controller to the right, then return to rest.", "D", "move", 0, 1.0],
	["Turn left", "Rotate the controller left, then return to rest.", "Left arrow", "look", 0, 1.0],
	["Turn right", "Rotate the controller right, then return to rest.", "Right arrow", "look", 0, -1.0],
	["Switch to Look mode", "Press M or the Switch mode button. Look mode keeps your feet still.", "M", "mode", 0, 0.0],
	["Look up", "Tilt the controller upward, then return to rest. If the dot goes down, toggle Reverse look up/down.", "Up arrow", "look", 1, 1.0],
	["Look down", "Tilt to look down, then return to rest.", "Down arrow", "look", 1, -1.0],
	["Crack an egg", "Make one deliberate flick. Cooking actions use their own controls. In the kitchen, M switches between Walk and Look.", "Space", "flick", 0, 0.0],
]

var phase := Phase.CALIBRATE
var step := 0
var step_passed := false
var calibrated := false
var _finished := false
var _waiting_reference := false
var _has_anchor := false
var _anchor := Vector3.ZERO
var _anchor_acc := Vector3.ZERO
var _stable_elapsed := 0.0
var _stable_samples := 0
var _practice_elapsed := 0.0
var _needs_neutral := true
var _sample_age := INF
var _feedback := ""
var _movement := Vector2.ZERO
var _look := Vector2.ZERO

@onready var motion_input = $MugicInput
@onready var egg: EggCrackingMovement = $EggInput


func _ready() -> void:
	# Setup defines a deliberate neutral pose; held gestures must not redefine it.
	motion_input.auto_recalibration_seconds = 0.0
	%ReverseWalk.set_pressed_no_signal(motion_input.invert_pitch)
	%ReverseLook.set_pressed_no_signal(motion_input.invert_look_pitch)
	%ReverseSideways.set_pressed_no_signal(motion_input.invert_roll)
	%ReverseTurn.set_pressed_no_signal(motion_input.invert_yaw)
	egg.keyboard_enabled = false
	egg.movement_enabled = false
	if keyboard_mode:
		use_keyboard()
	_update_ui()


func apply_motion(data: Dictionary) -> void:
	if keyboard_mode or _finished:
		return
	if not (data.has("pitch") and data.has("yaw") and data.has("roll")):
		clear_motion()
		return
	var sample := Vector3(float(data.pitch), float(data.yaw), float(data.roll))
	if not sample.is_finite():
		clear_motion()
		return
	var acc: Variant = data.get("acc")
	if not acc is Vector3 or not acc.is_finite():
		clear_motion()
		return
	# A gap must invalidate calibration even if it falls between rendered frames.
	if _sample_age > motion_input.packet_timeout_seconds and calibrated:
		restart_calibration()
	_sample_age = 0.0
	if phase == Phase.CALIBRATE and not _waiting_reference:
		var drift := Vector3(
			wrapf(sample.x - _anchor.x, -180.0, 180.0),
			wrapf(sample.y - _anchor.y, -180.0, 180.0),
			wrapf(sample.z - _anchor.z, -180.0, 180.0)
		).abs()
		if not _has_anchor or maxf(drift.x, maxf(drift.y, drift.z)) > stable_angle_degrees \
				or acc.distance_to(_anchor_acc) > stable_acceleration_tolerance:
			_anchor = sample
			_anchor_acc = acc
			_stable_elapsed = 0.0
			_stable_samples = 0
			_has_anchor = true
		_stable_samples += 1
		return
	motion_input.apply_motion(data)
	if _waiting_reference:
		_waiting_reference = false
		calibrated = true
		phase = Phase.PRACTICE
		_feedback = "Neutral captured. Try the first movement."
	if phase == Phase.PRACTICE and STEPS[step][3] == "flick" and not _needs_neutral:
		egg.apply_motion(data)


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if _finished:
		return
	_sample_age += delta
	motion_input.tick(delta)
	if not keyboard_mode and _sample_age > motion_input.packet_timeout_seconds:
		if calibrated or _has_anchor or _waiting_reference:
			restart_calibration()
		_feedback = "Waiting for live motion. Connect your device, or choose keyboard practice."
	elif phase == Phase.CALIBRATE and not _waiting_reference and _has_anchor:
		_stable_elapsed += delta
		_feedback = "Hold this comfortable resting pose…"
		if _stable_elapsed >= stable_hold_seconds and _stable_samples >= 10:
			_waiting_reference = true
			# The parent callback resets the parser's angles to zero. Standalone
			# callers without that callback keep the stable pose in the input frame.
			calibration_requested.emit()
			motion_input.set_neutral_pose(Vector3.ZERO if parser_resets_reference else _anchor)
			_feedback = "Neutral captured. Waiting for a fresh reading…"
	_movement = motion_input.movement
	_look = motion_input.look
	if keyboard_mode:
		_movement = Input.get_vector("player_move_left", "player_move_right", "player_move_forward", "player_move_back")
		_look = Vector2(Input.get_axis("ui_right", "ui_left"), Input.get_axis("ui_down", "ui_up"))
		if motion_input.look_mode:
			_movement = Vector2.ZERO
		else:
			_look.y = 0.0
	if phase == Phase.PRACTICE and not step_passed:
		_evaluate_practice(delta)
	_update_ui()


func _evaluate_practice(delta: float) -> void:
	if _needs_neutral:
		var neutral: bool = _movement.is_zero_approx() and _look.is_zero_approx()
		if not keyboard_mode:
			neutral = neutral and motion_input.armed
		if neutral:
			_needs_neutral = false
			_feedback = "Ready. Try the movement above."
		return
	var kind: String = STEPS[step][3]
	if kind == "mode" or kind == "flick":
		return
	var output: Vector2 = _movement if kind == "move" else _look
	if output[int(STEPS[step][4])] * float(STEPS[step][5]) >= 0.35:
		_practice_elapsed += delta
		if _practice_elapsed >= practice_hold_seconds:
			_pass_step()
	else:
		_practice_elapsed = 0.0


func _pass_step() -> void:
	if phase != Phase.PRACTICE or step_passed:
		return
	step_passed = true
	_feedback = "Got it! Return to rest, then choose Next."
	_update_ui()


func next_step() -> void:
	if phase != Phase.PRACTICE or not step_passed:
		return
	step += 1
	if step >= STEPS.size():
		_show_ready()
		return
	repeat_step()


func repeat_step() -> void:
	if phase != Phase.PRACTICE:
		return
	step_passed = false
	_practice_elapsed = 0.0
	_needs_neutral = true
	motion_input.stop()
	if STEPS[step][3] == "mode":
		motion_input.look_mode = false
	egg.reset_movement()
	egg.movement_enabled = STEPS[step][3] == "flick"
	_feedback = "Return to your resting pose before trying this step."
	_update_ui()


func switch_mode() -> void:
	if phase != Phase.PRACTICE or STEPS[step][3] != "mode" or _needs_neutral:
		return
	motion_input.toggle_mode()
	if motion_input.look_mode:
		_pass_step()


func _on_egg_cracked(_data: Dictionary) -> void:
	_pass_step()


func _on_back_pressed() -> void:
	back_requested.emit()


func use_keyboard() -> void:
	keyboard_mode = true
	restart_calibration()
	calibrated = false # Keyboard practice is never evidence of device calibration.
	phase = Phase.PRACTICE
	_feedback = "Keyboard practice. No device calibration will be recorded."
	_update_ui()


func use_device() -> void:
	keyboard_mode = false
	restart_calibration()


func restart_calibration() -> void:
	_finished = false
	phase = Phase.CALIBRATE
	calibrated = false
	_waiting_reference = false
	_has_anchor = false
	_stable_elapsed = 0.0
	_stable_samples = 0
	_sample_age = INF
	step = 0
	step_passed = false
	_needs_neutral = true
	_practice_elapsed = 0.0
	motion_input.look_mode = false
	motion_input.reset_reference()
	egg.reset_movement()
	egg.movement_enabled = false
	_feedback = "Hold the controller comfortably and stay still."
	_update_ui()


func clear_motion() -> void:
	if not keyboard_mode:
		restart_calibration()


func skip_practice() -> void:
	if phase == Phase.PRACTICE and (keyboard_mode or calibrated):
		_show_ready()


func _show_ready() -> void:
	phase = Phase.READY
	egg.movement_enabled = false
	motion_input.look_mode = false
	motion_input.stop()
	_feedback = "You’re ready. Use C to recenter and M to switch Walk / Look in the kitchen."
	_update_ui()


func finish() -> void:
	if _finished or phase != Phase.READY:
		return
	if not keyboard_mode and (not calibrated or _sample_age > motion_input.packet_timeout_seconds):
		return
	_finished = true
	var profile: Dictionary = motion_input.calibration_profile()
	profile["keyboard_mode"] = keyboard_mode
	profile["calibrated"] = calibrated and not keyboard_mode
	completed.emit(profile)


func _on_invert_pitch(enabled: bool) -> void:
	motion_input.invert_pitch = enabled
	motion_input.stop()
	repeat_step()


func _on_invert_look_pitch(enabled: bool) -> void:
	motion_input.invert_look_pitch = enabled
	motion_input.stop()
	repeat_step()


func _on_invert_roll(enabled: bool) -> void:
	motion_input.invert_roll = enabled
	motion_input.stop()
	repeat_step()


func _on_invert_yaw(enabled: bool) -> void:
	motion_input.invert_yaw = enabled
	motion_input.stop()
	repeat_step()


func _update_ui() -> void:
	if not is_node_ready():
		return
	%InputMode.text = "Keyboard practice • device not calibrated" if keyboard_mode else "MUGIC setup • use a comfortable grip"
	%Feedback.text = _feedback
	%Progress.max_value = stable_hold_seconds if phase == Phase.CALIBRATE else float(STEPS.size())
	%Progress.value = minf(_stable_elapsed, stable_hold_seconds) if phase == Phase.CALIBRATE else float(STEPS.size() if phase == Phase.READY else step + int(step_passed))
	%StepTitle.text = "Find your resting pose"
	%Instruction.text = "Hold the controller as you will during play. Stay still while the bar fills."
	%KeyHint.text = "Calibration requires live sensor readings."
	if phase == Phase.PRACTICE:
		%StepTitle.text = "%d / %d — %s" % [step + 1, STEPS.size(), STEPS[step][0]]
		%Instruction.text = STEPS[step][1]
		%KeyHint.text = "Key: " + STEPS[step][2] if keyboard_mode else "Return to your resting pose between movements."
	elif phase == Phase.READY:
		%StepTitle.text = "Ready for the kitchen"
		%Instruction.text = "Cooking-specific gestures will be introduced when you need them."
		%KeyHint.text = "WASD: walk • arrows: look • M: mode • C: recenter • R: reset • Esc: back"
	%LiveOutput.text = "Walk: %.2f, %.2f    Look: %.2f, %.2f" % [_movement.x, _movement.y, _look.x, _look.y]
	var preview: Vector2 = _look * Vector2(-1, -1) if motion_input.look_mode or (phase == Phase.PRACTICE and step >= 4) else _movement
	%Marker.position = %MotionPreview.size * 0.5 + preview * Vector2(90, 28) - %Marker.size * 0.5
	%Next.visible = phase == Phase.PRACTICE
	%Next.disabled = not step_passed
	%Repeat.visible = phase == Phase.PRACTICE
	%Skip.visible = phase == Phase.PRACTICE
	%Continue.visible = phase == Phase.READY
	%Recenter.visible = not keyboard_mode
	%SwitchMode.visible = phase == Phase.PRACTICE and STEPS[mini(step, STEPS.size() - 1)][3] == "mode"
	%Keyboard.visible = not keyboard_mode
	%Device.visible = keyboard_mode
	%Inversions.visible = not keyboard_mode
	%DirectionTitle.visible = not keyboard_mode
	%DirectionHelp.visible = not keyboard_mode


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or _finished:
		return
	var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	match code:
		KEY_ESCAPE:
			back_requested.emit()
		KEY_C:
			if not keyboard_mode:
				restart_calibration()
		KEY_M:
			switch_mode()
		KEY_SPACE:
			if keyboard_mode and phase == Phase.PRACTICE and STEPS[step][3] == "flick" and not _needs_neutral:
				egg.handle_action(&"crack_egg", {"source": "keyboard"})
		_:
			return
	get_viewport().set_input_as_handled()
