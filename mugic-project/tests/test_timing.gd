extends SceneTree
## Godot --headless --path mugic-project --fixed-fps 60 --script res://tests/test_timing.gd

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)


func _wait_ms(duration: int) -> void:
	var deadline := Time.get_ticks_msec() + duration
	while Time.get_ticks_msec() < deadline:
		await process_frame


func _frames(count: int) -> void:
	for frame in range(count):
		await process_frame


func _key(code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	Input.parse_input_event(event)
	await process_frame
	event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	Input.parse_input_event(event)


func _test_gesture() -> void:
	var receiver = load("res://scripts/Mini Games/FlippingMovement.gd").new()
	receiver.keyboard_enabled = false
	root.add_child(receiver)
	var flips := [0]
	receiver.action_triggered.connect(func(_action, _data): flips[0] += 1)
	receiver.apply_motion({"pitch": 0, "flick": false})
	receiver.apply_motion({"pitch": 0, "yaw": 60, "roll": 60, "flick": true})
	receiver.apply_motion({"pitch": 5})
	receiver.apply_motion({"pitch": 0})
	receiver.apply_motion({"pitch": -30})
	_check(flips[0] == 0, "Jolts, yaw, roll, small jitter and downward strokes must not flip")
	receiver.reset_movement()
	receiver.apply_motion({"pitch": 0})
	receiver.apply_motion({"pitch": 25})
	_check(flips[0] == 1, "Upward pitch must trigger at the configured threshold")
	receiver.apply_motion({"pitch": 40})
	_check(flips[0] == 1, "Continuing a held stroke must not produce another flip")
	receiver.apply_motion({"pitch": 0})
	receiver.apply_motion({"pitch": 25})
	_check(flips[0] == 1, "A rapid second stroke must respect cooldown")
	await _wait_ms(420)
	receiver.apply_motion({"pitch": 25})
	receiver.apply_motion({"pitch": 25})
	_check(flips[0] == 1, "A held stroke must not fire when cooldown ends")
	receiver.apply_motion({"pitch": 0})
	receiver.apply_motion({"pitch": 25})
	_check(flips[0] == 2, "A fresh upward stroke after cooldown must work")

	receiver.reset_movement()
	receiver.stroke_window_seconds = 0.08
	receiver.apply_motion({"pitch": 0})
	for pitch in [5, 10, 15, 20, 25, 30]:
		await _wait_ms(25)
		receiver.apply_motion({"pitch": pitch})
	_check(flips[0] == 2, "Slow tilting across multiple windows must not count as a flip")
	receiver.reset_movement()
	receiver.apply_motion({"pitch": 0})
	await _wait_ms(100)
	receiver.apply_motion({"pitch": 40})
	_check(flips[0] == 2, "A packet gap must establish a fresh baseline")

	receiver.stroke_window_seconds = 0.35
	receiver.reset_movement()
	receiver.invert_pitch = true
	receiver.apply_motion({"pitch": 0})
	receiver.apply_motion({"pitch": -25})
	_check(flips[0] == 3, "Pitch inversion must support the opposite device orientation")
	receiver.invert_pitch = false
	receiver.reset_movement()
	receiver.apply_motion({"pitch": 170})
	receiver.apply_motion({"pitch": -160})
	_check(flips[0] == 4, "Upward strokes must cross the angle seam correctly")
	receiver.reset_movement()
	receiver.apply_motion({"pitch": 30})
	receiver.apply_motion({"pitch": 30})
	_check(flips[0] == 4, "Reset must not interpret the held starting pose as a new flip")
	receiver.apply_motion({"pitch": NAN})
	receiver.apply_motion({"roll": 90})
	_check(flips[0] == 4, "Invalid or incomplete packets must not trigger a flip")
	receiver.movement_enabled = false
	_check(not receiver.handle_action(&"flip"), "Disabled movement must reject keyboard-equivalent actions")
	receiver.movement_enabled = true
	receiver.hide()
	_check(not receiver.handle_action(&"flip"), "Hidden receiver must ignore input")
	receiver.show()
	paused = true
	_check(not receiver.handle_action(&"flip"), "Paused receiver must ignore input")
	paused = false
	receiver.free()


func _run() -> void:
	await _test_gesture()
	var scene = load("res://scenes/mini games/Timing.tscn").instantiate()
	root.add_child(scene)
	await _frames(3)
	_check(scene.cursor_position > 0, "Timing indicator must move during an active attempt")
	scene.set_process(false)
	var results: Array[bool] = []
	scene.finished.connect(func(success: bool): results.append(success))
	var egg = scene.get_node("EggCracking")
	_check(not egg.visible and not egg.can_process() and not egg.keyboard_enabled
		and not egg.movement_enabled, "Egg cracking must be hidden and inactive in Timing")
	_check(scene.get_node("TestUI/HUD").owner == scene, "Timing UI must be editable Control nodes")
	scene.get_node("%Success").text = "Edited success message"
	scene.get_node("%Miss").text = "Edited miss message"
	var cases := [[0.3999, false], [0.4, true], [0.5, true], [0.6, true], [0.6001, false]]
	for item in cases:
		scene.get_node("%ResetButton").pressed.emit()
		scene.cursor_position = item[0]
		var before := results.size()
		await _key(KEY_SPACE, true)
		_check(not scene.is_finished, "Key repeat must not submit a flip")
		await _key(KEY_SPACE)
		await _key(KEY_SPACE)
		_check(scene.is_finished and scene.was_successful == item[1]
			and results.size() == before + 1 and results.back() == item[1],
			"Timing must judge inclusive window boundaries and emit one result")
		_check(scene.get_node("%Success").visible == item[1]
			and scene.get_node("%Miss").visible != item[1],
			"Timing result must select the correct feedback node")
		_check(not egg.is_cracked, "Timing keyboard input must leave the hidden egg inactive")
	_check(scene.get_node("%Success").text == "Edited success message"
		and scene.get_node("%Miss").text == "Edited miss message",
		"Timing results must preserve scene-authored text")

	scene.restart()
	scene.cursor_position = 0.5
	await _key(KEY_SPACE)
	await _frames(12)
	_check(scene.pancake.position.y > 0.12 and scene.pancake.rotation.x > 0,
		"Flip animation must lift and rotate the pancake")
	await _key(KEY_R)
	await _frames(50)
	_check(not scene.is_finished and scene.pancake.position.is_equal_approx(Vector3(0, 0.12, 0))
		and scene.pancake.rotation.is_zero_approx(),
		"Restart during animation must cancel the previous tween and restore the pancake")
	_check(scene.flip_input.action_triggered.get_connections().size() == 1
		and scene.get_node("%ResetButton").pressed.get_connections().size() == 1,
		"Repeated restarts must retain one callback per connection")

	var parser := MugicParser.new()
	root.add_child(parser)
	scene.cursor_position = 0.5
	scene.apply_motion(parser.process_packet(PackedFloat32Array([0, 0, 1, 0, 0, 0])))
	scene.apply_motion(parser.process_packet(PackedFloat32Array([0, 0, 1, 0, 30, 0])))
	_check(scene.is_finished and scene.was_successful, "Real parser output must reach the flip and timing handlers")
	await _frames(50)
	_check(is_equal_approx(scene.pancake.position.y, 0.12)
		and is_equal_approx(scene.pancake.rotation.x, PI), "Pancake must land after a half-turn")
	scene.get_node("%InvertPitch").button_pressed = true
	_check(scene.flip_input.invert_pitch, "Pitch inversion checkbox must update the detector")
	scene.restart()
	scene.cursor_position = 0.0
	scene.apply_motion({"pitch": 0})
	scene.apply_motion({"pitch": -30})
	_check(scene.is_finished and not scene.was_successful, "Inverted device gesture must use the same timing rules")
	scene.restart()
	scene.window_center = 0.8
	scene.window_width = 0.1
	scene.cursor_position = 0.8
	await _key(KEY_SPACE)
	_check(scene.was_successful and is_equal_approx(scene.get_node("%TargetZone").anchor_left, 0.75),
		"Changing the timing window must update both scoring and the visual target")
	parser.free()
	scene.free()
	print("Timing tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
