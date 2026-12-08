extends SceneTree
## Godot --headless --path mugic-project --script res://tests/test_calibration_tutorial.gd
## Real parser and scene routing, with BLE startup disabled. No hardware claims.

class OfflineConnection:
	extends "res://scripts/ConnectionManager.gd"
	func _ready() -> void:
		pass

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)


func _feed(main, pitch := 0.0, yaw := 0.0, roll := 0.0, acceleration := 10.0, delta := 0.05) -> void:
	# Nonzero physical resting pose; parser roll is inverted.
	main.motion_updated.emit(main.mugic.process_packet(
		PackedFloat32Array([0, 0, acceleration, 30 + yaw, 10 + pitch, -5 - roll])))
	if is_instance_valid(main.calibration_tutorial):
		main.calibration_tutorial.tick(delta)


func _calibrate(main) -> void:
	for sample in range(34):
		_feed(main)


func _key(code: Key, pressed := true, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _open(main):
	main.get_node("ControllerConnectionUI/CalibrationTutorialButton").pressed.emit()
	var tutorial = main.calibration_tutorial
	tutorial.set_process(false) # Deterministic packet/frame progression below.
	return tutorial


func _test_device(main) -> void:
	var tutorial = _open(main)
	_check(tutorial != null and not main.connection_ui.visible, "Setup button must open the tutorial")
	main.open_calibration_tutorial()
	main._on_kitchen_test_pressed()
	main._on_movement_test_scene_pressed()
	_check(main.calibration_tutorial == tutorial and main.motion_updated.get_connections().size() == 1,
		"Repeated opening must keep one scene and one motion subscription")
	tutorial.skip_practice()
	tutorial.finish()
	_check(tutorial.phase == tutorial.Phase.CALIBRATE, "No device data must not allow skipping calibration")
	tutorial.apply_motion({"pitch": NAN, "yaw": 0, "roll": 0, "acc": Vector3.ZERO})
	tutorial.apply_motion({"pitch": 0})
	tutorial.tick(2.0)
	_check(not tutorial.calibrated, "Malformed packets cannot calibrate")
	for sample in range(15):
		_feed(main, 10.0 if sample % 2 else 0.0)
	_check(not tutorial.calibrated, "Moving during the hold must restart its progress")
	for sample in range(15):
		_feed(main, 0, 0, 0, 11.0 if sample % 2 else 10.0)
	_check(not tutorial.calibrated, "Acceleration changes must interrupt a stable orientation hold")
	_feed(main)
	tutorial.tick(0.6)
	_check(not tutorial.calibrated and tutorial._stable_samples == 0, "A stalled stream must clear the stable hold")
	for sample in range(29):
		_feed(main)
	_feed(main, NAN)
	_check(not tutorial.calibrated and not tutorial._waiting_reference and tutorial._stable_samples == 0,
		"An invalid last parser sample must cancel the hold instead of calibrating against invalid raw data")
	_calibrate(main)
	_check(tutorial.calibrated and tutorial.phase == tutorial.Phase.PRACTICE,
		"A sustained live resting pose must calibrate and enter practice")
	_check(tutorial.motion_input.angles.is_zero_approx(), "Parser calibration must establish a fresh zero reference")
	_check(tutorial.motion_input.auto_recalibration_seconds == 0.0, "Guided practice must keep a fixed neutral pose")
	_feed(main, 30)
	tutorial.tick(0.3)
	_check(not tutorial.step_passed, "The wrong direction must not pass a lesson")
	_feed(main)
	var movements := [Vector3(-25, 0, 0), Vector3(25, 0, 0), Vector3(0, 0, -25),
		Vector3(0, 0, 25), Vector3(0, -25, 0), Vector3(0, 25, 0)]
	for movement in movements:
		_feed(main)
		for sample in range(6):
			_feed(main, movement.x, movement.y, movement.z)
		_check(tutorial.step_passed, "Each walking/turning direction must pass using gameplay mapping")
		tutorial.next_step()
		_check(not tutorial.step_passed, "Next must clear the previous step result")
	_feed(main)
	tutorial.switch_mode()
	_check(tutorial.step_passed and tutorial.motion_input.look_mode, "Mode lesson must switch into Look")
	tutorial.next_step()
	for pitch in [-25.0, 25.0]:
		_feed(main)
		for sample in range(6):
			_feed(main, pitch)
		_check(tutorial.step_passed and tutorial.motion_input.movement.is_zero_approx(),
			"Look lessons must recognize pitch without walking")
		tutorial.next_step()
	_feed(main)
	_feed(main) # Neutral packet rearms the shared egg receiver.
	await create_timer(0.3).timeout # Allow any startup spike to clear the parser cooldown.
	_feed(main, 0, 0, 0, 5.0)
	_check(tutorial.step_passed and tutorial.egg.is_cracked, "A parsed downward jolt must complete the shared egg exercise")
	tutorial.next_step()
	_check(tutorial.phase == tutorial.Phase.READY, "All exercises must lead to Ready")
	tutorial.tick(0.6)
	tutorial.finish()
	_check(tutorial.phase == tutorial.Phase.CALIBRATE and not tutorial.calibrated,
		"Losing data at Ready must revoke readiness")
	_calibrate(main)
	tutorial.get_node("%ReverseTurn").button_pressed = true
	tutorial.skip_practice()
	var completed := [0]
	tutorial.completed.connect(func(_profile): completed[0] += 1)
	tutorial.finish()
	tutorial.finish()
	await process_frame
	await process_frame
	_check(completed[0] == 1, "Continue must emit completion once")
	_check(is_instance_valid(main.kitchen_test) and not is_instance_valid(main.calibration_tutorial),
		"Continue must replace tutorial with kitchen under the existing connection owner")
	var mapping = main.kitchen_test.get_node("KitchenPlayer/MugicInput")
	_check(mapping.invert_yaw and mapping.invert_look_pitch and not mapping.invert_pitch and mapping.auto_recalibration_seconds == 0.0,
		"Kitchen must inherit calibrated settings")
	_check(main.kitchen_test.get_node("%InvertLookPitch").button_pressed
		and main.kitchen_test.get_node("%InvertYaw").button_pressed,
		"Kitchen toggles must display the inherited look and turn settings")
	main.kitchen_test.get_node("%InvertLookPitch").button_pressed = false
	_check(not mapping.invert_look_pitch and not mapping.invert_pitch,
		"Kitchen look toggle must update only the look preference")
	main.kitchen_test.get_node("%InvertLookPitch").button_pressed = true
	_feed(main, -30)
	_check(mapping.movement.is_zero_approx() and not mapping.armed,
		"A held gesture at scene transition must not become a new neutral or move the player")
	_feed(main)
	_feed(main, -30)
	_check(mapping.movement.y == -1.0, "The kitchen must use the original calibrated reference after neutral")
	_check(main.motion_updated.get_connections().size() == 1, "Handoff must leave exactly one receiver")
	main._close_kitchen_test()
	await process_frame
	_check(main.motion_updated.get_connections().is_empty(), "Closing kitchen must remove its receiver")


func _test_keyboard(main) -> void:
	for cycle in range(3):
		var tutorial = _open(main)
		tutorial.use_keyboard()
		tutorial.tick(0.01)
		var keys := [KEY_W, KEY_S, KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_M, KEY_UP, KEY_DOWN, KEY_SPACE]
		for code in keys:
			tutorial.tick(0.01)
			_key(code)
			tutorial.tick(0.3)
			_key(code, false)
			_check(tutorial.step_passed, "Keyboard must complete lesson %d with key %d" % [tutorial.step, code])
			tutorial.next_step()
		_check(tutorial.phase == tutorial.Phase.READY and not tutorial.calibrated,
			"Keyboard completion must not claim device calibration")
		tutorial.finish()
		await process_frame
		await process_frame
		_check(main.kitchen_test.keyboard_only, "Keyboard setup must enter keyboard-only kitchen")
		_feed(main)
		_feed(main, -30)
		_check(main.kitchen_test.motion_input.movement.is_zero_approx(), "Device packets must not override keyboard-only choice")
		_check(main.motion_updated.get_connections().size() == 1, "Repeated keyboard handoff must not duplicate receivers")
		main._close_kitchen_test()
		await process_frame
		_check(main.connection_ui.visible and main.motion_updated.get_connections().is_empty(),
			"Each repeated run must return cleanly to connection UI")
	var tutorial = _open(main)
	_calibrate(main)
	main._on_disconnected()
	_check(not tutorial.calibrated and tutorial.phase == tutorial.Phase.CALIBRATE,
		"Explicit device disconnection must invalidate setup immediately")
	tutorial.use_keyboard()
	tutorial.use_device()
	_check(not tutorial.keyboard_mode and not tutorial.calibrated, "Switching input source must require fresh calibration")
	# Do not recapture the first post-calibration sample if the player moves early.
	for sample in range(30):
		_feed(main)
	_check(tutorial._waiting_reference, "Stable hold must request parser calibration before the next packet")
	_feed(main, 30)
	_check(tutorial.motion_input.angles.x == 30.0 and not tutorial.motion_input.armed,
		"Movement just after capture must not redefine the calibrated resting pose")
	_feed(main)
	tutorial.skip_practice()
	tutorial.finish()
	main._on_disconnected()
	await process_frame
	await process_frame
	_check(main.calibration_tutorial == tutorial and not is_instance_valid(main.kitchen_test),
		"Disconnect before deferred Continue must cancel the handoff")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE, false)
	await process_frame
	await process_frame
	_check(not is_instance_valid(main.calibration_tutorial) and main.motion_updated.get_connections().is_empty(),
		"Escape must close setup and remove subscriptions")


func _test_direction_options(main) -> void:
	var tutorial = _open(main)
	tutorial.tick(0.0)
	_check(tutorial.get_node("%Inversions").visible, "Direction options must be available before calibration")
	_check(tutorial.get_node("%ReverseTurn").button_pressed and tutorial.get_node("%ReverseLook").button_pressed,
		"Guided defaults must reverse mirrored turning and vertical look, and show the correct toggles")
	_calibrate(main)
	tutorial.step = 4 # Turn left; exercise both user-selectable yaw conventions.
	for reversed in [true, false]:
		tutorial.get_node("%ReverseTurn").button_pressed = reversed
		tutorial.repeat_step()
		_feed(main)
		for sample in range(6):
			_feed(main, 0, -25 if reversed else 25)
		var center: float = tutorial.get_node("%MotionPreview").size.x * 0.5
		var marker: Control = tutorial.get_node("%Marker")
		_check(tutorial.step_passed and marker.position.x + marker.size.x * 0.5 < center,
			"With either yaw convention, an accepted left turn must move the demo dot left")
	tutorial.get_node("%ReverseTurn").button_pressed = true
	_check(not tutorial.step_passed and tutorial.motion_input.look.is_zero_approx(),
		"Changing direction must clear the old success and wait for neutral")
	tutorial.step = 7 # Look up.
	tutorial.motion_input.look_mode = true
	for reversed in [true, false]:
		tutorial.get_node("%ReverseLook").button_pressed = reversed
		tutorial.repeat_step()
		_feed(main)
		for sample in range(6):
			_feed(main, -25 if reversed else 25)
		var center: float = tutorial.get_node("%MotionPreview").size.y * 0.5
		var marker: Control = tutorial.get_node("%Marker")
		_check(tutorial.step_passed and marker.position.y + marker.size.y * 0.5 < center,
			"With either pitch convention, an accepted upward look must move the demo dot up")
		_check(not tutorial.motion_input.invert_pitch, "Look reversal must not change the walking pitch preference")
		tutorial.motion_input.look_mode = false
		_feed(main)
		_feed(main, -30)
		_check(tutorial.motion_input.movement.y == -1.0, "Forward walking must keep its direction with either look preference")
		tutorial.motion_input.look_mode = true
	tutorial.get_node("%ReverseLook").button_pressed = true
	tutorial.restart_calibration()
	_check(tutorial.motion_input.invert_yaw and tutorial.motion_input.invert_look_pitch,
		"Recentering must preserve the chosen direction settings")
	main._close_calibration_tutorial()
	await process_frame


func _test_connection_layout() -> void:
	# A Control under Node2D can be visible but have a zero-sized clipped layout.
	# Test the real parent hierarchy, not only a standalone tutorial scene.
	for scene_path in ["res://scenes/TestConnectionManager.tscn", "res://scenes/ConnectionManager.tscn"]:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(1152, 648)
		root.add_child(viewport)
		var main = load(scene_path).instantiate()
		main.set_script(OfflineConnection)
		viewport.add_child(main)
		for cycle in range(2):
			var tutorial = _open(main)
			for dimensions in [Vector2i(1152, 648), Vector2i(800, 600)]:
				viewport.size = dimensions
				for frame in range(4):
					await process_frame
				var screen := Rect2(Vector2.ZERO, Vector2(dimensions))
				_check(tutorial.get_global_rect().is_equal_approx(screen),
					"Tutorial opened from connection must fill its viewport, including after resize")
				_check(tutorial.get_node("Background").get_global_rect().is_equal_approx(screen),
					"Tutorial background must cover the screen")
				var scroll: ScrollContainer = tutorial.get_node("Margin/Scroll")
				var title: Label = tutorial.get_node("Margin/Scroll/Content/Title")
				var keyboard: Button = tutorial.get_node("%Keyboard")
				_check(scroll.size.y > 0 and scroll.get_global_rect().encloses(title.get_global_rect()),
					"The tutorial title must be inside the visible scroll area")
				_check(keyboard.is_visible_in_tree() and scroll.get_global_rect().encloses(keyboard.get_global_rect()),
					"Keyboard practice must be visible and reachable from the connection screen")
			main._close_calibration_tutorial()
			await process_frame
			_check(main.connection_ui.visible and main.motion_updated.get_connections().is_empty(),
				"Closing layered tutorial must restore connection UI and remove the motion receiver")
		viewport.free()


func _run() -> void:
	await _test_connection_layout()
	var main = load("res://scenes/TestConnectionManager.tscn").instantiate()
	main.set_script(OfflineConnection)
	root.add_child(main)
	await _test_direction_options(main)
	await _test_device(main)
	await _test_keyboard(main)
	main.free()
	# Let the existing parser's delayed flick-direction callbacks finish.
	await create_timer(0.2).timeout
	print("Calibration tutorial tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
